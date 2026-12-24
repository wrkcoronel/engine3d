"""A manga da jaqueta em volta do braco esticado para +Z: punho aberto, dobras e costuras."""

import numpy as np

from distance_field import FAR, Sculpture, chain, cone, ellipsoid, soft_minimum, union

ELBOW = 0.262
SHOULDER = 0.552
CUFF_START = 0.016
CUFF_END = 0.070
LOW = (-0.10, -0.10, 0.004)
HIGH = (0.10, 0.10, 0.64)


def smoothstep(start, end, values):
    share = np.clip((values - start) / (end - start), 0.0, 1.0)
    return share * share * (3.0 - 2.0 * share)


class Sleeve(Sculpture):
    def __init__(self):
        super().__init__(seed=23)
        for side in (-0.008, 0.008):
            points = [(side, 0.0, 0.046), (side, 0.0, 0.12), (side, 0.0, ELBOW), (side, 0.0, SHOULDER)]
            self.flesh += chain("Manga", points, [0.0365, 0.0405, 0.0480, 0.0600], 0.01)
        self.button = [ellipsoid("Punho", (0.012, 0.0352, 0.045), (0.0068, 0.0032, 0.0068), 0.001)]

    def folds(self, points):
        """Dobras: apertadas atras do punho e na junta do cotovelo, largas no resto."""
        height = points[:, 2]
        bend = np.exp(-(((height - ELBOW) / 0.065) ** 2))
        bunch = np.exp(-(((height - 0.105) / 0.040) ** 2))
        warp = self.noise.at(points * 14.0) * 0.55
        wide = self.noise.at(points * np.array([13.0, 13.0, 30.0], np.float32) + warp[:, None])
        tight = self.noise.at(points * np.array([20.0, 20.0, 62.0], np.float32) + warp[:, None] * 1.6)
        ridges = 1.0 - np.abs(wide) * 2.2
        creases = 1.0 - np.abs(tight) * 2.4
        amount = ridges * 0.0036 + creases * (0.0012 + 0.0042 * bend + 0.0036 * bunch)
        return amount * smoothstep(CUFF_END - 0.002, CUFF_END + 0.018, height)

    def layers(self, points, chosen=None):
        height = points[:, 2]
        body = union(self.flesh, points) - self.folds(points) * 0.9
        ripple = self.noise.at(points * 24.0) * 0.0009
        band = np.hypot(points[:, 0] * 0.87, points[:, 1]) - 0.0356 - ripple
        stitch = np.exp(-(((height - CUFF_START - 0.006) / 0.0012) ** 2)) + np.exp(-(((height - CUFF_END + 0.006) / 0.0012) ** 2))
        band = band + stitch * 0.0009
        ends = np.maximum(CUFF_START - height, height - CUFF_END)
        band = -soft_minimum(-band, -ends, 0.004)
        body = np.maximum(body, 0.060 - height)
        cloth = soft_minimum(body, band, 0.003)
        cloth = np.minimum(cloth, union(self.button, points))
        opening = np.hypot(points[:, 0] * 0.87, points[:, 1]) - 0.0312 - ripple
        opening = np.maximum(opening, height - 0.088)
        cloth = -soft_minimum(-cloth, opening, 0.0025)
        return cloth, np.full(len(points), FAR, np.float32)

    def distance(self, points, chosen=None):
        return self.layers(points, chosen)[0]
