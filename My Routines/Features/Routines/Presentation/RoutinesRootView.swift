import SwiftUI
import Observation

@Observable
final class RoutinesRootViewModel {
    enum Screen: Equatable { case loading, selectRoutine, detail(RoutineBundle) }

    var screen: Screen = .loading
    var errorMessage: String?

    let repo: RoutinesRepository
    let userId: String
    let token: String

    init(repo: RoutinesRepository, userId: String, token: String) {
        self.repo = repo
        self.userId = userId
        self.token = token
    }

    @MainActor
    func start(selectedRoutineId: String?) {
        errorMessage = nil
        screen = .loading
        // Prefer local bundle if present
        if let bundle = LocalRoutineStore.shared.load() {
            screen = .detail(bundle)
            return
        }
        // If user has a selected routine, download it, else show selection
        guard let rid = selectedRoutineId else {
            screen = .selectRoutine
            return
        }
        Task { await downloadAndPersist(routineId: rid) }
    }

    @MainActor
    func downloadAndPersist(routineId: String) async {
        errorMessage = nil
        screen = .loading
        do {
            let bundle = try await repo.fetchRoutineBundle(routineId: routineId, token: token)
            try LocalRoutineStore.shared.save(bundle: bundle)
            // Persist selection on the user record
            _ = try? await repo.setSelectedRoutine(userId: userId, routineId: routineId, token: token)
            screen = .detail(bundle)
        } catch {
            errorMessage = humanize(error)
            screen = .selectRoutine
        }
    }

    @MainActor
    func clearLocalAndUnselect() async {
        errorMessage = nil
        LocalRoutineStore.shared.clear()
        do {
            _ = try await repo.setSelectedRoutine(userId: userId, routineId: nil, token: token)
        } catch {
            // Non-fatal: we still let user re-pick; error text helps
            errorMessage = humanize(error)
        }
        screen = .selectRoutine
    }

    private func humanize(_ error: Error) -> String {
        if case PocketBaseClient.PBError.http(let code) = error {
            if code == 401 { return "Session expired. Please log in again." }
            return "Server error (\(code))."
        }
        return "Network or decoding error."
    }
}

struct RoutinesRootView: View {
    let user: PocketBaseClient.PBUser
    let token: String
    let onLogout: () -> Void

    @State private var vm: RoutinesRootViewModel

    init(user: PocketBaseClient.PBUser, token: String, onLogout: @escaping () -> Void) {
        self.user = user
        self.token = token
        self.onLogout = onLogout
        let repo = RoutinesRepository(client: PocketBaseClient())
        _vm = State(initialValue: RoutinesRootViewModel(repo: repo, userId: user.id, token: token))
    }

    var body: some View {
        VStack(spacing: 0) {
            content
        }
        .navigationTitle("My Routines")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(role: .destructive, action: onLogout) { Image(systemName: "rectangle.portrait.and.arrow.right") }
            }
        }
        .task { vm.start(selectedRoutineId: user.selectedRoutine) }
    }

    @ViewBuilder
    private var content: some View {
        switch vm.screen {
        case .loading:
            ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        case .selectRoutine:
            RoutineSelectionView(token: token, loadError: vm.errorMessage) { routine in
                Task { await vm.downloadAndPersist(routineId: routine.id) }
            }
        case .detail(let bundle):
            RoutineDetailView(bundle: bundle) {
                Task { await vm.clearLocalAndUnselect() }
            }
        }
    }
}

#Preview {
    NavigationStack { RoutinesRootView(user: .init(id: "u1", email: "demo@x.com", username: nil, selectedRoutine: nil), token: "t", onLogout: {}) }
}
