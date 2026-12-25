"""Gera os sons do carro velho da abertura, sem gravacoes e so com a biblioteca padrao.

old_engine_loop.wav  quatro cilindros desregulados, emenda sem estalo
steam_loop.wav       chiado de vapor do motor fervendo, emenda sem estalo
car_door.wav         porta de lata abrindo e batendo

python tools/opening/build_car_sounds.py <raiz_do_projeto>
"""

import array
import math
import os
import random
import sys
import wave

RATE = 44100
FOLDER = "app/forest_walk/opening/sounds"
FIRINGS_PER_SECOND = 60
ENGINE_SECONDS = 2
CYLINDER_STRENGTH = [1.0, 0.82, 0.95, 0.7]
EXHAUST_TONES = [(78, 40, 1.0), (165, 60, 0.7), (340, 110, 0.35), (720, 260, 0.16)]


def resonate(values, frequency, width):
    radius = math.exp(-math.pi * width / RATE)
    turn = 2 * radius * math.cos(2 * math.pi * frequency / RATE)
    first = second = 0.0
    out = []
    for _ in range(2):
        out = []
        for value in values:
            now = value * (1 - radius) + turn * first - radius * radius * second
            second, first = first, now
            out.append(now)
    return out


def low_pass(values, frequency):
    share = 1 - math.exp(-2 * math.pi * frequency / RATE)
    level = 0.0
    out = []
    for _ in range(2):
        out = []
        for value in values:
            level += (value - level) * share
            out.append(level)
    return out


def high_pass(values, frequency):
    return [value - low for value, low in zip(values, low_pass(values, frequency))]


def scaled(values, peak):
    loudest = max(abs(value) for value in values)
    return [value * peak / loudest for value in values]


def save(project, name, values):
    samples = array.array("h", (int(max(-1, min(1, value)) * 32767) for value in values))
    with wave.open(os.path.join(project, FOLDER, name), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(samples.tobytes())


def engine(chance):
    length = RATE * ENGINE_SECONDS
    pulses = [0.0] * length
    gap = RATE // FIRINGS_PER_SECOND
    for firing in range(FIRINGS_PER_SECOND * ENGINE_SECONDS):
        strength = CYLINDER_STRENGTH[firing % 4] * chance.uniform(0.75, 1.1)
        start = firing * gap + chance.randint(-28, 28)
        for step in range(260):
            fade = math.exp(-step / 55)
            pulses[(start + step) % length] += strength * fade * chance.uniform(0.35, 1.0)
    exhaust = [0.0] * length
    for frequency, width, loudness in EXHAUST_TONES:
        tone = scaled(resonate(pulses, frequency, width), loudness)
        exhaust = [total + value for total, value in zip(exhaust, tone)]
    exhaust = [math.tanh(value * 1.3) for value in scaled(exhaust, 1.0)]
    rattle = scaled(high_pass(pulses, 1800), 0.12)
    road = scaled(low_pass([chance.uniform(-1, 1) for _ in range(length)], 240), 0.22)
    return scaled([sum(parts) for parts in zip(exhaust, rattle, road)], 0.8)


def steam(chance):
    length = RATE * 3
    hiss = high_pass([chance.uniform(-1, 1) for _ in range(length)], 2600)
    hiss = low_pass(hiss, 7500)
    out = []
    for index, value in enumerate(hiss):
        moment = index / length * 2 * math.pi
        breath = 0.75 + 0.15 * math.sin(moment * 2) + 0.1 * math.sin(moment * 7)
        out.append(value * breath)
    return scaled(out, 0.6)


def door(chance):
    length = int(RATE * 1.5)
    values = [0.0] * length
    for start, strength, fade in [(0.0, 0.35, 0.012), (0.05, 0.25, 0.02), (0.95, 1.0, 0.03)]:
        first = int(start * RATE)
        for step in range(length - first):
            level = strength * math.exp(-step / (fade * RATE))
            if level < 0.0005:
                break
            values[first + step] += level * chance.uniform(-1, 1)
    parts = [(95, 30, 1.0), (210, 60, 0.6), (520, 90, 0.3), (1450, 200, 0.12)]
    out = [0.0] * length
    for frequency, width, loudness in parts:
        tone = scaled(resonate([0.0] * 10 + values[:-10], frequency, width), loudness)
        out = [total + value for total, value in zip(out, tone)]
    ending = int(RATE * 0.05)
    for index in range(ending):
        out[-1 - index] *= index / ending
    return scaled(out, 0.85)


def main():
    project = sys.argv[1]
    chance = random.Random(1978)
    save(project, "old_engine_loop.wav", engine(chance))
    save(project, "steam_loop.wav", steam(chance))
    save(project, "car_door.wav", door(chance))


main()
