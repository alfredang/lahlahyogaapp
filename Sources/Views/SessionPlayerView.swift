import SwiftUI

/// Guided session: the figure moves into each pose, holds it and breathes with you until the time is up.
struct SessionPlayerView: View {
    let sequence: YogaSequence
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var engine: SessionEngine
    @State private var last = Date.now
    @State private var glide: Glide?

    init(sequence: YogaSequence) {
        self.sequence = sequence
        var engine = SessionEngine(sequence)
        engine.advance(by: ScreenshotNav.playerSeconds)
        _engine = State(initialValue: engine)
    }

    /// Moves the countdown on. The figure is drawn at the full rate of the screen, between these ticks.
    private let ticker = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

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
        VStack(spacing: 14) {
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

            TimelineView(.animation(paused: reduceMotion || !engine.running)) { timeline in
                let now = engine.shifted(by: min(0.5, timeline.date.timeIntervalSince(last)))
                VStack(spacing: 10) {
                    FigureCanvas(stage: sequence.motion.stage, frame: figure(now, at: timeline.date), showsPath: true)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    Text(now.held > 0 || reduceMotion ? breath(max(0, now.held)) : now.flowStep.keys[now.frame.index].cue)
                        .font(.title3.weight(.semibold)).foregroundStyle(Theme.accent)
                }
            }
            .appCard()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(engine.step.pose.steps.joined(separator: " "))

            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(engine.step.title).font(.title2.bold()).foregroundStyle(Theme.ink)
                        .lineLimit(1).minimumScaleFactor(0.6)
                    Text(formatTime(engine.remaining))
                        .font(.system(size: 48, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(Theme.ink)
                        .accessibilityIdentifier("remaining")
                }
                Spacer(minLength: 0)
                if let next = engine.next {
                    VStack(spacing: 2) {
                        StepFigure(flow: sequence.id, index: engine.stepIndex + 1, showsMat: false).equatable().frame(width: 84, height: 62)
                        Text("Next").font(.caption.weight(.semibold)).foregroundStyle(Theme.mutedInk)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Next: \(next.title)")
                }
            }
            .padding(.horizontal, 4)

            HStack(spacing: 28) {
                control("backward.fill", "Previous pose") { jump { $0.back() } }
                Button { last = .now; engine.running.toggle() } label: {
                    Image(systemName: engine.running ? "pause.fill" : "play.fill")
                        .font(.system(size: 28)).foregroundStyle(Theme.onEmber)
                        .frame(width: 76, height: 76)
                        .background(Theme.ember, in: Circle())
                }
                .accessibilityLabel(engine.running ? "Pause" : "Resume")
                control("forward.fill", "Next pose") { jump { $0.skip() } }
            }
        }
        .padding(16)
    }

    private func figure(_ now: SessionEngine, at date: Date) -> MotionFrame {
        if reduceMotion { return now.flowStep.finalFrame }
        return glide?.apply(to: now.frame, at: date) ?? now.frame
    }

    /// Next and Previous move the figure over from where it is, and carry on playing.
    private func jump(_ change: (inout SessionEngine) -> Void) {
        let date = Date.now
        glide = Glide(from: figure(engine.shifted(by: min(0.5, date.timeIntervalSince(last))), at: date).pose, start: date)
        change(&engine)
        engine.running = true
        last = date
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
