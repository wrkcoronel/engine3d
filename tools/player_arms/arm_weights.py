"""Quem puxa cada vertice: transicao curta em cada junta e nada vaza para o dedo vizinho."""

import numpy as np

from hand_details import finger_distances, smoothstep
from hand_shape import FINGERS, THUMB
from sleeve_shape import ELBOW

SMOOTHING_ROUNDS = 4
TWIST_START = 0.215
TWIST_END = 0.050


def limb_weights(positions):
    """Braco, antebraco, a parte do antebraco que gira com a mao, e a mao."""
    height = positions[:, 2]
    upper = smoothstep(ELBOW - 0.035, ELBOW + 0.035, height)
    turning = 1.0 - smoothstep(TWIST_END, TWIST_START, height)
    hand = 1.0 - smoothstep(-0.010, 0.014, height)
    lower = 1.0 - upper
    return {
        "Braco": upper,
        "Antebraco": lower * (1.0 - turning),
        "Torcao": lower * turning * (1.0 - hand),
        "Mao": lower * turning * hand,
    }


def past_joint(finger, joint, positions, before, after):
    axis = finger.along[joint] + finger.along[max(joint - 1, 0)]
    axis = axis / np.linalg.norm(axis)
    return smoothstep(-before, after, (positions - finger.joints[joint]) @ axis)


def hand_weights(positions):
    weights = limb_weights(positions)
    distances = finger_distances(positions)
    closeness = np.exp(-(distances - distances.min(axis=1, keepdims=True)) / 0.0012)
    closeness /= closeness.sum(axis=1, keepdims=True)
    palm = weights["Mao"]
    for column, finger in enumerate(FINGERS):
        first = closeness[:, column] * past_joint(finger, 0, positions, 0.009, 0.013)
        second = past_joint(finger, 1, positions, 0.0055, 0.0055)
        third = past_joint(finger, 2, positions, 0.0045, 0.0045)
        weights[finger.name + "1"] = first * (1.0 - second)
        weights[finger.name + "2"] = first * second * (1.0 - third)
        weights[finger.name + "3"] = first * second * third
    add_thumb(weights, positions, closeness[:, len(FINGERS)])
    fingers = sum(values for name, values in weights.items() if name[-1].isdigit())
    weights["Mao"] = palm * np.clip(1.0 - fingers, 0.0, 1.0)
    return weights


def add_thumb(weights, positions, closeness):
    start, end = THUMB.joints[0], THUMB.joints[1]
    axis = end - start
    share = np.clip((positions - start) @ axis / (axis @ axis), 0.0, 1.0)
    distance = np.linalg.norm(positions - start - share[:, None] * axis, axis=1)
    beside = 1.0 - smoothstep(0.010, 0.029, distance)
    root = beside * smoothstep(0.05, 0.75, share)
    second = closeness * past_joint(THUMB, 1, positions, 0.008, 0.008)
    third = past_joint(THUMB, 2, positions, 0.0055, 0.0055)
    fingers = sum(values for name, values in weights.items() if name[-1].isdigit())
    room = np.clip(1.0 - fingers, 0.0, 1.0)
    root = np.minimum(np.maximum(root, second), room)
    second = np.minimum(second, root)
    weights["Polegar1"] = root - second
    weights["Polegar2"] = second * (1.0 - third)
    weights["Polegar3"] = second * third


def smoothed(weights, faces):
    names = list(weights)
    table = np.stack([weights[name] for name in names], axis=1)
    table /= np.maximum(table.sum(axis=1, keepdims=True), 1e-6)
    edges = np.concatenate([faces[:, [0, 1]], faces[:, [1, 2]], faces[:, [2, 0]]])
    count = np.bincount(edges.ravel(), minlength=len(table))[:, None]
    for _ in range(SMOOTHING_ROUNDS):
        gathered = np.zeros_like(table)
        np.add.at(gathered, edges[:, 0], table[edges[:, 1]])
        np.add.at(gathered, edges[:, 1], table[edges[:, 0]])
        table = table * 0.5 + gathered / np.maximum(count, 1) * 0.5
    return rows_of(names, table)


def rows_of(names, table):
    rows = []
    for values in table:
        strongest = [column for column in np.argsort(values)[-4:] if values[column] > 0.01]
        total = sum(values[column] for column in strongest)
        rows.append({names[column]: float(values[column] / total) for column in strongest})
    return rows
