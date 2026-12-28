// Renders demos and flows with the app's own renderer, to check the drawing without a simulator.
//   scripts/motion/sheet.sh out.png                 every pose, one column per key pose
//   scripts/motion/sheet.sh out.png tree eagle      only these, with in-between frames
//   scripts/motion/sheet.sh out.png --flow sun_a    a whole flow as a film strip (--from 3 --to 6 for some steps)
import SwiftUI
import AppKit

struct Content: Decodable { let demos: [Motion], flows: [FlowMotion] }

@main
struct Sheet {
    @MainActor static func main() {
        let args = Array(CommandLine.arguments.dropFirst())
        let content = try! JSONDecoder().decode(Content.self, from: Data(contentsOf: URL(fileURLWithPath: "Resources/motions.json")))
        let dark = args.contains("--dark"), feel = args.contains("--feel")
        func value(_ name: String) -> String? { args.firstIndex(of: name).map { args[$0 + 1] } }
        let ids = args.dropFirst().filter { !$0.hasPrefix("--") }
        let palette: FigurePalette = dark ? .dark : .light
        func cell(_ stage: Stage, _ f: MotionFrame, _ side: Double, _ label: String, _ zones: [FeelZone] = []) -> some View {
            VStack(spacing: 2) {
                Canvas { ctx, size in
                    FigureRenderer(stage: stage, palette: palette, showsPath: false, zones: zones, feel: feel ? 1 : 0).draw(f, in: ctx, size: size)
                }
                .frame(width: side, height: side)
                Text(label).font(.system(size: 10)).lineLimit(1).foregroundStyle(dark ? .white : .black).frame(width: side)
            }
            .background(dark ? Color(hex: 0x2D2B28) : .white)
        }
        func grid(_ cells: [AnyView], _ columns: Int) -> AnyView {
            AnyView(VStack(alignment: .leading, spacing: 3) {
                ForEach(0..<((cells.count + columns - 1) / columns), id: \.self) { r in
                    HStack(spacing: 3) { ForEach(r * columns..<min(cells.count, (r + 1) * columns), id: \.self) { cells[$0] } }
                }
            })
        }
        let view: AnyView
        if let id = value("--flow"), let flow = content.flows.first(where: { $0.id == id }) {
            var cells: [AnyView] = []
            let every = Double(value("--every") ?? "0.55")!
            for (i, step) in flow.steps.enumerated() where i >= Int(value("--from") ?? "0")! && i <= Int(value("--to") ?? "99")! {
                var t = 0.0
                while t < step.entryTime {
                    let f = step.frame(at: t, of: 60)
                    cells.append(AnyView(cell(flow.stage, f, 172, "\(i) \(step.keys[f.index].cue)")))
                    t += every
                }
                cells.append(AnyView(cell(flow.stage, step.finalFrame, 172, "\(i) = \(step.pose)\(step.other ? " (other)" : "")").border(.orange, width: 2)))
            }
            view = grid(cells, 10)
        } else if ids.isEmpty {
            view = grid(content.demos.flatMap { m in
                (0..<4).map { i in
                    i < m.keys.count ? AnyView(cell(m.stage, m.still(i), 150, i == 0 ? m.id : m.keys[i].cue, m.feel))
                        : AnyView(Color.gray.opacity(0.08).frame(width: 150, height: 150))
                }
            }, 12)
        } else {
            view = grid(content.demos.filter { ids.contains($0.id) }.flatMap { m in
                (0..<10).map { i in
                    let t = m.loopTime * (Double(i) + 0.5) / 10, f = m.frame(at: t)
                    return AnyView(cell(m.stage, f, 180, "\(m.id) \(String(format: "%.1f", t))s \(m.keys[f.index].cue)", m.feel))
                }
            }, 10)
        }
        let r = ImageRenderer(content: view.padding(6).background(dark ? .black : Color(hex: 0xF3F1EB)))
        r.scale = 1
        let png = NSBitmapImageRep(cgImage: r.cgImage!).representation(using: .png, properties: [:])!
        try! png.write(to: URL(fileURLWithPath: args[0]))
    }
}
