import SwiftUI
import UIKit
import AuthenticationServices

enum AuthViewMode: Hashable { case signIn, signUp, verify }

struct AuthView: View {
    @EnvironmentObject var authManager: AuthManager
    @Environment(\.dismiss) var dismiss

    @State private var mode:     AuthViewMode = .signIn
    @State private var email     = ""
    @State private var password  = ""
    @State private var name      = ""
    @State private var code      = ""
    @State private var loading   = false
    @State private var error:    String? = nil
    @State private var showPw    = false
    @State private var resent    = false

    var body: some View {
        ZStack {
            // Aurora background
            AuroraBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // Top accent line
                    LinearGradient(
                        colors: [.clear, Theme.auroraGreen, Theme.auroraTeal, .clear],
                        startPoint: .leading, endPoint: .trailing
                    )
                    .frame(height: 1)

                    VStack(spacing: 24) {
                        // ── Header ─────────────────────────────────────────
                        header
                            .padding(.top, 32)

                        if mode == .verify {
                            verifyForm
                        } else {
                            tabSwitcher
                            googleButton
                            divider
                            emailForm
                        }
                    }
                    .padding(.horizontal, 28)
                    .padding(.bottom, 40)
                }
            }
        }
        .background(Color(hex: "030c1a"))
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color(hex: "030c1a"))
    }

    // ── Header ─────────────────────────────────────────────────────────────────
    var header: some View {
        VStack(spacing: 6) {
            Text(mode == .verify ? "Check your inbox" : "Welcome to Detoura")
                .font(.display(30))
                .foregroundColor(Theme.textPrimary)

            Text(headerSubtitle)
                .font(.body(13))
                .foregroundColor(Theme.textMuted)
                .multilineTextAlignment(.center)
        }
    }

    var headerSubtitle: String {
        switch mode {
        case .verify:  return "We sent a verification code to \(email)"
        case .signIn:  return "Sign in to save and revisit your itineraries"
        case .signUp:  return "Create your free account"
        }
    }

    // ── Tab switcher ───────────────────────────────────────────────────────────
    var tabSwitcher: some View {
        HStack(spacing: 4) {
            ForEach([AuthViewMode.signIn, .signUp], id: \.self) { m in
                Button {
                    withAnimation(.spring(response: 0.25)) { mode = m; error = nil }
                } label: {
                    Text(m == .signIn ? "Sign in" : "Create account")
                        .font(.mono(11))
                        .foregroundColor(mode == m ? Theme.textPrimary : Theme.textMuted)
                        .tracking(1)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(mode == m ? Theme.cardBgStrong : .clear)
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                }
            }
        }
        .padding(4)
        .background(Theme.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 13))
    }

    // ── Google button ──────────────────────────────────────────────────────────
    var googleButton: some View {
        Button {
            Task { await signInWithGoogle() }
        } label: {
            HStack(spacing: 10) {
                GoogleLogoView()
                Text("Continue with Google")
                    .font(.body(15))
                    .foregroundColor(Theme.textPrimary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Theme.cardBg)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(Theme.glassBorder, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .disabled(loading)
    }

    // ── Divider ────────────────────────────────────────────────────────────────
    var divider: some View {
        HStack(spacing: 12) {
            Rectangle().fill(Theme.glassBorderWeak).frame(height: 1)
            Text("OR")
                .font(.mono(9))
                .foregroundColor(Theme.textMuted.opacity(0.5))
                .tracking(2)
            Rectangle().fill(Theme.glassBorderWeak).frame(height: 1)
        }
    }

    // ── Email form ─────────────────────────────────────────────────────────────
    var emailForm: some View {
        VStack(spacing: 10) {
            if mode == .signUp {
                TextField("", text: $name, prompt:
                    Text("Full name").foregroundColor(Theme.textMuted)
                )
                .glassTextField()
                .textContentType(.name)
                .autocorrectionDisabled()
            }

            TextField("", text: $email, prompt:
                Text("Email address").foregroundColor(Theme.textMuted)
            )
            .glassTextField()
            .textContentType(.emailAddress)
            .keyboardType(.emailAddress)
            .autocapitalization(.none)
            .autocorrectionDisabled()

            // Password with show/hide toggle
            ZStack(alignment: .trailing) {
                Group {
                    if showPw {
                        TextField("", text: $password, prompt:
                            Text("Password").foregroundColor(Theme.textMuted)
                        )
                    } else {
                        SecureField("", text: $password, prompt:
                            Text("Password").foregroundColor(Theme.textMuted)
                        )
                    }
                }
                .glassTextField()
                .textContentType(mode == .signIn ? .password : .newPassword)
                .padding(.trailing, 40)

                Button {
                    showPw.toggle()
                } label: {
                    Image(systemName: showPw ? "eye.slash" : "eye")
                        .foregroundColor(Theme.textMuted)
                        .font(.system(size: 15))
                }
                .padding(.trailing, 14)
            }

            if let err = error {
                ErrorBanner(message: err)
            }

            Button {
                Task { await handleSubmit() }
            } label: {
                if loading {
                    ProgressView().tint(Theme.night)
                } else {
                    Text(mode == .signIn ? "Sign in" : "Create account")
                }
            }
            .buttonStyle(AuroraButtonStyle(disabled: loading || email.isEmpty || password.isEmpty))
            .disabled(loading || email.isEmpty || password.isEmpty)
            .padding(.top, 4)
        }
    }

    // ── Verify form ────────────────────────────────────────────────────────────
    var verifyForm: some View {
        VStack(spacing: 14) {
            TextField("", text: $code, prompt:
                Text("6-digit code").foregroundColor(Theme.textMuted)
            )
            .keyboardType(.numberPad)
            .font(.custom("DMMono-Regular", size: 28))
            .foregroundColor(Theme.textPrimary)
            .multilineTextAlignment(.center)
            .tracking(8)
            .padding(.vertical, 16)
            .background(Theme.cardBg)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(Theme.glassBorderWeak, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .onChange(of: code) { _, newVal in
                let filtered = String(newVal.filter(\.isNumber).prefix(6))
                if filtered != newVal { code = filtered }
            }

            if let err = error {
                ErrorBanner(message: err)
            }

            Button {
                Task { await handleVerify() }
            } label: {
                if loading { ProgressView().tint(Theme.night) }
                else { Text("Verify email") }
            }
            .buttonStyle(AuroraButtonStyle(disabled: loading || code.count < 6))
            .disabled(loading || code.count < 6)

            Button {
                Task { await handleResend() }
            } label: {
                Text(resent ? "Code sent!" : "Resend code")
                    .font(.body(13))
                    .foregroundColor(resent ? Theme.auroraGreen : Theme.textMuted)
            }
            .disabled(resent)
        }
    }

    // ── Actions ────────────────────────────────────────────────────────────────
    private func handleSubmit() async {
        loading = true; error = nil
        do {
            if mode == .signIn {
                try await authManager.signIn(email: email, password: password)
                dismiss()
            } else {
                try await authManager.signUp(email: email, password: password, name: name)
                withAnimation { mode = .verify }
            }
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }

    private func handleVerify() async {
        loading = true; error = nil
        do {
            try await authManager.confirmSignUp(email: email, code: code)
            try await authManager.signIn(email: email, password: password)
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }

    private func handleResend() async {
        try? await authManager.resendCode(email: email)
        resent = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { resent = false }
    }

    private func signInWithGoogle() async {
        loading = true; error = nil
        guard let scene  = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = scene.windows.first
        else { loading = false; return }

        do {
            try await authManager.startGoogleOAuth(from: window)
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }
}

// ── Error banner ───────────────────────────────────────────────────────────────
struct ErrorBanner: View {
    let message: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.circle")
                .foregroundColor(Color(hex: "f87171"))
                .font(.system(size: 14))
            Text(message)
                .font(.body(13))
                .foregroundColor(Color(hex: "f87171"))
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color(hex: "f87171").opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(Color(hex: "f87171").opacity(0.2), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

// ── Google logo — multi-colour G ──────────────────────────────────────────────
struct GoogleLogoView: View {
    var body: some View {
        ZStack {
            // Blue segment
            Circle()
                .trim(from: 0.0, to: 0.25)
                .stroke(Color(hex: "4285F4"), lineWidth: 3.5)
                .rotationEffect(.degrees(-90))
            // Red segment
            Circle()
                .trim(from: 0.25, to: 0.5)
                .stroke(Color(hex: "EA4335"), lineWidth: 3.5)
                .rotationEffect(.degrees(-90))
            // Yellow segment
            Circle()
                .trim(from: 0.5, to: 0.75)
                .stroke(Color(hex: "FBBC05"), lineWidth: 3.5)
                .rotationEffect(.degrees(-90))
            // Green segment
            Circle()
                .trim(from: 0.75, to: 1.0)
                .stroke(Color(hex: "34A853"), lineWidth: 3.5)
                .rotationEffect(.degrees(-90))
            // White inner fill to fake a ring
            Circle()
                .fill(Color(hex: "030c1a"))
                .padding(5)
        }
        .frame(width: 20, height: 20)
    }
}
