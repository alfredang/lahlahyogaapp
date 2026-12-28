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

/// One drawn frame of a demo or a flow.
struct FigureCanvas: View {
    let stage: Stage
    let frame: MotionFrame
    var mirrored = false
    var showsMat = true
    var showsPath = false
    var zones: [FeelZone] = []
    var feel = 0.0
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Canvas { context, size in
            FigureRenderer(stage: stage, palette: scheme == .dark ? .dark : .light, mirrored: mirrored,
                           showsMat: showsMat, showsPath: showsPath, zones: zones, feel: feel)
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
        FigureCanvas(stage: motion.stage, frame: motion.still(key ?? motion.keys.count - 1), mirrored: mirrored, showsMat: showsMat)
    }
}

/// One step of a flow, finished: the same figure, facing the same way, as in the flow itself.
struct StepFigure: View, Equatable {
    let flow: String
    let index: Int
    var showsMat = true

    var body: some View {
        let motion = MotionLibrary.flow(flow), step = motion.steps[index]
        FigureCanvas(stage: Stage(box: step.box, wall: motion.wall), frame: step.finalFrame, showsMat: showsMat)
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
            FigureCanvas(stage: motion.stage, frame: motion.finalFrame, zones: motion.feel, feel: feel ? 1 : 0)
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 60)) { timeline in
                let now = timeline.date.timeIntervalSinceReferenceDate
                FigureCanvas(stage: motion.stage, frame: feel ? motion.finalFrame : motion.frame(at: now + offset),
                             zones: motion.feel, feel: feel ? 0.72 + 0.28 * sin(now * 2.4) : 0)
            }
        }
    }
}

/// Plays a whole flow from start to end as one movement, without the long holds.
struct FlowPreview: View {
    let sequence: YogaSequence
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.now

    var body: some View {
        if reduceMotion {
            StepFigure(flow: sequence.id, index: sequence.steps.count / 2)
        } else {
            let flow = sequence.motion, length = flow.previewTime, seamless = flow.seamless
            TimelineView(.animation(minimumInterval: 1.0 / 60)) { timeline in
                let t = max(0, timeline.date.timeIntervalSince(start)).truncatingRemainder(dividingBy: length)
                FigureCanvas(stage: flow.stage, frame: flow.preview(at: t))
                    .opacity(seamless ? 1 : min(1, min(t, length - t) * 2.5))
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
