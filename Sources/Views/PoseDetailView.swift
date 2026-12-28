import SwiftUI

/// A pose, shown rather than described: a large demo, its steps as pictures, and where it is felt.
struct PoseDetailView: View {
    let pose: Pose
    @State private var clock = DemoClock()
    @State private var mirrored = false
    @State private var glide: Glide?
    @Environment(\.horizontalSizeClass) private var width
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var motion: Motion { pose.motion }

    var body: some View {
        GeometryReader { screen in
            ScrollView {
                Group {
                    if width != .regular {
                        VStack(spacing: 14) { stage(height: 380); steps; feel }
                    } else if screen.size.width > screen.size.height {
                        HStack(alignment: .top, spacing: 16) {
                            stage(height: max(360, screen.size.height - 240))
                            VStack(spacing: 16) { steps; feel }.frame(width: 340)
                        }
                    } else {
                        VStack(spacing: 16) { stage(height: max(380, screen.size.height - 700)); steps; feel }
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity)
            }
        }
        .background(Theme.background)
        .navigationTitle(pose.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.background, for: .navigationBar)
        .task(id: glide?.start) {
            guard glide != nil, (try? await Task.sleep(for: .seconds(Glide.seconds + 0.1))) != nil else { return }
            glide = nil
        }
        .onAppear {
            guard reduceMotion else { return }
            clock.pause()
            clock.seek(to: motion.time(ofKey: motion.keys.count - 1))
        }
    }

    // MARK: Demo

    private func stage(height: CGFloat) -> some View {
        VStack(spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(pose.sanskrit).font(.subheadline).italic().foregroundStyle(Theme.mutedInk)
                Spacer()
                Label("\(pose.defaultHold) s", systemImage: "timer")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                    .accessibilityLabel("Hold for \(pose.defaultHold) seconds")
                DifficultyPips(difficulty: pose.difficulty)
            }
            TimelineView(.animation(paused: !clock.playing && glide == nil)) { timeline in
                let frame = figure(at: timeline.date)
                VStack(spacing: 8) {
                    FigureCanvas(stage: motion.stage, frame: frame, mirrored: mirrored, showsPath: true)
                        .frame(maxWidth: .infinity)
                        .frame(height: height)
                    Text(motion.keys[frame.index].cue)
                        .font(.title2.bold()).foregroundStyle(Theme.ink)
                        .contentTransition(.opacity)
                        .animation(.easeInOut(duration: 0.25), value: frame.index)
                }
            }
            .accessibilityElement()
            .accessibilityLabel("Animated demo of \(pose.name). " + pose.steps.joined(separator: " "))
            .accessibilityIdentifier("demo")
            controls
        }
        .frame(maxWidth: .infinity)
        .appCard()
    }

    private func figure(at date: Date) -> MotionFrame {
        let frame = motion.frame(at: clock.time(at: date))
        return glide?.apply(to: frame, at: date) ?? frame
    }

    /// Moves the figure to one of its steps and stops there to be looked at.
    private func show(step i: Int) {
        let from = figure(at: .now).pose
        clock.pause()
        clock.seek(to: motion.time(ofKey: i) - (i > 0 ? 0.001 : 0))      // still in this step, not yet on the way to the next
        glide = reduceMotion ? nil : Glide(from: from, start: .now)
    }

    private var controls: some View {
        HStack(spacing: 26) {
            RoundControl(symbol: "tortoise.fill", label: "Slow motion", on: clock.speed < 1) { clock.toggleSlow() }
            Button { clock.toggle() } label: {
                Image(systemName: clock.playing ? "pause.fill" : "play.fill")
                    .font(.title2).foregroundStyle(Theme.onEmber)
                    .frame(width: 64, height: 64)
                    .background(Theme.ember, in: Circle())
            }
            .accessibilityLabel(clock.playing ? "Pause demo" : "Play demo")
            if motion.sides {
                RoundControl(symbol: "arrow.left.arrow.right", label: "Other side", on: mirrored) { mirrored.toggle() }
            } else {
                RoundControl(symbol: "arrow.counterclockwise", label: "Start again", on: false) {
                    clock.seek(to: 0)
                    clock.play()
                }
            }
        }
    }

    // MARK: Steps as pictures

    private var steps: some View {
        TimelineView(.periodic(from: .now, by: 0.15)) { timeline in
            let current = motion.frame(at: clock.time(at: timeline.date)).index
            HStack(alignment: .top, spacing: 8) {
                ForEach(motion.keys.indices, id: \.self) { i in
                    Button { show(step: i) } label: {
                        VStack(spacing: 6) {
                            StillFigure(id: pose.id, key: i, mirrored: mirrored)
                                .equatable()
                                .frame(height: width == .regular ? 120 : 84)
                                .padding(6)
                                .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(i == current ? Theme.ember : Theme.hairline, lineWidth: i == current ? 2.5 : 1))
                            Text(motion.keys[i].cue)
                                .font(.caption.weight(i == current ? .bold : .medium))
                                .foregroundStyle(i == current ? Theme.accent : Theme.ink)
                                .multilineTextAlignment(.center)
                                .lineLimit(2, reservesSpace: true)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Step \(i + 1): \(motion.keys[i].cue)")
                    .accessibilityIdentifier("step-\(i)")
                }
            }
        }
    }

    // MARK: Where it is felt

    private var feel: some View {
        HStack(spacing: 14) {
            LoopingFigure(motion: motion, feel: true)
                .frame(maxWidth: .infinity)
                .frame(height: width == .regular ? 200 : 170)
            VStack(alignment: .leading, spacing: 8) {
                Text("Feel it here").font(.headline).foregroundStyle(Theme.ink)
                ForEach(motion.feel, id: \.self) { zone in
                    HStack(spacing: 8) {
                        Circle().fill(Color(hex: 0xFFC53D)).frame(width: 10, height: 10)
                        Text(zone.title).font(.subheadline).foregroundStyle(Theme.ink)
                    }
                }
            }
            .frame(width: 130, alignment: .leading)
        }
        .appCard()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Feel it in: " + motion.feel.map(\.title).joined(separator: ", ")
                            + ". Benefits: " + pose.benefits.joined(separator: ", "))
    }
}

struct RoundControl: View {
    let symbol: String
    let label: String
    let on: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(on ? Theme.accent : Theme.ink)
                .frame(width: 50, height: 50)
                .background(on ? Theme.selected : Theme.background, in: Circle())
        }
        .accessibilityLabel(label)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
