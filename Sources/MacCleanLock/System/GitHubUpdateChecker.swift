import Combine
import Foundation
import MacCleanLockCore

enum UpdateCheckState: Equatable {
    case idle
    case checking
    case upToDate(current: String)
    case updateAvailable(latest: String, url: URL)
    case failed(String)
}

/// Strictly user-initiated update checker querying GitHub Releases `latest` endpoint on demand.
/// Zero background or automatic network requests are performed.
@MainActor
final class GitHubUpdateChecker: ObservableObject {
    static let repositorySlug = "ygercan/MacCleanLock"
    static let releasesPageURL = URL(string: "https://github.com/\(repositorySlug)/releases/latest")!
    private static let latestAPIURL = URL(string: "https://api.github.com/repos/\(repositorySlug)/releases/latest")!

    @Published private(set) var state: UpdateCheckState = .idle

    var currentVersionString: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "1.0.0"
    }

    private struct GitHubReleaseResponse: Decodable {
        let tagName: String
        let htmlUrl: String

        enum CodingKeys: String, CodingKey {
            case tagName = "tag_name"
            case htmlUrl = "html_url"
        }
    }

    func checkForUpdates() {
        guard state != .checking else { return }
        state = .checking

        let currentString = currentVersionString
        let requestURL = Self.latestAPIURL

        Task {
            do {
                var request = URLRequest(url: requestURL)
                request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
                request.setValue("MacCleanLock/\(currentString)", forHTTPHeaderField: "User-Agent")
                request.timeoutInterval = 10

                let (data, response) = try await URLSession.shared.data(for: request)
                guard let httpResponse = response as? HTTPURLResponse else {
                    state = .failed("Unexpected network response.")
                    return
                }

                if httpResponse.statusCode == 404 {
                    state = .upToDate(current: currentString)
                    return
                }

                guard (200...299).contains(httpResponse.statusCode) else {
                    state = .failed("GitHub returned status \(httpResponse.statusCode).")
                    return
                }

                let release = try JSONDecoder().decode(GitHubReleaseResponse.self, from: data)
                guard let latestVersion = SemanticVersion(string: release.tagName),
                      let currentVersion = SemanticVersion(string: currentString)
                else {
                    state = .failed("Could not parse release version.")
                    return
                }

                if latestVersion > currentVersion {
                    let destination = URL(string: release.htmlUrl) ?? Self.releasesPageURL
                    state = .updateAvailable(latest: latestVersion.description, url: destination)
                } else {
                    state = .upToDate(current: currentString)
                }
            } catch {
                state = .failed("Could not check for updates.")
            }
        }
    }

    func clearStatus() {
        if state != .checking {
            state = .idle
        }
    }
}
