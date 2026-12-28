import Foundation

/// The bundled demos, by pose id, and the flows.
enum MotionLibrary {
    private struct Content: Decodable { let demos: [Motion], flows: [FlowMotion] }

    private static let content: Content = {
        guard let url = Bundle.main.url(forResource: "motions", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let content = try? JSONDecoder().decode(Content.self, from: data) else {
            preconditionFailure("motions.json is missing or unreadable")
        }
        return content
    }()

    static var all: [Motion] { content.demos }
    static var flows: [FlowMotion] { content.flows }

    private static let byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
    private static let flowsByID = Dictionary(uniqueKeysWithValues: flows.map { ($0.id, $0) })

    static func motion(_ id: String) -> Motion { byID[id] ?? all[0] }
    static func flow(_ id: String) -> FlowMotion { flowsByID[id] ?? flows[0] }
    static func has(_ id: String) -> Bool { byID[id] != nil }
}
