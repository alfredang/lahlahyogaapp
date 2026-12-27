import SwiftUI

struct PosesView: View {
    @State private var query = ""
    @State private var stance: Stance?
    @State private var path = NavigationPath()

    private var filtered: [Pose] {
        YogaLibrary.poses.filter { pose in
            (stance == nil || pose.stance == stance)
            && (query.isEmpty
                || pose.name.localizedCaseInsensitiveContains(query)
                || pose.sanskrit.localizedCaseInsensitiveContains(query))
        }
    }

    private let columns = [GridItem(.adaptive(minimum: 160, maximum: 260), spacing: 12)]

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    BrandHeader()
                    search
                    filters
                    if filtered.isEmpty {
                        VStack(spacing: 8) {
                            StillFigure(id: "child").frame(height: 120)
                            Text("No pose found").font(.headline).foregroundStyle(Theme.ink)
                            Button("Show all poses") { query = ""; stance = nil }.foregroundStyle(Theme.accent)
                        }
                        .frame(maxWidth: .infinity).padding(.top, 30)
                    }
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(Array(filtered.enumerated()), id: \.element.id) { i, pose in
                            NavigationLink(value: pose) { PoseCard(pose: pose, offset: Double(i) * 2.7) }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("pose-\(pose.id)")
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 20)
                }
                .padding(.top, 8)
            }
            .background(Theme.background)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Pose.self) { PoseDetailView(pose: $0) }
        }
        .onAppear {
            if path.isEmpty, let p = ScreenshotNav.pose { path.append(p) }
        }
    }

    private var search: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(Theme.mutedInk)
            TextField("Search poses", text: $query)
                .foregroundStyle(Theme.ink)
                .autocorrectionDisabled()
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.mutedInk)
                }
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 11)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.hairline, lineWidth: 1))
        .padding(.horizontal, 16)
    }

    /// Groups of poses, chosen by picture.
    private var filters: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                FilterFigure(title: "All", poseID: "seated_twist", selected: stance == nil) { stance = nil }
                ForEach(Stance.allCases) { item in
                    FilterFigure(title: item.rawValue, poseID: item.examplePose, selected: stance == item) {
                        stance = stance == item ? nil : item
                    }
                }
            }
            .padding(.horizontal, 12)
        }
    }
}

private struct FilterFigure: View {
    let title: String
    let poseID: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                StillFigure(id: poseID, showsMat: false).equatable().frame(width: 58, height: 46)
                Text(title)
                    .font(.caption.weight(selected ? .bold : .medium))
                    .foregroundStyle(selected ? Theme.accent : Theme.ink)
                Capsule().fill(selected ? Theme.ember : .clear).frame(width: 26, height: 3)
            }
            .frame(minWidth: 74)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct PoseCard: View {
    let pose: Pose
    let offset: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            LoopingFigure(motion: pose.motion, offset: offset)
                .frame(height: 138)
                .frame(maxWidth: .infinity)
            HStack(spacing: 6) {
                Text(pose.name)
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                    .lineLimit(1).minimumScaleFactor(0.75)
                Spacer(minLength: 0)
                DifficultyPips(difficulty: pose.difficulty)
            }
        }
        .appCard(padding: 12)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(pose.name), \(pose.difficulty.rawValue)")
    }
}
