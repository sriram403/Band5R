"""The traffic knots of design/TRAFFIC_PUZZLES.md, solved on paper. Standard library only: python design/traffic_search.py

Seen from above: x along the lane (right = on towards the windmill), y up. Cars keep left, so those going right drive on
the upper half. The side road leaves downwards at x = 0, two cars wide. Metres; lines and rule sizes as in Turning.gd and
JunctionJam.gd. Each car is a rectangle that only moves along its own line, on or back.

One step of a player: wave a car on (it goes until something is in its way), wave it back (until something is behind it
or it has backed as far as it will), knock on a phone driver's window, stand in front of a car, or drive the own van.
After every step the drivers do what they do by themselves: whoever has a clear way out leaves (not one still on his
phone), and a pushy one with nobody in front of him rolls into any gap.
"""
import math
import sys
import time
from collections import deque
from functools import lru_cache

STEP = 0.5
LANE = 2.4
BESIDE = 1.6
NEAR = 0.25            # m cars leave between them
REACH = 8.0            # m a signal carries
SIZE = {"white car": (3.8, 1.7), "small car": (3.8, 1.7), "car": (4.4, 1.75), "pickup": (4.8, 1.8),
        "truck": (7.4, 2.3), "van": (6.86, 2.24)}
CALM, PHONE, PUSHY, ARROGANT, OURS, PARKED = "calm", "phone", "pushy", "arrogant", "ours", "broken down"


def _bezier(a, fa, z, fz):
    r = math.dist(a, z) * 0.5
    b, c = (a[0] + fa[0] * r, a[1] + fa[1] * r), (z[0] - fz[0] * r, z[1] - fz[1] * r)
    out = []
    for k in range(65):
        t = k / 64
        w = ((1 - t) ** 3, 3 * t * (1 - t) ** 2, 3 * t * t * (1 - t), t ** 3)
        out.append(tuple(sum(q * p[i] for q, p in zip(w, (a, b, c, z))) for i in (0, 1)))
    return out


def _even(raw):
    out, need = [raw[0]], STEP
    for p, q in zip(raw, raw[1:]):
        left = math.dist(p, q)
        while left >= need:
            f = need / left
            p = (p[0] + (q[0] - p[0]) * f, p[1] + (q[1] - p[1]) * f)
            left -= need
            need = STEP
            out.append(p)
        need -= left
    return out


def _lines():
    into = lambda sx, y: [(sx * 60, y)] + _bezier((sx * 10, y), (-sx, 0), (BESIDE, -13.4), (0, -1)) + [(BESIDE, -60)]
    outof = lambda sx, y: [(-BESIDE, -60)] + _bezier((-BESIDE, -13.4), (0, 1), (sx * 10, y), (sx, 0)) + [(sx * 60, y)]
    wrong = [(60, LANE), (0, LANE)] + [(-k * 0.5, LANE - 2 * LANE * (lambda t: t * t * (3 - 2 * t))(k / 24)) for k in range(1, 25)]
    return {"right": _even([(-60, LANE), (60, LANE)]), "left": _even([(60, -LANE), (-60, -LANE)]),
            "right>side": _even(into(-1, LANE)), "left>side": _even(into(1, -LANE)),
            "side>right": _even(outof(1, LANE)), "side>left": _even(outof(-1, -LANE)),
            "wrong>left": _even(wrong + [(-60, -LANE)])}


LINES = _lines()


def _out_at(line):
    """The first point where a car is out of the knot: 24 m along the lane, 26 m down the side road."""
    far = {"right": lambda p: p[0] > 24, "left": lambda p: p[0] < -24, "side": lambda p: p[1] < -26}[line.split(">")[-1]]
    return next(i for i, p in enumerate(LINES[line]) if far(p))


OUT = {k: _out_at(k) for k in LINES}


class Car:
    """`at`: the metre of the lane (or, for one in the side road, of the side road, negative) where its middle stands."""

    def __init__(self, name, kind, mind, line, at, back=8.0, also=()):
        self.name, self.mind, self.lines, self.kind = name, mind, (line,) + tuple(also), kind
        self.half, self.wide = SIZE[kind][0] / 2, SIZE[kind][1] / 2
        side = line.startswith("side")
        pts = LINES[line]
        stop = len(pts) if not line.endswith("side") else next(i for i, p in enumerate(pts) if p[1] < -8)
        self.start = min(range(stop), key=lambda i: abs(pts[i][1 if side else 0] - at) + (50 if side and i > len(pts) / 2 else 0))
        self.back_to = self.start - int(back / STEP)


@lru_cache(None)
def box(line, s, half, wide):
    pts, d = LINES[line], max(1, int(half * 0.6 / STEP))
    f, a = pts[min(s + d, len(pts) - 1)], pts[max(s - d, 0)]
    n = math.dist(f, a)
    return ((f[0] + a[0]) / 2, (f[1] + a[1]) / 2, (f[0] - a[0]) / n, (f[1] - a[1]) / n, half, wide)


@lru_cache(None)
def gap(a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    best = -99.0
    for x, y in ((a[2], a[3]), (-a[3], a[2]), (b[2], b[3]), (-b[3], b[2])):
        r = sum(o[4] * abs(o[2] * x + o[3] * y) + o[5] * abs(-o[3] * x + o[2] * y) for o in (a, b))
        best = max(best, abs(dx * x + dy * y) - r)
    return best


class Knot:
    def __init__(self, title, cars, players=2, creep=True):
        self.title, self.cars, self.players, self.creep = title, cars, players, creep
        self.n = len(cars)
        self.waits = False         # a pushy one waits some seconds after you walk off (REMEMBER in JunctionJam.gd): one more step
        self.memo, self.calm = {}, {}

    # state: (((line, s) or None for each car), awake flags, somebody made room, cars with a player in front)
    def first(self):
        return self.settle((tuple((c.lines[0], c.start) for c in self.cars), tuple(c.mind != PHONE for c in self.cars), False, ()))

    def box(self, i, at):
        return box(at[0], at[1], self.cars[i].half, self.cars[i].wide)

    def person(self, pos, i):
        b = self.box(i, pos[i])
        d = b[4] + 0.8
        return (b[0] + b[2] * d, b[1] + b[3] * d, 1.0, 0.0, 0.35, 0.35)

    def others(self, st, i):
        pos = st[0]
        return [self.box(j, pos[j]) for j in range(self.n) if j != i and pos[j]] + [self.person(pos, j) for j in st[3] if pos[j]]

    def run(self, st, i, way, line=None):
        """How far car i gets: (line, s), or None once it is out."""
        key = (i, way, line, st[0], st[3])
        if key not in self.memo:
            self.memo[key] = self._run(st, i, way, line)
        return self.memo[key]

    def _run(self, st, i, way, line):
        line, s = line or st[0][i][0], st[0][i][1]
        c, others = self.cars[i], self.others(st, i)
        here = self.box(i, (line, s))
        now = [gap(here, o) for o in others]
        while True:
            t = s + way
            if way > 0 and t >= OUT[line]:
                return None
            if way < 0 and t < c.back_to:
                return (line, s)
            b = self.box(i, (line, t))
            nxt = [gap(b, o) for o in others]
            if any(g < NEAR and g < h for g, h in zip(nxt, now)):
                return (line, s)
            s, now = t, nxt

    def crowded(self, st, i):
        """With a pushy one at his door the one on his phone does not dare to move."""
        b = self.box(i, st[0][i])
        return any(c.mind == PUSHY and st[0][j] and gap(b, self.box(j, st[0][j])) < 1.5 for j, c in enumerate(self.cars))

    def put(self, st, i, at):
        pos = st[0][:i] + (at,) + st[0][i + 1:]
        return (pos, st[1], st[2] or at is None, tuple(j for j in st[3] if pos[j]))

    def settle(self, st):
        if st not in self.calm:
            self.calm[st] = self._settle(st)
        return self.calm[st]

    def _settle(self, st):
        while True:
            for i in sorted(range(self.n), key=lambda j: self.cars[j].mind != PUSHY):
                c = self.cars[i]
                if not st[0][i] or not st[1][i] or c.mind in (OURS, PARKED):
                    continue
                if c.mind == PHONE and self.crowded(st, i):
                    continue
                to = self.run(st, i, 1)
                if to is None or (c.mind == PUSHY and self.creep and to[1] - st[0][i][1] > 1.6 / STEP):
                    st = self.put(st, i, to)
                    break
            else:
                return st

    def steps(self, st, butt=False, stops=False):
        """Every step a player can take: (what, state after it). `stops`: somebody may also halt a car half way."""
        pos, awake, gave, stand = st
        free = self.players - len(stand)
        for i, c in enumerate(self.cars):
            pos = st[0]
            if not pos[i] or c.mind == PARKED:
                continue
            b = self.box(i, pos[i])
            hands = [stand] if free else []            # who does it: a free player, or one leaves his place
            hands += [tuple(x for x in stand if x != j) for j in stand]
            if not free and c.mind != OURS and any(self.hears(self.person(pos, j), b) for j in stand if j != i):
                hands.append(stand)
            for left in dict.fromkeys(hands):
                base = (st[0], st[1], st[2], left)
                if left != stand and not self.waits:                   # he walks off: a pushy one is quicker than he is
                    base = self.settle(base)
                pos, awake, gave, left = base
                if not pos[i]:
                    yield "walk off", base
                    continue
                b = self.box(i, pos[i])
                if c.mind == OURS:
                    if len(left) == self.players:
                        continue
                    for line in c.lines:
                        if pos[i][0] != line and pos[i][1] > 98:          # past where the two ways part
                            continue
                        for way, word in ((1, "on"), (-1, "back")):
                            to = self.run(base, i, way, line)
                            where = "into the side road" if line.endswith("side") else "along the lane"
                            if to is None and line.endswith("side"):
                                to = (line, OUT[line] - 1)                # our own van does not leave that way
                            if to != pos[i]:
                                yield "drive our van %s %s" % (word, where), self.settle(self.put(base, i, to))
                    continue
                if not awake[i]:
                    if len(left) < self.players:
                        yield "knock on the window: " + c.name, self.settle((pos, awake[:i] + (True,) + awake[i + 1:], gave, left))
                    continue
                if i not in left and len(left) < self.players:
                    p = self.person(pos, i)
                    if all(gap(p, self.box(j, pos[j])) > 0 for j in range(self.n) if pos[j]):
                        yield "stand in front of " + c.name, self.settle((pos, awake, gave, tuple(sorted(left + (i,)))))
                if c.mind == ARROGANT and not gave and not butt:
                    continue
                for way, word in ((1, "on"), (-1, "back")):
                    if way > 0 and (i in left or c.mind == PHONE and self.crowded(base, i)):
                        continue
                    to = self.run(base, i, way)
                    if to == pos[i]:
                        continue
                    ends = [to]
                    if stops:
                        last = to[1] if to else OUT[pos[i][0]]
                        ends += [(pos[i][0], s) for s in range(pos[i][1] + way, last, way)]
                    for end in ends:
                        after = self.put(base, i, end)
                        if way < 0:
                            after = (after[0], after[1], True, after[3])
                        yield "wave %s: %s" % (word, c.name), self.settle(after)
                        if way < 0 and c.mind == PUSHY and i not in left and len(left) < self.players:
                            # whoever waved him back stays there, in front of him
                            yield "wave back and stay in front: " + c.name, self.settle(after[:3] + (tuple(sorted(left + (i,))),))

    @staticmethod
    def hears(p, b):
        dx, dy = p[0] - b[0], p[1] - b[1]
        return gap(p, b) < REACH and dx * b[2] + dy * b[3] > b[4] - 1.9

    def done(self, st):
        return all(p is None or c.mind == PARKED for p, c in zip(st[0], self.cars))

    def explore(self, butt=False, cap=60000, quick=False):
        a = self.first()
        dist, how, back, todo = {a: 0}, {}, {}, deque([a])
        while todo:
            st = todo.popleft()
            if self.done(st):
                if quick:
                    return dist[st]
                continue
            for what, to in self.steps(st, butt):
                back.setdefault(to, set()).add(st)
                if to not in dist:
                    if len(dist) >= cap:
                        return None
                    dist[to], how[to] = dist[st] + 1, (st, what)
                    todo.append(to)
        ends = [s for s in dist if self.done(s)]
        left, todo = {s: 0 for s in ends}, deque(ends)
        while todo:
            st = todo.popleft()
            for p in back.get(st, ()):
                if p not in left:
                    left[p] = left[st] + 1
                    todo.append(p)
        path = []
        if ends:
            s = min(ends, key=dist.get)
            while s in how:
                s, what = how[s][0], how[s][1]
                path.insert(0, what)
        firsts = [(w, left.get(t)) for w, t in self.steps(a, butt)]
        return {"path": path, "seen": len(dist), "dead": len(dist) - len(left), "worse": sum(v > left.get(a, 0) for v in left.values()),
                "firsts": firsts, "one": any(self.done(t) for _, t in self.steps(a, True, True))}

    def overlaps(self):
        p = [self.box(i, (c.lines[0], c.start)) for i, c in enumerate(self.cars)]
        return any(gap(p[i], p[j]) < 0.2 for i in range(self.n) for j in range(i))


KNOTS = [
    Knot("Knot 1, the man on his phone", [
        Car("truck", "truck", CALM, "right>side", -6, 4), Car("white car", "white car", PHONE, "side>right", -4, 1),
        Car("red car", "car", PUSHY, "left", 3.5, 8)]),
    Knot("Knot 2, after you", [
        Car("black car", "car", ARROGANT, "side>right", -6, 5), Car("truck", "truck", CALM, "left", 4.5, 0.5),
        Car("white car", "white car", CALM, "right>side", -2, 2.5), Car("small car", "small car", PHONE, "side>left", -10.5, 6)]),
    Knot("Knot 3, you are the cork", [
        Car("our van", "van", OURS, "right", -9, 3, also=("right>side",)), Car("red car", "car", PUSHY, "right", -15.5, 3),
        Car("truck", "truck", CALM, "wrong>left", 6, 1.5), Car("broken-down car", "car", PARKED, "left", 5, 0),
        Car("white car", "white car", PHONE, "side>left", -4.5, 8)]),
    Knot("Knot 4, the wedding", [
        Car("band truck", "truck", CALM, "right>side", -4, 4), Car("black car", "car", ARROGANT, "side>right", -4.6, 4),
        Car("red car", "car", PUSHY, "left", 3.5, 0), Car("white car", "white car", PHONE, "wrong>left", 3.5, 0),
        Car("small car", "small car", CALM, "right", -13, 0)]),
]


def report(k):
    print("\n" + k.title)
    for c in k.cars:
        x, y = LINES[c.lines[0]][c.start]
        print("   %-22s %-9s %-11s at x %5.1f, y %5.1f" % (c.name, c.mind, c.lines[0], x, y))
    good = not k.overlaps()
    good = good and k.first()[0] == tuple((c.lines[0], c.start) for c in k.cars)       # nobody gets away by himself
    for players, waits in ((2, False), (1, False), (1, True)):
        if waits and r and r["path"]:
            break                      # alone he manages without the pushy one's seconds of patience
        k.players, k.waits, k.memo, k.calm = players, waits, {}, {}
        r = k.explore()
        if waits:
            print("   the pushy one waits some seconds after you walk off:")
        if r is None or not r["path"]:
            print("   %d player(s): %s" % (players, "TOO MANY POSITIONS" if r is None else "not solvable"))
            good = good and players == 1 and not waits and r is not None
            continue
        signals = sum(w.startswith("wave") for w in r["path"])
        print("   %d player(s): %d steps, %d of them signals; %d positions, %d dead ends, %d worse than the start; one signal solves it: %s"
              % (players, len(r["path"]), signals, r["seen"], r["dead"], r["worse"], "YES" if r["one"] else "no"))
        print("      " + " / ".join(r["path"]))
        b = k.explore(butt=True, quick=True)
        if b != len(r["path"]):
            print("      with a head-butt on the arrogant one's bonnet: %s steps" % b)
        good = good and not r["dead"] and not r["one"]
    return good


if __name__ == "__main__":
    t0 = time.time()
    fine = [report(k) for k in KNOTS]
    print("\n%d of %d hold, %.1f s" % (sum(fine), len(fine), time.time() - t0))
    sys.exit(0 if all(fine) else 1)
