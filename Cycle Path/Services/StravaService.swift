import Foundation
import AuthenticationServices

// MARK: - Strava OAuth & API Service

@Observable
class StravaService: NSObject {
    // Configure these with your Strava API app credentials
    // Register at: https://www.strava.com/settings/api
    private let clientID: String
    private let clientSecret: String
    private let callbackScheme = "cyclepath"
    private let baseURL = "https://www.strava.com"
    private let apiURL = "https://www.strava.com/api/v3"

    var accessToken: String?
    var refreshToken: String?
    var tokenExpiresAt: Date?
    var athlete: StravaAthlete?
    var isAuthenticated: Bool { accessToken != nil }
    var isAuthenticating = false
    var authError: String?

    init(clientID: String = "", clientSecret: String = "") {
        self.clientID = clientID
        self.clientSecret = clientSecret
        super.init()
        loadTokens()
    }

    // MARK: - OAuth via ASWebAuthenticationSession

    var authURL: URL? {
        var components = URLComponents(string: "\(baseURL)/oauth/authorize")
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "redirect_uri", value: "\(callbackScheme)://cyclepath"),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: "read,activity:read_all"),
            URLQueryItem(name: "approval_prompt", value: "auto")
        ]
        return components?.url
    }

    @MainActor
    func startOAuth() async {
        guard !clientID.isEmpty else {
            authError = "Strava API credentials not configured. Set your Client ID and Secret in StravaService."
            return
        }

        guard let authURL else {
            authError = "Could not build Strava auth URL."
            return
        }

        isAuthenticating = true
        authError = nil

        do {
            let callbackURL = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<URL, Error>) in
                let session = ASWebAuthenticationSession(
                    url: authURL,
                    callbackURLScheme: callbackScheme
                ) { url, error in
                    if let error {
                        continuation.resume(throwing: error)
                    } else if let url {
                        continuation.resume(returning: url)
                    } else {
                        continuation.resume(throwing: StravaError.authCancelled)
                    }
                }
                session.presentationContextProvider = self
                session.prefersEphemeralWebBrowserSession = true
                session.start()
            }

            // Extract code from callback URL
            guard let components = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false),
                  let code = components.queryItems?.first(where: { $0.name == "code" })?.value else {
                authError = "No authorization code received from Strava."
                isAuthenticating = false
                return
            }

            try await exchangeCode(code)
            isAuthenticating = false
        } catch let error as ASWebAuthenticationSessionError where error.code == .canceledLogin {
            // User cancelled — not an error
            isAuthenticating = false
        } catch {
            authError = error.localizedDescription
            isAuthenticating = false
        }
    }

    // MARK: - Token Exchange

    func exchangeCode(_ code: String) async throws {
        let url = URL(string: "\(baseURL)/oauth/token")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let params = [
            "client_id=\(clientID)",
            "client_secret=\(clientSecret)",
            "code=\(code)",
            "grant_type=authorization_code"
        ].joined(separator: "&")
        request.httpBody = params.data(using: .utf8)

        let (data, _) = try await URLSession.shared.data(for: request)
        let response = try JSONDecoder().decode(TokenResponse.self, from: data)

        self.accessToken = response.accessToken
        self.refreshToken = response.refreshToken
        self.tokenExpiresAt = Date(timeIntervalSince1970: TimeInterval(response.expiresAt))
        self.athlete = response.athlete

        saveTokens()
    }

    func refreshAccessToken() async throws {
        guard let refreshToken else { return }

        let url = URL(string: "\(baseURL)/oauth/token")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let params = [
            "client_id=\(clientID)",
            "client_secret=\(clientSecret)",
            "refresh_token=\(refreshToken)",
            "grant_type=refresh_token"
        ].joined(separator: "&")
        request.httpBody = params.data(using: .utf8)

        let (data, _) = try await URLSession.shared.data(for: request)
        let response = try JSONDecoder().decode(RefreshResponse.self, from: data)

        self.accessToken = response.accessToken
        self.refreshToken = response.refreshToken
        self.tokenExpiresAt = Date(timeIntervalSince1970: TimeInterval(response.expiresAt))

        saveTokens()
    }

    // MARK: - API Calls

    func getAthlete() async throws -> StravaAthlete {
        try await ensureValidToken()
        return try await get("/athlete")
    }

    func getActivities(days: Int = 90) async throws -> [StravaActivity] {
        try await ensureValidToken()

        let after = Int(Date().addingTimeInterval(-Double(days * 86400)).timeIntervalSince1970)
        var allActivities: [StravaActivity] = []
        var page = 1

        while true {
            let activities: [StravaActivity] = try await get(
                "/athlete/activities?after=\(after)&per_page=200&page=\(page)"
            )
            let cycling = activities.filter { ["Ride", "VirtualRide", "GravelRide", "MountainBikeRide"].contains($0.type) }
            allActivities.append(contentsOf: cycling)
            if activities.count < 200 { break }
            page += 1
        }

        return allActivities
    }

    func getActivityStreams(activityID: Int) async throws -> [StravaStream] {
        try await ensureValidToken()
        let keys = "time,watts,heartrate,cadence,altitude,velocity_smooth"
        return try await get("/activities/\(activityID)/streams?keys=\(keys)&key_type=time&resolution=high")
    }

    // MARK: - Private Helpers

    private func get<T: Decodable>(_ path: String) async throws -> T {
        let url = URL(string: "\(apiURL)\(path)")!
        var request = URLRequest(url: url)
        request.setValue("Bearer \(accessToken ?? "")", forHTTPHeaderField: "Authorization")

        let (data, _) = try await URLSession.shared.data(for: request)
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(T.self, from: data)
    }

    private func ensureValidToken() async throws {
        if let expiresAt = tokenExpiresAt, expiresAt < Date() {
            try await refreshAccessToken()
        }
    }

    // MARK: - Token Persistence

    private func saveTokens() {
        UserDefaults.standard.set(accessToken, forKey: "strava_access_token")
        UserDefaults.standard.set(refreshToken, forKey: "strava_refresh_token")
        if let expiresAt = tokenExpiresAt {
            UserDefaults.standard.set(expiresAt.timeIntervalSince1970, forKey: "strava_token_expires")
        }
        if let athlete, let data = try? JSONEncoder().encode(athlete) {
            UserDefaults.standard.set(data, forKey: "strava_athlete")
        }
    }

    private func loadTokens() {
        accessToken = UserDefaults.standard.string(forKey: "strava_access_token")
        refreshToken = UserDefaults.standard.string(forKey: "strava_refresh_token")
        let expires = UserDefaults.standard.double(forKey: "strava_token_expires")
        if expires > 0 { tokenExpiresAt = Date(timeIntervalSince1970: expires) }
        if let data = UserDefaults.standard.data(forKey: "strava_athlete") {
            athlete = try? JSONDecoder().decode(StravaAthlete.self, from: data)
        }
    }

    func logout() {
        accessToken = nil
        refreshToken = nil
        tokenExpiresAt = nil
        athlete = nil
        UserDefaults.standard.removeObject(forKey: "strava_access_token")
        UserDefaults.standard.removeObject(forKey: "strava_refresh_token")
        UserDefaults.standard.removeObject(forKey: "strava_token_expires")
        UserDefaults.standard.removeObject(forKey: "strava_athlete")
    }
}

// MARK: - ASWebAuthenticationPresentationContextProviding

extension StravaService: ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = scene.windows.first else {
            return ASPresentationAnchor()
        }
        return window
    }
}

// MARK: - Errors

enum StravaError: LocalizedError {
    case authCancelled
    case notConfigured

    var errorDescription: String? {
        switch self {
        case .authCancelled: return "Authentication was cancelled."
        case .notConfigured: return "Strava API credentials not configured."
        }
    }
}

// MARK: - Token Response Models

private struct TokenResponse: Decodable {
    let accessToken: String
    let refreshToken: String
    let expiresAt: Int
    let athlete: StravaAthlete

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresAt = "expires_at"
        case athlete
    }
}

private struct RefreshResponse: Decodable {
    let accessToken: String
    let refreshToken: String
    let expiresAt: Int

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresAt = "expires_at"
    }
}
