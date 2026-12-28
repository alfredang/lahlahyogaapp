import XCTest
@testable import LahLahYoga

final class MotionTests: XCTestCase {
    func testEveryPoseHasItsOwnDemo() {
        for pose in YogaLibrary.poses {
            XCTAssertTrue(MotionLibrary.has(pose.id), "\(pose.id) has no demo")
            XCTAssertGreaterThanOrEqual(pose.motion.keys.count, 2)
            XCTAssertFalse(pose.motion.feel.isEmpty)
        }
        XCTAssertEqual(MotionLibrary.all.count, YogaLibrary.poses.count)
    }

    func testFlowsUseKnownPoses() {
        let ids = Set(YogaLibrary.poses.map(\.id))
        for flow in YogaLibrary.sequences { for step in flow.steps { XCTAssertTrue(ids.contains(step.poseID), step.poseID) } }
        for stance in Stance.allCases { XCTAssertTrue(ids.contains(stance.examplePose)) }
    }

    /// The flow on screen is the flow in the list: same poses, same sides, and time to hold every one.
    func testFlowsMatchTheirMovement() {
        XCTAssertEqual(MotionLibrary.flows.map(\.id), YogaLibrary.sequences.map(\.id))
        for flow in YogaLibrary.sequences {
            XCTAssertEqual(flow.motion.steps.map(\.pose), flow.steps.map(\.poseID), flow.id)
            XCTAssertEqual(flow.motion.steps.map(\.other), flow.steps.map(\.otherSide), flow.id)
            for (i, step) in flow.steps.enumerated() {
                XCTAssertGreaterThan(Double(step.seconds), flow.motion.steps[i].entryTime + 3, "\(flow.id) step \(i) has no time to hold")
            }
            XCTAssertTrue((3...6).contains(flow.minutes), "the store says flows take 3 to 6 minutes")
        }
    }

    /// Bones never stretch, at any moment of any demo or flow.
    func testLimbsKeepTheirLength() {
        func length(_ a: CGPoint, _ b: CGPoint) -> Double { hypot(a.x - b.x, a.y - b.y) }
        func check(_ name: String, _ duration: Double, _ frame: (Double) -> MotionFrame) {
            for t in stride(from: 0, to: duration, by: 0.05) {
                let s = Skeleton(frame(t).pose)
                for leg in [s.legN, s.legF] {
                    XCTAssertLessThan(length(leg.root, leg.joint), 42.5, "\(name) at \(t)")
                    XCTAssertLessThan(length(leg.joint, leg.end), 42.5, "\(name) at \(t)")
                }
                for arm in [s.armN, s.armF] {
                    XCTAssertLessThan(length(arm.root, arm.joint), 28.5, "\(name) at \(t)")
                    XCTAssertLessThan(length(arm.joint, arm.end), 28.5, "\(name) at \(t)")
                }
            }
        }
        for m in MotionLibrary.all { check(m.id, m.loopTime) { m.frame(at: $0) } }
        for f in MotionLibrary.flows { check(f.id, f.previewTime) { f.preview(at: $0) } }
    }

    /// The largest distance a joint moves between two figures. A cut may rename the near and far limbs, so pairs are
    /// compared both ways round.
    private func step(_ a: Skeleton, _ b: Skeleton) -> Double {
        func d(_ p: CGPoint, _ q: CGPoint) -> Double { hypot(p.x - q.x, p.y - q.y) }
        func limb(_ p: Skeleton.Limb, _ q: Skeleton.Limb) -> Double { max(d(p.joint, q.joint), d(p.end, q.end)) }
        return max(d(a.head, b.head), d(a.pelvis, b.pelvis),
                   min(max(limb(a.legN, b.legN), limb(a.legF, b.legF)), max(limb(a.legN, b.legF), limb(a.legF, b.legN))),
                   min(max(limb(a.armN, b.armN), limb(a.armF, b.armF)), max(limb(a.armN, b.armF), limb(a.armF, b.armN))))
    }

    /// Movement is continuous: nothing jumps between two frames, including where the loop restarts.
    func testNothingJumps() {
        for motion in MotionLibrary.all {
            var last = Skeleton(motion.frame(at: 0).pose)
            for t in stride(from: 0.02, to: motion.loopTime * 1.2, by: 0.02) {
                let now = Skeleton(motion.frame(at: t).pose)
                XCTAssertLessThan(step(last, now), 7, "\(motion.id) jumps at \(t)")
                last = now
            }
        }
    }

    /// A session is one unbroken movement from the first pose to the last, across every change of step.
    func testFlowsNeverBreak() {
        for flow in YogaLibrary.sequences {
            var engine = SessionEngine(flow)
            var last = Skeleton(engine.frame.pose)
            while !engine.finished {
                engine.advance(by: 0.02)
                let now = Skeleton(engine.frame.pose)
                XCTAssertLessThan(step(last, now), 7, "\(flow.id) jumps in step \(engine.stepIndex) at \(engine.elapsed)")
                last = now
            }
        }
    }

    func testStepTimes() {
        let motion = MotionLibrary.motion("tree")
        for i in motion.keys.indices { XCTAssertEqual(motion.frame(at: max(0, motion.time(ofKey: i) - 0.001)).index, i) }
        XCTAssertEqual(motion.frame(at: 500, loops: false).index, motion.keys.count - 1, "a held pose stays")
    }
}

final class SessionTests: XCTestCase {
    private let flow = YogaLibrary.sequences[0]

    func testRunsThroughEveryPoseInTime() {
        var e = SessionEngine(flow)
        e.advance(by: 14); XCTAssertEqual(e.stepIndex, 0); XCTAssertEqual(e.remaining, 1)
        e.advance(by: 1.5); XCTAssertEqual(e.stepIndex, 1); XCTAssertEqual(e.elapsed, 0.5, accuracy: 0.001)
        e.advance(by: Double(flow.totalSeconds)); XCTAssertTrue(e.finished)
    }

    func testPauseSkipAndBack() {
        var e = SessionEngine(flow)
        e.running = false; e.advance(by: 10); XCTAssertEqual(e.elapsed, 0)
        e.running = true; e.skip(); XCTAssertEqual(e.stepIndex, 1)
        e.advance(by: 5); e.back(); XCTAssertEqual(e.stepIndex, 1, "first press restarts the pose"); XCTAssertEqual(e.elapsed, 0)
        e.back(); XCTAssertEqual(e.stepIndex, 0)
        e.back(); XCTAssertEqual(e.stepIndex, 0)
        for _ in flow.steps { e.skip() }
        XCTAssertTrue(e.finished); XCTAssertEqual(e.stepIndex, flow.steps.count - 1)
    }

    func testDrawingBetweenTicks() {
        var e = SessionEngine(flow)
        e.advance(by: 14.95)
        XCTAssertEqual(e.shifted(by: 0.1).stepIndex, 1); XCTAssertEqual(e.shifted(by: -0.05).elapsed, 14.9, accuracy: 0.001)
        e.running = false
        XCTAssertEqual(e.shifted(by: 0.1).elapsed, 14.95, accuracy: 0.001)
    }

    func testJumpsGlide() {
        let a = flow.motion.steps[0].finalFrame, b = flow.motion.steps[7].finalFrame, now = Date.now
        let glide = Glide(from: a.pose, start: now)
        XCTAssertEqual(glide.apply(to: b, at: now).pose.c, a.pose.c)
        XCTAssertEqual(glide.apply(to: b, at: now + 1).pose.c, b.pose.c)
    }
}
