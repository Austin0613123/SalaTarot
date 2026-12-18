import SwiftUI

/// Sala 快速體驗與會員註冊／登入頁（支援 2 秒訪客免註冊直接抽牌，以及課金前平滑升級為雲端會員）
struct WelcomeLoginView: View {
    enum AuthMode: String, CaseIterable {
        case guest = "快速體驗"
        case register = "註冊帳號"
        case login = "會員登入"
    }

    var isModal: Bool = false
    var modalSubtitle: String? = nil
    var initialMode: AuthMode = .guest

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var profileStore: UserProfileStore

    @State private var mode: AuthMode = .guest
    @State private var username: String = ""
    @State private var password: String = ""
    @State private var confirmPassword: String = ""
    @State private var inputName: String = ""

    @State private var birthDate: Date = {
        var comps = DateComponents()
        comps.year = 1998
        comps.month = 6
        comps.day = 15
        return Calendar(identifier: .gregorian).date(from: comps) ?? Date()
    }()
    @State private var hasExactBirthTime: Bool = false
    @State private var birthTime: Date = {
        var comps = DateComponents()
        comps.hour = 12
        comps.minute = 0
        return Calendar(identifier: .gregorian).date(from: comps) ?? Date()
    }()
    @State private var birthRegion: BirthRegion = .macauHK

    @State private var usernameCheckMessage: String?
    @State private var isUsernameAvailable: Bool?
    @State private var localValidationError: String?

    @FocusState private var focusedField: Field?

    private enum Field {
        case username, password, confirmPassword, name
    }

    private var availableModes: [AuthMode] {
        isModal ? [.register, .login] : [.guest, .login, .register]
    }

    var body: some View {
        ZStack {
            StarfieldBackgroundView(mode: .tarot)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    if isModal {
                        HStack {
                            Spacer()
                            Button {
                                dismiss()
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(AppTheme.espressoInk)
                                    .padding(9)
                                    .background(Circle().fill(AppTheme.creamCard))
                            }
                            .buttonStyle(.plain)
                        }
                    } else {
                        Spacer(minLength: 8)
                    }

                    SalaWindowCard(title: "@sala_tarot · \(mode.rawValue)", accentColor: AppTheme.espressoInk) {
                        VStack(spacing: 14) {
                            SalaSunEyeEmblem(size: 52, color: AppTheme.bronzeGold)

                            VStack(spacing: 4) {
                                Text("Sala")
                                    .font(.system(size: 32, weight: .bold, design: .serif))
                                    .tracking(4)
                                    .foregroundColor(AppTheme.espressoInk)

                                Text(modalSubtitle ?? "鹽和她的治癒者 · 塔羅、星盤與天使指引")
                                    .font(.system(size: 12.5, weight: .medium, design: .rounded))
                                    .foregroundColor(AppTheme.textSecondary)
                                    .multilineTextAlignment(.center)
                            }

                            // 模式切換
                            HStack(spacing: 5) {
                                ForEach(availableModes, id: \.self) { tab in
                                    let isSelected = mode == tab
                                    Button {
                                        HapticManager.lightTap()
                                        withAnimation(.easeInOut(duration: 0.2)) {
                                            mode = tab
                                            localValidationError = nil
                                            profileStore.errorMessage = nil
                                        }
                                    } label: {
                                        Text(tab.rawValue)
                                            .font(.system(size: 13.5, weight: isSelected ? .bold : .medium, design: .rounded))
                                            .foregroundColor(isSelected ? .white : AppTheme.espressoInk)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 9)
                                            .background(
                                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                                    .fill(isSelected ? AppTheme.espressoInk : Color.clear)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(4)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(AppTheme.creamMid)
                            )

                            if mode != .guest {
                                // 帳號欄位
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text("帳號")
                                            .font(.system(size: 14, weight: .bold, design: .serif))
                                            .foregroundColor(AppTheme.espressoInk)
                                        Spacer()
                                        if mode == .register, let msg = usernameCheckMessage, let available = isUsernameAvailable {
                                            Text(msg)
                                                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                                                .foregroundColor(available ? AppTheme.sageAccent : AppTheme.roseAccent)
                                        }
                                    }

                                    TextField("英文字母或數字（3–24 碼）", text: $username)
                                        .focused($focusedField, equals: .username)
                                        .textInputAutocapitalization(.never)
                                        .autocorrectionDisabled()
                                        .font(.system(size: 15, weight: .medium, design: .rounded))
                                        .foregroundColor(AppTheme.espressoInk)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 12)
                                        .background(inputBoxBackground)
                                        .onChange(of: username) { _, newValue in
                                            if mode == .register {
                                                usernameCheckMessage = nil
                                                isUsernameAvailable = nil
                                                let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                                                if trimmed.count >= 3 {
                                                    Task {
                                                        await checkUsernameAvailability(trimmed)
                                                    }
                                                }
                                            }
                                        }
                                }

                                // 密碼欄位
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("密碼")
                                        .font(.system(size: 14, weight: .bold, design: .serif))
                                        .foregroundColor(AppTheme.espressoInk)

                                    SecureField(mode == .register ? "請設定至少 6 碼密碼" : "請輸入密碼", text: $password)
                                        .focused($focusedField, equals: .password)
                                        .font(.system(size: 15, weight: .medium, design: .rounded))
                                        .foregroundColor(AppTheme.espressoInk)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 12)
                                        .background(inputBoxBackground)
                                }
                            }

                            if mode == .register {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("確認密碼")
                                        .font(.system(size: 14, weight: .bold, design: .serif))
                                        .foregroundColor(AppTheme.espressoInk)

                                    SecureField("再次輸入密碼", text: $confirmPassword)
                                        .focused($focusedField, equals: .confirmPassword)
                                        .font(.system(size: 15, weight: .medium, design: .rounded))
                                        .foregroundColor(AppTheme.espressoInk)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 12)
                                        .background(inputBoxBackground)
                                }
                            }

                            if mode == .guest || mode == .register {
                                // 姓名輸入
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("你的名字或暱稱")
                                        .font(.system(size: 14, weight: .bold, design: .serif))
                                        .foregroundColor(AppTheme.espressoInk)

                                    TextField("例如：小鹽、Austin", text: $inputName)
                                        .focused($focusedField, equals: .name)
                                        .font(.system(size: 15, weight: .medium, design: .rounded))
                                        .foregroundColor(AppTheme.espressoInk)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 12)
                                        .background(inputBoxBackground)
                                }

                                // 出生日期
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("出生日期")
                                        .font(.system(size: 14, weight: .bold, design: .serif))
                                        .foregroundColor(AppTheme.espressoInk)

                                    DatePicker(
                                        "生日",
                                        selection: $birthDate,
                                        in: ...Date(),
                                        displayedComponents: .date
                                    )
                                    .datePickerStyle(.compact)
                                    .labelsHidden()
                                    .environment(\.locale, Locale(identifier: "zh_Hant_TW"))
                                    .tint(AppTheme.bronzeGold)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(inputBoxBackground)
                                }

                                // 具體出生時間（可選）
                                VStack(alignment: .leading, spacing: 10) {
                                    Toggle(isOn: $hasExactBirthTime.animation(.easeInOut(duration: 0.22))) {
                                        Text("具體出生時間（可選）")
                                            .font(.system(size: 14, weight: .bold, design: .serif))
                                            .foregroundColor(AppTheme.espressoInk)
                                    }
                                    .tint(AppTheme.lavenderAccent)

                                    if hasExactBirthTime {
                                        VStack(spacing: 10) {
                                            HStack {
                                                Text("出生時間")
                                                    .font(.system(size: 13.5, weight: .medium, design: .rounded))
                                                    .foregroundColor(AppTheme.textSecondary)
                                                Spacer()
                                                DatePicker(
                                                    "出生時間",
                                                    selection: $birthTime,
                                                    displayedComponents: .hourAndMinute
                                                )
                                                .labelsHidden()
                                                .environment(\.locale, Locale(identifier: "zh_Hant_TW"))
                                                .tint(AppTheme.lavenderAccent)
                                            }

                                            HStack {
                                                Text("出生地區")
                                                    .font(.system(size: 13.5, weight: .medium, design: .rounded))
                                                    .foregroundColor(AppTheme.textSecondary)
                                                Spacer()
                                                Picker("出生地區", selection: $birthRegion) {
                                                    ForEach(BirthRegion.allCases) { region in
                                                        Text(region.rawValue).tag(region)
                                                    }
                                                }
                                                .pickerStyle(.menu)
                                                .tint(AppTheme.espressoInk)
                                            }
                                        }
                                        .padding(12)
                                        .background(
                                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                                .fill(AppTheme.lavenderTint.opacity(0.45))
                                        )
                                        .transition(.opacity.combined(with: .move(edge: .top)))
                                    }
                                }
                            }

                            if let err = localValidationError ?? profileStore.errorMessage {
                                HStack(spacing: 8) {
                                    Image(systemName: "exclamationmark.circle.fill")
                                        .foregroundColor(AppTheme.roseAccent)
                                    Text(err)
                                        .font(.system(size: 12.5, weight: .medium))
                                        .foregroundColor(AppTheme.roseAccent)
                                    Spacer()
                                }
                                .padding(11)
                                .background(
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .fill(AppTheme.roseTint.opacity(0.75))
                                )
                            }

                            Button {
                                focusedField = nil
                                Task {
                                    await handleSubmit()
                                }
                            } label: {
                                if profileStore.isSubmitting {
                                    ProgressView()
                                        .tint(.white)
                                } else {
                                    Text(submitButtonTitle)
                                }
                            }
                            .buttonStyle(GoldPrimaryButtonStyle(accentColor: AppTheme.espressoInk))
                            .disabled(profileStore.isSubmitting || !canSubmit)
                            .opacity((profileStore.isSubmitting || !canSubmit) ? 0.45 : 1.0)
                            .padding(.top, 2)

                            HStack(spacing: 6) {
                                Image(systemName: mode == .guest ? "sparkles" : "lock.shield")
                                    .font(.system(size: 12))
                                    .foregroundColor(AppTheme.sageAccent)
                                Text(mode == .guest
                                     ? "免註冊即可立即抽牌與查看星盤，未來預約親算時再綁定帳號即可"
                                     : "帳號密碼將加密同步至 Sala 會員系統，抽牌紀錄僅存於本機")
                                    .font(.system(size: 11))
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
        }
        .onAppear {
            mode = isModal ? (initialMode == .guest ? .register : initialMode) : initialMode
            if let existing = profileStore.profile {
                if inputName.isEmpty { inputName = existing.name }
                birthDate = existing.birthDate
                hasExactBirthTime = existing.hasExactBirthTime
                birthRegion = existing.birthRegion
                var c = DateComponents()
                c.hour = existing.birthHour
                c.minute = existing.birthMinute
                if let t = Calendar(identifier: .gregorian).date(from: c) {
                    birthTime = t
                }
            }
        }
        .onTapGesture {
            focusedField = nil
        }
    }

    private var submitButtonTitle: String {
        switch mode {
        case .guest: return "開始今日占卜"
        case .register: return isModal ? "完成註冊並繼續" : "註冊並進入 Sala"
        case .login: return isModal ? "登入並繼續" : "登入 Sala"
        }
    }

    private var inputBoxBackground: some View {
        RoundedRectangle(cornerRadius: 13, style: .continuous)
            .fill(AppTheme.creamMid)
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(AppTheme.espressoInk.opacity(0.22), lineWidth: 1)
            )
    }

    private var canSubmit: Bool {
        let n = inputName.trimmingCharacters(in: .whitespacesAndNewlines)
        if mode == .guest {
            return !n.isEmpty
        }
        let u = username.trimmingCharacters(in: .whitespacesAndNewlines)
        if mode == .login {
            return !u.isEmpty && !password.isEmpty
        }
        return u.count >= 3 && password.count >= 6 && !confirmPassword.isEmpty && !n.isEmpty
    }

    private func checkUsernameAvailability(_ candidate: String) async {
        try? await Task.sleep(nanoseconds: 350_000_000)
        guard username.trimmingCharacters(in: .whitespacesAndNewlines) == candidate else { return }
        if let result = try? await SalaAuthAPI.shared.checkUsername(candidate) {
            if username.trimmingCharacters(in: .whitespacesAndNewlines) == candidate {
                isUsernameAvailable = result.available
                usernameCheckMessage = result.message
            }
        }
    }

    private func handleSubmit() async {
        localValidationError = nil
        profileStore.errorMessage = nil

        let cal = Calendar(identifier: .gregorian)
        let hour = cal.component(.hour, from: birthTime)
        let minute = cal.component(.minute, from: birthTime)

        if mode == .guest {
            profileStore.enterAsGuest(
                name: inputName,
                birthDate: birthDate,
                hasExactBirthTime: hasExactBirthTime,
                birthHour: hour,
                birthMinute: minute,
                birthRegion: birthRegion
            )
            HapticManager.success()
            if isModal { dismiss() }
            return
        }

        let trimmedUser = username.trimmingCharacters(in: .whitespacesAndNewlines)

        if mode == .login {
            let ok = await profileStore.login(username: trimmedUser, password: password)
            if ok {
                HapticManager.success()
                if isModal { dismiss() }
            }
            return
        }

        if password != confirmPassword {
            localValidationError = "兩次輸入的密碼不一致，請再確認一次。"
            return
        }
        if password.count < 6 {
            localValidationError = "密碼長度至少需要 6 個字元。"
            return
        }

        let ok = await profileStore.register(
            username: trimmedUser,
            password: password,
            name: inputName,
            birthDate: birthDate,
            hasExactBirthTime: hasExactBirthTime,
            birthHour: hour,
            birthMinute: minute,
            birthRegion: birthRegion
        )
        if ok {
            HapticManager.success()
            if isModal { dismiss() }
        }
    }
}
