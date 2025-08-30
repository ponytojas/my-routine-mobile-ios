import SwiftUI

struct HomeView: View {
    let user: PocketBaseClient.PBUser
    let onLogout: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Label { Text("Logged in as \(user.username ?? user.email ?? "user")") } icon: { Image(systemName: "person.crop.circle") }
                .frame(maxWidth: .infinity, alignment: .leading)

            Button(role: .destructive, action: onLogout) {
                Label("Logout", systemImage: "rectangle.portrait.and.arrow.right")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            Spacer()
        }
        .padding()
    }
}

#Preview {
    HomeView(user: .init(id: "1", email: "demo@example.com", username: nil, selectedRoutine: nil), onLogout: {})
}
