// Google Play feature graphic (1024 x 500), drawn with the app's own figures. See feature.sh.
import SwiftUI
import AppKit

@main
struct Feature {
    @MainActor static func main() {
        let all = try! JSONDecoder().decode([Motion].self, from: Data(contentsOf: URL(fileURLWithPath: "Resources/motions.json")))
        func figure(_ id: String, _ w: Double, _ h: Double) -> some View {
            let m = all.first { $0.id == id }!
            return Canvas { ctx, size in
                FigureRenderer(motion: m, palette: .light, showsPath: false, feel: 0).draw(m.finalFrame, in: ctx, size: size)
            }.frame(width: w, height: h)
        }
        let view = HStack(spacing: 24) {
            VStack(alignment: .leading, spacing: 14) {
                Text("LahLah Yoga").font(.system(size: 66, weight: .heavy)).tracking(-1.5).foregroundStyle(Color(hex: 0x1C1B19))
                Text("Watch the pose, then move with it").font(.system(size: 25, weight: .bold)).foregroundStyle(Color(hex: 0xB24A18))
            }
            .fixedSize()
            ZStack {
                RoundedRectangle(cornerRadius: 36, style: .continuous).fill(.white)
                    .overlay(RoundedRectangle(cornerRadius: 36, style: .continuous).stroke(Color(hex: 0xE4E0D6), lineWidth: 2))
                HStack(alignment: .bottom, spacing: 0) { figure("tree", 150, 330).offset(y: 18); figure("warrior2", 300, 300) }
            }
            .frame(width: 480, height: 390)
        }
        .frame(width: 1024, height: 500)
        .background(Color(hex: 0xF3F1EB))
        let r = ImageRenderer(content: view); r.scale = 1; r.isOpaque = true
        try! NSBitmapImageRep(cgImage: r.cgImage!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
    }
}
