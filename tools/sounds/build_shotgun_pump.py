"""Faz o som da telha da 12 com as duas batidas do ferrolho do rifle (gravacao CC0 do projeto).

python build_shotgun_pump.py <raiz_do_projeto>
"""

import os
import sys
import wave

import numpy as np

PROJECT = sys.argv[1]
MODELS = "contexts/equipment/weapons/models"
SOURCE = f"{MODELS}/hunting_rifle/sounds/rifle_reload.wav"
RESULT = f"{MODELS}/boito_pump/sounds/telha_puxa.wav"
DEEPER = 0.82
PULL_SECONDS = (1.865, 1.985)
PUSH_SECONDS = (2.25, 2.42)
PULL_AT = 0.06
PUSH_AT = 0.33
TOTAL_SECONDS = 0.62
PEAK = 0.8


def read(path):
    with wave.open(os.path.join(PROJECT, path)) as sound:
        rate = sound.getframerate()
        channels = sound.getnchannels()
        frames = np.frombuffer(sound.readframes(sound.getnframes()), dtype=np.int16)
    return frames.reshape(-1, channels).mean(axis=1) / 32768, rate


def cut(values, rate, seconds):
    piece = values[int(seconds[0] * rate) : int(seconds[1] * rate)]
    positions = np.arange(0, len(piece) - 1, DEEPER)
    deeper = np.interp(positions, np.arange(len(piece)), piece)
    rise = int(0.002 * rate)
    fall = int(0.04 * rate)
    deeper[:rise] *= np.linspace(0, 1, rise)
    deeper[-fall:] *= np.linspace(1, 0, fall)
    return deeper


def main():
    recording, rate = read(SOURCE)
    result = np.zeros(int(TOTAL_SECONDS * rate))
    for seconds, start in ((PULL_SECONDS, PULL_AT), (PUSH_SECONDS, PUSH_AT)):
        piece = cut(recording, rate, seconds)
        first = int(start * rate)
        result[first : first + len(piece)] += piece
    result *= PEAK / np.abs(result).max()
    with wave.open(os.path.join(PROJECT, RESULT), "wb") as sound:
        sound.setnchannels(1)
        sound.setsampwidth(2)
        sound.setframerate(rate)
        sound.writeframes((result * 32767).astype(np.int16).tobytes())


main()
