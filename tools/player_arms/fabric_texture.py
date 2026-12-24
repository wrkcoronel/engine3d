"""Tecido grosso que se repete: sarja com fios irregulares. Vermelho e verde: relevo; azul: tom."""

import numpy as np

THREADS = 40


def wrapped_noise(size, cells, seed):
    lattice = np.random.default_rng(seed).random((cells[1], cells[0]))
    rows = np.arange(size) * cells[1] / size
    columns = np.arange(size) * cells[0] / size
    row, column = rows.astype(int), columns.astype(int)
    down, across = rows - row, columns - column
    down = (down * down * (3.0 - 2.0 * down))[:, None]
    across = (across * across * (3.0 - 2.0 * across))[None, :]
    above = lattice[row][:, column] * (1.0 - across) + lattice[row][:, (column + 1) % cells[0]] * across
    below_rows = lattice[(row + 1) % cells[1]]
    below = below_rows[:, column] * (1.0 - across) + below_rows[:, (column + 1) % cells[0]] * across
    return above * (1.0 - down) + below * down


def fabric(size):
    place = np.arange(size) / size * THREADS
    columns, rows = np.meshgrid(place, place)
    columns = columns + (wrapped_noise(size, (10, 20), 1) - 0.5) * 0.5
    rows = rows + (wrapped_noise(size, (20, 10), 2) - 0.5) * 0.5
    warp = np.abs(np.sin(columns * np.pi))
    weft = np.abs(np.sin(rows * np.pi))
    over = (np.floor(columns) + np.floor(rows)) % 4 < 2.5
    height = np.where(over, 0.45 + 0.55 * warp, 0.55 * weft)
    fuzz = wrapped_noise(size, (128, 128), 3) * 0.5 + wrapped_noise(size, (40, 80), 4) * 0.5
    height = height * 0.8 + fuzz * 0.35
    down = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * 1.6
    across = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 1.6
    flat = 1.0 / np.sqrt(across**2 + down**2 + 1.0)
    worn = wrapped_noise(size, (6, 6), 5) * 0.35 + wrapped_noise(size, (24, 24), 6) * 0.25
    tone = height * 0.55 + worn * 0.6
    tone = (tone - tone.min()) / (tone.max() - tone.min())
    return np.stack([-across * flat * 0.5 + 0.5, -down * flat * 0.5 + 0.5, tone], axis=-1)
