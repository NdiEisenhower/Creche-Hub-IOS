import Foundation
import WebKit

enum NativeAuthError: LocalizedError {
    case invalidCredentials(String)
    case networkFailure(String)

    var errorDescription: String? {
        switch self {
        case .invalidCredentials(let msg): return msg
        case .networkFailure(let msg): return msg
        }
    }
}

enum NativeAuthService {
    static func login(
        role: LoginRole,
        identifier: String,
        secret: String,
        remember: Bool,
        language: CrecheLanguage,
        completion: @escaping (Result<URL, NativeAuthError>) -> Void
    ) {
        let loginURLString: String
        let fields: [(String, String)]

        switch role {
        case .parent:
            loginURLString = "https://daycare.cagisys.com/portal/parent/login.php?lang=\(language.rawValue)"
            var parentFields: [(String, String)] = [
                ("id_number", identifier.trimmingCharacters(in: .whitespacesAndNewlines)),
                ("contact", secret.trimmingCharacters(in: .whitespacesAndNewlines))
            ]
            if remember {
                parentFields.append(("remember", "1"))
            }
            fields = parentFields

        case .staff:
            loginURLString = "https://daycare.cagisys.com/portal/login.php"
            fields = [
                ("staff_id", identifier.trimmingCharacters(in: .whitespacesAndNewlines)),
                ("pin", secret.trimmingCharacters(in: .whitespacesAndNewlines))
            ]
        }

        guard let loginURL = URL(string: loginURLString) else {
            completion(.failure(.networkFailure("Invalid CrecheHub server URL.")))
            return
        }

        let config = URLSessionConfiguration.ephemeral
        let cookieStorage = HTTPCookieStorage()
        cookieStorage.cookieAcceptPolicy = .always
        config.httpCookieStorage = cookieStorage
        config.httpShouldSetCookies = true
        config.timeoutIntervalForRequest = 20

        let session = URLSession(configuration: config)

        // Warm up PHP session cookie first, then POST credentials
        session.dataTask(with: loginURL) { _, _, initError in
            if let initError = initError {
                DispatchQueue.main.async {
                    completion(.failure(.networkFailure(initError.localizedDescription)))
                }
                return
            }

            var request = URLRequest(url: loginURL)
            request.httpMethod = "POST"
            request.setValue("application/x-www-form-urlencoded; charset=utf-8", forHTTPHeaderField: "Content-Type")
            request.setValue("CrecheHubiOS/1.0", forHTTPHeaderField: "User-Agent")
            request.httpBody = formEncode(fields).data(using: .utf8)

            session.dataTask(with: request) { data, response, error in
                if let error = error {
                    DispatchQueue.main.async {
                        completion(.failure(.networkFailure(error.localizedDescription)))
                    }
                    return
                }

                let finalURL = response?.url ?? loginURL
                let finalPath = finalURL.path.lowercased()
                let isSuccess: Bool
                switch role {
                case .parent:
                    isSuccess = finalPath.contains("/portal/parent/") && !finalPath.hasSuffix("/login.php")
                case .staff:
                    isSuccess = finalPath.contains("/portal/dashboard/")
                }

                guard isSuccess else {
                    let message = extractServerError(from: data) ??
                        (role == .parent
                            ? "Could not sign in. Check your SA ID number and cellphone number."
                            : "Could not sign in. Check your Staff ID and PIN.")
                    DispatchQueue.main.async {
                        completion(.failure(.invalidCredentials(message)))
                    }
                    return
                }

                let cookies = cookieStorage.cookies ?? []
                DispatchQueue.main.async {
                    let webCookieStore = WKWebsiteDataStore.default().httpCookieStore
                    let group = DispatchGroup()
                    for cookie in cookies {
                        group.enter()
                        webCookieStore.setCookie(cookie) {
                            group.leave()
                        }
                    }
                    group.notify(queue: .main) {
                        completion(.success(finalURL))
                    }
                }
            }.resume()
        }.resume()
    }

    private static func formEncode(_ pairs: [(String, String)]) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        return pairs.map { key, value in
            let k = key.addingPercentEncoding(withAllowedCharacters: allowed) ?? key
            let v = value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
            return "\(k)=\(v)"
        }.joined(separator: "&")
    }

    private static func extractServerError(from data: Data?) -> String? {
        guard let data = data, let html = String(data: data, encoding: .utf8) else { return nil }
        let patterns = [
            #"<div[^>]*class="[^"]*err[^"]*"[^>]*>([\s\S]*?)</div>"#,
            #"<p[^>]*class="[^"]*err[^"]*"[^>]*>([\s\S]*?)</p>"#
        ]
        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
               let match = regex.firstMatch(in: html, range: NSRange(html.startIndex..., in: html)),
               let range = Range(match.range(at: 1), in: html) {
                let raw = String(html[range])
                let stripped = raw.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
                    .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if !stripped.isEmpty {
                    return stripped
                }
            }
        }
        return nil
    }
}
