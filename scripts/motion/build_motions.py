#!/usr/bin/env python3
"""Author the yoga demos and flows; writes Resources/motions.json for the iOS and the Android app.

A demo is a list of key poses for one jointed figure. Hands and feet are targets and the elbows and knees are
solved (two-bone IK). A flow is one unbroken movement: every step starts from the pose before it and passes
through link keys (step back, lower down, turn). motion_engine.py turns the keys into smooth sampled curves,
so the apps only play them back.

Units: the floor is y = 0, y points up, the figure is about 170 tall. Angles are degrees from "up",
clockwise: 0 up, 90 right, 180 down, -90 left. The figure faces right in a side view.
n = the limb near the viewer, f = the far one. A bend of +1/-1 puts the knee or elbow fully to one
side; values between point it towards the viewer (it looks shorter).
Free hands swing round the shoulder. line=True moves them straight instead; via=[1, 1] / [-1, -1] picks the
right-hand or left-hand way round when the short way is wrong.

  python3 scripts/motion/build_motions.py            # write + check
"""
import copy, json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from flows import FLOWS, WALLS
from motion_engine import CH, IX, bake, box_of, finish, joints
from poses import BASE, M

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

def key(q, cue, move, hold):
    return dict(cue=cue, move=move, hold=hold, q=finish(q))


def renamed(j):
    """Joints after a cut, where the near limb becomes the far one."""
    return {(k[:-1] + {"n": "f", "f": "n"}[k[-1]] if k[-1] in "nf" and k[:-1] in ("hip", "sh", "knee", "ankle", "elbow", "wrist") else k): p for k, p in j.items()}


def check(name, vectors):
    """Faults that a viewer would see: limbs that do not reach, joints in the floor, and jumps."""
    out = set()
    last = None
    for v in vectors:
        if v is None:
            last = last and renamed(last)
            continue
        j = joints(v)
        up = v[IX["tilt"]] < 0.05
        for x in "nf":
            for part, limit in (("leg", 1.5), ("arm", 24)):
                if j[part + "x" + x] > limit:
                    out.add((f"{name} {part}{x} cannot reach", round(j[part + "x" + x], 1)))
        if up:
            for part, r in (("kneen", 5), ("kneef", 5), ("elbown", 2), ("elbowf", 2), ("chest", 8), ("mid", 7), ("head", 10), ("wristn", 4), ("wristf", 4)):
                if j[part][1] < r - 3:
                    out.add((f"{name} {part} is in the floor", round(r - j[part][1], 1)))
        if last:
            for part, a in j.items():
                if isinstance(a, tuple):
                    b = last[part]
                    speed = ((a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2) ** 0.5
                    if speed > 5:
                        out.add((f"{name} {part} whips", round(speed, 1)))
        last = j
    worst = {}
    for text, value in out:
        worst[text] = max(value, worst.get(text, 0))
    return [f"{t} ({v})" for t, v in sorted(worst.items())]


def build():
    problems, demos, flows = [], [], []
    for pid, m in M.items():
        keys = []
        for i, k in enumerate(m["keys"]):
            q = copy.deepcopy(BASE)
            q.update(copy.deepcopy(m["start"]))
            q.update(copy.deepcopy(k["over"]))
            keys.append(key(q, k["cue"], 0 if i == 0 else k["move"], 0.7 if i == 0 else k["hold"]))
        out, seen = bake(keys[0]["q"], keys)
        problems += check(pid, seen)
        demos.append(dict(id=pid, box=box_of(seen, m.get("wall")), wall=m.get("wall"), sides=bool(m.get("side")), feel=m["feel"], keys=out))
    for fid, steps in FLOWS.items():
        out, everything, last = [], [], None
        for n, s in enumerate(steps):
            keys = []
            for k in s["keys"]:
                before = keys[-1] if keys else last
                keys.append(key(k["q"], k["cue"] or before["cue"], k["move"], k["hold"]))
            baked, seen = bake((last or keys[0])["q"], keys)
            problems += check(f"{fid}/{n}-{s['pose']}", seen)
            last = keys[-1]
            everything += seen
            out.append(dict(pose=s["pose"], other=s["other"], box=box_of([baked[-1]["end"]], WALLS.get(fid) if s["pose"] == "legs_up" else None), keys=baked))
        flows.append(dict(id=fid, box=box_of(everything), wall=WALLS.get(fid), steps=out))
    return demos, flows, problems


if __name__ == "__main__":
    demos, flows, problems = build()
    lines = lambda items: ",\n".join(json.dumps(x, separators=(",", ":")) for x in items)
    text = '{"channels":' + json.dumps(CH) + ',\n"demos":[\n' + lines(demos) + '\n],\n"flows":[\n' + lines(flows) + "\n]}\n"
    targets = [os.path.join(ROOT, "Resources/motions.json")]
    android = os.path.join(ROOT, "../../Android/lahlahyogaapp/app/src/main/assets")
    if os.path.isdir(android):
        targets.append(os.path.join(android, "motions.json"))
    for t in targets:
        open(t, "w").write(text)
        print("Wrote", os.path.relpath(t, ROOT))
    print(f"{len(demos)} demos, {len(flows)} flows, {len(text) // 1024} KB")
    for f in flows:
        print(f"  {f['id']}: {len(f['steps'])} steps, moving", [round(sum(k['move'] + (k['hold'] if i < len(s['keys']) - 1 else 0) for i, k in enumerate(s['keys'])), 1) for s in f["steps"]], f["box"])
    for p in problems:
        print("CHECK", p)
    sys.exit(1 if problems else 0)
