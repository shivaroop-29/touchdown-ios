import Foundation
import AuthenticationServices
import CryptoKit

// ── Cognito config ─────────────────────────────────────────────────────────────
private let COGNITO_DOMAIN    = "https://touchdowntrips-auth.auth.us-east-1.amazoncognito.com"
private let CLIENT_ID         = "vudrse7k5s1fo4cm9u925k03c"
private let REGION            = "us-east-1"
private let REDIRECT_URI      = "detoura://auth/callback"  // Custom URL scheme

// ── Storage keys ───────────────────────────────────────────────────────────────
private let K_USER    = "dtr_user"
private let K_ACCESS  = "dtr_access"
private let K_ID      = "dtr_id"
private let K_REFRESH = "dtr_refresh"

// ── Error ──────────────────────────────────────────────────────────────────────
enum AuthError: LocalizedError {
    case cognitoError(code: String, message: String)
    case tokenExchangeFailed
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .cognitoError(let code, let msg): return friendlyError(code: code, raw: msg)
        case .tokenExchangeFailed:             return "Sign in failed. Please try again."
        case .unknown(let m):                  return m
        }
    }
}

func friendlyError(code: String, raw: String) -> String {
    let map: [String: String] = [
        "NotAuthorizedException":    "Incorrect email or password.",
        "UserNotFoundException":     "No account found with that email.",
        "UsernameExistsException":   "An account with this email already exists.",
        "CodeMismatchException":     "That code is incorrect. Please try again.",
        "ExpiredCodeException":      "Code expired — request a new one.",
        "InvalidPasswordException":  "Password must be at least 8 characters with uppercase, lowercase and numbers.",
        "LimitExceededException":    "Too many attempts. Please wait a moment.",
        "UserNotConfirmedException": "Please verify your email before signing in.",
        "InvalidParameterException": raw.lowercased().contains("password") ? "Password must be at least 8 characters." : raw,
    ]
    return map[code] ?? raw
}

// ── Auth Manager ───────────────────────────────────────────────────────────────
@MainActor
final class AuthManager: ObservableObject {
    @Published var currentUser: AuthUser?

    private var pkceVerifier:   String?
    private var pkceState:      String?
    private var oauthSession:   ASWebAuthenticationSession?

    init() {
        currentUser = loadStoredUser()
    }

    // ── Sign in ────────────────────────────────────────────────────────────────
    func signIn(email: String, password: String) async throws {
        let data = try await cognitoPost("InitiateAuth", body: [
            "AuthFlow":       "USER_PASSWORD_AUTH",
            "ClientId":       CLIENT_ID,
            "AuthParameters": ["USERNAME": email, "PASSWORD": password],
        ])
        guard let result = data["AuthenticationResult"] as? [String: Any],
              let access  = result["AccessToken"]  as? String,
              let id      = result["IdToken"]      as? String
        else { throw AuthError.tokenExchangeFailed }
        let refresh = result["RefreshToken"] as? String
        currentUser = try storeSession(access: access, id: id, refresh: refresh)
    }

    // ── Sign up ────────────────────────────────────────────────────────────────
    func signUp(email: String, password: String, name: String) async throws {
        _ = try await cognitoPost("SignUp", body: [
            "ClientId":       CLIENT_ID,
            "Username":       email,
            "Password":       password,
            "UserAttributes": [
                ["Name": "email", "Value": email],
                ["Name": "name",  "Value": name ],
            ],
        ])
    }

    // ── Confirm sign up ────────────────────────────────────────────────────────
    func confirmSignUp(email: String, code: String) async throws {
        _ = try await cognitoPost("ConfirmSignUp", body: [
            "ClientId":         CLIENT_ID,
            "Username":         email,
            "ConfirmationCode": code,
        ])
    }

    // ── Resend confirmation code ───────────────────────────────────────────────
    func resendCode(email: String) async throws {
        _ = try await cognitoPost("ResendConfirmationCode", body: [
            "ClientId": CLIENT_ID,
            "Username": email,
        ])
    }

    // ── Sign out ───────────────────────────────────────────────────────────────
    func signOut() {
        [K_USER, K_ACCESS, K_ID, K_REFRESH].forEach {
            UserDefaults.standard.removeObject(forKey: $0)
        }
        currentUser = nil
    }

    // ── Google OAuth (ASWebAuthenticationSession + PKCE) ──────────────────────
    func startGoogleOAuth(from anchor: ASPresentationAnchor) async throws {
        let verifier  = randomBase64url(bytes: 64)
        let challenge = sha256Base64url(verifier)
        let state     = randomBase64url(bytes: 16)

        pkceVerifier = verifier
        pkceState    = state

        var comps = URLComponents(string: "\(COGNITO_DOMAIN)/oauth2/authorize")!
        comps.queryItems = [
            .init(name: "response_type",         value: "code"),
            .init(name: "client_id",             value: CLIENT_ID),
            .init(name: "redirect_uri",          value: REDIRECT_URI),
            .init(name: "scope",                 value: "openid email profile"),
            .init(name: "identity_provider",     value: "Google"),
            .init(name: "code_challenge",        value: challenge),
            .init(name: "code_challenge_method", value: "S256"),
            .init(name: "state",                 value: state),
        ]

        guard let authURL = comps.url else { throw AuthError.unknown("Bad OAuth URL") }

        let callbackURL = try await withCheckedThrowingContinuation { (cont: CheckedContinuation<URL, Error>) in
            let session = ASWebAuthenticationSession(
                url: authURL,
                callbackURLScheme: "detoura"
            ) { [weak self] url, error in
                self?.oauthSession = nil
                if let error { cont.resume(throwing: error) }
                else if let url { cont.resume(returning: url) }
                else { cont.resume(throwing: AuthError.tokenExchangeFailed) }
            }
            session.presentationContextProvider = WindowAnchorProvider(anchor: anchor)
            session.prefersEphemeralWebBrowserSession = false
            oauthSession = session   // retain until callback fires
            session.start()
        }

        try await handleOAuthCallback(url: callbackURL)
    }

    // ── Handle deep-link OAuth callback ───────────────────────────────────────
    func handleOAuthCallback(url: URL) async throws {
        guard let comps = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let code  = comps.queryItems?.first(where: { $0.name == "code" })?.value,
              let state = comps.queryItems?.first(where: { $0.name == "state" })?.value,
              state == pkceState,
              let verifier = pkceVerifier
        else { return }

        pkceVerifier = nil
        pkceState    = nil

        var req = URLRequest(url: URL(string: "\(COGNITO_DOMAIN)/oauth2/token")!)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        let body = [
            "grant_type":    "authorization_code",
            "client_id":     CLIENT_ID,
            "redirect_uri":  REDIRECT_URI,
            "code":          code,
            "code_verifier": verifier,
        ].map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)!)" }
         .joined(separator: "&")
        req.httpBody = body.data(using: .utf8)

        let (data, _) = try await URLSession.shared.data(for: req)
        guard let json    = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let access  = json["access_token"] as? String,
              let id      = json["id_token"]     as? String
        else { throw AuthError.tokenExchangeFailed }

        let refresh = json["refresh_token"] as? String
        currentUser = try storeSession(access: access, id: id, refresh: refresh)
    }

    // ── Cognito REST helper ────────────────────────────────────────────────────
    @discardableResult
    private func cognitoPost(_ target: String, body: [String: Any]) async throws -> [String: Any] {
        var req = URLRequest(url: URL(string: "https://cognito-idp.\(REGION).amazonaws.com/")!)
        req.httpMethod = "POST"
        req.setValue("application/x-amz-json-1.1", forHTTPHeaderField: "Content-Type")
        req.setValue("AWSCognitoIdentityProviderService.\(target)", forHTTPHeaderField: "X-Amz-Target")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, res) = try await URLSession.shared.data(for: req)
        let json = (try? JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]

        guard (res as? HTTPURLResponse)?.statusCode == 200 else {
            let code = json["__type"] as? String ?? "UnknownError"
            let msg  = json["message"] as? String ?? "Auth error"
            throw AuthError.cognitoError(code: code, message: msg)
        }
        return json
    }

    // ── Session storage ────────────────────────────────────────────────────────
    private func storeSession(access: String, id: String, refresh: String?) throws -> AuthUser {
        UserDefaults.standard.set(access,  forKey: K_ACCESS)
        UserDefaults.standard.set(id,      forKey: K_ID)
        if let r = refresh { UserDefaults.standard.set(r, forKey: K_REFRESH) }

        let payload = try decodeJWTPayload(id)
        let email   = payload["email"] as? String ?? ""
        let name    = payload["name"]  as? String ?? email
        let user    = AuthUser(email: email, name: name)

        let encoded = try JSONEncoder().encode(user)
        UserDefaults.standard.set(encoded, forKey: K_USER)
        return user
    }

    private func loadStoredUser() -> AuthUser? {
        guard let data = UserDefaults.standard.data(forKey: K_USER) else { return nil }
        return try? JSONDecoder().decode(AuthUser.self, from: data)
    }

    private func decodeJWTPayload(_ token: String) throws -> [String: Any] {
        let parts = token.components(separatedBy: ".")
        guard parts.count == 3 else { throw AuthError.tokenExchangeFailed }
        var base64 = parts[1]
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        while base64.count % 4 != 0 { base64 += "=" }
        guard let data = Data(base64Encoded: base64),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { throw AuthError.tokenExchangeFailed }
        return json
    }

    // ── PKCE helpers ───────────────────────────────────────────────────────────
    private func randomBase64url(bytes: Int) -> String {
        var buf = [UInt8](repeating: 0, count: bytes)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes, &buf)
        return Data(buf).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    private func sha256Base64url(_ input: String) -> String {
        let data    = Data(input.utf8)
        let digest  = SHA256.hash(data: data)
        return Data(digest).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

// ── ASWebAuthenticationSession anchor ─────────────────────────────────────────
private class WindowAnchorProvider: NSObject, ASWebAuthenticationPresentationContextProviding {
    let anchor: ASPresentationAnchor
    init(anchor: ASPresentationAnchor) { self.anchor = anchor }
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor { anchor }
}
