// Renders demos with the app's own renderer, to check the drawing without a simulator.
//   scripts/motion/sheet.sh out.png              every pose, one row per demo, one column per key pose
//   scripts/motion/sheet.sh out.png tree eagle   only these, larger, with in-between frames
import SwiftUI
import AppKit

@main
struct Sheet {
    @MainActor static func main() {
        let args = Array(CommandLine.arguments.dropFirst())
        let all = try! JSONDecoder().decode([Motion].self, from: Data(contentsOf: URL(fileURLWithPath: "Resources/motions.json")))
        let dark = args.contains("--dark"), feel = args.contains("--feel")
        let ids = args.dropFirst().filter { !$0.hasPrefix("--") }
        let palette: FigurePalette = dark ? .dark : .light
        func cell(_ m: Motion, _ f: MotionFrame, _ side: Double, _ label: String) -> some View {
            VStack(spacing: 2) {
                Canvas { ctx, size in
                    FigureRenderer(motion: m, palette: palette, showsPath: true, feel: feel ? 1 : 0).draw(f, in: ctx, size: size)
                }
                .frame(width: side, height: side)
                Text(label).font(.system(size: 11)).foregroundStyle(dark ? .white : .black)
            }
            .background(dark ? Color(hex: 0x2D2B28) : .white)
        }
        let view: AnyView
        if ids.isEmpty {
            view = AnyView(VStack(spacing: 4) {
                ForEach(0..<8, id: \.self) { r in
                    HStack(spacing: 4) {
                        ForEach(0..<3, id: \.self) { c in
                            let m = all[r * 3 + c]
                            HStack(spacing: 1) {
                                ForEach(0..<4, id: \.self) { i in
                                    if i < m.keys.count { cell(m, m.still(i), 150, i == 0 ? m.id : m.keys[i].cue) }
                                    else { Color.gray.opacity(0.08).frame(width: 150, height: 150) }
                                }
                            }
                        }
                    }
                }
            })
        } else {
            view = AnyView(VStack(spacing: 6) {
                ForEach(all.filter { ids.contains($0.id) }) { m in
                    HStack(spacing: 2) {
                        ForEach(0..<8, id: \.self) { i in
                            let t = m.loopTime * (Double(i) + 0.5) / 8
                            cell(m, m.frame(at: t), 230, "\(m.id) \(String(format: "%.1f", t))s \(m.keys[m.frame(at: t).index].cue)")
                        }
                    }
                }
            })
        }
        let r = ImageRenderer(content: view.padding(6).background(dark ? .black : Color(hex: 0xF3F1EB)))
        r.scale = 1
        let png = NSBitmapImageRep(cgImage: r.cgImage!).representation(using: .png, properties: [:])!
        try! png.write(to: URL(fileURLWithPath: args[0]))
    }
}
