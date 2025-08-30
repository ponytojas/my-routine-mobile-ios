import SwiftUI

struct RoutineDetailView: View {
    let bundle: RoutineBundle
    let onClearAndChooseAgain: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                Text(bundle.routine.name)
                    .font(.largeTitle).bold()
                Text("Routine loaded and saved locally.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button(role: .destructive, action: onClearAndChooseAgain) {
                Label("Clear local data and choose again", systemImage: "trash")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            Spacer()
        }
        .padding()
    }
}

#Preview {
    let rb = RoutineBundle(
        routine: Routine(id: "r1", name: "Push/Pull/Legs"),
        days: [],
        items: [],
        equipmentById: [:]
    )
    return RoutineDetailView(bundle: rb, onClearAndChooseAgain: {})
}
