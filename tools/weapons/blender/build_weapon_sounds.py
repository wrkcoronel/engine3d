"""Monta os sons das armas a partir de gravacoes reais (CC0).

Tiros: The Free Firearm Sound Library (Still North Media), pasta "Prepared SFX Library".
Recargas: handgun-reload-sound-effect, gun-reload-sounds e gun-reload-sound-effects (OpenGameArt).

blender -b --factory-startup -P build_weapon_sounds.py -- <biblioteca> <recargas> <pasta_das_armas>
"""

import os
import struct
import sys

import numpy as np

ARGUMENTS = sys.argv[sys.argv.index("--") + 1 :]
LIBRARY, HANDLING, WEAPONS = ARGUMENTS
RATE = 44100
PEAK = 0.94
LARGEST_LIFT_DB = 14.0


def read_wav(path):
    with open(path, "rb") as file:
        content = file.read()
    position, layout, samples = 12, None, None
    while position + 8 <= len(content):
        name = content[position : position + 4]
        size = struct.unpack_from("<I", content, position + 4)[0]
        if name == b"fmt ":
            layout = struct.unpack_from("<HHIIHH", content, position + 8)
        if name == b"data":
            samples = content[position + 8 : position + 8 + size]
        position += 8 + size + (size & 1)
    channels, rate, bits = layout[1], layout[2], layout[5]
    if bits == 24:
        raw = np.frombuffer(samples[: len(samples) // 3 * 3], np.uint8).reshape(-1, 3)
        values = raw.astype(np.int32) @ np.array([1, 256, 65536])
        values = np.where(values & 0x800000, values - 0x1000000, values) / 8388608.0
    else:
        values = np.frombuffer(samples, np.int16) / 32768.0
    values = values[: len(values) // channels * channels].reshape(-1, channels)
    if channels == 1:
        values = np.repeat(values, 2, axis=1)
    return resample(values, rate)


def resample(values, rate):
    if rate == RATE:
        return values.copy()
    length = int(len(values) * RATE / rate)
    spectrum = np.fft.rfft(values, axis=0)[: length // 2 + 1]
    return np.fft.irfft(spectrum, length, axis=0) * (length / len(values))


def write_wav(path, values, mono=False):
    if mono:
        values = values.mean(axis=1, keepdims=True)
    data = (np.clip(values, -1.0, 1.0) * 32767.0).astype("<i2").tobytes()
    channels = values.shape[1]
    header = b"RIFF" + struct.pack("<I", 36 + len(data)) + b"WAVEfmt "
    header += struct.pack("<IHHIIHH", 16, 1, channels, RATE, RATE * channels * 2, channels * 2, 16)
    with open(path, "wb") as file:
        file.write(header + b"data" + struct.pack("<I", len(data)) + data)
    print("SOM", os.path.basename(path), f"{len(values) / RATE:.2f}s")


def find_shots(values):
    """Comeco de cada tiro: pico alto depois de pelo menos 1,5 s sem outro."""
    loud = np.flatnonzero(np.abs(values).max(axis=1) > 0.45)
    starts = [loud[0]]
    for sample in loud:
        if sample - starts[-1] > 1.5 * RATE:
            starts.append(sample)
        elif sample > starts[-1] and sample - loud[np.searchsorted(loud, sample) - 1] > RATE:
            starts.append(sample)
    return starts


def cut(values, start, seconds):
    first = max(0, int(start - 0.003 * RATE))
    piece = values[first : first + int(seconds * RATE)]
    missing = int(seconds * RATE) - len(piece)
    return np.pad(piece, ((0, max(0, missing)), (0, 0)))


def shape_decay(values, curve_db):
    """Leva o volume, trecho a trecho, para a curva pedida, sem mexer no estalo inicial."""
    window = int(0.02 * RATE)
    kernel = np.hanning(window * 2 + 1)
    kernel /= kernel.sum()
    power = np.convolve((values**2).mean(axis=1), kernel, "same")
    level = 10.0 * np.log10(power + 1e-10)
    times = np.arange(len(values)) / RATE
    wanted = np.interp(times, *zip(*curve_db))
    gain = np.clip(wanted - level, -40.0, LARGEST_LIFT_DB)
    gain *= np.clip((times - 0.012) / 0.03, 0.0, 1.0)
    return values * (10.0 ** (gain / 20.0))[:, None]


def boost_bass(values, below, decibels):
    spectrum = np.fft.rfft(values, axis=0)
    frequencies = np.fft.rfftfreq(len(values), 1.0 / RATE)
    amount = 1.0 / (1.0 + (frequencies / below) ** 4)
    rumble = np.clip((frequencies - 18.0) / 15.0, 0.0, 1.0)
    spectrum *= (10.0 ** (decibels * amount / 20.0) * rumble)[:, None]
    return np.fft.irfft(spectrum, len(values), axis=0)


def finish(values, drive=1.0, peak=PEAK, fade=0.15):
    values = np.tanh(values / np.abs(values).max() * drive)
    values = values / np.abs(values).max() * peak
    attack = min(len(values), int(0.001 * RATE))
    values[:attack] *= np.linspace(0.0, 1.0, attack)[:, None]
    release = int(fade * RATE)
    values[-release:] *= np.cos(np.linspace(0.0, np.pi / 2.0, release))[:, None] ** 2
    return values


def outdoor_reverb(shot, seconds, seed):
    """Espalha o proprio tiro no tempo, como o som voltando das arvores."""
    random = np.random.default_rng(seed)
    length = len(shot)
    times = np.arange(length) / RATE
    source = shot[: int(0.09 * RATE)].mean(axis=1)
    source = np.pad(source, (0, length - len(source)))
    echoes = random.standard_normal((length, 2)) * np.exp(-times * 6.0 / seconds)[:, None]
    size = length * 2
    spread = np.fft.rfft(source, size)[:, None] * np.fft.rfft(echoes, size, axis=0)
    spread *= (1.0 / (1.0 + (np.fft.rfftfreq(size, 1.0 / RATE) / 3500.0) ** 2))[:, None]
    return np.fft.irfft(spread, size, axis=0)[:length]


def build_shot(near, near_start, far, far_start, seconds, curve, bass, drive, seed):
    close = cut(near, near_start, seconds)
    distant = cut(far, far_start, seconds)
    distant[: int(0.03 * RATE)] = 0.0
    recorded = shape_decay(close + distant * 0.6, curve)
    reverb = outdoor_reverb(close, seconds, seed)
    reverb = shape_decay(reverb * np.abs(recorded).max() / np.abs(reverb).max() * 0.35, curve)
    mixed = recorded * 0.8 + reverb * 0.5
    return finish(boost_bass(mixed, 130.0, bass), drive)


def add_at(track, piece, second, volume):
    first = int(second * RATE)
    last = min(len(track), first + len(piece))
    track[first:last] += piece[: last - first] * volume


def handling_piece(name, begin, end):
    piece = read_wav(os.path.join(HANDLING, name + ".wav"))[int(begin * RATE) : int(end * RATE)]
    edge = int(0.004 * RATE)
    piece[:edge] *= np.linspace(0.0, 1.0, edge)[:, None]
    piece[-edge * 3 :] *= np.linspace(1.0, 0.0, edge * 3)[:, None]
    return piece / np.abs(piece).max()


def build_track(seconds, steps, peak):
    track = np.zeros((int(seconds * RATE), 2))
    for piece, second, volume in steps:
        add_at(track, piece, second, volume)
    return finish(track, 1.0, peak, 0.08)


SHOTS = {
    "pistol_1911/sounds/pistol_shot": (
        ("1911/A_42P.wav", "1911/A_34P.wav"),
        1.7,
        [(0, -8), (0.05, -17), (0.15, -25), (0.5, -34), (1.0, -45), (1.7, -62)],
        4.0,
        2.4,
    ),
    "boito_pump/sounds/shotgun_shot": (
        ("Model 12/K_22P.wav", "Model 12/K_17P.wav"),
        2.4,
        [(0, -6), (0.07, -14), (0.2, -23), (0.6, -32), (1.3, -43), (2.4, -62)],
        6.0,
        2.8,
    ),
    "carbine_22/sounds/automatic_shot": (
        ("Ruger Mark III/R_35P.wav", "Ruger Mark III/R_30P.wav"),
        0.8,
        [(0, -11), (0.04, -23), (0.12, -32), (0.4, -42), (0.8, -62)],
        0.0,
        1.7,
    ),
    "hunting_rifle/sounds/sniper_shot": (
        ("Mosin Nagant/M_26P.wav", "Mosin Nagant/M_21P.wav"),
        3.4,
        [(0, -6), (0.07, -14), (0.25, -23), (0.8, -31), (1.8, -43), (3.4, -62)],
        6.0,
        2.8,
    ),
}
TAKES = 3

pump_back = handling_piece("shotguncock_0", 0.05, 0.215)
pump_forward = handling_piece("shotguncock_0", 0.215, 0.46)
bolt_click = handling_piece("clipload2", 0.07, 0.10)
bolt_slide = handling_piece("reload", 1.02, 1.18)
bolt_slam = handling_piece("reload", 1.18, 1.46)
magazine_release = handling_piece("reload", 0.08, 0.2)
magazine_seat = handling_piece("reload", 0.56, 0.86)
rifle_magazine_out = handling_piece("assaultriflereload1_0", 0.1, 0.36)
weapon_grab = handling_piece("assaultriflereload1_0", 0.24, 0.45)
rifle_magazine_in = handling_piece("assaultriflereload1_0", 1.03, 1.19)
rifle_bolt = handling_piece("assaultriflereload1_0", 1.19, 1.5)
round_click = handling_piece("singlebullet1", 0.12, 0.29)
clip_push = handling_piece("clipload1", 0.07, 0.24)

AFTER_SHOT = {
    "boito_pump/sounds/shotgun_shot": [(pump_back, 0.34, 0.2), (pump_forward, 0.53, 0.24)],
    "hunting_rifle/sounds/sniper_shot": [
        (bolt_click, 0.2, 0.12),
        (bolt_slide, 0.36, 0.17),
        (bolt_slam, 0.62, 0.2),
        (bolt_click, 0.86, 0.12),
    ],
}

for target, (sources, seconds, curve, bass, drive) in SHOTS.items():
    near, far = (read_wav(os.path.join(LIBRARY, source)) for source in sources)
    near_shots, far_shots = find_shots(near), find_shots(far)
    for take in range(TAKES):
        near_start = near_shots[take % len(near_shots)]
        far_start = far_shots[(take + take // len(near_shots)) % len(far_shots)]
        shot = build_shot(near, near_start, far, far_start, seconds, curve, bass, drive, take)
        for piece, second, volume in AFTER_SHOT.get(target, []):
            add_at(shot, piece, second, volume)
        write_wav(os.path.join(WEAPONS, f"{target}_{take + 1}.wav"), shot * PEAK / np.abs(shot).max())

write_wav(
    os.path.join(WEAPONS, "pistol_1911/sounds/pistol_reload.wav"),
    build_track(
        1.75,
        [
            (magazine_release, 0.28, 0.55),
            (magazine_seat, 1.03, 0.8),
            (bolt_slide, 1.24, 0.6),
            (bolt_slam, 1.38, 0.9),
        ],
        0.8,
    ),
    mono=True,
)
write_wav(
    os.path.join(WEAPONS, "carbine_22/sounds/carbine_reload.wav"),
    build_track(
        2.25,
        [
            (rifle_magazine_out, 0.38, 0.6),
            (rifle_magazine_in, 1.5, 0.8),
            (rifle_bolt, 1.75, 0.9),
        ],
        0.8,
    ),
    mono=True,
)
write_wav(
    os.path.join(WEAPONS, "hunting_rifle/sounds/rifle_reload.wav"),
    build_track(
        2.75,
        [
            (bolt_click, 0.3, 0.6),
            (rifle_magazine_out, 0.52, 0.6),
            (clip_push, 1.88, 0.8),
            (bolt_slide, 2.1, 0.6),
            (bolt_slam, 2.27, 0.9),
        ],
        0.8,
    ),
    mono=True,
)
write_wav(
    os.path.join(WEAPONS, "boito_pump/sounds/cartucho_entra.wav"),
    build_track(0.2, [(round_click, 0.0, 1.0)], 0.63),
    mono=True,
)
write_wav(
    os.path.join(WEAPONS, "sounds/empty_click.wav"),
    build_track(0.12, [(bolt_click, 0.0, 1.0)], 0.45),
    mono=True,
)
write_wav(
    os.path.join(WEAPONS, "sounds/weapon_switch.wav"),
    build_track(0.3, [(weapon_grab, 0.0, 1.0)], 0.5),
    mono=True,
)
