import SwiftUI
import Observation

/// Playback position of a demo: play, pause, slow motion and jumping to a step.
@Observable
final class DemoClock {
    private(set) var playing = true
    private(set) var speed = 1.0
    private var base = 0.0
    private var since = Date.now

    func time(at date: Date) -> Double { playing ? base + max(0, date.timeIntervalSince(since)) * speed : base }

    func toggle() { playing ? pause() : play() }
    func play() { hold(); playing = true }
    func pause() { hold(); playing = false }
    func toggleSlow() { hold(); speed = speed == 1 ? 0.5 : 1 }
    func seek(to time: Double) { base = time; since = .now }

    private func hold() { base = time(at: .now); since = .now }
}

/// One drawn frame of a demo.
struct FigureCanvas: View {
    let motion: Motion
    let frame: MotionFrame
    var mirrored = false
    var showsMat = true
    var showsPath = false
    var feel = 0.0
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Canvas { context, size in
            FigureRenderer(motion: motion, palette: scheme == .dark ? .dark : .light, mirrored: mirrored,
                           showsMat: showsMat, showsPath: showsPath, feel: feel)
                .draw(frame, in: context, size: size)
        }
        .accessibilityHidden(true)
    }
}

/// The finished pose, drawn once: thumbnails and filter pictures.
struct StillFigure: View, Equatable {
    let id: String
    var key: Int?
    var mirrored = false
    var showsMat = true

    var body: some View {
        let motion = MotionLibrary.motion(id)
        FigureCanvas(motion: motion, frame: motion.still(key ?? motion.keys.count - 1), mirrored: mirrored, showsMat: showsMat)
    }
}

/// A demo that plays by itself, for cards. With Reduce Motion it shows the finished pose.
struct LoopingFigure: View {
    let motion: Motion
    /// Seconds added to the shared time, so neighbouring cards are not in step.
    var offset = 0.0
    var feel = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if reduceMotion {
            FigureCanvas(motion: motion, frame: motion.finalFrame, feel: feel ? 1 : 0)
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
                let now = timeline.date.timeIntervalSinceReferenceDate
                FigureCanvas(motion: motion, frame: feel ? motion.finalFrame : motion.frame(at: now + offset),
                             feel: feel ? 0.72 + 0.28 * sin(now * 2.4) : 0)
            }
        }
    }
}

/// Plays a whole flow in miniature: each pose moves into place, then gives way to the next.
struct FlowPreview: View {
    let sequence: YogaSequence
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let beat = 2.4

    var body: some View {
        if reduceMotion {
            StillFigure(id: sequence.steps[sequence.steps.count / 2].poseID)
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
                let now = timeline.date.timeIntervalSinceReferenceDate
                let index = Int(now / beat) % sequence.steps.count
                let local = now.truncatingRemainder(dividingBy: beat)
                let motion = sequence.steps[index].pose.motion
                let last = motion.keys.count - 1
                FigureCanvas(motion: motion, frame: motion.frame(at: motion.time(ofKey: last) - motion.keys[last].move + local, loops: false))
                    .opacity(min(1, min(local, beat - local) * 6))
            }
        }
    }
}

/// Difficulty as one to three filled dots.
struct DifficultyPips: View {
    let difficulty: Difficulty

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<3) { i in
                Circle()
                    .fill(i < difficulty.pips ? Theme.ember : Theme.hairline)
                    .frame(width: 7, height: 7)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(difficulty.rawValue)
    }
}
