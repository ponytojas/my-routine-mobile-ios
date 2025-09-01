import SwiftUI
import Observation

@Observable
final class RoutinesRootViewModel {
    enum Screen: Equatable { case loading, selectRoutine, detail(RoutineBundle), noLocal(selectedRoutineId: String) }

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
        // Offline-first: if a routine is already selected but no local cache, do NOT auto-fetch.
        // Let the user decide to download or change routine.
        if let rid = selectedRoutineId {
            screen = .noLocal(selectedRoutineId: rid)
            return
        }
        // No selection at all -> show selection screen (this will fetch list on demand)
        screen = .selectRoutine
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
            // Return to the noLocal state with the same routineId to let the user retry or change routine.
            screen = .noLocal(selectedRoutineId: routineId)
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

    private var hasSelectedRoutine: Bool {
        if case .detail = vm.screen { return true }
        if case .noLocal = vm.screen { return true }
        return false
    }

    private var navTitle: String {
        if case .detail(let bundle) = vm.screen { return bundle.routine.name }
        return "My Routines"
    }

    var body: some View {
        VStack(spacing: 0) {
            content
        }
        .navigationTitle(navTitle)
        .toolbar {
            if hasSelectedRoutine {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .destructive, action: {
                        Task { await vm.clearLocalAndUnselect() }
                    }) {
                        Image(systemName: "star.slash")
                    }
                }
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
        case .noLocal(let rid):
            VStack(spacing: 16) {
                if let msg = vm.errorMessage {
                    Text(msg)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                ContentUnavailableView(
                    "Offline data not found",
                    systemImage: "exclamationmark.triangle",
                    description: Text("Your account has a selected routine, but it hasn't been downloaded yet. You can download it now for offline use or choose a different routine.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                HStack {
                    Button {
                        Task { await vm.clearLocalAndUnselect() }
                    } label: {
                        Label("Change routine", systemImage: "arrow.2.squarepath")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    Button {
                        Task { await vm.downloadAndPersist(routineId: rid) }
                    } label: {
                        Label("Download routine", systemImage: "arrow.down.circle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding()
        case .detail(let bundle):
            RoutineDetailView(bundle: bundle)
        }
    }
}

#Preview {
    NavigationStack { RoutinesRootView(user: .init(id: "u1", email: "demo@x.com", username: nil, selectedRoutine: nil), token: "t", onLogout: {}) }
}
