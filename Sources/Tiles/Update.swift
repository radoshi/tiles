import CryptoKit
import Foundation

// Only a menu click starts a request. Remember the exact release the user saw
// so a later click cannot silently switch to a different "latest" download.
struct Update: Sendable {
    static let maximumSize = 8 * 1024 * 1024
    let version: String
    let size: Int
    let digest: String

    enum Problem: Error {
        case invalidRelease, invalidDownload, invalidApp, incompatible
        case manualInstall, launchFailed, recovery(URL)
    }

    // Compare numbers, not strings ("0.10" follows "0.9"). Accept only the
    // version format we publish, with a missing patch number meaning zero.
    static func numbers(_ version: String) throws -> [Int] {
        let parts = version.split(separator: ".", omittingEmptySubsequences: false)
        guard (2...3).contains(parts.count) else { throw Problem.invalidRelease }
        let values = try parts.map { part in
            guard part.count <= 8, let value = Int(part), value >= 0,
                  String(value) == part else { throw Problem.invalidRelease }
            return value
        }
        return values.count == 2 ? values + [0] : values
    }

    private struct Release: Decodable {
        let tagName: String
        let draft, prerelease: Bool
        let assets: [Asset]

        struct Asset: Decodable {
            let name: String
            let size: Int
            let digest: String?
        }
    }

    static func check(current: String) async throws -> Update? {
        let url = URL(string: "https://api.github.com/repos/radoshi/tiles/releases/latest")!
        let data = try await GitHub.fetch(url, limit: 256 * 1024)
        return try available(in: data, current: current)
    }

    static func available(in data: Data, current: String) throws -> Update? {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let release = try decoder.decode(Release.self, from: data)
        guard !release.draft, !release.prerelease, release.tagName.hasPrefix("v")
        else { throw Problem.invalidRelease }
        let version = String(release.tagName.dropFirst())
        guard try numbers(current).lexicographicallyPrecedes(numbers(version)) else { return nil }
        guard let asset = release.assets.first(where: { $0.name == "Tiles.update" }),
              (1...maximumSize).contains(asset.size),
              let digest = asset.digest, digest.hasPrefix("sha256:"), digest.count == 71,
              digest.dropFirst(7).allSatisfy(\.isHexDigit)
        else { throw Problem.invalidRelease }
        return Update(version: version, size: asset.size, digest: digest)
    }

    func download() async throws -> Data {
        // Build this URL ourselves. No URLs, file names or commands supplied
        // by release notes or the API are used to fetch or install software.
        let url = URL(string: "https://github.com/radoshi/tiles/releases/download/v\(version)/Tiles.update")!
        let data = try await GitHub.fetch(url, limit: size)
        let hash = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        // This detects a changed asset. Only the installer's signature checks
        // can establish who signed it, even if GitHub itself is compromised.
        guard data.count == size, digest == "sha256:" + hash else { throw Problem.invalidDownload }
        return data
    }
}

private final class GitHub: NSObject, URLSessionTaskDelegate {
    // GitHub redirects an asset request to a signed URL on its download host.
    // Reject other destinations before URLSession makes the next request.
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest) async -> URLRequest? {
        guard response.url?.host == "github.com", let url = request.url,
              url.scheme == "https", url.host == "release-assets.githubusercontent.com",
              url.port == nil, url.user == nil, url.password == nil else { return nil }
        return request
    }

    static func fetch(_ url: URL, limit: Int) async throws -> Data {
        let config = URLSessionConfiguration.ephemeral
        config.httpCookieStorage = nil
        config.urlCredentialStorage = nil
        config.urlCache = nil
        config.timeoutIntervalForResource = 60
        config.httpAdditionalHeaders = ["User-Agent": "Tiles"]
        let session = URLSession(configuration: config, delegate: GitHub(), delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        let (bytes, response) = try await session.bytes(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200,
              response.expectedContentLength <= limit else { throw Update.Problem.invalidDownload }

        // Enforce a limit even for a compressed or chunked response without a length.
        var data = Data()
        for try await byte in bytes {
            guard data.count < limit else { throw Update.Problem.invalidDownload }
            data.append(byte)
        }
        return data
    }
}
