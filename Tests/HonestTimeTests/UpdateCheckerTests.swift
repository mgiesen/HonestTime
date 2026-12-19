import Foundation
import Testing
@testable import HonestTime

@MainActor
struct UpdateCheckerTests {
    private struct Offline: Error {}

    private func checker(current: String = "0.1.0", latestTag: String?) -> UpdateChecker {
        UpdateChecker(isEnabled: { true }, currentVersion: AppVersion(current), fetchLatestTag: { latestTag })
    }

    // MARK: - Versions

    @Test func versionsCompareNumerically() throws {
        let version = try #require(AppVersion("0.9.0"))
        #expect(try #require(AppVersion("0.10.0")) > version)
        #expect(try #require(AppVersion("1.0")) > version)
        #expect(try #require(AppVersion("0.9")) == version)
        #expect(try #require(AppVersion("0.9.0.1")) > version)
        #expect(try #require(AppVersion("0.8.12")) < version)
    }

    @Test func releaseTagsMayCarryALeadingV() throws {
        let version = try #require(AppVersion("v1.2.3"))
        #expect(version == AppVersion("1.2.3"))
        #expect(version.description == "1.2.3")
    }

    @Test func anythingButNumbersIsNoVersion() {
        for text in ["", "v", "nightly", "1.0-beta", "1..0", "1.x", "-1.0", "+1.0", "1.0."] {
            #expect(AppVersion(text) == nil, "\(text)")
        }
    }

    // MARK: - Status

    @Test func newerReleaseIsAvailable() async {
        let checker = checker(latestTag: "v0.2.0")
        #expect(checker.status == .unknown)
        await checker.check()
        #expect(checker.status == .available(version: "0.2.0"))
    }

    @Test func sameOrOlderReleaseMeansUpToDate() async {
        for tag in ["v0.1.0", "0.1", "v0.0.9"] {
            let checker = checker(latestTag: tag)
            await checker.check()
            #expect(checker.status == .upToDate, "\(tag)")
        }
    }

    @Test func noPublishedReleaseMeansUpToDate() async {
        let checker = checker(latestTag: nil)
        await checker.check()
        #expect(checker.status == .upToDate)
    }

    @Test func unreadableTagOrUnknownOwnVersionFails() async {
        let unreadableTag = checker(latestTag: "nightly")
        await unreadableTag.check()
        #expect(unreadableTag.status == .failed)

        let unknownOwnVersion = UpdateChecker(isEnabled: { true }, currentVersion: nil, fetchLatestTag: { "v0.2.0" })
        await unknownOwnVersion.check()
        #expect(unknownOwnVersion.status == .failed)
    }

    @Test func failedCheckKeepsAnUpdateFoundEarlier() async {
        let responses = Responses([.success("v0.2.0"), .failure(Offline())])
        let checker = UpdateChecker(isEnabled: { true }, currentVersion: AppVersion("0.1.0"), fetchLatestTag: { try await responses.next() })
        await checker.check()
        await checker.check()
        #expect(checker.status == .available(version: "0.2.0"))
    }

    // MARK: - Schedule

    @Test func checksAtLaunchAndThenOnceADay() async {
        let checker = checker(latestTag: "v0.1.0")
        let launch = date(8)
        #expect(checker.isCheckDue(at: launch))

        await checker.check(now: launch)
        #expect(!checker.isCheckDue(at: launch.addingTimeInterval(UpdateChecker.checkInterval - 1)))
        #expect(checker.isCheckDue(at: launch.addingTimeInterval(UpdateChecker.checkInterval)))
    }

    @Test func failedCheckIsRetriedSooner() async {
        let checker = UpdateChecker(isEnabled: { true }, currentVersion: AppVersion("0.1.0"), fetchLatestTag: { throw Offline() })
        let launch = date(8)
        await checker.check(now: launch)
        #expect(checker.status == .failed)
        #expect(!checker.isCheckDue(at: launch.addingTimeInterval(UpdateChecker.retryInterval - 1)))
        #expect(checker.isCheckDue(at: launch.addingTimeInterval(UpdateChecker.retryInterval)))
    }

    @Test func shorterIntervalAllowsAnEarlierCheck() async {
        let checker = checker(latestTag: "v0.1.0")
        let launch = date(8)
        await checker.check(now: launch)
        #expect(!checker.isCheckDue(at: launch.addingTimeInterval(59), interval: UpdateChecker.minimumInterval))
        #expect(checker.isCheckDue(at: launch.addingTimeInterval(60), interval: UpdateChecker.minimumInterval))
    }

    @Test func dueCheckStartsOnlyOnce() async {
        let responses = Responses([.success("v0.2.0")])
        let checker = UpdateChecker(isEnabled: { true }, currentVersion: AppVersion("0.1.0"), fetchLatestTag: { try await responses.next() })
        let launch = date(8)
        checker.checkIfDue(now: launch)
        checker.checkIfDue(now: launch.addingTimeInterval(1))
        while checker.status == .unknown {
            await Task.yield()
        }
        #expect(checker.status == .available(version: "0.2.0"))
        #expect(await responses.requestCount == 1)
    }

    // MARK: - Switched off

    @Test func switchedOffNothingIsRequested() async {
        let responses = Responses([.success("v0.2.0")])
        let checker = UpdateChecker(isEnabled: { false }, currentVersion: AppVersion("0.1.0"), fetchLatestTag: { try await responses.next() })
        await checker.check()
        checker.checkIfDue()
        await Task.yield()
        #expect(checker.status == .unknown)
        #expect(await responses.requestCount == 0)
    }

    @Test func switchingOffRemovesTheHintAndSwitchingOnChecksRightAway() async {
        let settings = AppSettings(defaults: UserDefaults(suiteName: "HonestTimeTests-\(UUID().uuidString)")!)
        let checker = UpdateChecker(isEnabled: { settings.checksForUpdates }, currentVersion: AppVersion("0.1.0"), fetchLatestTag: { "v0.2.0" })
        let launch = date(8)
        await checker.check(now: launch)
        #expect(checker.status == .available(version: "0.2.0"))

        settings.setChecksForUpdates(false)
        checker.checkIfDue(now: launch.addingTimeInterval(1))
        #expect(checker.status == .unknown)

        settings.setChecksForUpdates(true)
        #expect(checker.isCheckDue(at: launch.addingTimeInterval(2)))
    }

    @Test func answerArrivingAfterSwitchingOffIsIgnored() async {
        let settings = AppSettings(defaults: UserDefaults(suiteName: "HonestTimeTests-\(UUID().uuidString)")!)
        let checker = UpdateChecker(
            isEnabled: { settings.checksForUpdates },
            currentVersion: AppVersion("0.1.0"),
            fetchLatestTag: {
                await MainActor.run { settings.setChecksForUpdates(false) }
                return "v0.2.0"
            }
        )
        await checker.check()
        #expect(checker.status == .unknown)
    }

    // MARK: - GitHub response

    @Test func tagNameIsReadFromTheLatestReleaseResponse() throws {
        let response = Data(#"{"tag_name": "v0.2.0", "name": "HonestTime 0.2.0", "prerelease": false, "assets": []}"#.utf8)
        #expect(try GitHubReleases.tagName(inLatestReleaseResponse: response) == "v0.2.0")
        #expect(throws: (any Error).self) {
            try GitHubReleases.tagName(inLatestReleaseResponse: Data(#"{"message": "Not Found"}"#.utf8))
        }
    }
}

/// Canned answers of the release lookup, in order; the last one repeats.
private actor Responses {
    private var remaining: [Result<String?, any Error>]
    private(set) var requestCount = 0

    init(_ responses: [Result<String?, any Error>]) {
        remaining = responses
    }

    func next() throws -> String? {
        requestCount += 1
        return try (remaining.count > 1 ? remaining.removeFirst() : remaining[0]).get()
    }
}
