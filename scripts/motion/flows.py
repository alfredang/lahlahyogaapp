"""The flows: one unbroken movement each. A step is (pose id, link keys..., last key); see build_motions.py.

Right and left stay true to the body. When the figure turns from a side view to face the viewer, its far limb
comes to the right-hand side of the picture, so front-view poses are used "swapped" after a side view that looks
right, and a cut (move=0) renames the limbs when it then turns the other way.
"""
import copy
from poses import BASE, FOURS, FRONT, M, PRONE, STAND, SUPINE, TOP
from motion_engine import mirror, mirror_top, other_leg, shift, swap


def q(start=None, **over):
    r = copy.deepcopy(BASE)
    r.update(copy.deepcopy(start or {}))
    r.update(copy.deepcopy(over))
    return r


def pose(pid, key=-1, **over):
    return q(M[pid]["start"], **{**M[pid]["keys"][key]["over"], **over})


def cue(pid, key=-1):
    return M[pid]["keys"][key]["cue"]


def L(text, move, figure, hold=0):
    return dict(cue=text, move=move, hold=hold, q=figure)


def cut(figure):
    return dict(cue=None, move=0, hold=0, q=figure)


def step(pid, *links, last, move=2.0, text=None, other=False):
    return dict(pose=pid, other=other, keys=[*links, L(text or cue(pid), move, last, hold=1)])


# ---- shapes used between the poses (looking right)

front = q(FRONT, p=[0, 88])
front_s = swap(front)                                    # the same, named for a figure about to look right
stand = q(STAND, p=[0, 89])
fold = pose("forward_fold")
half = pose("half_lift")
hinge = q(p=[-10, 87], s=[62, 68], h=72, hn=[62, 66], hf=[64, 66], en=-0.15, ef=-0.15)
crouch = q(p=[-15, 62], s=[104, 118], h=112, hn=[26, 5], hf=[28, 5], gn=90, gf=90, en=-0.5, ef=-0.5)
heels = q(M["child"]["start"])
sit_bent = q(p=[-10, 12], s=[-6, 0], an=[32, 6], af=[34, 6], hn=[14, 36], hf=[17, 36])
lean = q(sit_bent, s=[-30, -24], h=-18, hn=[-44, 6], hf=[-41, 6], gn=-90, gf=-90, en=0.3, ef=0.3)
lie_bent = q(SUPINE)
curl = q(p=[-2, 12], s=[-60, -44], h=-26, an=[33, 6], af=[31, 6], hn=[16, 34], hf=[19, 34], en=0, ef=0)
wide = pose("warrior2", 1)                               # wide stance, arms down
star = pose("warrior2", 2)                               # wide stance, arms out
squat = q(FRONT, p=[0, 40], an=[17, 6], af=[-17, 6], kn=1, kf=-1, s=[0, 0], hn=[12, 40], hf=[-12, 40], en=0.6, ef=-0.6, fl=0.7)
STANCE = -18                                             # turning round in the warrior stance: x -> -18 - x


def dog(feet, hands=50):
    """Downward dog with the feet where the plank left them."""
    return pose("downdog", p=[hands - 75, 77], s=[134, 134], h=144, hn=[hands, 5], hf=[hands + 2, 5],
                an=[feet, 7], af=[feet + 2, 7], kn=0.6, kf=0.6)


def back(f):                                             # the same stance, looking the other way
    return shift(mirror(f), STANCE)


# ---- Sun Salutation A: stands at x = 0 at the front of the mat, hands at 26, feet step back to -98

D = -24
plank = shift(pose("plank"), D)
low = shift(pose("low_plank"), D)
belly = shift(q(PRONE, h=88), D + 4, 0)
belly.update(hn=[26, 5], hf=[28, 5])
cobra = shift(pose("cobra"), D + 4)
cobra.update(hn=[26, 5], hf=[28, 5])
table = q(FOURS, p=[-50, 45], s=[84, 84], h=88, hn=[26, 5], hf=[28, 5], an=[-96, 11], af=[-94, 11], fn=145, ff=145)
dog_a = shift(dog(-64), D)
salute = pose("upward_salute")


def to_plank(near_first=True):
    a = q(crouch, p=[-14, 50], s=[84, 84], h=80, an=[-98, 10], fn=150, kn=0.4, kf=1)
    return a if near_first else other_leg(a)


step_in = q(crouch, p=[-22, 58], s=[96, 96], h=92, an=[-88, 7], fn=120, kn=0.6, af=[2, 6], ff=90)
rise = q(p=[-9, 87], s=[70, 74], h=70, hn=[58, 60], hf=[60, 60], en=0, ef=0)

SUN_A = [
    step("mountain", L("Stand tall", 0, q(STAND, p=[0, 87.6], h=6, kn=0.4, kf=0.4), hold=0.6),
         last=q(STAND, p=[0, 89], hn=[6, 86], hf=[6, 86]), text="Lift the crown"),
    step("upward_salute", L("Sweep the arms up", 1.7, pose("upward_salute", 1)), last=salute),
    step("forward_fold", L("Fold from the hips", 1.9, hinge), last=fold),
    step("half_lift", last=half, move=2.2),
    step("plank", L("Hands to the mat", 1.7, crouch), L("Step one foot back", 1.5, to_plank()), last=plank, move=1.6),
    step("low_plank", L("Shift forward", 1.0, shift(pose("low_plank", 1), D)), last=low, move=2.0),
    step("cobra", L("Lower to the mat", 1.6, belly), last=cobra, move=2.2),
    step("downdog", L("Hands and knees", 1.8, table), last=dog_a, move=2.2, text="Lift hips up and back"),
    step("half_lift", L("Look forward", 1.2, q(dog_a, p=[-46, 74], s=[128, 122], h=112, kn=0.8, kf=0.8, an=[-88, 12], af=[-86, 12], fn=130, ff=130)),
         L("Step one foot in", 1.5, step_in), L("Bring the feet together", 1.4, crouch), last=half, move=2.0),
    step("forward_fold", last=fold),
    step("upward_salute", L("Rise, arms wide", 1.9, rise), last=salute, move=2.1),
    step("mountain", L("Lower the arms", 1.7, q(STAND, p=[0, 89], hn=[52, 128], hf=[52, 128], en=0, ef=0)),
         last=q(STAND, p=[0, 89], hn=[6, 86], hf=[6, 86]), text="Stand tall"),
]

# ---- Morning Wake-Up: hands planted at 50, feet at -39; stands up at the front of the mat

H = 24                                                   # standing place, so that the fold's hands land at 50
child = pose("child", hn=[50, 5], hf=[52, 5], en=-0.4, ef=-0.4)
fours = q(FOURS)
dog_m = dog(-60)
tuck = q(FOURS, p=[-3, 47], s=[82, 82], h=90, an=[-46, 11], af=[-44, 11], fn=145, ff=145)
hover = q(dog_m, p=[-14, 70], s=[118, 112], h=104, an=[-58, 13], af=[-56, 13], fn=135, ff=135, kn=0.8, kf=0.8)


def lunge(far=False, **over):
    f = pose("lunge", an=[44, 6], af=[-60, 6], p=[8, 40], **over)
    return other_leg(f) if far else f


def lunge_low(far=False):
    f = q(FOURS, p=[0, 46], s=[62, 66], h=70, hn=[50, 5], hf=[52, 5], en=-0.3, ef=-0.3, an=[44, 6], fn=90, kn=1, af=[-60, 10], ff=140, kf=0.3)
    return other_leg(f) if far else f


def lunge_tall(far=False):
    f = pose("lunge", 2, an=[44, 6], af=[-60, 6], p=[7, 41])
    return other_leg(f) if far else f


def stood(f):
    return shift(f, H)


step_up = q(p=[4, 62], s=[92, 100], h=96, hn=[50, 5], hf=[52, 5], gn=90, gf=90, en=-0.5, ef=-0.5, an=[-52, 9], fn=125, kn=0.8, af=[24, 6], ff=90)
arms_down_side = q(STAND, p=[0, 89], hn=[52, 128], hf=[52, 128], en=0, ef=0)
tree_c = [pose("tree", i) for i in range(4)]
MORNING = [
    step("child", L("Sit on heels", 0, heels, hold=0.6), L("Fold forward", 2.0, pose("child", 1)), last=child, text="Forehead down"),
    step("cat", L("Hands and knees", 2.0, fours), last=pose("cat"), move=2.2),
    step("cow", last=pose("cow"), move=2.6),
    step("downdog", L("Tuck the toes", 1.7, tuck), last=dog_m, move=2.2, text="Lift hips up and back"),
    step("lunge", L("Look forward", 1.2, hover), L("Step foot forward", 1.7, lunge_low()), L("Lift the chest", 1.6, lunge_tall()), last=lunge()),
    step("downdog", L("Hands to the mat", 1.8, lunge_low()), last=dog_m, move=2.2, text="Step back, hips high"),
    step("lunge", L("Look forward", 1.2, hover), L("Step foot forward", 1.7, lunge_low(True)), L("Lift the chest", 1.6, lunge_tall(True)),
         last=lunge(True), other=True),
    step("forward_fold", L("Hands to the mat", 1.8, lunge_low(True)), L("Step to the front", 1.6, step_up),
         L("Bring the feet together", 1.4, stood(crouch)), last=stood(fold)),
    step("upward_salute", L("Rise, arms wide", 1.9, stood(rise)), last=stood(salute), move=2.1),
    step("mountain", L("Lower the arms", 1.7, stood(arms_down_side)), last=stood(front_s), text="Turn, stand tall", move=2.2),
    step("tree", L("Shift weight", 1.3, stood(swap(tree_c[0]))), L("Foot to thigh", 1.8, stood(swap(tree_c[1]))),
         L("Palms to heart", 1.6, stood(swap(tree_c[2]))), last=stood(swap(tree_c[3])), text="Grow tall"),
    step("tree", L("Lower the arms", 1.7, stood(swap(q(tree_c[2], line=True)))), L("Foot down", 1.7, stood(front_s)),
         L("Foot to thigh", 1.9, stood(mirror(tree_c[1]))),
         L("Palms to heart", 1.6, stood(mirror(tree_c[2]))), last=stood(mirror(tree_c[3])), text="Grow tall", other=True),
]

# ---- Power & Strength: the warriors look right, then left; the floor work goes on looking left

w1 = other_leg(pose("warrior1"))                         # far leg in front, so the hips can open to the viewer
w1_back = other_leg(pose("warrior1", 1))
w1_low = other_leg(pose("warrior1", 2))
w2, tri, over_ = swap(pose("warrior2")), swap(pose("triangle")), swap(pose("triangle", 2))
star_s, wide_s = swap(star), swap(wide)


def warriors(turned):
    f = back if turned else (lambda x: x)
    return [
        step("warrior2", L("Open the hips", 1.9, f(q(star_s, p=[-4, 62]))), last=f(w2), other=turned),
        step("triangle", L("Straighten the leg", 1.6, f(star_s)), L("Reach over", 1.7, f(over_)), last=f(tri), other=turned),
    ]


rename = swap                                            # a front view named for the other side
star_f = back(star_s)                                    # after turning: looks left, limbs named for the left
HL = -46                                                 # looking left: mirrored floor work, hands at -96 + ...


def left(f, dx=0):
    return shift(mirror(f), dx)


# Looking left the front foot is at -62, so the hands come down at about -70 and the feet step back to +54.
G = -20
plank_l = left(pose("plank"), G)
low_l = left(pose("low_plank"), G)
up_l = left(pose("updog", p=[8, 25], an=[-74, 7], af=[-72, 7], hn=[50, 5], hf=[52, 5]), G)
dog_l = left(dog(-64), G)
down_l = left(other_leg(q(FOURS, p=[-4, 56], s=[84, 88], h=84, hn=[50, 5], hf=[52, 5], en=-0.4, ef=-0.4, an=[42, 6], fn=90, kn=1,
                          af=[-64, 10], ff=130, kf=0.4)), G)
kneel_l = left(q(FOURS, p=[-22, 45], s=[84, 84], h=88, an=[-66, 9], af=[-64, 9], fn=-90, ff=-90), G)
heels_l = left(q(heels, p=[-58, 24], an=[-64, 6], af=[-62, 6], hn=[-30, 30], hf=[-28, 30]), G)
sweep = q(p=[-52, 13], s=[-26, -20], h=-14, hn=[-88, 6], hf=[-85, 6], gn=-90, gf=-90, en=0.3, ef=0.3, an=[-22, 9], af=[-50, 7], fn=100, ff=120)
sat = shift(sit_bent, -40)
boat = shift(pose("boat"), -40)
chair_up = pose("chair", 1)
STRENGTH = [
    step("chair", L("Feet together", 0, stand, hold=0.6), L("Sit hips back", 2.0, chair_up), last=pose("chair")),
    step("warrior1", L("Stand up", 1.8, q(STAND, p=[0, 89], hn=[40, 104], hf=[40, 104], en=-0.2, ef=-0.2)), L("Step back", 1.8, w1_back),
         L("Bend front knee", 1.5, w1_low), last=w1),
    *warriors(False),
    step("warrior1", L("Rise, arms wide", 1.8, star_s), cut(star), L("Turn to face the back", 2.0, back(other_leg(pose("warrior1", 1)))),
         L("Bend front knee", 1.5, back(w1_low)), last=back(w1), other=True),
    *warriors(True),
    step("plank", L("Hands to the mat", 2.0, down_l), last=plank_l, move=1.7, text="Step back, one long line"),
    step("low_plank", L("Shift forward", 1.0, left(pose("low_plank", 1), G)), last=low_l, move=2.0),
    step("updog", last=up_l, move=2.2, text="Roll over the toes, chest up"),
    step("downdog", last=dog_l, move=2.6, text="Lift hips up and back"),
    step("boat", L("Lower the knees", 1.8, kneel_l), L("Sit on heels", 1.8, heels_l), L("Bring the legs through", 1.8, left(sweep, G)),
         L("Sit, knees bent", 1.7, left(sat, G)), L("Lean back, lift", 1.9, left(shift(pose("boat", 1), -40), G)), last=left(boat, G), text="Legs to a V"),
    step("bridge", L("Feet to the mat", 1.7, left(sat, G)), L("Roll down slowly", 2.0, left(shift(curl, -40), G)),
         L("Lie, knees bent", 2.2, left(shift(lie_bent, -40), G)), last=left(shift(pose("bridge"), -40), G), move=2.4),
]

# ---- Balance & Focus: faces the viewer until the boat

eagle = [pose("eagle", i) for i in range(4)]
other = lambda f: mirror(f)
BALANCE = [
    step("mountain", L("Stand tall", 0, pose("mountain", 0), hold=0.6), L("Lift the crown", 1.6, pose("mountain", 1)), last=pose("mountain")),
    step("tree", L("Shift weight", 1.4, tree_c[0]), L("Foot to thigh", 1.8, tree_c[1]), L("Palms to heart", 1.6, tree_c[2]), last=tree_c[3]),
    step("tree", L("Lower the arms", 1.7, q(tree_c[2], line=True)), L("Foot down", 1.7, front), cut(rename(front)),
         L("Foot to thigh", 1.9, other(tree_c[1])), L("Palms to heart", 1.6, other(tree_c[2])), last=other(tree_c[3]), other=True),
    step("warrior2", L("Lower the arms", 1.7, q(other(tree_c[2]), line=True)), L("Foot down", 1.7, other(front)), cut(front),
         L("Step wide", 2.2, wide), L("Arms wide", 1.6, star), last=pose("warrior2")),
    step("warrior2", L("Straighten the leg", 1.7, star), cut(rename(star)), L("Turn the feet", 1.5, back(star)), last=back(pose("warrior2")), other=True),
    step("eagle", L("Straighten the leg", 1.7, back(star)), L("Step in", 2.2, other(front)), cut(front), L("Bend the knees", 1.4, eagle[0]),
         L("Cross the thigh", 1.8, eagle[1]), L("Wrap the arms", 1.7, eagle[2]), last=eagle[3]),
    step("eagle", L("Unwrap", 1.9, q(eagle[1], line=True)), L("Foot down", 1.6, eagle[0]), cut(rename(eagle[0])),
         L("Cross the other thigh", 1.8, other(eagle[1])), L("Wrap the arms", 1.7, other(eagle[2])), last=other(eagle[3]), other=True),
    step("triangle", L("Unwrap", 1.9, q(other(eagle[1]), line=True)), L("Foot down", 1.6, other(eagle[0])), cut(rename(other(eagle[0]))),
         L("Step wide", 2.2, wide), L("Arms wide", 1.6, star), L("Reach over", 1.7, pose("triangle", 2)), last=pose("triangle")),
    step("triangle", L("Rise, arms wide", 1.9, star), cut(rename(star)), L("Turn the feet", 1.5, back(star)),
         L("Reach over", 1.7, back(pose("triangle", 2))), last=back(pose("triangle")), other=True),
    step("boat", L("Rise, arms wide", 1.9, back(star)), L("Step in", 2.2, other(front)), L("Bend the knees", 1.8, other(squat)),
         L("Sit down", 1.9, shift(lean, -14)), L("Sit, knees bent", 1.6, shift(sit_bent, -14)), L("Lean back, lift", 1.9, shift(pose("boat", 1), -14)),
         last=shift(pose("boat"), -14), text="Legs to a V"),
]

# ---- Evening Wind-Down

fold_dx = -4
long_sit = shift(pose("seated_fold", 0), fold_dx)
kneel_sit = q(p=[-34, 13], s=[-20, -14], h=-8, hn=[-66, 6], hf=[-63, 6], gn=-90, gf=-90, en=0.3, ef=0.3, an=[-6, 9], af=[-36, 7], fn=100, ff=120)
sit_e = shift(sit_bent, -24)
fly = [swap(pose("butterfly", i)) for i in range(3)]
roll = shift(curl, -8)
lie_e = shift(lie_bent, -8)
flat = q(SUPINE, tilt=0, p=[0, 11], an=[82, 7], af=[80, 7], fn=20, ff=20, kn=0.1, kf=0.1, hn=[2, 5], hf=[2, 5])
tw = [pose("supine_twist", i) for i in range(4)]
lie_top = swap(tw[0])


def twists(f=lambda x: x, first=None):
    """Both supine twists, from lying flat seen from above; f mirrors the whole picture."""
    one = [f(swap(x)) for x in tw]
    two = [f(mirror_top(swap(x))) for x in tw]
    return [
        step("supine_twist", *(first or []), L("Hug one knee", 1.9, one[1]), L("Guide it across", 1.9, one[2]), last=one[3], move=2.2),
        step("supine_twist", L("Back to the middle", 2.0, one[1]), L("Lie on your back", 1.9, one[0]), cut(rename(one[0])),
             L("Hug the other knee", 1.9, two[1]), L("Guide it across", 1.9, two[2]), last=two[3], move=2.2, other=True),
    ], two


tws, two = twists(first=[L("Hands behind you", 1.7, shift(lean, -8)), L("Roll down slowly", 2.1, roll), L("Stretch the legs", 1.9, flat), L("Lie on your back", 1.8, lie_top)])
WALL_DX = -10
legs = [shift(pose("legs_up", i), WALL_DX) for i in range(4)]
knees_in = q(SUPINE, p=[8, 12], an=[24, 46], af=[22, 46], fn=60, ff=60, hn=[20, 34], hf=[23, 34], en=0.1, ef=0.1, gn=None, gf=None)
rest = [swap(pose("corpse", i)) for i in range(3)]
EVENING = [
    step("cat", L("Hands and knees", 0, fours, hold=0.6), last=pose("cat"), move=2.4),
    step("cow", last=pose("cow"), move=2.6),
    step("child", L("Hands and knees", 1.6, fours), last=child, move=2.4, text="Hips back, forehead down"),
    step("seated_fold", L("Sit on heels", 2.0, heels), L("Sit to one side", 2.4, kneel_sit), L("Legs long", 2.4, long_sit),
         L("Reach up tall", 1.9, shift(pose("seated_fold", 1), fold_dx)), L("Hinge forward", 1.8, shift(pose("seated_fold", 2), fold_dx)),
         last=shift(pose("seated_fold"), fold_dx)),
    step("butterfly", L("Sit up", 2.0, long_sit), L("Bend the knees", 1.8, sit_e), L("Turn, soles together", 2.0, fly[1]), last=fly[2]),
    *tws,
    step("legs_up", L("Back to the middle", 2.0, two[1]), L("Lie on your back", 1.7, two[0]), cut(rename(two[0])), L("Bend the knees", 1.9, q(lie_e, p=[2, 11])),
         L("Knees in", 1.7, knees_in), L("Legs up the wall", 2.2, legs[2]), last=legs[3], move=1.6),
    step("corpse", L("Knees in", 2.0, knees_in), L("Feet down", 1.8, q(lie_e, p=[2, 11])), L("Stretch the legs", 1.9, flat), L("Legs fall open", 1.9, rest[1]),
         last=rest[2], move=2.2),
]

# ---- Hip Opener Flow

lo_far, lo_low, lo_tall = lunge(True), lunge_low(True), lunge_tall(True)
X = -18                                                  # turning round between footprints 44 and -62


def l_back(f):
    return shift(mirror(f), X)


twist_r = [shift(pose("seated_twist", i), 0) for i in range(4)]
lean_l = mirror(shift(lean, -2))
flat_l = mirror(flat)
tws_l, _ = twists(mirror, first=[L("Unwind", 1.9, mirror(twist_r[1])), L("Hands behind you", 1.7, lean_l), L("Roll down slowly", 2.1, mirror(shift(curl, -4))),
                                 L("Stretch the legs", 1.9, flat_l), L("Lie on your back", 1.8, mirror(lie_top))])
HIPS = [
    step("downdog", L("Hands and knees", 0, fours, hold=0.6), L("Tuck the toes", 1.5, tuck), last=dog_m, move=2.2, text="Lift hips up and back"),
    step("lunge", L("Look forward", 1.2, hover), L("Step foot forward", 1.7, lo_low), L("Lift the chest", 1.6, lo_tall), last=lo_far),
    step("warrior2", L("Back knee lifts", 1.9, w1_low), L("Open the hips", 1.8, q(star_s, p=[-4, 62])), last=w2),
    step("triangle", L("Straighten the leg", 1.6, star_s), L("Reach over", 1.7, over_), last=tri),
    step("lunge", L("Rise, arms wide", 1.9, star_s), cut(star), L("Turn to face the back", 2.0, l_back(w1_low)), L("Lower the back knee", 1.7, l_back(lo_tall)),
         last=l_back(lo_far), other=True),
    step("warrior2", L("Back knee lifts", 1.9, l_back(w1_low)), L("Open the hips", 1.8, l_back(q(star_s, p=[-4, 62]))), last=l_back(w2), other=True),
    step("triangle", L("Straighten the leg", 1.6, l_back(star_s)), L("Reach over", 1.7, l_back(over_)), last=l_back(tri), other=True),
    step("butterfly", L("Rise, arms wide", 1.9, l_back(star_s)), cut(rename(l_back(star_s))), L("Step in", 2.2, front_s), L("Bend the knees", 1.8, swap(squat)), L("Sit down", 1.9, fly[0]),
         L("Soles together", 1.5, fly[1]), last=fly[2]),
    step("seated_twist", L("Turn, one leg long", 2.0, twist_r[0]), L("Cross the foot", 1.8, twist_r[1]), L("Lengthen up", 1.8, twist_r[2]), last=twist_r[3], move=2.4),
    step("seated_twist", L("Unwind", 2.0, twist_r[1]), L("Soles together", 2.0, fly[1]), cut(rename(fly[1])), L("Turn, other leg long", 2.0, mirror(twist_r[0])),
         L("Cross the foot", 1.8, mirror(twist_r[1])), L("Lengthen up", 1.8, mirror(twist_r[2])), last=mirror(twist_r[3]), move=2.4, other=True),
    *tws_l,
]

FLOWS = dict(sun_a=SUN_A, morning=MORNING, strength=STRENGTH, balance=BALANCE, evening=EVENING, hips=HIPS)
WALLS = dict(evening=43 + WALL_DX)
