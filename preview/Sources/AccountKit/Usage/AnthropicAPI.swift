import Foundation
import Synchronization

/// Sends one request. The app uses URLSession; tests and demos answer from memory.
public protocol HTTPTransport: Sendable {
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

public struct URLSessionTransport: HTTPTransport {
    private let session: URLSession

    public init(timeout: TimeInterval = 10) {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = timeout
        config.timeoutIntervalForResource = timeout * 2
        config.httpCookieStorage = nil
        config.urlCache = nil
        session = URLSession(configuration: config)
    }

    public func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        return (data, http)
    }
}

/// Answers by path, and remembers what was asked. Never touches the network.
public final class FakeTransport: HTTPTransport, Sendable {
    public struct Reply: Sendable {
        public var status: Int
        public var body: Data
        public var headers: [String: String]

        public init(status: Int = 200, json: String, headers: [String: String] = [:]) {
            self.status = status
            body = Data(json.utf8)
            self.headers = headers
        }
    }

    public struct Sent: Sendable {
        public var method: String
        public var path: String
        public var authorization: String?
        public var body: Data?
    }

    private struct Box: Sendable {
        var handler: (@Sendable (URLRequest) -> Reply?)?
        var sent: [Sent] = []
        var delay: Duration?
    }

    private let box = Mutex(Box())

    public init(_ handler: (@Sendable (URLRequest) -> Reply?)? = nil) { box.withLock { $0.handler = handler } }

    public func answer(_ handler: @escaping @Sendable (URLRequest) -> Reply?) { box.withLock { $0.handler = handler } }
    public var sent: [Sent] { box.withLock { $0.sent } }
    /// Answers only after this long, and like URLSession throws `URLError.cancelled` when the asking task is cancelled.
    public func setDelay(_ delay: Duration?) { box.withLock { $0.delay = delay } }

    public func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (handler, delay) = box.withLock { b -> ((@Sendable (URLRequest) -> Reply?)?, Duration?) in
            // l10n-scan: off (HTTP header names, not UI)
            b.sent.append(Sent(method: request.httpMethod ?? "GET", path: request.url?.path ?? "", authorization: request.value(forHTTPHeaderField: "Authorization"), body: request.httpBody))
            // l10n-scan: on
            return (b.handler, b.delay)
        }
        if let delay {
            do { try await Task.sleep(for: delay) } catch { throw URLError(.cancelled) }
        }
        guard let reply = handler?(request) else { throw URLError(.notConnectedToInternet) }
        let response = HTTPURLResponse(url: request.url!, statusCode: reply.status, httpVersion: "HTTP/1.1", headerFields: reply.headers)!
        return (reply.body, response)
    }
}

public enum APIError: Error, Equatable, Sendable {
    /// 401: the access token is no longer accepted.
    case unauthorized
    case rateLimited(retryAfter: TimeInterval?)
    /// The refresh token was refused: the account must sign in again.
    case invalidGrant
    /// The OAuth client was refused: nothing to do with one account.
    case invalidClient
    case server(Int)
    case http(Int)
    case network
    case badResponse
}

public struct Profile: Equatable, Sendable {
    public var accountUUID: String
    public var email: String?
    public var organizationUUID: String?
    public var plan: Plan?
}

/// The three endpoints Claude Code's login can open: usage, profile, and the token endpoint.
public struct AnthropicAPI: Sendable {
    public static let usageURL = URL(string: "https://api.anthropic.com/api/oauth/usage")!
    public static let profileURL = URL(string: "https://api.anthropic.com/api/oauth/profile")!
    public static let tokenURL = URL(string: "https://platform.claude.com/v1/oauth/token")!
    /// Claude Code's public OAuth client (not a secret: it is in every copy of Claude Code).
    public static let clientID = "9d1c250a-e61b-44d9-88ed-5944d1962f5e"
    public static let beta = "oauth-2025-04-20"

    public var transport: any HTTPTransport
    public var userAgent: String

    // l10n-scan: off (HTTP header names and values and the user agent, not UI)
    public init(transport: any HTTPTransport, userAgent: String = "Zembil") {
        self.transport = transport
        self.userAgent = userAgent
    }

    public func usage(accessToken: String, at now: Date = Date()) async throws(APIError) -> UsageReading {
        var request = URLRequest(url: Self.usageURL)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue(Self.beta, forHTTPHeaderField: "anthropic-beta")
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        let data = try await send(request)
        return try Self.parseUsage(data, at: now)
    }

    public func profile(accessToken: String, at now: Date = Date()) async throws(APIError) -> Profile {
        var request = URLRequest(url: Self.profileURL)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        let data = try await send(request)
        return try Self.parseProfile(data, at: now)
    }

    /// Spends the refresh token: the answer carries its successor, which must be kept before anything else.
    public func refresh(refreshToken: String) async throws(APIError) -> TokenGrant {
        var request = URLRequest(url: Self.tokenURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        let body: [String: String] = ["grant_type": "refresh_token", "refresh_token": refreshToken, "client_id": Self.clientID]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        let data = try await send(request, verdict: Self.renewalVerdict)
        guard let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let access = object["access_token"] as? String, !access.isEmpty,
              let expires = (object["expires_in"] as? NSNumber)?.doubleValue else { throw .badResponse }
        let scopes = (object["scope"] as? String)?.split(separator: " ").map(String.init)
        return TokenGrant(accessToken: access, expiresIn: expires, refreshToken: object["refresh_token"] as? String, scopes: scopes,
                          loginLeft: (object["refresh_token_expires_in"] as? NSNumber)?.doubleValue)
    }

    /// `verdict`: what a 400, 401 or 403 of this endpoint means, from its body; nil: only its status counts.
    private func send(_ request: URLRequest, verdict: ((Data) -> APIError?)? = nil) async throws(APIError) -> Data {
        let data: Data, response: HTTPURLResponse
        do { (data, response) = try await transport.send(request) } catch { throw .network }
        if let verdict, [400, 401, 403].contains(response.statusCode) { throw verdict(data) ?? .http(response.statusCode) }
        switch response.statusCode {
        case 200 ..< 300: return data
        case 401: throw .unauthorized
        case 429:
            let retry = response.value(forHTTPHeaderField: "Retry-After").flatMap { Double($0.trimmingCharacters(in: .whitespaces)) }
            // l10n-scan: on
            throw .rateLimited(retryAfter: retry.map { max(0, $0) })
        case 500...: throw .server(response.statusCode)
        default: throw .http(response.statusCode)
        }
    }

    /// The token endpoint names its verdict in the body: `"error": "invalid_grant"` (RFC 6749 §5.2), or Anthropic's own
    /// shape, an object with a type and a message. Only words that clearly say the refresh token is dead count; anything
    /// else is unknown (nil) and signs nobody out: if the endpoint changed, every account would get that same answer.
    static func renewalVerdict(_ body: Data) -> APIError? {
        guard let error = ((try? JSONSerialization.jsonObject(with: body)) as? [String: Any])?["error"] else { return nil }
        // l10n-scan: off (the server's words, not UI)
        if let code = error as? String {
            return code == "invalid_grant" ? .invalidGrant : code == "invalid_client" ? .invalidClient : nil
        }
        guard let object = error as? [String: Any] else { return nil }
        let type = (object["type"] as? String ?? "").lowercased(), message = (object["message"] as? String ?? "").lowercased()
        if type == "invalid_grant" || message.contains("invalid_grant") { return .invalidGrant }
        if type == "invalid_client" { return .invalidClient }
        let dead = "(invalid|expired|revoked|not found|not valid|no longer valid)"
        let words = message.replacingOccurrences(of: "_", with: " ")
        let says = ["\\brefresh token( (is|was|has|has been|already|either))* \(dead)\\b", "\\b(invalid|expired|revoked)( or (invalid|expired|revoked))? refresh token\\b"]
        // l10n-scan: on
        return says.contains { words.range(of: $0, options: .regularExpression) != nil } ? .invalidGrant : nil
    }

    // MARK: parsing

    public static func parseUsage(_ data: Data, at now: Date) throws(APIError) -> UsageReading {
        guard let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { throw .badResponse }
        func window(_ key: String) throws(APIError) -> UsageWindow? {
            guard let raw = object[key], !(raw is NSNull) else { return nil }
            guard let dict = raw as? [String: Any] else { throw .badResponse }
            if dict.isEmpty { return nil }
            guard let value = dict["utilization"] else { throw .badResponse }
            // A window without a figure is a limit this account does not have, as an absent or null window is.
            if value is NSNull { return nil }
            guard let n = value as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID(), n.doubleValue.isFinite, n.doubleValue >= 0 else { throw .badResponse }
            return UsageWindow(percent: n.doubleValue, resetsAt: (dict["resets_at"] as? String).flatMap(ISODate.parse))
        }
        return UsageReading(fiveHour: try window("five_hour"), weekly: try window("seven_day"), fetchedAt: now)
    }

    public static func parseProfile(_ data: Data, at now: Date) throws(APIError) -> Profile {
        guard let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let account = object["account"] as? [String: Any],
              let uuid = (account["uuid"] as? String)?.trimmingCharacters(in: .whitespaces), !uuid.isEmpty else { throw .badResponse }
        let org = object["organization"] as? [String: Any]
        let plan = Plan.from(rateLimitTier: org?["rate_limit_tier"] as? String, organizationType: org?["organization_type"] as? String,
                             displayName: org?["plan_display_name"] as? String, at: now)
        return Profile(accountUUID: uuid, email: account["email"] as? String, organizationUUID: org?["uuid"] as? String, plan: plan)
    }
}

/// ISO 8601 with or without fractional seconds of any length, with `Z` or an offset.
enum ISODate {
    static func parse(_ text: String) -> Date? {
        var s = text.trimmingCharacters(in: .whitespaces)
        // Fractions longer than milliseconds (Python writes microseconds): keep three digits.
        if let dot = s.firstIndex(of: ".") {
            var end = s.index(after: dot)
            while end < s.endIndex, s[end].isNumber { end = s.index(after: end) }
            let digits = s[s.index(after: dot) ..< end]
            let kept = String(digits.prefix(3)).padding(toLength: 3, withPad: "0", startingAt: 0)
            s.replaceSubrange(s.index(after: dot) ..< end, with: kept)
        }
        let withFraction = ISO8601DateFormatter()
        withFraction.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = withFraction.date(from: s) { return d }
        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        return plain.date(from: s)
    }
}
