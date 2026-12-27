import SwiftUI

/// Guided session: the figure moves into each pose, holds it and breathes with you until the time is up.
struct SessionPlayerView: View {
    let sequence: YogaSequence
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var engine: SessionEngine
    @State private var last = Date.now

    init(sequence: YogaSequence) {
        self.sequence = sequence
        var engine = SessionEngine(sequence)
        engine.advance(by: ScreenshotNav.playerSeconds)
        _engine = State(initialValue: engine)
    }

    private let ticker = Timer.publish(every: 1.0 / 30, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if engine.finished { completion } else { session.readableWidth(720) }
        }
        .onReceive(ticker) { now in
            // After the app was in the background, carry on from where it was instead of jumping ahead.
            engine.advance(by: min(0.5, now.timeIntervalSince(last)))
            last = now
        }
        // The user is on the mat, not touching the phone: keep the demo visible.
        .onAppear { last = .now; UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .onChange(of: engine.finished) { _, done in if done { UIApplication.shared.isIdleTimerDisabled = false } }
    }

    // MARK: Session

    private var session: some View {
        let pose = engine.step.pose, motion = pose.motion
        let frame = reduceMotion ? motion.finalFrame : motion.frame(at: engine.elapsed, loops: false)
        let holding = engine.elapsed > motion.time(ofKey: motion.keys.count - 1)
        return VStack(spacing: 14) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.headline).foregroundStyle(Theme.ink)
                        .frame(width: 44, height: 44)
                        .background(Theme.card, in: Circle())
                }
                .accessibilityLabel("End session")
                HStack(spacing: 4) {
                    ForEach(sequence.steps.indices, id: \.self) { i in
                        GeometryReader { bar in
                            Capsule().fill(Theme.hairline)
                            Capsule().fill(Theme.ember)
                                .frame(width: bar.size.width * (i < engine.stepIndex ? 1 : i == engine.stepIndex ? engine.progress : 0))
                        }
                        .frame(height: 6)
                    }
                }
                .padding(.leading, 6)
                .accessibilityElement()
                .accessibilityLabel("Pose \(engine.stepIndex + 1) of \(sequence.steps.count)")
            }

            VStack(spacing: 10) {
                FigureCanvas(motion: motion, frame: frame, showsPath: true)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .id(engine.stepIndex)
                    .transition(.opacity)
                Text(holding ? breath(engine.elapsed - motion.time(ofKey: motion.keys.count - 1)) : motion.keys[frame.index].cue)
                    .font(.title3.weight(.semibold)).foregroundStyle(Theme.accent)
            }
            .appCard()
            .animation(.easeInOut(duration: 0.4), value: engine.stepIndex)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(pose.steps.joined(separator: " "))

            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(pose.name).font(.title2.bold()).foregroundStyle(Theme.ink)
                        .lineLimit(1).minimumScaleFactor(0.7)
                    Text(formatTime(engine.remaining))
                        .font(.system(size: 48, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(Theme.ink)
                        .accessibilityIdentifier("remaining")
                }
                Spacer(minLength: 0)
                if let next = engine.next {
                    VStack(spacing: 2) {
                        StillFigure(id: next.poseID, showsMat: false).equatable().frame(width: 84, height: 62)
                        Text("Next").font(.caption.weight(.semibold)).foregroundStyle(Theme.mutedInk)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Next: \(next.pose.name)")
                }
            }
            .padding(.horizontal, 4)

            HStack(spacing: 28) {
                control("backward.fill", "Previous pose") { engine.back() }
                Button { engine.running.toggle() } label: {
                    Image(systemName: engine.running ? "pause.fill" : "play.fill")
                        .font(.system(size: 28)).foregroundStyle(Theme.onEmber)
                        .frame(width: 76, height: 76)
                        .background(Theme.ember, in: Circle())
                }
                .accessibilityLabel(engine.running ? "Pause" : "Resume")
                control("forward.fill", "Next pose") { engine.skip() }
            }
        }
        .padding(16)
    }

    /// The figure's chest rises for half a breath and falls for the other half.
    private func breath(_ held: Double) -> String {
        let phase = (held / Motion.breathTime + 0.25).truncatingRemainder(dividingBy: 1)
        return phase < 0.5 ? "Breathe in" : "Breathe out"
    }

    private func control(_ symbol: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 22)).foregroundStyle(Theme.ink)
                .frame(width: 60, height: 60)
                .background(Theme.card, in: Circle())
        }
        .accessibilityLabel(label)
    }

    // MARK: Completion

    private var completion: some View {
        VStack(spacing: 20) {
            Spacer()
            LoopingFigure(motion: MotionLibrary.motion("tree")).frame(height: 300)
            Text("Session complete").font(.title.bold()).foregroundStyle(Theme.ink)
            Text("\(sequence.steps.count) poses · \(sequence.minutes) min").font(.headline).foregroundStyle(Theme.mutedInk)
            Spacer()
            Button("Done") { dismiss() }.buttonStyle(EmberButton()).readableWidth(520)
        }
        .padding(16)
    }
}
