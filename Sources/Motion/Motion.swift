import Foundation
import CoreGraphics

/// One key of a movement: the figure travels into it along a sampled curve, then may rest there.
/// Written by `scripts/motion/build_motions.py` into `motions.json`, which the Android app shares.
struct MotionKey: Decodable {
    let cue: String
    let move: Double                 // seconds to get here from the key before
    let hold: Double                 // seconds of rest
    let order: DrawOrder
    let end: [Double]                // the figure once it is here
    let n: Int                       // samples on the way
    let path: [Int: [Double]]        // the numbers that change on the way, with one extra sample at each end

    enum DrawOrder: String, Decodable { case side, front, twist, open }
    private enum CodingKeys: String, CodingKey { case cue, move, hold, order, end, n, path }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        cue = try c.decode(String.self, forKey: .cue)
        move = try c.decode(Double.self, forKey: .move)
        hold = try c.decode(Double.self, forKey: .hold)
        order = try c.decode(DrawOrder.self, forKey: .order)
        end = try c.decode([Double].self, forKey: .end)
        n = try c.decode(Int.self, forKey: .n)
        let columns = try c.decode([String: [Double]].self, forKey: .path)
        path = Dictionary(uniqueKeysWithValues: columns.compactMap { k, v in Int(k).map { ($0, v) } })
    }

    var figure: FigurePose { FigurePose(end) }

    /// The figure on its way here, at `p` from 0 to 1.
    func figure(at p: Double) -> FigurePose {
        guard n > 0, p < 1 else { return figure }
        let x = max(0, p) * Double(n), i = min(Int(x), n - 1), f = x - Double(i)
        var c = end
        for (channel, v) in path {
            // Catmull-Rom through the samples: no corners in the movement.
            let (a, b, d, e) = (v[i], v[i + 1], v[i + 2], v[i + 3])
            c[channel] = b + 0.5 * f * (d - a + f * (2 * a - 5 * b + 4 * d - e + f * (3 * (b - d) + e - a)))
        }
        return FigurePose(c)
    }
}

/// What the figure stands on, and how much of it is in the picture.
struct Stage {
    let box: [Double]                // minX, minY, maxX, maxY in figure units
    let wall: Double?                // x of a wall, when one is used
}

/// One yoga demo: a jointed figure moving through a few key poses.
struct Motion: Decodable, Identifiable {
    let id: String
    let box: [Double]
    let wall: Double?
    let sides: Bool                  // practised on both sides
    let feel: [FeelZone]
    let keys: [MotionKey]

    static let breathTime = 5.0
    /// The way back retraces the way in, a little quicker.
    static let returnSpeed = 1.35

    var stage: Stage { Stage(box: box, wall: wall) }
    /// Seen from above, as lying poses that open sideways are.
    var top: Bool { finalFrame.pose.tilt > 0.5 }

    /// Seconds for the key poses to play once, without the way back.
    var entryTime: Double { keys.reduce(0) { $0 + $1.move + $1.hold } }
    var loopTime: Double { entryTime + keys.reduce(0) { $0 + $1.move } / Self.returnSpeed }

    /// The time at which key `index` is reached.
    func time(ofKey index: Int) -> Double { keys[..<index].reduce(keys[index].move) { $0 + $1.move + $1.hold } }

    /// The figure at `time`. A loop goes back the way it came; otherwise the last pose is held, breathing.
    func frame(at time: Double, loops: Bool = true) -> MotionFrame {
        var t = max(0, time)
        if loops { t = t.truncatingRemainder(dividingBy: loopTime) }
        if !loops || t < entryTime { return MotionFrame.play(keys, at: t, for: loops ? entryTime : .infinity) }
        t = (t - entryTime) * Self.returnSpeed
        for key in keys.reversed() {
            if t < key.move { return MotionFrame(pose: key.figure(at: 1 - t / key.move), index: 0, order: key.order) }
            t -= key.move
        }
        return still(0)
    }

    var finalFrame: MotionFrame { still(keys.count - 1) }
    func still(_ index: Int) -> MotionFrame { MotionFrame(pose: keys[index].figure, index: index, order: keys[index].order) }
}

/// A whole flow as one unbroken movement. Each step starts from where the step before it ended.
struct FlowMotion: Decodable, Identifiable {
    struct Step: Decodable {
        let pose: String
        let other: Bool              // on the other side of the body
        let box: [Double]            // around the finished pose, for its picture
        let keys: [MotionKey]

        /// Seconds to move into the pose.
        var entryTime: Double { keys.reduce(0) { $0 + $1.move } + keys.dropLast().reduce(0) { $0 + $1.hold } }
        var finalFrame: MotionFrame { MotionFrame(pose: keys[keys.count - 1].figure, index: keys.count - 1, order: keys[keys.count - 1].order) }

        /// The figure `time` seconds into a step that lasts `length` seconds.
        func frame(at time: Double, of length: Double) -> MotionFrame { MotionFrame.play(keys, at: max(0, time), for: length) }
    }

    let id: String
    let box: [Double]
    let wall: Double?
    let steps: [Step]

    var stage: Stage { Stage(box: box, wall: wall) }
    /// Ends in the figure it starts with, so a preview can go round without a break.
    var seamless: Bool { zip(steps[0].keys[0].end, steps[steps.count - 1].finalFrame.pose.c).allSatisfy { abs($0 - $1) < 1 } }

    /// The flow without the long holds, for previews.
    static let previewHold = 1.1
    var previewTime: Double { steps.reduce(0) { $0 + $1.entryTime + Self.previewHold } }

    func preview(at time: Double) -> MotionFrame {
        var t = max(0, time).truncatingRemainder(dividingBy: previewTime)
        for step in steps {
            let length = step.entryTime + Self.previewHold
            if t < length { return step.frame(at: t, of: length) }
            t -= length
        }
        return steps[0].finalFrame
    }
}

/// Carries the figure over from where it was when the user jumps to another moment.
struct Glide {
    let from: FigurePose
    let start: Date
    static let seconds = 0.9

    func apply(to frame: MotionFrame, at date: Date) -> MotionFrame {
        let p = date.timeIntervalSince(start) / Self.seconds
        guard p < 1 else { return frame }
        var f = frame
        f.pose = .mix(from, frame.pose, max(0, p))
        f.moving = nil
        return f
    }
}

struct MotionFrame {
    var pose: FigurePose
    var index: Int                   // the key being shown or moved into
    var order: MotionKey.DrawOrder
    var moving: Double?              // 0…1 while moving into key `index`
    var key: MotionKey?              // that key, for the arrow that shows the way

    /// Plays keys once and holds the last one, breathing, until `length`.
    static func play(_ keys: [MotionKey], at time: Double, for length: Double) -> MotionFrame {
        var t = time, start = 0.0
        for (i, key) in keys.enumerated() {
            if t < key.move {
                let p = t / key.move, before = i > 0 ? keys[i - 1].order : key.order
                return MotionFrame(pose: key.figure(at: p), index: i, order: p < 0.5 ? before : key.order, moving: p, key: key)
            }
            t -= key.move
            start += key.move
            let last = i == keys.count - 1
            if t < key.hold || last {
                let rest = last ? length - start : key.hold
                return MotionFrame(pose: key.figure.breathing(t, rest: rest), index: i, order: key.order)
            }
            t -= key.hold
            start += key.hold
        }
        return MotionFrame(pose: keys[0].figure, index: 0, order: keys[0].order)
    }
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

/// The figure's controls, as the row of numbers in motions.json (`CH` in scripts/motion/motion_engine.py).
/// Angles are degrees from "up", clockwise. `n` is the limb near the viewer, `f` the far one.
struct FigurePose {
    static let channels = 28
    var c: [Double]
    init(_ c: [Double]) { self.c = c }

    var p: CGPoint { CGPoint(x: c[0], y: c[1]) }             // centre of the hips
    var s1: Double { c[2] }                                  // lower and upper spine angles
    var s2: Double { c[3] }
    var sl: Double { get { c[4] } set { c[4] = newValue } }  // spine length factor (breath, leaning towards the viewer)
    var h: Double { c[5] }                                   // head angle
    var yaw: Double { c[6] }                                 // 1 looks right, 0 at the viewer, -1 left
    var hipTurn: Double { c[7] }                             // how far hips and shoulders face the viewer
    var chestTurn: Double { c[8] }
    var hn: CGPoint { CGPoint(x: c[9], y: c[10]) }
    var hf: CGPoint { CGPoint(x: c[11], y: c[12]) }
    var en: Double { c[13] }
    var ef: Double { c[14] }
    var gn: Double { c[15] }                                 // hand angles
    var gf: Double { c[16] }
    var an: CGPoint { CGPoint(x: c[17], y: c[18]) }
    var af: CGPoint { CGPoint(x: c[19], y: c[20]) }
    var kn: Double { c[21] }
    var kf: Double { c[22] }
    var fn: Double { c[23] }                                 // foot angles
    var ff: Double { c[24] }
    var fl: Double { c[25] }                                 // foot length factor
    var tilt: Double { c[26] }                               // 0 seen from the side, 1 from above
    var wall: Double { c[27] }                               // how visible the wall is

    /// The chest rises and falls; the breath fades in after arriving and out before leaving.
    func breathing(_ t: Double, rest: Double) -> FigurePose {
        guard rest > 1.5 else { return self }
        let strength = min(1, t / 1.2, max(0, rest - t) / 1.2)
        let breath = sin(t * 2 * .pi / Motion.breathTime) * strength
        var q = self
        q.sl *= 1 + 0.02 * breath
        q.c[5] -= 1.2 * breath * (yaw < 0 ? -1 : 1) * abs(yaw)
        return q
    }

    /// Part of the way from one figure to another, for jumps the user asks for.
    static func mix(_ a: FigurePose, _ b: FigurePose, _ p: Double) -> FigurePose {
        let e = p * p * (3 - 2 * p)
        var c = a.c
        for i in c.indices {
            let d = b.c[i] - a.c[i]
            c[i] += (angles.contains(i) ? d.remainder(dividingBy: 360) : d) * e
        }
        return FigurePose(c)
    }
    private static let angles: Set<Int> = [2, 3, 5, 15, 16, 23, 24]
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
        pelvis = q.p
        mid = pelvis + direction(q.s1) * (Size.spine1 * q.sl)
        chest = mid + direction(q.s2) * (Size.spine2 * q.sl)
        head = chest + direction(q.h) * Size.head
        let hips = across(q.s1) * (Size.hipWidth * q.hipTurn)
        let shoulders = across(q.s2) * (Size.shoulderWidth * q.chestTurn)

        func leg(_ root: CGPoint, _ a: CGPoint, _ bend: Double, _ foot: Double) -> Limb {
            let (joint, end) = Self.reach(root, a, Size.thigh, Size.shin, bend)
            return Limb(root: root, joint: joint, end: end, tip: end + direction(foot) * (Size.foot * q.fl))
        }
        func arm(_ root: CGPoint, _ a: CGPoint, _ bend: Double, _ hand: Double) -> Limb {
            let (joint, end) = Self.reach(root, a, Size.upperArm, Size.foreArm, bend)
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
