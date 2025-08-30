import SwiftUI

// MARK: - Root ContentView
struct ContentView: View {
    @State private var appVM = AppViewModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            switch appVM.state {
            case .loading:
                ProgressView().controlSize(.large)
            case .loggedOut:
                LoginView(appVM: appVM)
            case .loggedIn(let user):
                NavigationStack {
                    if let token = appVM.authToken {
                        RoutinesRootView(user: user, token: token, onLogout: { appVM.logout() })
                    } else {
                        ProgressView()
                    }
                }
            }
        }
        .task { appVM.onStart() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await appVM.refreshIfPossible() }
            }
        }
        .animation(.default, value: appVM.state)
        .padding()
    }
}

#Preview {
    ContentView()
}
