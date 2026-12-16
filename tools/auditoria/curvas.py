"""Evalúa las NumberTable del original (constante, tabla o AnimationCurve de Unity con tangentes Hermite)."""

class Tablas:
    def __init__(self, volcado):
        self.t = {k.split(":")[1]: v for k, v in volcado.items() if k.endswith(":NumberTable")}

    def entrada(self, tabla, eid):
        for e in self.t[tabla]["entries"]:
            if e["id"] == eid:
                return e
        return None

    @staticmethod
    def _hermite(a, b, x):
        dt = b["time"] - a["time"]
        s = (x - a["time"]) / dt
        m0, m1 = a["outSlope"] * dt, b["inSlope"] * dt
        return ((2*s**3 - 3*s**2 + 1) * a["value"] + (s**3 - 2*s**2 + s) * m0
                + (-2*s**3 + 3*s**2) * b["value"] + (s**3 - s**2) * m1)

    def evaluar(self, tabla, eid, x):
        e = self.entrada(tabla, eid) if tabla else None
        if e is None:
            return 0.0
        if e["type"] == 0:
            return e["constantValue"]
        if e["type"] == 1:
            v = [t["value"] for t in e["table"]]
            i = int(round(x)) - e["startIndex"]
            return v[max(0, min(len(v) - 1, i))]
        ks = e["curve"]["m_Curve"]
        if x <= ks[0]["time"]:
            return ks[0]["value"]
        if x >= ks[-1]["time"]:
            return ks[-1]["value"]
        for a, b in zip(ks, ks[1:]):
            if a["time"] <= x <= b["time"]:
                return self._hermite(a, b, x)
        return ks[-1]["value"]
