import Foundation

enum SalaAuthError: LocalizedError {
    case serverError(String)
    case networkUnavailable
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .serverError(let message):
            return message
        case .networkUnavailable:
            return "無法連線至 Sala 伺服器，請確認後端服務已啟動。"
        case .invalidResponse:
            return "伺服器回應格式異常，請稍後再試。"
        }
    }
}

struct ServerUserDTO: Codable {
    let id: Int
    let username: String
    let name: String
    let birthDate: String          // "YYYY-MM-DD"
    let hasExactBirthTime: Bool
    let birthHour: Int
    let birthMinute: Int
    let birthRegion: String
    let createdAt: String
    let updatedAt: String

    func toLocalProfile() -> LocalUserProfile {
        let df = DateFormatter()
        df.calendar = Calendar(identifier: .gregorian)
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "yyyy-MM-dd"
        let parsedDate = df.date(from: birthDate) ?? Date()
        let region = BirthRegion(rawValue: birthRegion) ?? .macauHK

        return LocalUserProfile(
            username: username,
            name: name,
            birthDate: parsedDate,
            hasExactBirthTime: hasExactBirthTime,
            birthHour: birthHour,
            birthMinute: birthMinute,
            birthRegion: region,
            createdAt: ISO8601DateFormatter().date(from: createdAt) ?? Date()
        )
    }
}

struct AuthResponseDTO: Codable {
    let token: String
    let user: ServerUserDTO
}

struct ProfileResponseDTO: Codable {
    let user: ServerUserDTO
}

struct UsernameCheckDTO: Codable {
    let available: Bool
    let message: String
}

private struct ErrorResponseDTO: Codable {
    let error: String
}

/// Sala 後端會員系統 API 客戶端
/// 上架前請將 Info.plist 中的 `SALA_API_BASE_URL`（或下方 productionBaseURL）改為正式 HTTPS 網域
final class SalaAuthAPI {
    static let shared = SalaAuthAPI()

    /// 正式上線的雲端後端 HTTPS 網址（部署 Railway / Render 後填入此處或 Info.plist 的 SALA_API_BASE_URL）
    private static let productionBaseURL = "https://sala-tarot-backend.onrender.com"

    let baseURL: String

    var privacyPolicyURL: URL {
        URL(string: "\(baseURL)/privacy") ?? URL(string: "https://example.com/privacy")!
    }

    var termsOfUseURL: URL {
        URL(string: "\(baseURL)/terms") ?? URL(string: "https://example.com/terms")!
    }

    var supportURL: URL {
        URL(string: "\(baseURL)/support") ?? URL(string: "https://example.com/support")!
    }

    private let session: URLSession

    private init() {
        let infoURL = (Bundle.main.object(forInfoDictionaryKey: "SALA_API_BASE_URL") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))

        if let infoURL, !infoURL.isEmpty {
            self.baseURL = infoURL
        } else if !Self.productionBaseURL.isEmpty {
            self.baseURL = Self.productionBaseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        } else {
            #if targetEnvironment(simulator)
            self.baseURL = "http://127.0.0.1:8787"
            #else
            // 開發測試用：實體 iPhone 透過同一個 Wi-Fi 連線至本機 Mac 的 Sala 後端
            self.baseURL = "http://192.168.50.24:8787"
            #endif
        }

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 20
        self.session = URLSession(configuration: config)
    }

    func checkUsername(_ username: String) async throws -> UsernameCheckDTO {
        let encoded = username.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? username
        guard let url = URL(string: "\(baseURL)/api/auth/check-username?username=\(encoded)") else {
            throw SalaAuthError.invalidResponse
        }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        return try await perform(request, responseType: UsernameCheckDTO.self)
    }

    func register(
        username: String,
        password: String,
        name: String,
        birthDate: Date,
        hasExactBirthTime: Bool,
        birthHour: Int,
        birthMinute: Int,
        birthRegion: BirthRegion
    ) async throws -> AuthResponseDTO {
        guard let url = URL(string: "\(baseURL)/api/auth/register") else {
            throw SalaAuthError.invalidResponse
        }
        let body: [String: Any] = [
            "username": username,
            "password": password,
            "name": name,
            "birthDate": formatBirthDate(birthDate),
            "hasExactBirthTime": hasExactBirthTime,
            "birthHour": birthHour,
            "birthMinute": birthMinute,
            "birthRegion": birthRegion.rawValue
        ]
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return try await perform(request, responseType: AuthResponseDTO.self)
    }

    func login(username: String, password: String) async throws -> AuthResponseDTO {
        guard let url = URL(string: "\(baseURL)/api/auth/login") else {
            throw SalaAuthError.invalidResponse
        }
        let body: [String: Any] = [
            "username": username,
            "password": password
        ]
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return try await perform(request, responseType: AuthResponseDTO.self)
    }

    func updateProfile(
        token: String,
        name: String,
        birthDate: Date,
        hasExactBirthTime: Bool,
        birthHour: Int,
        birthMinute: Int,
        birthRegion: BirthRegion
    ) async throws -> ServerUserDTO {
        guard let url = URL(string: "\(baseURL)/api/profile") else {
            throw SalaAuthError.invalidResponse
        }
        let body: [String: Any] = [
            "name": name,
            "birthDate": formatBirthDate(birthDate),
            "hasExactBirthTime": hasExactBirthTime,
            "birthHour": birthHour,
            "birthMinute": birthMinute,
            "birthRegion": birthRegion.rawValue
        ]
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let response = try await perform(request, responseType: ProfileResponseDTO.self)
        return response.user
    }

    func logout(token: String) async {
        guard let url = URL(string: "\(baseURL)/api/auth/logout") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        _ = try? await session.data(for: request)
    }

    func deleteAccount(token: String) async throws {
        guard let url = URL(string: "\(baseURL)/api/account") else {
            throw SalaAuthError.invalidResponse
        }
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw SalaAuthError.networkUnavailable
        }

        guard let http = response as? HTTPURLResponse else {
            throw SalaAuthError.invalidResponse
        }
        if !(200...299).contains(http.statusCode) {
            if let errDTO = try? JSONDecoder().decode(ErrorResponseDTO.self, from: data) {
                throw SalaAuthError.serverError(errDTO.error)
            }
            throw SalaAuthError.serverError("刪除帳號失敗（狀態碼 \(http.statusCode)）")
        }
    }

    private func perform<T: Decodable>(_ request: URLRequest, responseType: T.Type) async throws -> T {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw SalaAuthError.networkUnavailable
        }

        guard let http = response as? HTTPURLResponse else {
            throw SalaAuthError.invalidResponse
        }

        if (200...299).contains(http.statusCode) {
            do {
                return try JSONDecoder().decode(T.self, from: data)
            } catch {
                throw SalaAuthError.invalidResponse
            }
        } else {
            if let errDTO = try? JSONDecoder().decode(ErrorResponseDTO.self, from: data) {
                throw SalaAuthError.serverError(errDTO.error)
            }
            throw SalaAuthError.serverError("操作失敗（狀態碼 \(http.statusCode)）")
        }
    }

    private func formatBirthDate(_ date: Date) -> String {
        let df = DateFormatter()
        df.calendar = Calendar(identifier: .gregorian)
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "yyyy-MM-dd"
        return df.string(from: date)
    }
}
