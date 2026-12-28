"""Turns key poses into smooth, sampled movement. Used by build_motions.py.

Between two held poses the figure never stops: every channel follows a curve that passes through the link keys
with speed left in it. On top of that: free hands swing round the moving shoulder, planted hands and feet stay
where they are, a travelling foot lifts and rolls from toe to heel, and the chest and head follow the hips a
moment later, like a real body.
"""
import copy, math

SPINE1, SPINE2, HEAD, UPPER, FORE, THIGH, SHIN = 24, 26, 19, 28, 27, 42, 41
HIP_W, SHOULDER_W, HEAD_R = 8, 15, 10.5

# The order of the numbers in motions.json. Both apps read poses by this order.
CH = ["px", "py", "s1", "s2", "sl", "h", "yaw", "t1", "t2", "hnx", "hny", "hfx", "hfy", "en", "ef", "gn", "gf",
      "anx", "any", "afx", "afy", "kn", "kf", "fn", "ff", "fl", "tilt", "wall"]
IX = {c: i for i, c in enumerate(CH)}
ANGLES = {"s1", "s2", "h", "gn", "gf", "fn", "ff"}
FINE = {"sl", "yaw", "t1", "t2", "en", "ef", "kn", "kf", "fl", "tilt", "wall"}
LAG = {"s2": 0.07, "t2": 0.05, "h": 0.16, "yaw": 0.12}      # seconds behind the hips
SETTLE = 0.16                                               # time for the last of them to arrive
RATE = 60                                                   # samples a second while computing
STEP = 0.14                                                 # seconds between the samples that are kept
TOP_Y = 18                                                  # lying poses seen from above are drawn this much higher


# ---- poses

def unit(a):
    return math.sin(math.radians(a)), math.cos(math.radians(a))


def turn(a, b):
    """From angle a to b the short way."""
    return math.remainder(b - a, 360)


def vector(q):
    return [*q["p"], *q["s"], q["sl"], q["h"], q["yaw"], *q["t"], *q["hn"], *q["hf"], q["en"], q["ef"], q["gn"], q["gf"],
            *q["an"], *q["af"], q["kn"], q["kf"], q["fn"], q["ff"], q["fl"], q["tilt"], q["wall"]]


def swap(q):
    """The same picture with the near and far limbs exchanged (the figure seen from the front has no near side)."""
    r = copy.deepcopy(q)
    for a, b in (("hn", "hf"), ("en", "ef"), ("gn", "gf"), ("an", "af"), ("kn", "kf"), ("fn", "ff")):
        r[a], r[b] = r[b], r[a]
    r["t"] = [-v for v in r["t"]]
    r["via"] = r["via"][::-1]
    return r


def other_leg(q):
    """The same side view with the other leg and arm in front."""
    r = swap(q)
    r["t"] = q["t"]
    return r


def mirror(q):
    """Facing the other way."""
    r = copy.deepcopy(q)
    for c in ("p", "hn", "hf", "an", "af"):
        r[c][0] = -r[c][0]
    r["s"], r["t"], r["via"] = [-v for v in r["s"]], [-v for v in r["t"]], [-v for v in r["via"]]
    for c in ("h", "yaw", "en", "ef", "gn", "gf", "kn", "kf", "fn", "ff"):
        if r[c] is not None:
            r[c] = -r[c]
    return r


def mirror_top(q):
    """The other side of a lying pose seen from above."""
    r = copy.deepcopy(q)
    for c in ("p", "hn", "hf", "an", "af"):
        r[c][1] = 100 - r[c][1]
    r["s"], r["t"], r["h"] = [180 - v for v in r["s"]], [-v for v in r["t"]], 180 - r["h"]
    for c in ("gn", "gf", "fn", "ff"):
        if r[c] is not None:
            r[c] = 180 - r[c]
    for c in ("yaw", "en", "ef", "kn", "kf"):
        r[c] = -r[c]
    return r


def shift(q, dx, dy=0):
    r = copy.deepcopy(q)
    for c in ("p", "hn", "hf", "an", "af"):
        r[c] = [r[c][0] + dx, r[c][1] + dy]
    return r


def finish(q):
    """Fills in what the author may leave out: hand angles, and toes resting on the floor."""
    q = copy.deepcopy(q)
    if q["tilt"]:
        q = shift(q, 0, TOP_Y)
    j = joints(vector(dict(q, gn=q["gn"] or 0, gf=q["gf"] or 0)))
    for x in "nf":
        if q["g" + x] is None:
            e, w = j["elbow" + x], j["wrist" + x]
            q["g" + x] = round(math.degrees(math.atan2(w[0] - e[0], w[1] - e[1])), 1)
        if not q["tilt"] and q["a" + x][1] <= 7 and 85 <= abs(q["f" + x]) <= 95:
            q["f" + x] = math.copysign(104, q["f" + x])
    return q


def ik(a, c, l1, l2, bend):
    """The same solve as Skeleton in both apps."""
    dx, dy = c[0] - a[0], c[1] - a[1]
    dist = max(math.hypot(dx, dy), 0.001)
    u = (dx / dist, dy / dist)
    r = min(max(dist, abs(l1 - l2) + 0.01), l1 + l2)
    bent = (l1 * l1 - l2 * l2 + r * r) / (2 * r)
    straight = r * l1 / (l1 + l2)
    height = math.sqrt(max(l1 * l1 - bent * bent, 0)) * bend
    along = straight + (bent - straight) * min(1, abs(bend))
    return ((a[0] + u[0] * along - u[1] * height, a[1] + u[1] * along + u[0] * height),
            (a[0] + u[0] * r, a[1] + u[1] * r), dist - (l1 + l2))


def joints(v):
    g = lambda c: v[IX[c]]
    a1, a2 = g("s1"), g("s2")
    m = (g("px") + unit(a1)[0] * SPINE1 * g("sl"), g("py") + unit(a1)[1] * SPINE1 * g("sl"))
    c = (m[0] + unit(a2)[0] * SPINE2 * g("sl"), m[1] + unit(a2)[1] * SPINE2 * g("sl"))
    side = lambda a: (unit(a)[1], -unit(a)[0])
    hw, sw = side(a1), side(a2)
    out = dict(pelvis=(g("px"), g("py")), mid=m, chest=c, head=(c[0] + unit(g("h"))[0] * HEAD, c[1] + unit(g("h"))[1] * HEAD))
    for x, sign in (("n", 1), ("f", -1)):
        hip = (g("px") + hw[0] * HIP_W * g("t1") * sign, g("py") + hw[1] * HIP_W * g("t1") * sign)
        sh = (c[0] + sw[0] * SHOULDER_W * g("t2") * sign, c[1] + sw[1] * SHOULDER_W * g("t2") * sign)
        out["knee" + x], out["ankle" + x], out["legx" + x] = ik(hip, (g(f"a{x}x"), g(f"a{x}y")), THIGH, SHIN, g("k" + x))
        out["elbow" + x], out["wrist" + x], out["armx" + x] = ik(sh, (g(f"h{x}x"), g(f"h{x}y")), UPPER, FORE, g("e" + x))
        out["hip" + x], out["sh" + x] = hip, sh
    return out


# ---- curves

def ease(p):
    return p * p * p * (p * (p * 6 - 15) + 10)


def curve(p, a, b, va, vb, d):
    """From a to b in d seconds, starting at speed va and ending at vb, with no jolt at either end."""
    return (a + (b - a) * ease(p) + va * d * (p - 6 * p ** 3 + 8 * p ** 4 - 3 * p ** 5)
            + vb * d * (-4 * p ** 3 + 7 * p ** 4 - 3 * p ** 5))


def speeds(values, times, soft=0.8):
    """Speed at every key: none where the value turns back, and at both ends."""
    out = [0.0] * len(values)
    for i in range(1, len(values) - 1):
        l = (values[i] - values[i - 1]) / (times[i] - times[i - 1])
        r = (values[i + 1] - values[i]) / (times[i + 1] - times[i])
        if l * r > 0:
            out[i] = soft * 2 * l * r / (l + r)
    return out


def along(values, times, vel, t):
    t = min(max(t, 0), times[-1])
    i = 1
    while i < len(times) - 1 and t > times[i]:
        i += 1
    d = times[i] - times[i - 1]
    return curve((t - times[i - 1]) / d, values[i - 1], values[i], vel[i - 1], vel[i], d)


def smooth(xs, sigma=0.05):
    """Takes the last corners off a sampled curve. A value that stands still is not changed."""
    n = int(3 * sigma * RATE)
    w = [math.exp(-0.5 * (i / (sigma * RATE)) ** 2) for i in range(-n, n + 1)]
    total = sum(w)
    last = len(xs) - 1
    out = [sum(k * xs[min(max(i + j - n, 0), last)] for j, k in enumerate(w)) / total for i in range(len(xs))]
    out[0], out[-1] = xs[0], xs[-1]
    return out


def planted(q, limb):
    return q["tilt"] < 0.5 and q[limb][1] <= (14 if limb[0] == "a" else 9)


def chain(qs, moves):
    """Samples the movement from pose qs[0] through to qs[-1]; both ends are at rest."""
    times = [0.0]
    for m in moves:
        times.append(times[-1] + m)
    keys = [vector(qs[0])]
    for q in qs[1:]:
        v = vector(q)
        for c in ANGLES:
            v[IX[c]] = keys[-1][IX[c]] + turn(keys[-1][IX[c]], v[IX[c]])
        keys.append(v)
    columns = list(zip(*keys))
    vel = [speeds(c, times) for c in columns]

    # Free hands are described by angle and distance from their own shoulder.
    hands = {}
    for x in "nf":
        polar, modes = [], []
        for i, (q, v) in enumerate(zip(qs, keys)):
            sh = joints(v)["sh" + x]
            dx, dy = q["h" + x][0] - sh[0], q["h" + x][1] - sh[1]
            a, r = math.degrees(math.atan2(dx, dy)), math.hypot(dx, dy)
            if i:
                step = turn(polar[-1][0], a)
                way = q["via"]["nf".index(x)]
                if not way and abs(step) > 150 and q["tilt"] < 0.5 and abs(q["yaw"]) > 0.5:
                    way = math.copysign(1, q["yaw"])           # arms rise and fall in front of the body
                middle = math.sin(math.radians(polar[-1][0] + step / 2))
                if way and middle * way < 0:
                    step -= math.copysign(360, step)
                a = polar[-1][0] + step
                before = qs[i - 1]
                if planted(before, "h" + x) and planted(q, "h" + x):
                    modes.append("floor")
                else:
                    modes.append("line" if q["line"] else "swing")
            polar.append((a, r))
        va, vr = speeds([p[0] for p in polar], times), speeds([p[1] for p in polar], times)
        for i in range(1, len(qs) - 1):
            if modes[i - 1] != "swing" or modes[i] != "swing":
                va[i] = vr[i] = 0
        hands[x] = (polar, modes, va, vr)

    total = times[-1] + SETTLE
    count = max(2, round(total * RATE))
    frames = []
    for k in range(count + 1):
        t = total * k / count
        v = [along(columns[i], times, vel[i], t - LAG.get(c, 0)) for i, c in enumerate(CH)]
        seg = 1
        while seg < len(times) - 1 and t > times[seg]:
            seg += 1
        d = times[seg] - times[seg - 1]
        p = min(1, max(0, (t - times[seg - 1]) / d))
        e = ease(p)
        a, b = qs[seg - 1], qs[seg]
        standing = min(a["p"][1], b["p"][1]) > 30
        both = all(planted(a, "a" + x) and planted(b, "a" + x) and abs(b["a" + x][0] - a["a" + x][0]) > 12 for x in "nf")
        whole = e
        for x in "nf":
            # Feet step one after the other, never both at once.
            stride = p if not (standing and both) else min(1, max(0, p / 0.55 if x == "n" else (p - 0.45) / 0.55))
            # A foot or hand that travels along the floor is lifted, and the foot rolls from toe to heel.
            for limb, high in (("a", 15), ("h", 7)):
                far = abs(b[limb + x][0] - a[limb + x][0])
                if planted(a, limb + x) and planted(b, limb + x) and far > 1.5:
                    e = ease(stride) if limb == "a" else whole
                    high = high if standing or limb == "h" else 2       # heels slide when sitting
                    if limb == "a" and standing and both:
                        v[IX["f" + x]] = keys[seg - 1][IX["f" + x]] + (keys[seg][IX["f" + x]] - keys[seg - 1][IX["f" + x]]) * e
                    v[IX[f"{limb}{x}x"]] = a[limb + x][0] + (b[limb + x][0] - a[limb + x][0]) * e
                    v[IX[f"{limb}{x}y"]] = a[limb + x][1] + (b[limb + x][1] - a[limb + x][1]) * e + min(high, far * 0.22) * math.sin(math.pi * e)
                    if limb == "a" and standing and abs(b["yaw"]) > 0.5 and abs(turn(a["f" + x], b["f" + x])) < 60:
                        v[IX["f" + x]] += math.copysign(min(30, far), b["yaw"]) * math.sin(2 * math.pi * e) * (1 - e * 0.5)
            e = whole
            polar, modes, va, vr = hands[x]
            if modes[seg - 1] == "swing":
                now = joints(v)["sh" + x]
                if planted(a, "h" + x):
                    s0 = joints(keys[seg - 1])["sh" + x]
                    now = tuple(o + (n - o) * e for o, n in zip(s0, now))
                elif planted(b, "h" + x):
                    s1 = joints(keys[seg])["sh" + x]
                    now = tuple(n + (o - n) * e for o, n in zip(s1, now))
                ang = curve(p, polar[seg - 1][0], polar[seg][0], va[seg - 1], va[seg], d)
                r = curve(p, polar[seg - 1][1], polar[seg][1], vr[seg - 1], vr[seg], d)
                v[IX[f"h{x}x"]], v[IX[f"h{x}y"]] = now[0] + unit(ang)[0] * r, now[1] + unit(ang)[1] * r
                if v[IX["tilt"]] < 0.05:
                    v[IX[f"h{x}y"]] = max(v[IX[f"h{x}y"]], 5)
        # A planted foot or hand never slides: when a limb would be too short the hips give way instead, and a
        # kneeling knee carries the hips over it.
        if v[IX["tilt"]] < 0.05:
            for _ in range(14):
                j = joints(v)
                for x in "nf":
                    pulls = []
                    if v[IX[f"a{x}y"]] <= 14:
                        pulls.append((j["hip" + x], f"a{x}", j["legx" + x] + 0.15))
                    if modes_at(hands, x, seg) == "floor":
                        pulls.append((j["sh" + x], f"h{x}", j["armx" + x] + 0.1))
                    for root, limb, over in pulls:
                        if over > 0:
                            dx, dy = v[IX[limb + "x"]] - root[0], v[IX[limb + "y"]] - root[1]
                            n = max(math.hypot(dx, dy), 0.001)
                            v[0] += dx / n * over * 0.4
                            v[1] += dy / n * over * 0.4
                    low = 4.5 - j["knee" + x][1]
                    if low > 0:
                        v[1] += low * 0.5
            # The head rests on the mat, never in it.
            chest = joints(v)["chest"][1]
            need = (9 - chest) / HEAD
            h = v[IX["h"]]
            if abs(need) < 1 and unit(h)[1] < need:
                v[IX["h"]] = h - turn(math.copysign(math.degrees(math.acos(need)), math.remainder(h, 360)), h)
        frames.append(v)
    frames[0], frames[-1] = keys[0], keys[-1]
    cols = [smooth(list(c)) for c in zip(*frames)]
    return times, total, cols, keys


def modes_at(hands, x, seg):
    return hands[x][1][seg - 1]


def at(col, total, t):
    x = min(max(t / total, 0), 1) * (len(col) - 1)
    i = min(int(x), len(col) - 2)
    return col[i] + (col[i + 1] - col[i]) * (x - i)


def bake(first, keys):
    """keys: [{cue, move, hold, q}] after the pose `first`. Returns the JSON keys and every sampled pose."""
    out, everything, start, i = [], [], first, 0
    while i < len(keys):
        n = i
        while keys[n]["hold"] <= 0 and n < len(keys) - 1 and keys[n + 1]["move"] > 0:
            n += 1
        part = keys[i:n + 1]
        if part[0]["move"] <= 0:                                  # a cut: the same picture described the other way round
            out.append(dict(cue=part[0]["cue"], move=0, hold=part[0]["hold"], order=part[0]["q"]["order"],
                            end=rounded(vector(part[0]["q"])), n=0, path={}))
            everything.append(None)
            start, i = part[0]["q"], i + 1
            continue
        times, total, cols, _ = chain([start] + [k["q"] for k in part], [k["move"] for k in part])
        everything += [list(v) for v in zip(*cols)]
        for m, k in enumerate(part):
            t0, t1 = times[m], times[m + 1] if m < len(part) - 1 else total
            count = max(4, round((t1 - t0) / STEP))
            path = {}
            for c, col in enumerate(cols):
                if max(col) - min(col) < 1e-6:
                    continue
                dt = (t1 - t0) / count
                samples = [at(col, total, t0 + dt * s) for s in range(-1, count + 2)]
                digits = 3 if CH[c] in FINE else 2
                path[str(c)] = [round(s, digits) for s in samples]
            out.append(dict(cue=k["cue"], move=round(t1 - t0, 3), hold=k["hold"], order=k["q"]["order"],
                            end=rounded([at(col, total, t1) for col in cols]), n=count, path=path))
        start, i = part[-1]["q"], n + 1
    return out, everything


def rounded(v):
    return [round(x, 3 if CH[i] in FINE else 2) for i, x in enumerate(v)]


def box_of(vectors, wall=None):
    xs, ys = [], []
    for v in filter(None, vectors):
        for name, pt in joints(v).items():
            if isinstance(pt, tuple):
                r = 16 if name == "head" else 10
                xs += [pt[0] - r, pt[0] + r]
                ys += [pt[1] - r, pt[1] + r]
        if v[IX["tilt"]] > 0.5:
            ys += [TOP_Y + 6, TOP_Y + 94]
    if wall is not None:
        xs.append(wall + 10)
    top = all(v[IX["tilt"]] > 0.5 for v in vectors if v)
    return [round(min(xs), 1), round(min(ys), 1) if top else 0, round(max(xs), 1), round(max(ys), 1)]
