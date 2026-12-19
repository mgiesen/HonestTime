import Foundation

/// Asks GitHub for the latest release of the app. The request carries no user data.
enum GitHubReleases {
    private struct Release: Decodable {
        let tagName: String

        enum CodingKeys: String, CodingKey {
            case tagName = "tag_name"
        }
    }

    /// No cache and no cookies: every check asks GitHub and leaves nothing on disk.
    private static let session = URLSession(configuration: .ephemeral)

    /// Tag of the latest release (drafts and pre-releases excluded), or `nil` if none has been published.
    static func latestTag() async throws -> String? {
        var request = URLRequest(url: AppInfo.latestReleaseAPIURL, timeoutInterval: 15)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let (data, response) = try await session.data(for: request)
        guard let response = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        switch response.statusCode {
        case 200: return try tagName(inLatestReleaseResponse: data)
        case 404: return nil
        default: throw URLError(.badServerResponse)
        }
    }

    static func tagName(inLatestReleaseResponse data: Data) throws -> String {
        try JSONDecoder().decode(Release.self, from: data).tagName
    }
}
