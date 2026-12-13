import XCTest
@testable import TapInsteadLib

final class GitHubReleaseTests: XCTestCase {
    func testUsesDMGForNewerRelease() throws {
        let data = Data(#"{"tag_name":"v1.10.0","assets":[{"name":"TapInstead-macOS.zip"},{"name":"TapInstead.dmg"}]}"#.utf8)
        let release = try JSONDecoder().decode(GitHubRelease.self, from: data)
        XCTAssertEqual(try release.updateURL(installed: "1.9.9")?.absoluteString,
                       "https://github.com/iamvineeth23/TapInstead/releases/download/v1.10.0/TapInstead.dmg")
    }

    func testNoDowngradeOrEquivalentUpdate() throws {
        let release = GitHubRelease(tag_name: "v1.2", assets: [])
        XCTAssertNil(try release.updateURL(installed: "1.2.0"))
        XCTAssertNil(try release.updateURL(installed: "1.2.1"))
    }

    func testMissingDMGOpensReleasePage() throws {
        let release = GitHubRelease(tag_name: "v2.0", assets: [])
        XCTAssertEqual(try release.updateURL(installed: "1.2")?.absoluteString,
                       "https://github.com/iamvineeth23/TapInstead/releases/tag/v2.0")
    }

    func testRejectsUnexpectedTags() {
        for tag in ["v", "v2..0", "v2.0-beta", "v2/other"] {
            XCTAssertThrowsError(try GitHubRelease(tag_name: tag, assets: []).updateURL(installed: "1.2"))
        }
    }
}
