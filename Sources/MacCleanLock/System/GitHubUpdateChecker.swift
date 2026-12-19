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

/// Strictly user-initiated update checker using a `HEAD` redirect check against GitHub's
/// `/releases/latest` web URL so it avoids the unauthenticated 60 req/hr REST API limit.
/// Zero background or automatic network requests are performed.
@MainActor
final class GitHubUpdateChecker: ObservableObject {
    static let repositorySlug = "ygercan/MacCleanLock"
    static let releasesPageURL = URL(string: "https://github.com/\(repositorySlug)/releases/latest")!

    @Published private(set) var state: UpdateCheckState = .idle

    var currentVersionString: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "1.0.1"
    }

    private final class RedirectStopperDelegate: NSObject, URLSessionTaskDelegate, Sendable {
        func urlSession(
            _ session: URLSession,
            task: URLSessionTask,
            willPerformHTTPRedirection response: HTTPURLResponse,
            newRequest request: URLRequest,
            completionHandler: @escaping (URLRequest?) -> Void
        ) {
            // Stop at the 302 so we read `Location` without downloading the HTML release page.
            completionHandler(nil)
        }
    }

    func checkForUpdates() {
        guard state != .checking else { return }
        state = .checking

        let currentString = currentVersionString
        let requestURL = Self.releasesPageURL

        Task {
            do {
                var request = URLRequest(url: requestURL)
                request.httpMethod = "HEAD"
                request.cachePolicy = .reloadIgnoringLocalCacheData
                request.setValue("MacCleanLock/\(currentString)", forHTTPHeaderField: "User-Agent")
                request.timeoutInterval = 10

                let redirectDelegate = RedirectStopperDelegate()
                let (_, response) = try await URLSession.shared.data(for: request, delegate: redirectDelegate)
                guard let httpResponse = response as? HTTPURLResponse else {
                    state = .failed("Unexpected network response.")
                    return
                }

                let resolvedURL: URL?
                if (300...399).contains(httpResponse.statusCode),
                   let location = httpResponse.value(forHTTPHeaderField: "Location") {
                    resolvedURL = URL(string: location, relativeTo: Self.releasesPageURL)?.absoluteURL
                } else if (200...299).contains(httpResponse.statusCode) {
                    resolvedURL = httpResponse.url
                } else if httpResponse.statusCode == 404 {
                    state = .upToDate(current: currentString)
                    return
                } else if httpResponse.statusCode == 403 || httpResponse.statusCode == 429 {
                    state = .failed("Rate limited by GitHub.")
                    return
                } else {
                    state = .failed("GitHub returned status \(httpResponse.statusCode).")
                    return
                }

                guard let resolvedURL else {
                    state = .failed("Could not determine latest release.")
                    return
                }

                if let tag = GitHubReleaseURLParser.extractTag(from: resolvedURL) {
                    guard let latestVersion = SemanticVersion(string: tag),
                          let currentVersion = SemanticVersion(string: currentString)
                    else {
                        state = .failed("Could not parse release version.")
                        return
                    }

                    if latestVersion > currentVersion {
                        state = .updateAvailable(latest: latestVersion.description, url: resolvedURL)
                    } else {
                        state = .upToDate(current: currentString)
                    }
                } else if GitHubReleaseURLParser.isReleasesIndexURL(resolvedURL) {
                    state = .upToDate(current: currentString)
                } else {
                    state = .failed("Could not determine latest release.")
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
