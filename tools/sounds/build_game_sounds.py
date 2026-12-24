"""Prepara os sons do jogo a partir de gravacoes livres (todas CC0, do OpenGameArt).

Pastas esperadas dentro de <baixados>, com os pacotes ja abertos:
  criaturas  80-CC0-creature-sfx-2.zip   opengameart.org/content/80-cc0-creture-sfx-2
  folhas     [kdd]DifferentSteps.zip     opengameart.org/node/5701
  passos     Fantozzi-footsteps.7z       opengameart.org/content/fantozzis-footsteps-grasssand-stone
  impactos   qubodupImpact.7z            opengameart.org/content/impact
  grilos     crickets.mp3                opengameart.org/content/crickets-ambient-noise-loopable
  vento      wind.zip                    opengameart.org/content/wind
  fogueira   fire-1.wav                  opengameart.org/content/fire-crackling

blender -b --factory-startup -P build_game_sounds.py -- <baixados> <raiz_do_projeto>
"""

import os
import sys

import aud
import numpy as np

DOWNLOADS, PROJECT = sys.argv[sys.argv.index("--") + 1 :]
RATE = 44100
STEP_PEAK = 0.7
AMBIENCE_LOUDNESS = 0.05
PLAYER = "contexts/characters/player/sounds"
HUNTER = "contexts/characters/entity/sounds"
FOREST = "contexts/scenery/sunlit_forest/sounds"
CAMPFIRE = "contexts/scenery/campfire/sounds"


def load(folder, name):
    for place, _, files in os.walk(os.path.join(DOWNLOADS, folder)):
        if name in files:
            sound = aud.Sound(os.path.join(place, name))
            mono = sound.data().mean(axis=1)
            return stretch(mono, sound.specs[0] / RATE)
    raise SystemExit("nao achei " + name)


def stretch(values, speed):
    """Toca mais devagar (speed < 1): fica mais longo e mais grave."""
    positions = np.arange(0, len(values) - 1, speed)
    return np.interp(positions, np.arange(len(values)), values)


def keep_band(values, lowest, highest):
    spectrum = np.fft.rfft(values)
    frequency = np.fft.rfftfreq(len(values), 1 / RATE)
    low_gain = 1 / (1 + (lowest / np.maximum(frequency, 1)) ** 4)
    high_gain = 1 / (1 + (frequency / highest) ** 4)
    return np.fft.irfft(spectrum * low_gain * high_gain, len(values))


def mix(*layers):
    longest = max(len(layer) for layer, _ in layers)
    result = np.zeros(longest)
    for layer, gain in layers:
        result[: len(layer)] += layer / np.abs(layer).max() * gain
    return result


def trimmed(values):
    loud = np.flatnonzero(np.abs(values) > 0.02 * np.abs(values).max())
    piece = values[max(0, loud[0] - 60) : loud[-1] + 1].copy()
    fade = min(int(0.03 * RATE), len(piece) // 4)
    piece[-fade:] *= np.linspace(1, 0, fade)
    return piece


def seamless(values, seconds):
    """Cola o fim no comeco para o som repetir sem estalo."""
    overlap = int(seconds * RATE)
    result = values[:-overlap].copy()
    rise = np.sqrt(np.linspace(0, 1, overlap))
    result[:overlap] = result[:overlap] * rise + values[-overlap:] * rise[::-1]
    return result


def save(folder, name, values, peak=None, loudness=None):
    if peak:
        values = values / np.abs(values).max() * peak
    if loudness:
        values = values * loudness / np.sqrt((values**2).mean())
    values = np.clip(values, -0.98, 0.98).astype(np.float32).reshape(-1, 1).copy()
    path = os.path.join(PROJECT, folder, name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    sound = aud.Sound.buffer(values, RATE)
    if name.endswith(".ogg"):
        sound.write(path, RATE, 1, aud.FORMAT_S16, aud.CONTAINER_OGG, aud.CODEC_VORBIS, 96000)
    else:
        sound.write(path, RATE, 1, aud.FORMAT_S16, aud.CONTAINER_WAV, aud.CODEC_PCM)
    print("SOM", folder, name, f"{len(values) / RATE:.2f}s")


def build_player_steps():
    sides = ["L1", "R1", "L2", "R2", "L3", "R3"]
    for index, side in enumerate(sides, 1):
        ground = load("passos", f"Fantozzi-Sand{side}.ogg")
        leaves = load("folhas", f"leaves0{1 + index % 2}.ogg")
        save(PLAYER, f"step_forest_{index}.wav", trimmed(mix((ground, 1.0), (leaves, 0.35))), STEP_PEAK)
        stone = load("passos", f"Fantozzi-Stone{side}.ogg")
        save(PLAYER, f"step_road_{index}.wav", trimmed(stone), STEP_PEAK)


def build_player_fall():
    body = load("impactos", "qubodupImpactMeat02.ogg")
    weight = stretch(load("criaturas", "stomp_01.ogg"), 0.8)
    ground = load("passos", "Fantozzi-SandR1.ogg")
    save(PLAYER, "body_fall.wav", trimmed(mix((body, 1.0), (weight, 0.9), (ground, 0.5))), 0.9)


def build_hunter():
    stomp = load("criaturas", "stomp_01.ogg")
    for index, side in enumerate(["L1", "R2", "L3"], 1):
        weight = stretch(stomp, 0.6 + 0.06 * index)
        ground = stretch(load("passos", f"Fantozzi-Sand{side}.ogg"), 0.7)
        save(HUNTER, f"hunter_step_{index}.wav", trimmed(mix((weight, 1.0), (ground, 0.65))), 0.9)


def build_places():
    crickets = trimmed(keep_band(load("grilos", "crickets.mp3"), 1200, 9000))
    save(FOREST, "crickets.ogg", seamless(crickets, 0.6), loudness=AMBIENCE_LOUDNESS)
    first, second = load("vento", "Wind.ogg"), load("vento", "Wind2.ogg")
    overlap = int(1.5 * RATE)
    fall = np.sqrt(np.linspace(1, 0, overlap))
    joint = first[-overlap:] * fall + second[:overlap] * fall[::-1]
    wind = np.concatenate([first[:-overlap], joint, second[overlap:]])
    save(FOREST, "wind.ogg", seamless(wind, 1.5), loudness=AMBIENCE_LOUDNESS)
    fire = keep_band(load("fogueira", "fire-1.wav"), 90, 12000)
    save(CAMPFIRE, "fire.ogg", seamless(fire, 0.3), loudness=AMBIENCE_LOUDNESS)


build_player_steps()
build_player_fall()
build_hunter()
build_places()
