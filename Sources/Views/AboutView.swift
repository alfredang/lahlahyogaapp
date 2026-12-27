import SwiftUI

struct AboutView: View {
    @AppStorage(Appearance.storageKey) private var appearance = Appearance.light

    private var version: String {
        let info = Bundle.main.infoDictionary
        return "\(info?["CFBundleShortVersionString"] as? String ?? "") (\(info?["CFBundleVersion"] as? String ?? ""))"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                BrandHeader().padding(.horizontal, -16)

                VStack(spacing: 10) {
                    LoopingFigure(motion: MotionLibrary.motion("warrior2")).frame(height: 190)
                    Text("Watch the pose, then move with it.").font(.headline).foregroundStyle(Theme.ink)
                }
                .frame(maxWidth: .infinity)
                .appCard()

                VStack(alignment: .leading, spacing: 10) {
                    Text("Theme").font(.headline).foregroundStyle(Theme.ink)
                    Picker("Theme", selection: $appearance) {
                        ForEach(Appearance.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .appCard()

                VStack(alignment: .leading, spacing: 6) {
                    Label("Practise safely", systemImage: "heart.fill").font(.headline).foregroundStyle(Theme.ink)
                    Text("LahLah Yoga is for general wellness and education. Move within your limits and never force a pose. See a healthcare professional first if you have an injury or a medical condition.")
                        .font(.footnote).foregroundStyle(Theme.mutedInk)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .appCard()

                VStack(spacing: 0) {
                    row("Tertiary Infotech Academy Pte Ltd", "globe", "https://www.tertiaryinfotech.com")
                    Divider()
                    row("Privacy Policy", "hand.raised.fill", "https://www.tertiaryinfotech.com/privacy")
                    Divider()
                    row("Terms of Use", "doc.text.fill", "https://www.tertiaryinfotech.com/terms")
                    Divider()
                    HStack {
                        Text("Version").foregroundStyle(Theme.ink)
                        Spacer()
                        Text(version).foregroundStyle(Theme.mutedInk)
                    }
                    .padding(.vertical, 13)
                }
                .font(.subheadline)
                .padding(.vertical, -10)
                .appCard()
            }
            .padding(.horizontal, 16)
            .padding(.top, 8).padding(.bottom, 20)
            .readableWidth()
        }
        .background(Theme.background)
    }

    private func row(_ title: String, _ symbol: String, _ url: String) -> some View {
        Link(destination: URL(string: url)!) {
            HStack {
                Label(title, systemImage: symbol).foregroundStyle(Theme.accent)
                Spacer()
                Image(systemName: "arrow.up.right").font(.caption).foregroundStyle(Theme.mutedInk)
            }
            .padding(.vertical, 13)
            .contentShape(Rectangle())
        }
    }
}
