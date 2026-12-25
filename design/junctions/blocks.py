"""blocks.py: which variants of KnotLevels.gd shut the lane for the van coming from the west (as it stands at the start)?
The van needs 2 spaces of 3 m, and 4 free columns in both lanes to change over."""
import re
s = open('FindingNaresh/scripts/world/KnotLevels.gd', encoding='utf8').read()
WEST, EAST, SOUTH, MOUTH, EXTRA = -3, 18, 9, 8, 5
def track(f, t, shift, slim):
    o = []; up = MOUTH if slim else MOUTH - 1
    if f == 'S':
        last = 1 if t == 'W' else 0
        o = [(up, r) for r in range(SOUTH + EXTRA, last - 1, -1)]
        return o + ([(x, 1) for x in range(up - 1, WEST - EXTRA - 1, -1)] if t == 'W' else [(x, 0) for x in range(up + 1, EAST + EXTRA + 1)])
    step = 1 if f == 'W' else -1; own = 0 if f == 'W' else 1
    row = own if shift is None else 1 - own
    x = WEST - EXTRA if f == 'W' else EAST + EXTRA
    stop = MOUTH if t == 'S' else EAST + EXTRA if t == 'E' else WEST - EXTRA
    while True:
        o.append((x, row))
        if t != 'S' and shift is not None and x == shift: row = own; o.append((x, row))
        if x == stop: break
        x += step
    if t == 'S': o += [(MOUTH, r) for r in range(row + 1, SOUTH + EXTRA + 1)]
    return o
for kind in ('easy', 'medium', 'hardest'):
    part = s[s.index('"%s": [' % kind):]; part = part[:part.index('\n\t],')]
    shut = []; n = -1
    for lv in re.findall(r'\{"narrow": (\w+), "way": "[^"]*", "cars": \[(.*?)\]\]?\}', part, re.S):
        n += 1; slim = lv[0] == 'true'; full = set()
        for c in re.findall(r'\["(\w)", "(\w)", (\w+), (\d+), (\d+), M\.(\w+), (\d+),', lv[1] + ']'):
            shift = None if c[2] == 'null' else int(c[2]); long = int(c[4])
            tr = track(c[0], c[1], shift, slim); front = EXTRA + int(c[3])
            full |= set(tr[front - long + 1:front + 1])
            if c[5] != 'AGGRESSIVE' and not (c[0] == 'S' and slim):
                nose = front - int(c[6]) - long; cl = track(c[0], c[1], None, slim)
                if tr[nose] in cl: tr2, k = cl, cl.index(tr[nose])
                else: tr2, k = tr, nose
                full |= set(tr2[k - 1:k + 1])
        free = lambda r, a, b: all((x, r) not in full for x in range(a, b + 1))
        seen = {(-12, 0)}; q = [(-12, 0)]; out = False
        while q:
            x, r = q.pop()
            if x > 21: out = True; break
            for m in ([(x + 1, r)] if free(r, x, x + 2) else []) + ([(x + 2, 1 - r)] if free(0, x, x + 3) and free(1, x, x + 3) else []):
                if m not in seen: seen.add(m); q.append(m)
        if not out: shut.append(n)
    print(kind, n + 1, 'shut:', shut)
