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

extension GitHubReleaseTests {
    func testUpdateDialogActionRequiresConfirmationAndReportsOpenFailure() {
        let release = GitHubRelease(tag_name: "v1.2.0", assets: [.init(name: "TapInstead.dmg")])
        let update = UpdateResult(release: release, installed: "1.1")
        XCTAssertEqual(update.action?.title, "Download Update")
        XCTAssertNil(update.openConfirmedAction(confirmed: false) { _ in
            XCTFail("Cancel must not open the browser")
            return true
        })
        XCTAssertNil(update.openConfirmedAction(confirmed: true) { url in
            XCTAssertEqual(url.lastPathComponent, "TapInstead.dmg")
            return true
        })
        XCTAssertEqual(update.openConfirmedAction(confirmed: true) { _ in false }, update.action?.url)
        XCTAssertNil(UpdateResult(release: release, installed: "1.2").action)
        XCTAssertEqual(UpdateResult(release: nil, installed: "1.2").action?.title, "View Releases")
        let page = GitHubRelease(tag_name: "v1.2.0", assets: [])
        XCTAssertEqual(UpdateResult(release: page, installed: "1.1").action?.title, "View Release")
    }
}
