import Foundation

/// Static facts about the app, shown in the "Über" section and used for the default work link and the update check.
enum AppInfo {
    static let name = "HonestTime"
    static let tagline = "Ehrliche Arbeitszeiterfassung in der Menüleiste."
    static let repositoryDisplayName = "mgiesen/HonestTime"
    static let repositoryURL = URL(string: "https://github.com/\(repositoryDisplayName)")!
    /// Overview of all releases, where a newer version can be downloaded.
    static let releasesURL = repositoryURL.appending(path: "releases")
    static let latestReleaseAPIURL = URL(string: "https://api.github.com/repos/\(repositoryDisplayName)/releases/latest")!

    /// e.g. "0.1.0", read from the bundle's Info.plist. Release tags are this version with a leading `v`.
    static var version: String? {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
    }

    /// e.g. "Version 0.1.0".
    static var versionText: String {
        "Version \(version ?? "–")"
    }
}
