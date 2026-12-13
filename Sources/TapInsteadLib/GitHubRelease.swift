import Foundation

struct GitHubRelease: Decodable {
    struct Asset: Decodable {
        let name: String
    }

    let tag_name: String
    let assets: [Asset]

    enum UpdateError: Error {
        case invalidVersion
    }

    func updateURL(installed: String) throws -> URL? {
        let version = tag_name.hasPrefix("v") ? String(tag_name.dropFirst()) : tag_name
        guard let latest = Self.components(version), let current = Self.components(installed) else {
            throw UpdateError.invalidVersion
        }
        guard current.lexicographicallyPrecedes(latest) else { return nil }

        let releases = "https://github.com/iamvineeth23/TapInstead/releases"
        if assets.contains(where: { $0.name == "TapInstead.dmg" }) {
            return URL(string: "\(releases)/download/\(tag_name)/TapInstead.dmg")
        }
        return URL(string: "\(releases)/tag/\(tag_name)")
    }

    // Treat 1.2 and 1.2.0 as the same version.
    private static func components(_ version: String) -> [Int]? {
        let parts = version.split(separator: ".", omittingEmptySubsequences: false)
        guard (1...3).contains(parts.count) else { return nil }
        var result = [0, 0, 0]
        for (index, part) in parts.enumerated() {
            guard part.utf8.allSatisfy({ (48...57).contains($0) }), let number = Int(part) else { return nil }
            result[index] = number
        }
        return result
    }
}
