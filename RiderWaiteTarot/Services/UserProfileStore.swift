import Foundation
import Security
import SwiftUI

enum BirthRegion: String, Codable, CaseIterable, Identifiable {
    case macauHK = "澳門 / 香港"
    case taiwan = "台灣"
    case china = "中國大陸"
    case malaysiaSG = "馬來西亞 / 新加坡"

    var id: String { rawValue }

    var latitude: Double {
        switch self {
        case .macauHK: return 22.20
        case .taiwan: return 25.03
        case .china: return 31.23
        case .malaysiaSG: return 3.14
        }
    }

    var longitude: Double {
        switch self {
        case .macauHK: return 113.55
        case .taiwan: return 121.56
        case .china: return 121.47
        case .malaysiaSG: return 101.69
        }
    }

    var utcOffsetHours: Double { 8.0 }
}

struct LocalUserProfile: Codable, Equatable {
    var username: String
    var name: String
    var birthDate: Date
    var hasExactBirthTime: Bool
    var birthHour: Int
    var birthMinute: Int
    var birthRegion: BirthRegion
    var createdAt: Date

    init(
        username: String = "",
        name: String,
        birthDate: Date,
        hasExactBirthTime: Bool = false,
        birthHour: Int = 12,
        birthMinute: Int = 0,
        birthRegion: BirthRegion = .macauHK,
        createdAt: Date = Date()
    ) {
        self.username = username
        self.name = name
        self.birthDate = birthDate
        self.hasExactBirthTime = hasExactBirthTime
        self.birthHour = birthHour
        self.birthMinute = birthMinute
        self.birthRegion = birthRegion
        self.createdAt = createdAt
    }

    var effectiveBirthComponents: (year: Int, month: Int, day: Int, hour: Int, minute: Int) {
        let cal = Calendar(identifier: .gregorian)
        let comps = cal.dateComponents([.year, .month, .day], from: birthDate)
        return (
            year: comps.year ?? 1998,
            month: comps.month ?? 1,
            day: comps.day ?? 1,
            hour: hasExactBirthTime ? birthHour : 12,
            minute: hasExactBirthTime ? birthMinute : 0
        )
    }

    var formattedBirthday: String {
        let df = DateFormatter()
        df.calendar = Calendar(identifier: .gregorian)
        df.locale = Locale(identifier: "zh_Hant_TW")
        df.dateFormat = "yyyy年M月d日"
        let base = df.string(from: birthDate)
        if hasExactBirthTime {
            return String(format: "%@ %02d:%02d", base, birthHour, birthMinute)
        }
        return base
    }
}

/// 會員登入狀態管理：串接 SalaBackend 強制帳號唯一性與密碼驗證，並將 Token 安全儲存於 Keychain
@MainActor
final class UserProfileStore: ObservableObject {
    static let shared = UserProfileStore()

    @Published private(set) var profile: LocalUserProfile?
    @Published private(set) var authToken: String?
    @Published private(set) var isSubmitting = false
    @Published var errorMessage: String?

    private let profileKey = "sala_member_profile_v3"
    private let fallbackTokenKey = "sala_auth_token_fallback_v1"
    private let keychainAccount = "sala_auth_token_v1"

    private init() {
        load()
        if let profile {
            let ns = profile.username.isEmpty ? "guest_local" : profile.username
            ReadingStorage.shared.switchUser(username: ns)
        }
    }

    /// 是否已完成基本設定進入主畫面（包含訪客快速體驗與正式雲端會員）
    var hasEnteredApp: Bool {
        profile != nil
    }

    /// 是否已登入 Sala 雲端會員帳號（可進行付費預約與點蠟燭）
    var isSignedIn: Bool {
        guard let profile, !profile.username.isEmpty, let authToken, !authToken.isEmpty else {
            return false
        }
        return true
    }

    var isGuest: Bool {
        profile != nil && !isSignedIn
    }

    func enterAsGuest(
        name: String,
        birthDate: Date,
        hasExactBirthTime: Bool,
        birthHour: Int,
        birthMinute: Int,
        birthRegion: BirthRegion
    ) {
        errorMessage = nil
        deleteToken()
        authToken = nil
        let guest = LocalUserProfile(
            username: "",
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            birthDate: birthDate,
            hasExactBirthTime: hasExactBirthTime,
            birthHour: birthHour,
            birthMinute: birthMinute,
            birthRegion: birthRegion
        )
        profile = guest
        persistProfile()
        ReadingStorage.shared.switchUser(username: "guest_local")
    }

    var displayName: String {
        profile?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    var username: String {
        profile?.username ?? ""
    }

    var natalChart: NatalChart? {
        guard let profile else { return nil }
        return AstrologyEngine.calculateChart(for: profile)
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
    ) async -> Bool {
        errorMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            let response = try await SalaAuthAPI.shared.register(
                username: username.trimmingCharacters(in: .whitespacesAndNewlines),
                password: password,
                name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                birthDate: birthDate,
                hasExactBirthTime: hasExactBirthTime,
                birthHour: birthHour,
                birthMinute: birthMinute,
                birthRegion: birthRegion
            )
            saveToken(response.token)
            let local = response.user.toLocalProfile()
            profile = local
            persistProfile()
            ReadingStorage.shared.switchUser(username: local.username)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func login(username: String, password: String) async -> Bool {
        errorMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            let response = try await SalaAuthAPI.shared.login(
                username: username.trimmingCharacters(in: .whitespacesAndNewlines),
                password: password
            )
            saveToken(response.token)
            let local = response.user.toLocalProfile()
            profile = local
            persistProfile()
            ReadingStorage.shared.switchUser(username: local.username)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func updateProfile(
        name: String,
        birthDate: Date,
        hasExactBirthTime: Bool,
        birthHour: Int,
        birthMinute: Int,
        birthRegion: BirthRegion
    ) async -> Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            errorMessage = "名字不可為空。"
            return false
        }

        // 訪客模式直接更新本機資料
        if isGuest {
            profile = LocalUserProfile(
                username: "",
                name: trimmedName,
                birthDate: birthDate,
                hasExactBirthTime: hasExactBirthTime,
                birthHour: birthHour,
                birthMinute: birthMinute,
                birthRegion: birthRegion
            )
            persistProfile()
            return true
        }

        guard let token = authToken ?? loadToken() else {
            errorMessage = "登入狀態已失效，請重新登入。"
            return false
        }
        errorMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            let updatedDTO = try await SalaAuthAPI.shared.updateProfile(
                token: token,
                name: trimmedName,
                birthDate: birthDate,
                hasExactBirthTime: hasExactBirthTime,
                birthHour: birthHour,
                birthMinute: birthMinute,
                birthRegion: birthRegion
            )
            profile = updatedDTO.toLocalProfile()
            persistProfile()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func signOut() {
        let token = authToken ?? loadToken()
        deleteToken()
        authToken = nil
        profile = nil
        errorMessage = nil
        UserDefaults.standard.removeObject(forKey: profileKey)
        if let token {
            Task {
                await SalaAuthAPI.shared.logout(token: token)
            }
        }
    }

    func deleteAccount() async -> Bool {
        // 訪客模式僅清除本機資料
        if isGuest {
            deleteToken()
            authToken = nil
            profile = nil
            errorMessage = nil
            UserDefaults.standard.removeObject(forKey: profileKey)
            return true
        }

        guard let token = authToken ?? loadToken() else {
            errorMessage = "登入狀態已失效，請重新登入後再刪除帳號。"
            return false
        }

        errorMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await SalaAuthAPI.shared.deleteAccount(token: token)
            deleteToken()
            authToken = nil
            profile = nil
            UserDefaults.standard.removeObject(forKey: profileKey)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - Profile Persistence

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: profileKey),
              let decoded = try? JSONDecoder().decode(LocalUserProfile.self, from: data) else {
            self.authToken = nil
            self.profile = nil
            return
        }
        if decoded.username.isEmpty {
            // 訪客快速體驗資料
            self.authToken = nil
            self.profile = decoded
            return
        }
        let restoredToken = loadToken()
        guard let restoredToken, !restoredToken.isEmpty else {
            self.authToken = nil
            self.profile = nil
            return
        }
        self.authToken = restoredToken
        self.profile = decoded
    }

    private func persistProfile() {
        if let profile, let encoded = try? JSONEncoder().encode(profile) {
            UserDefaults.standard.set(encoded, forKey: profileKey)
        }
    }

    // MARK: - Token Storage（優先使用 Keychain，無簽章模擬器環境自動降級至本機沙盒保存）

    private func saveToken(_ token: String) {
        authToken = token
        deleteToken()
        guard let data = token.data(using: .utf8) else { return }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "com.austin0613.SalaTarot",
            kSecAttrAccount as String: keychainAccount,
            kSecValueData as String: data
        ]
        let status = SecItemAdd(query as CFDictionary, nil)
        if status != errSecSuccess {
            UserDefaults.standard.set(token, forKey: fallbackTokenKey)
        }
    }

    private func loadToken() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "com.austin0613.SalaTarot",
            kSecAttrAccount as String: keychainAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecSuccess, let data = result as? Data, let token = String(data: data, encoding: .utf8) {
            return token
        }
        return UserDefaults.standard.string(forKey: fallbackTokenKey)
    }

    private func deleteToken() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "com.austin0613.SalaTarot",
            kSecAttrAccount as String: keychainAccount
        ]
        SecItemDelete(query as CFDictionary)
        UserDefaults.standard.removeObject(forKey: fallbackTokenKey)
    }
}
