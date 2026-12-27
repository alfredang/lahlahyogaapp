import Foundation

/// The bundled demos, by pose id.
enum MotionLibrary {
    static let all: [Motion] = {
        guard let url = Bundle.main.url(forResource: "motions", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let motions = try? JSONDecoder().decode([Motion].self, from: data) else {
            preconditionFailure("motions.json is missing or unreadable")
        }
        return motions
    }()

    private static let byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    static func motion(_ id: String) -> Motion { byID[id] ?? all[0] }
    static func has(_ id: String) -> Bool { byID[id] != nil }
}
