"""Monta a queda do corpo com as gravacoes que ja estao no jogo (CC0, OpenGameArt).

body_fall_forest.wav  peso abafado na terra e folhagem amassando em volta
body_fall_road.wav    pancada seca, curta, com a roupa raspando no asfalto

Rodar depois do build_game_sounds.py, que cria os passos usados aqui.
blender -b --factory-startup -P build_body_fall.py -- <raiz_do_projeto>
"""

import os
import sys

import aud
import numpy as np

PROJECT = sys.argv[sys.argv.index("--") + 1]
RATE = 44100
PEAK = 0.9
PLAYER = "contexts/characters/player/sounds"
HUNTER = "contexts/characters/entity/sounds"
LEAF_CRUSHES = [
    # segundo, passo, velocidade, volume
    (0.00, 1, 0.80, 1.00),
    (0.03, 4, 0.95, 0.85),
    (0.09, 2, 0.75, 0.75),
    (0.17, 5, 1.05, 0.55),
    (0.27, 3, 0.85, 0.45),
    (0.40, 6, 1.10, 0.28),
    (0.55, 2, 1.20, 0.16),
]


def load(folder, name):
    sound = aud.Sound(os.path.join(PROJECT, folder, name))
    return stretch(sound.data().mean(axis=1), sound.specs[0] / RATE)


def stretch(values, speed):
    positions = np.arange(0, len(values) - 1, speed)
    return np.interp(positions, np.arange(len(values)), values)


def keep_band(values, lowest, highest):
    spectrum = np.fft.rfft(values)
    frequency = np.fft.rfftfreq(len(values), 1 / RATE)
    low_gain = 1 / (1 + (lowest / np.maximum(frequency, 1)) ** 4)
    high_gain = 1 / (1 + (frequency / highest) ** 4)
    return np.fft.irfft(spectrum * low_gain * high_gain, len(values))


def dies_out(values, seconds):
    time = np.arange(len(values)) / RATE
    return values * np.exp(-time / seconds)


def from_the_hit(values):
    loudest = np.abs(values).max()
    first = np.flatnonzero(np.abs(values) > 0.15 * loudest)[0]
    return values[max(0, first - 40) :]


def layered(layers):
    longest = max(int(start * RATE) + len(values) for start, values, _ in layers)
    result = np.zeros(longest)
    for start, values, gain in layers:
        first = int(start * RATE)
        result[first : first + len(values)] += values / np.abs(values).max() * gain
    return result


def save(name, values):
    fade = int(0.05 * RATE)
    values[-fade:] *= np.linspace(1, 0, fade)
    values = values / np.abs(values).max() * PEAK
    samples = values.astype(np.float32).reshape(-1, 1).copy()
    path = os.path.join(PROJECT, PLAYER, name)
    aud.Sound.buffer(samples, RATE).write(
        path, RATE, 1, aud.FORMAT_S16, aud.CONTAINER_WAV, aud.CODEC_PCM
    )
    spectrum = np.abs(np.fft.rfft(values)) ** 2
    frequency = np.fft.rfftfreq(len(values), 1 / RATE)
    bands = [(0, 150), (150, 600), (600, 2500), (2500, 20000)]
    shares = [spectrum[(frequency >= a) & (frequency < b)].sum() / spectrum.sum() for a, b in bands]
    print("SOM", name, f"{len(values) / RATE:.2f}s", [round(float(share), 2) for share in shares])


def heavy_thump(seconds, highest):
    stomp = from_the_hit(load(HUNTER, "hunter_step_3.wav"))
    return dies_out(keep_band(stomp, 85, highest), seconds)


def build_forest_fall():
    layers = [(0.0, heavy_thump(0.09, 300), 0.42)]
    for start, step, speed, gain in LEAF_CRUSHES:
        leaves = stretch(load(PLAYER, f"step_forest_{step}.wav"), speed)
        layers.append((start, from_the_hit(keep_band(leaves, 700, 11000)), gain))
    save("body_fall_forest.wav", layered(layers))


def build_road_fall():
    slap = stretch(from_the_hit(load(PLAYER, "step_road_1.wav")), 0.62)
    limb = stretch(from_the_hit(load(PLAYER, "step_road_4.wav")), 0.7)
    scrape = stretch(load(PLAYER, "step_forest_3.wav"), 1.1)
    save(
        "body_fall_road.wav",
        layered(
            [
                (0.0, heavy_thump(0.06, 700), 0.6),
                (0.0, dies_out(keep_band(slap, 160, 3500), 0.06), 1.0),
                (0.085, dies_out(keep_band(limb, 170, 3000), 0.05), 0.5),
                (0.10, dies_out(keep_band(scrape, 900, 6000), 0.09), 0.1),
            ]
        ),
    )


build_forest_fall()
build_road_fall()
