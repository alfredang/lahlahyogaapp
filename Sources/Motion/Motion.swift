import Foundation
import CoreGraphics

/// One yoga demo: a jointed figure moving through a few key poses. Written by
/// `scripts/motion/build_motions.py` into `motions.json`, which the Android app shares.
struct Motion: Decodable, Identifiable {
    let id: String
    let box: [Double]          // minX, minY, maxX, maxY of the whole demo, in figure units
    let top: Bool              // seen from above (lying poses that open sideways)
    let wall: Double?          // x of a wall, when the pose uses one
    let order: DrawOrder
    let sides: Bool            // practised on both sides
    let feel: [FeelZone]
    let keys: [MotionKey]

    enum DrawOrder: String, Decodable { case side, front, twist, open }

    static let resetTime = 1.3
    static let breathTime = 5.0

    /// Seconds for the key poses to play once, without the way back.
    var entryTime: Double { keys.enumerated().reduce(0) { $0 + ($1.offset == 0 ? 0 : $1.element.move) + $1.element.hold } }
    var loopTime: Double { entryTime + Self.resetTime }

    /// The time at which key `index` is reached.
    func time(ofKey index: Int) -> Double {
        var t = 0.0
        for i in 0..<keys.count {
            if i > 0 { t += keys[i].move }
            if i == index { return t }
            t += keys[i].hold
        }
        return 0
    }

    /// The figure at `time`. A loop returns to the start; otherwise the last pose is held, breathing.
    func frame(at time: Double, loops: Bool = true) -> MotionFrame {
        var t = max(0, time)
        if loops { t = t.truncatingRemainder(dividingBy: loopTime) }
        for i in keys.indices {
            let key = keys[i]
            if i > 0 {
                if t < key.move {
                    let p = t / key.move
                    return MotionFrame(pose: .mix(keys[i - 1].figure, key.figure, p, steps: !top), index: i, moving: p)
                }
                t -= key.move
            }
            let last = i == keys.count - 1
            if t < key.hold || (last && !loops) {
                var pose = key.figure
                if last { pose.sl *= 1 + 0.02 * sin(t * 2 * .pi / Self.breathTime) * min(1, t / 0.6) }
                return MotionFrame(pose: pose, index: i, moving: nil)
            }
            t -= key.hold
        }
        let p = min(1, t / Self.resetTime)
        return MotionFrame(pose: .mix(keys[keys.count - 1].figure, keys[0].figure, p, steps: !top), index: 0, moving: nil)
    }

    var finalFrame: MotionFrame { still(keys.count - 1) }
    func still(_ index: Int) -> MotionFrame { MotionFrame(pose: keys[index].figure, index: index, moving: nil) }
}

struct MotionFrame {
    var pose: FigurePose
    var index: Int
    var moving: Double?        // 0…1 while moving into key `index`
}

/// Where a pose is felt; drawn as a warm glow on the figure.
enum FeelZone: String, Decodable, CaseIterable {
    case quads, hamstrings, calves, glutes, hips, core, chest, shoulders, side, calm
    case innerThigh = "inner_thigh", lowerBack = "lower_back", upperBack = "upper_back"

    var title: String {
        switch self {
        case .quads: "Thighs"
        case .hamstrings: "Hamstrings"
        case .calves: "Calves"
        case .glutes: "Glutes"
        case .hips: "Hips"
        case .core: "Core"
        case .chest: "Chest"
        case .shoulders: "Shoulders"
        case .side: "Side body"
        case .calm: "Whole body"
        case .innerThigh: "Inner thighs"
        case .lowerBack: "Lower back"
        case .upperBack: "Upper back"
        }
    }
}

struct MotionKey: Decodable {
    let cue: String
    let move: Double
    let hold: Double
    let figure: FigurePose

    private enum CodingKeys: String, CodingKey { case cue, move, hold }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        cue = try c.decode(String.self, forKey: .cue)
        move = try c.decode(Double.self, forKey: .move)
        hold = try c.decode(Double.self, forKey: .hold)
        figure = try FigurePose(from: decoder)
    }
}

/// The figure's controls: hips, spine and head angles, and targets for hands and feet.
/// Angles are degrees from "up", clockwise. `n` is the limb near the viewer, `f` the far one.
struct FigurePose: Decodable {
    var p: [Double]            // centre of the hips
    var s: [Double]            // lower and upper spine angles
    var sl: Double             // spine length factor (breath, leaning towards the viewer)
    var h: Double              // head angle
    var yaw: Double            // 1 looks right, 0 at the viewer, -1 left
    var t: [Double]            // how far hips and shoulders face the viewer
    var hn: [Double], hf: [Double]
    var en: Double, ef: Double
    var gn: Double, gf: Double // hand angles
    var an: [Double], af: [Double]
    var kn: Double, kf: Double
    var fn: Double, ff: Double // foot angles
    var fl: Double             // foot length factor
    var arc: [Double]          // how far each hand swings out on the way here, round the shoulder

    static func mix(_ a: FigurePose, _ b: FigurePose, _ time: Double, steps: Bool) -> FigurePose {
        let e = time * time * time * (time * (time * 6 - 15) + 10)
        func v(_ x: Double, _ y: Double) -> Double { x + (y - x) * e }
        func pt(_ x: [Double], _ y: [Double]) -> [Double] { [v(x[0], y[0]), v(x[1], y[1])] }
        func angle(_ x: Double, _ y: Double) -> Double { x + (y - x).remainder(dividingBy: 360) * e }
        // A foot that travels along the floor is lifted a little, like a real step.
        func foot(_ x: [Double], _ y: [Double]) -> [Double] {
            var r = pt(x, y)
            if steps, x[1] < 14, y[1] < 14 { r[1] += min(9, abs(y[0] - x[0]) * 0.16) * sin(.pi * e) }
            return r
        }
        func hand(_ x: [Double], _ y: [Double], _ arc: Double) -> [Double] {
            var r = pt(x, y)
            r[0] += arc * sin(.pi * e)
            return r
        }
        return FigurePose(p: pt(a.p, b.p), s: [angle(a.s[0], b.s[0]), angle(a.s[1], b.s[1])], sl: v(a.sl, b.sl),
                          h: angle(a.h, b.h), yaw: v(a.yaw, b.yaw), t: pt(a.t, b.t),
                          hn: hand(a.hn, b.hn, b.arc[0]), hf: hand(a.hf, b.hf, b.arc[1]), en: v(a.en, b.en), ef: v(a.ef, b.ef),
                          gn: angle(a.gn, b.gn), gf: angle(a.gf, b.gf),
                          an: foot(a.an, b.an), af: foot(a.af, b.af), kn: v(a.kn, b.kn), kf: v(a.kf, b.kf),
                          fn: angle(a.fn, b.fn), ff: angle(a.ff, b.ff), fl: v(a.fl, b.fl), arc: b.arc)
    }
}

/// Solved joint positions, in figure units (y up).
struct Skeleton {
    enum Size {
        static let spine1 = 24.0, spine2 = 26.0, head = 19.0, headRadius = 10.5
        static let upperArm = 28.0, foreArm = 27.0, thigh = 42.0, shin = 41.0
        static let hipWidth = 8.0, shoulderWidth = 15.0, foot = 12.0, hand = 7.0
    }

    struct Limb { var root, joint, end, tip: CGPoint }

    var pelvis, mid, chest, head: CGPoint
    var legN, legF, armN, armF: Limb

    init(_ q: FigurePose) {
        pelvis = CGPoint(x: q.p[0], y: q.p[1])
        mid = pelvis + direction(q.s[0]) * (Size.spine1 * q.sl)
        chest = mid + direction(q.s[1]) * (Size.spine2 * q.sl)
        head = chest + direction(q.h) * Size.head
        let hips = across(q.s[0]) * (Size.hipWidth * q.t[0])
        let shoulders = across(q.s[1]) * (Size.shoulderWidth * q.t[1])

        func leg(_ root: CGPoint, _ a: [Double], _ bend: Double, _ foot: Double) -> Limb {
            let (joint, end) = Self.reach(root, CGPoint(x: a[0], y: a[1]), Size.thigh, Size.shin, bend)
            return Limb(root: root, joint: joint, end: end, tip: end + direction(foot) * (Size.foot * q.fl))
        }
        func arm(_ root: CGPoint, _ a: [Double], _ bend: Double, _ hand: Double) -> Limb {
            let (joint, end) = Self.reach(root, CGPoint(x: a[0], y: a[1]), Size.upperArm, Size.foreArm, bend)
            return Limb(root: root, joint: joint, end: end, tip: end + direction(hand) * Size.hand)
        }
        legN = leg(pelvis + hips, q.an, q.kn, q.fn)
        legF = leg(pelvis - hips, q.af, q.kf, q.ff)
        armN = arm(chest + shoulders, q.hn, q.en, q.gn)
        armF = arm(chest - shoulders, q.hf, q.ef, q.gf)
    }

    /// Two-bone IK: where the knee or elbow goes so the limb reaches `target`.
    private static func reach(_ a: CGPoint, _ target: CGPoint, _ l1: Double, _ l2: Double, _ bend: Double) -> (CGPoint, CGPoint) {
        let v = target - a
        let dist = max(hypot(v.x, v.y), 0.001)
        let u = v * (1 / dist)
        let r = min(max(dist, abs(l1 - l2) + 0.01), l1 + l2)
        // Blend towards the straight split as the bend points at the viewer, so nothing jumps.
        let bent = (l1 * l1 - l2 * l2 + r * r) / (2 * r)
        let straight = r * l1 / (l1 + l2)
        let height = max(l1 * l1 - bent * bent, 0).squareRoot() * bend
        let along = straight + (bent - straight) * min(1, abs(bend))
        return (CGPoint(x: a.x + u.x * along - u.y * height, y: a.y + u.y * along + u.x * height), a + u * r)
    }
}

func direction(_ degrees: Double) -> CGPoint { CGPoint(x: sin(degrees * .pi / 180), y: cos(degrees * .pi / 180)) }
func across(_ degrees: Double) -> CGPoint { CGPoint(x: cos(degrees * .pi / 180), y: -sin(degrees * .pi / 180)) }
func + (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x + b.x, y: a.y + b.y) }
func - (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x - b.x, y: a.y - b.y) }
func * (a: CGPoint, k: Double) -> CGPoint { CGPoint(x: a.x * k, y: a.y * k) }
