#!/usr/bin/env python3
"""Author the yoga demos and write Resources/motions.json (used by the iOS and the Android app).

A demo is a list of key poses for one jointed figure. Hands and feet are given as targets, and both
apps solve the elbows and knees (two-bone IK), so a planted foot stays planted while the body moves.

Units: the floor is y = 0, y points up, the figure is about 170 tall. Angles are degrees from "up",
clockwise: 0 up, 90 right, 180 down, -90 left. The figure faces right in a side view.
n = the limb near the viewer, f = the far one. A bend of +1/-1 puts the knee or elbow fully to one
side; values between point it towards the viewer (it looks shorter).
arc = how far each hand swings sideways on its way to this key, so it goes round the shoulder and not
through it (which would whip the elbow). On the first key it is the way back at the end of the loop.

  python3 scripts/motion/build_motions.py            # write + check
"""
import copy, json, math, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SPINE1, SPINE2, HEAD, UPPER, FORE, THIGH, SHIN = 24, 26, 19, 28, 27, 42, 41
HIP_W, SHOULDER_W, HEAD_R = 8, 15, 10.5

BASE = dict(p=[0, 89], s=[0, 0], sl=1, h=0, yaw=1, t=[0, 0],
            hn=[3, 86], hf=[3, 86], en=-1, ef=-1, gn=None, gf=None,
            an=[0, 6], af=[0, 6], kn=1, kf=1, fn=90, ff=90, fl=1, arc=[0, 0])

FRONT = dict(yaw=0, t=[1, 1], an=[8, 6], af=[-8, 6], fn=140, ff=-140, fl=0.6,
             hn=[23, 86], hf=[-23, 86], en=0.2, ef=-0.2, kn=0, kf=0)
FOURS = dict(p=[2, 48], s=[77, 77], h=80, hn=[50, 5], hf=[52, 5], gn=90, gf=90, en=-0.2, ef=-0.2,
             an=[-39, 6], af=[-37, 6], fn=-90, ff=-90)
PRONE = dict(p=[0, 11], s=[90, 90], h=82, hn=[44, 5], hf=[46, 5], gn=90, gf=90, en=-1, ef=-1,
             an=[-82, 7], af=[-80, 7], fn=-90, ff=-90, kn=0, kf=0)
SUPINE = dict(p=[0, 11], s=[-90, -90], h=-88, hn=[3, 5], hf=[3, 5], gn=90, gf=90, en=0, ef=0,
              an=[34, 6], af=[32, 6], fn=90, ff=90)
TOP = dict(p=[0, 50], s=[-90, -90], h=-90, yaw=0, t=[1, 1], an=[82, 60], af=[82, 40], fn=70, ff=110,
           fl=0.6, kn=0, kf=0, hn=[2, 72], hf=[2, 28], en=0.15, ef=-0.15)
STAND = dict()


def k(cue, move=1.3, hold=0.8, **over):
    return dict(cue=cue, move=move, hold=hold, over=over)


# id: (view, start keys, feel zones, both sides?, extras)
M = {
 "mountain": dict(start=FRONT, feel=["quads", "core"], keys=[
    k("Stand tall", hold=0.9, p=[0, 86.5], h=6),
    k("Lift the crown", p=[0, 88], h=0),
    k("Open the palms", hold=4, hn=[32, 89], hf=[-32, 89], en=0, ef=0)]),
 "forward_fold": dict(start=STAND, feel=["hamstrings", "calves", "lower_back"], keys=[
    k("Stand tall", hold=0.6),
    k("Hinge at hips", p=[-9, 87], s=[74, 82], h=86, hn=[36, 42], hf=[38, 42], en=-0.3, ef=-0.3),
    k("Head hangs", hold=4, p=[-8, 88], s=[136, 164], h=182, hn=[21, 6], hf=[24, 6], en=-1, ef=-1, gn=120, gf=120)]),
 "chair": dict(start=STAND, feel=["quads", "glutes", "core"], keys=[
    k("Feet together", hold=0.6),
    k("Sit hips back", p=[-27, 56], s=[34, 26], h=14, hn=[42, 98], hf=[44, 98], en=0, ef=0),
    k("Reach up", hold=4, p=[-27, 54], s=[26, 18], h=10, hn=[14, 150], hf=[17, 149], en=0, ef=0)]),
 "warrior1": dict(start=STAND, side=True, feel=["quads", "hips", "chest"], keys=[
    k("Stand tall", hold=0.6, arc=[46, 46]),
    k("Step back", p=[-9, 73], an=[37, 6], af=[-54, 9], ff=70, hn=[-6, 74], hf=[-6, 74]),
    k("Bend front knee", p=[0, 60], an=[37, 6], af=[-58, 9], ff=70, hn=[2, 59], hf=[2, 59]),
    k("Reach up", hold=4, p=[0, 60], s=[0, -6], h=-6, an=[37, 6], af=[-58, 9], ff=70,
      hn=[1, 163], hf=[-3, 163], en=0, ef=0, arc=[46, 46])]),
 "warrior2": dict(start=FRONT, side=True, feel=["quads", "inner_thigh", "shoulders"], keys=[
    k("Stand tall", hold=0.6),
    k("Step wide", p=[-10, 70], t=[0.7, 1], an=[44, 6], af=[-64, 6], fn=90, ff=-150, fl=0.9,
      hn=[14, 68], hf=[-34, 68]),
    k("Arms wide", p=[-10, 70], t=[0.7, 1], an=[44, 6], af=[-64, 6], fn=90, ff=-150, fl=0.9,
      hn=[59, 121], hf=[-79, 121], en=0, ef=0),
    k("Bend front knee", hold=4, p=[4, 55], t=[0.7, 1], yaw=1, an=[44, 6], af=[-66, 6], fn=90, ff=-150, fl=0.9,
      kn=1, hn=[73, 106], hf=[-65, 106], en=0, ef=0)]),
 "triangle": dict(start=FRONT, side=True, feel=["hamstrings", "side", "inner_thigh"], keys=[
    k("Step wide", hold=0.6, p=[-6, 70], t=[0.7, 1], an=[46, 6], af=[-58, 6], fn=90, ff=-150, fl=0.9,
      hn=[18, 68], hf=[-30, 68]),
    k("Arms wide", p=[-6, 70], t=[0.7, 1], an=[46, 6], af=[-58, 6], fn=90, ff=-150, fl=0.9,
      hn=[63, 121], hf=[-75, 121], en=0, ef=0),
    k("Reach over", p=[-10, 70], s=[30, 42], h=42, t=[0.7, 1], an=[46, 6], af=[-58, 6], fn=90, ff=-150, fl=0.9,
      hn=[78, 78], hf=[-24, 150], en=0, ef=0),
    k("Open to the sky", hold=4, p=[-12, 70], s=[64, 74], h=74, t=[0.7, 1], an=[46, 6], af=[-58, 6], fn=90, ff=-150,
      fl=0.9, hn=[41, 22], hf=[32, 156], en=0, ef=0)]),
 "tree": dict(start=FRONT, side=True, feel=["calves", "core", "hips"], keys=[
    k("Shift weight", hold=0.6, arc=[36, -36], p=[-3, 88], an=[8, 10], af=[-8, 6]),
    k("Foot to thigh", p=[-4, 88], an=[-4, 50], af=[-8, 6], kn=1, fn=195, fl=0.8,
      hn=[24, 92], hf=[-31, 92], en=0.5, ef=-0.5),
    k("Palms to heart", p=[-4, 88], an=[-4, 50], af=[-8, 6], kn=1, fn=195, fl=0.8,
      hn=[-1, 116], hf=[-7, 116], en=1, ef=-1, gn=-4, gf=4),
    k("Grow tall", hold=4, p=[-4, 88], an=[-4, 50], af=[-8, 6], kn=1, fn=195, fl=0.8,
      hn=[-1, 186], hf=[-7, 186], en=-0.8, ef=0.8, gn=-4, gf=4)]),
 "eagle": dict(start=FRONT, side=True, feel=["shoulders", "upper_back", "calves"], keys=[
    k("Bend the knees", hold=0.8, p=[0, 80], kn=0.3, kf=-0.3, hn=[30, 90], hf=[-30, 90]),
    k("Cross the thigh", p=[0, 74], an=[-20, 26], af=[-2, 6], kn=-0.12, kf=0.1, fn=205, ff=180,
      hn=[56, 124], hf=[-56, 124], en=0, ef=0),
    k("Wrap the arms", hold=0.9, p=[0, 72], an=[-18, 24], af=[-2, 6], kn=-0.12, kf=0.1, fn=205, ff=180,
      hn=[-3, 131], hf=[3, 128], en=0.75, ef=-0.75, gn=0, gf=0),
    k("Sink and focus", hold=4, p=[0, 67], an=[-17, 22], af=[-2, 6], kn=-0.12, kf=0.15, fn=205, ff=180,
      hn=[-3, 126], hf=[3, 123], en=0.75, ef=-0.75, gn=0, gf=0)]),
 "downdog": dict(start=FOURS, feel=["hamstrings", "calves", "shoulders"], keys=[
    k("Hands and knees", hold=0.7),
    k("Tuck the toes", move=0.8, hold=0.4, p=[0, 49], an=[-41, 11], af=[-39, 11], fn=140, ff=140),
    k("Lift hips up", p=[-14, 77], s=[134, 134], h=142, an=[-46, 17], af=[-44, 17], fn=130, ff=130),
    k("Heels reach down", hold=4, p=[-18, 83], s=[139, 139], h=148, an=[-48, 7], af=[-46, 7], fn=104, ff=104, kn=0.5, kf=0.5)]),
 "cobra": dict(start=PRONE, feel=["lower_back", "chest", "shoulders"], keys=[
    k("Lie face down", hold=0.8, h=95),
    k("Hands by chest", hold=0.6, h=88),
    k("Lift the chest", hold=4, s=[66, 38], h=14)]),
 "updog": dict(start=PRONE, feel=["chest", "core", "shoulders"], keys=[
    k("Lie face down", hold=0.7, h=95),
    k("Press the hands", s=[66, 40], h=30),
    k("Thighs lift", hold=4, p=[4, 25], s=[62, 32], h=-6, an=[-76, 7], af=[-74, 7], en=-0.3, ef=-0.3)]),
 "plank": dict(start=FOURS, feel=["core", "shoulders", "quads"], keys=[
    k("Hands and knees", hold=0.7),
    k("Step one foot back", p=[3, 47], s=[76, 76], h=76, an=[-72, 10], fn=150, kn=0),
    k("One long line", hold=4, p=[3.4, 40], s=[69, 69], h=74, an=[-74, 10], af=[-72, 10], fn=150, ff=150, kn=0, kf=0)]),
 "child": dict(start=dict(p=[-36, 23], s=[4, 0], hn=[-6, 30], hf=[-4, 30], gn=100, gf=100,
                          an=[-40, 6], af=[-38, 6], fn=-90, ff=-90), feel=["lower_back", "hips"], keys=[
    k("Sit on heels", hold=0.8),
    k("Fold forward", s=[52, 62], h=70, hn=[40, 14], hf=[43, 14], en=-0.4, ef=-0.4),
    k("Forehead down", hold=4.5, s=[78, 104], h=112, hn=[62, 5], hf=[65, 5], en=0.3, ef=0.3, gn=90, gf=90)]),
 "cat": dict(start=FOURS, feel=["upper_back", "core"], keys=[
    k("Hands and knees", hold=0.7),
    k("Exhale, round up", move=2.0, hold=2.6, p=[3, 48], s=[40, 112], h=150)]),
 "cow": dict(start=FOURS, feel=["chest", "lower_back"], keys=[
    k("Hands and knees", hold=0.7),
    k("Inhale, belly drops", move=2.0, hold=2.6, p=[5, 50], s=[112, 46], h=28)]),
 "lunge": dict(start=FOURS, side=True, feel=["hips", "quads", "chest"], keys=[
    k("Hands and knees", hold=0.6),
    k("Step foot forward", p=[2, 46], s=[40, 48], h=50, an=[48, 6], af=[-55, 6], fn=90, hn=[46, 46], hf=[49, 46], gn=110, gf=110),
    k("Sink the hips", p=[11, 40], s=[8, 4], h=4, an=[48, 6], af=[-55, 6], fn=90, hn=[46, 48], hf=[49, 48], gn=110, gf=110),
    k("Sweep arms up", hold=4, p=[12, 40], s=[2, -10], h=-10, an=[48, 6], af=[-55, 6], fn=90,
      hn=[7, 143], hf=[3, 143], gn=None, gf=None, en=0, ef=0)]),
 "seated_fold": dict(start=dict(p=[-30, 12], an=[52, 9], af=[53, 9], fn=5, ff=5, kn=0, kf=0,
                                hn=[-26, 12], hf=[-24, 12], gn=90, gf=90), feel=["hamstrings", "lower_back", "calves"], keys=[
    k("Sit, legs long", hold=0.7),
    k("Reach up tall", hn=[-25, 115], hf=[-28, 115], gn=None, gf=None, en=0, ef=0, arc=[46, 46]),
    k("Hinge forward", s=[34, 40], h=44, hn=[40, 60], hf=[43, 60], gn=None, gf=None, en=0, ef=0),
    k("Hold the feet", hold=4.5, s=[56, 82], h=96, hn=[50, 19], hf=[53, 19], en=0.15, ef=0.15)]),
 "butterfly": dict(start=dict(FRONT, p=[0, 18], t=[0.75, 1], an=[5, 7], af=[-5, 7], fn=185, ff=-185, fl=0.6,
                              hn=[32, 22], hf=[-32, 22], kn=0.5, kf=-0.5, sl=0.95), feel=["inner_thigh", "hips"], keys=[
    k("Sit tall", hold=0.7, an=[13, 6], af=[-13, 6]),
    k("Soles together", kn=0.7, kf=-0.7, hn=[7, 14], hf=[-7, 14], gn=190, gf=-190, en=0.2, ef=-0.2),
    k("Knees fall open", hold=4, kn=1, kf=-1, hn=[7, 14], hf=[-7, 14], gn=190, gf=-190, en=0.3, ef=-0.3)]),
 "seated_twist": dict(start=dict(p=[-10, 12], an=[40, 6], af=[71, 9], ff=5, kf=0, hn=[14, 40], hf=[17, 40]),
                      side=True, order="twist", feel=["side", "upper_back", "glutes"], keys=[
    k("Sit, one leg long", hold=0.7),
    k("Cross the foot", an=[24, 9], fn=95, hn=[14, 46], hf=[17, 46]),
    k("Lengthen up", s=[-2, 0], an=[24, 9], fn=95, hn=[-6, 113], hf=[-3, 113], en=0, ef=0),
    k("Twist and look back", hold=4, move=1.8, s=[-3, -3], h=-3, yaw=-0.7, t=[0, -0.95], an=[24, 9], fn=95,
      hn=[-36, 9], hf=[26, 32], gn=-90, gf=150, en=0.3, ef=-0.5)]),
 "bridge": dict(start=SUPINE, feel=["glutes", "hamstrings", "chest"], keys=[
    k("Lie, knees bent", hold=0.8),
    k("Press the feet", move=0.8, hold=0.4, p=[-3, 20], s=[-100, -101]),
    k("Lift the hips", hold=4, move=1.6, p=[-12, 47], s=[-116, -150], h=-93, hn=[6, 5], hf=[8, 5])]),
 "supine_twist": dict(start=TOP, side=True, top=True, order="open", feel=["lower_back", "glutes", "chest"], keys=[
    k("Lie on your back", hold=0.7),
    k("Hug one knee", an=[24, 62], kn=0.45, fn=80, hn=[-1, 74], hf=[2, 28]),
    k("Guide it across", an=[56, 22], kn=-1, fn=95, hn=[-38, 116], hf=[4, 26]),
    k("Open and look away", hold=4.5, an=[56, 20], kn=-1, fn=95, yaw=0.9, hn=[-50, 119], hf=[-50, -19], en=0, ef=0)]),
 "legs_up": dict(start=dict(p=[2, 12], s=[-10, -4], an=[31, 6], af=[29, 6], hn=[-22, 9], hf=[-20, 9], gn=-90, gf=-90,
                            en=-0.2, ef=-0.2), wall=43, feel=["calves", "hamstrings", "lower_back"], keys=[
    k("Sit by the wall", hold=0.7),
    k("Lie back", p=[12, 12], s=[-88, -90], h=-88, an=[34, 24], af=[33, 24], fn=20, ff=20, hn=[8, 5], hf=[10, 5], gn=90, gf=90, en=0.1, ef=0.1),
    k("Legs up the wall", p=[29, 12], s=[-90, -90], h=-88, an=[37, 92], af=[36, 92], fn=-60, ff=-60, kn=0.2, kf=0.2,
      hn=[18, 5], hf=[20, 5], gn=90, gf=90, en=0, ef=0),
    k("Soften, breathe", hold=5, p=[29, 12], s=[-90, -90], h=-88, an=[38, 93], af=[37, 93], fn=-70, ff=-70, kn=0, kf=0,
      hn=[24, 5], hf=[26, 5], gn=90, gf=90, en=0.1, ef=0.1)]),
 "corpse": dict(start=TOP, top=True, order="open", feel=["calm"], keys=[
    k("Lie down", hold=0.8, an=[82, 55], af=[82, 45]),
    k("Legs fall open", an=[80, 72], af=[80, 28], fn=45, ff=135),
    k("Arms relax", hold=6, move=1.8, an=[79, 74], af=[79, 26], fn=40, ff=140, hn=[-10, 98], hf=[-10, 2])]),
 "boat": dict(start=dict(p=[-10, 12], s=[-6, 0], an=[32, 6], af=[34, 6], hn=[14, 36], hf=[17, 36]),
              feel=["core", "hips", "quads"], keys=[
    k("Sit, knees bent", hold=0.7),
    k("Lean back, lift", s=[-28, -20], h=-12, an=[56, 42], af=[58, 42], fn=60, ff=60, hn=[20, 52], hf=[23, 52], en=0, ef=0),
    k("Legs to a V", hold=4, s=[-34, -26], h=-14, an=[55, 62], af=[57, 62], fn=45, ff=45, kn=0, kf=0,
      hn=[18, 58], hf=[21, 58], en=0, ef=0)]),
}


def d(a):
    return math.sin(math.radians(a)), math.cos(math.radians(a))


def joints(q):
    """The same solve as MotionRig in the apps, for checks and automatic hand angles."""
    px, py = q["p"]
    a1, a2 = q["s"]
    m = (px + d(a1)[0] * SPINE1 * q["sl"], py + d(a1)[1] * SPINE1 * q["sl"])
    c = (m[0] + d(a2)[0] * SPINE2 * q["sl"], m[1] + d(a2)[1] * SPINE2 * q["sl"])
    side = lambda a: (d(a)[1], -d(a)[0])
    hw, sw = side(a1), side(a2)
    out = dict(mid=m, chest=c, head=(c[0] + d(q["h"])[0] * HEAD, c[1] + d(q["h"])[1] * HEAD))
    for sfx, sign in (("n", 1), ("f", -1)):
        hip = (px + hw[0] * HIP_W * q["t"][0] * sign, py + hw[1] * HIP_W * q["t"][0] * sign)
        sh = (c[0] + sw[0] * SHOULDER_W * q["t"][1] * sign, c[1] + sw[1] * SHOULDER_W * q["t"][1] * sign)
        out["knee" + sfx], out["ankle" + sfx], out["legx" + sfx] = ik(hip, q["a" + sfx], THIGH, SHIN, q["k" + sfx])
        out["elbow" + sfx], out["wrist" + sfx], out["armx" + sfx] = ik(sh, q["h" + sfx], UPPER, FORE, q["e" + sfx])
        out["hip" + sfx], out["sh" + sfx] = hip, sh
    return out


def ik(a, c, l1, l2, bend):
    dx, dy = c[0] - a[0], c[1] - a[1]
    dist = max(math.hypot(dx, dy), 0.001)
    over = dist - (l1 + l2)
    u = (dx / dist, dy / dist)
    r = min(max(dist, abs(l1 - l2) + 0.01), l1 + l2)
    end = (a[0] + u[0] * r, a[1] + u[1] * r)
    along = (l1 * l1 - l2 * l2 + r * r) / (2 * r)
    h = math.sqrt(max(l1 * l1 - along * along, 0)) * bend
    if bend == 0 or r >= l1 + l2 - 0.01:
        along = r * l1 / (l1 + l2)
    return (a[0] + u[0] * along - u[1] * h, a[1] + u[1] * along + u[0] * h), end, over


def build():
    out, problems = [], []
    for pid, m in M.items():
        keys, xs, ys = [], [], []
        for i, key in enumerate(m["keys"]):
            q = copy.deepcopy(BASE); q.update(copy.deepcopy(m["start"])); q.update(copy.deepcopy(key["over"]))
            j = joints(q)
            for sfx in "nf":
                if q["g" + sfx] is None:
                    e, w = j["elbow" + sfx], j["wrist" + sfx]
                    q["g" + sfx] = round(math.degrees(math.atan2(w[0] - e[0], w[1] - e[1])), 1)
                # A flat foot rests its toes on the floor, a little below the ankle.
                if not m.get("top") and q["a" + sfx][1] <= 7 and 85 <= abs(q["f" + sfx]) <= 95:
                    q["f" + sfx] = math.copysign(104, q["f" + sfx])
                for part in ("leg", "arm"):
                    if j[part + "x" + sfx] > 1.5:
                        problems.append(f"{pid}[{i}] {part}{sfx} is {j[part + 'x' + sfx]:.1f} too far to reach")
            if not m.get("top"):
                for name, r in (("kneen", 5), ("kneef", 5), ("elbown", 2), ("elbowf", 2), ("chest", 8), ("mid", 7), ("head", 10)):
                    if j[name][1] < r - 2.5:
                        problems.append(f"{pid}[{i}] {name} sinks into the floor (y={j[name][1]:.1f})")
            before = keys[i - 1] if i else None
            if before:
                for sfx, a in zip("nf", q["arc"]):
                    xs.append((before["h" + sfx][0] + q["h" + sfx][0]) / 2 + a + math.copysign(8, a))
            for name, pt in j.items():
                if isinstance(pt, tuple):
                    r = 16 if name == "head" else 10
                    xs += [pt[0] - r, pt[0] + r]; ys += [pt[1] - r, pt[1] + r]
            keys.append(dict(cue=key["cue"], move=key["move"], hold=key["hold"], **q))
        box = [min(xs), 0 if not m.get("top") else min(ys), max(xs + [m["wall"] + 10] if m.get("wall") else xs), max(ys)]
        out.append(dict(id=pid, box=[round(v, 1) for v in box], top=bool(m.get("top")), wall=m.get("wall"),
                        order=m.get("order", "side" if m["start"].get("t", [0])[0] == 0 else "front"),
                        sides=bool(m.get("side")), feel=m["feel"], keys=keys))
    return out, problems


if __name__ == "__main__":
    data, problems = build()
    text = "[\n" + ",\n".join(json.dumps(x, separators=(",", ":")) for x in data) + "\n]\n"
    targets = [os.path.join(ROOT, "Resources/motions.json")]
    android = os.path.join(ROOT, "../../Android/lahlahyogaapp/app/src/main/assets")
    if os.path.isdir(android):
        targets.append(os.path.join(android, "motions.json"))
    for t in targets:
        open(t, "w").write(text); print("Wrote", os.path.relpath(t, ROOT))
    print(f"{len(data)} demos, {len(text) // 1024} KB")
    for p in problems:
        print("CHECK", p)
    sys.exit(1 if problems else 0)
