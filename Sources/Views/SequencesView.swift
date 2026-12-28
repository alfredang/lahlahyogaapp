import SwiftUI

struct SequencesView: View {
    @State private var path = NavigationPath()
    @Environment(\.horizontalSizeClass) private var width

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 14) {
                    BrandHeader()
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: width == .regular ? 440 : 320), spacing: 12)], spacing: 12) {
                        ForEach(YogaLibrary.sequences) { seq in
                            NavigationLink(value: seq) { SequenceCard(sequence: seq) }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("flow-\(seq.id)")
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.top, 8)
                .padding(.bottom, 20)
            }
            .background(Theme.background)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: YogaSequence.self) { SequenceDetailView(sequence: $0) }
        }
        .onAppear {
            if path.isEmpty, let s = ScreenshotNav.sequence { path.append(s) }
        }
    }
}

private struct SequenceCard: View {
    let sequence: YogaSequence
    @Environment(\.horizontalSizeClass) private var width

    var body: some View {
        HStack(spacing: 14) {
            FlowPreview(sequence: sequence)
                .frame(width: width == .regular ? 220 : 132, height: width == .regular ? 230 : 116)
            VStack(alignment: .leading, spacing: 8) {
                Text(sequence.name).font(.headline).foregroundStyle(Theme.ink)
                HStack(spacing: 12) {
                    Label("\(sequence.minutes) min", systemImage: "timer")
                    DifficultyPips(difficulty: sequence.level)
                }
                .font(.subheadline.weight(.medium)).foregroundStyle(Theme.mutedInk)
                .fixedSize()
            }
            Spacer(minLength: 0)
            Image(systemName: "play.fill")
                .foregroundStyle(Theme.onEmber)
                .frame(width: 44, height: 44)
                .background(Theme.ember, in: Circle())
        }
        .appCard(padding: 12)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(sequence.name), \(sequence.subtitle), \(sequence.minutes) minutes, \(sequence.level.rawValue)")
    }
}

/// The flow as a picture board: every pose in order, with its time.
struct SequenceDetailView: View {
    let sequence: YogaSequence
    @State private var showPlayer = false
    @Environment(\.horizontalSizeClass) private var width

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(spacing: 10) {
                    FlowPreview(sequence: sequence).frame(height: width == .regular ? 400 : 230)
                    HStack(spacing: 14) {
                        Label("\(sequence.minutes) min", systemImage: "timer")
                        Text("\(sequence.steps.count) poses")
                        DifficultyPips(difficulty: sequence.level)
                    }
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                }
                .frame(maxWidth: .infinity)
                .appCard()

                LazyVGrid(columns: [GridItem(.adaptive(minimum: width == .regular ? 170 : 100, maximum: 220), spacing: 10)], spacing: 10) {
                    ForEach(Array(sequence.steps.enumerated()), id: \.offset) { i, step in
                        VStack(spacing: 6) {
                            StepFigure(flow: sequence.id, index: i).equatable().frame(height: width == .regular ? 140 : 82)
                            Text(step.title)
                                .font(.caption.weight(.semibold)).foregroundStyle(Theme.ink)
                                .multilineTextAlignment(.center)
                                .lineLimit(2, reservesSpace: true)
                            Text(formatTime(step.seconds))
                                .font(.caption.weight(.bold).monospacedDigit()).foregroundStyle(Theme.accent)
                        }
                        .frame(maxWidth: .infinity)
                        .appCard(padding: 10)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(i + 1). \(step.title), \(step.seconds) seconds")
                    }
                }
            }
            .padding(16)
            .readableWidth(820)
        }
        .background(Theme.background)
        .navigationTitle(sequence.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.background, for: .navigationBar)
        .safeAreaInset(edge: .bottom) {
            Button { showPlayer = true } label: { Label("Start", systemImage: "play.fill") }
                .buttonStyle(EmberButton())
                .accessibilityIdentifier("start-session")
                .readableWidth(520)
                .padding(.horizontal, 16).padding(.vertical, 8)
                .background(Theme.background)
        }
        .fullScreenCover(isPresented: $showPlayer) { SessionPlayerView(sequence: sequence) }
        .onAppear { if ScreenshotNav.openPlayer { showPlayer = true } }
    }
}

func formatTime(_ seconds: Int) -> String {
    seconds >= 60 ? String(format: "%d:%02d", seconds / 60, seconds % 60) : "\(seconds)s"
}
