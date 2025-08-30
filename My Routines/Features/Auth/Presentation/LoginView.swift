import SwiftUI
import Observation

struct LoginView: View {
    @Bindable var appVM: AppViewModel

    @State private var identity: String = ""
    @State private var password: String = ""
    @State private var isPasswordVisible: Bool = false

    var canSubmit: Bool { !identity.isEmpty && !password.isEmpty }

    var body: some View {
        VStack(spacing: 24) {
            // Gym icon + title
            VStack(spacing: 8) {
                Image(systemName: "dumbbell.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(.black)
                Text("My Routines")
                    .font(.largeTitle)
                    .bold()
            }
            .padding(.bottom, 16)

            // Identity field
            TextField("Email or username", text: $identity)
                .textContentType(.username)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.next)
                .padding()
                .background(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.gray.opacity(0.4)))

            // Password field with toggle
            HStack {
                if isPasswordVisible {
                    TextField("Password", text: $password)
                        .textContentType(.password)
                        .submitLabel(.go)
                        .onSubmit { attemptLogin() }
                } else {
                    SecureField("Password", text: $password)
                        .textContentType(.password)
                        .submitLabel(.go)
                        .onSubmit { attemptLogin() }
                }

                Button(action: { isPasswordVisible.toggle() }) {
                    Image(systemName: isPasswordVisible ? "eye.slash.fill" : "eye.fill")
                        .foregroundStyle(.gray)
                }
                .buttonStyle(.plain)
            }
            .padding()
            .background(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.gray.opacity(0.4)))

            // Error message
            if let message = appVM.errorMessage, !message.isEmpty {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            // Login button
            Button(action: attemptLogin) {
                HStack {
                    Image(systemName: "arrow.right.circle.fill")
                    Text("Sign in")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(!canSubmit)

        }
        .padding(32)
        .frame(maxWidth: 400)
        .frame(maxHeight: .infinity, alignment: .center) // Center vertically
    }

    private func attemptLogin() {
        guard canSubmit else { return }
        Task { await appVM.login(identity: identity, password: password) }
    }
}

#Preview {
    let vm = AppViewModel()
    vm.state = .loggedOut
    return LoginView(appVM: vm)
}
