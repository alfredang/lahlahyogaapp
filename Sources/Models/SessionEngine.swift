import Foundation

/// The state of a guided session. Time is added from outside, so it can be tested without waiting.
struct SessionEngine {
    let sequence: YogaSequence
    private(set) var stepIndex = 0
    private(set) var elapsed = 0.0       // seconds into the current pose
    private(set) var finished = false
    var running = true

    init(_ sequence: YogaSequence) { self.sequence = sequence }

    var step: SequenceStep { sequence.steps[stepIndex] }
    var next: SequenceStep? { stepIndex + 1 < sequence.steps.count ? sequence.steps[stepIndex + 1] : nil }
    var remaining: Int { max(0, Int((Double(step.seconds) - elapsed).rounded(.up))) }
    var progress: Double { min(1, elapsed / Double(step.seconds)) }

    mutating func advance(by seconds: Double) {
        guard running, !finished, seconds > 0 else { return }
        elapsed += seconds
        while !finished, elapsed >= Double(step.seconds) {
            let extra = elapsed - Double(step.seconds)
            skip()
            if !finished { elapsed = extra }
        }
    }

    mutating func skip() {
        guard !finished else { return }
        if stepIndex + 1 < sequence.steps.count {
            stepIndex += 1
            elapsed = 0
        } else {
            elapsed = Double(step.seconds)
            finished = true
        }
    }

    /// Back to the start of this pose, or to the pose before when it has only just begun.
    mutating func back() {
        if elapsed < 3, stepIndex > 0 { stepIndex -= 1 }
        elapsed = 0
    }
}
