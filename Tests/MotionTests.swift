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

    /// Bones never stretch, at any moment of any demo.
    func testLimbsKeepTheirLength() {
        func length(_ a: CGPoint, _ b: CGPoint) -> Double { hypot(a.x - b.x, a.y - b.y) }
        for motion in MotionLibrary.all {
            for t in stride(from: 0, to: motion.loopTime, by: 0.05) {
                let s = Skeleton(motion.frame(at: t).pose)
                for leg in [s.legN, s.legF] {
                    XCTAssertLessThan(length(leg.root, leg.joint), 42.5, "\(motion.id) at \(t)")
                    XCTAssertLessThan(length(leg.joint, leg.end), 42.5, "\(motion.id) at \(t)")
                }
                for arm in [s.armN, s.armF] {
                    XCTAssertLessThan(length(arm.root, arm.joint), 28.5, "\(motion.id) at \(t)")
                    XCTAssertLessThan(length(arm.joint, arm.end), 28.5, "\(motion.id) at \(t)")
                }
            }
        }
    }

    /// Movement is continuous: nothing jumps between two frames, including where the loop restarts.
    func testNothingJumps() {
        for motion in MotionLibrary.all {
            var last = Skeleton(motion.frame(at: 0).pose)
            for t in stride(from: 0.02, to: motion.loopTime * 1.2, by: 0.02) {
                let now = Skeleton(motion.frame(at: t).pose)
                for (a, b) in [(last.head, now.head), (last.armN.joint, now.armN.joint), (last.legN.joint, now.legN.joint),
                               (last.armF.joint, now.armF.joint), (last.legF.joint, now.legF.joint)] {
                    XCTAssertLessThan(hypot(a.x - b.x, a.y - b.y), 9, "\(motion.id) jumps at \(t)")
                }
                last = now
            }
        }
    }

    func testStepTimes() {
        let motion = MotionLibrary.motion("tree")
        for i in motion.keys.indices { XCTAssertEqual(motion.frame(at: motion.time(ofKey: i) + 0.01).index, i) }
        XCTAssertEqual(motion.frame(at: 500, loops: false).index, motion.keys.count - 1, "a held pose stays")
    }
}

final class SessionTests: XCTestCase {
    private let flow = YogaLibrary.sequences[0]

    func testRunsThroughEveryPoseInTime() {
        var e = SessionEngine(flow)
        e.advance(by: 19); XCTAssertEqual(e.stepIndex, 0); XCTAssertEqual(e.remaining, 1)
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
}
