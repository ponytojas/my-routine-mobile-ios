import SwiftUI

struct RoutineSelectionView: View {
    let token: String
    let loadError: String?
    let onSelect: (Routine) -> Void

    @State private var routines: [Routine] = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 16) {
            Text("Choose your routine")
                .font(.title2).bold()
                .frame(maxWidth: .infinity, alignment: .leading)

            if let msg = loadError ?? errorMessage { // surface upstream error first
                Text(msg)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if isLoading {
                ProgressView().frame(maxWidth: .infinity, alignment: .center)
            } else if routines.isEmpty {
                ContentUnavailableView("No routines", systemImage: "list.bullet.rectangle.portrait", description: Text("Ask your coach to assign one."))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(routines) { routine in
                    Button {
                        onSelect(routine)
                    } label: {
                        HStack {
                            Image(systemName: "checkmark.circle")
                            Text(routine.name)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                .listStyle(.plain)
            }
        }
        .padding()
        .task { await load() }
        .refreshable { await load(force: true) }
    }

    private func load(force: Bool = false) async {
        if isLoading && !force { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            let repo = RoutinesRepository(client: PocketBaseClient())
            routines = try await repo.listRoutines(token: token)
        } catch {
            if case PocketBaseClient.PBError.http(let code) = error { errorMessage = "Server error (\(code))." }
            else { errorMessage = "Couldn't load routines." }
        }
    }
}

#Preview {
    RoutineSelectionView(token: "t", loadError: nil, onSelect: { _ in })
}
