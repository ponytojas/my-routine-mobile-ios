import SwiftUI

struct RoutineDetailView: View {
    let bundle: RoutineBundle

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                ForEach(sortedDays) { day in
                    VStack(alignment: .leading, spacing: 12) {
                        Text(day.title)
                            .font(.title3).bold()
                            .foregroundStyle(.primary)

                        LazyVGrid(columns: gridColumns, spacing: 12) {
                            ForEach(items(for: day)) { item in
                                if let eq = bundle.equipmentById[item.equipment] {
                                    EquipmentCard(equipment: eq, routineItem: item)
                                }
                            }
                        }
                    }
                }
            }
            .padding()
        }
    }

    // MARK: - Derived
    private var sortedDays: [RoutineDay] {
        bundle.days.sorted { $0.dayIndex < $1.dayIndex }
    }

    private func items(for day: RoutineDay) -> [RoutineItem] {
        bundle.items
            .filter { $0.routine_day == day.id }
            .sorted { $0.order < $1.order }
    }

    private var gridColumns: [GridItem] { [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]}
}

private struct EquipmentCard: View {
    let equipment: Equipment
    let routineItem: RoutineItem
    @State private var showingDetail = false
    
    var body: some View {
        VStack(spacing: 8) {
            EquipmentIconMapper.iconFor(equipment: equipment).createImage()
                .font(.system(size: 28, weight: .regular))
                .foregroundStyle(Color(white: 0.2))
                .frame(maxWidth: .infinity)
                .padding(.top, 12)
                .frame(height: 40)

            Text(equipment.name)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.black)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .padding([.horizontal, .bottom], 12)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 120)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(hex: "F3F3F3"))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(.gray.opacity(0.3), lineWidth: 0.25)
                )
        )
        //.shadow(color: .black.opacity(0.1), radius: 6, x: 0, y: 3)
        .onTapGesture {
            showingDetail = true
        }
        .sheet(isPresented: $showingDetail) {
            EquipmentDetailSheet(equipment: equipment, routineItem: routineItem)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }
}

struct EquipmentDetailSheet: View {
    let equipment: Equipment
    let routineItem: RoutineItem
    @Environment(\.dismiss) private var dismiss
    @State private var actualLoad: String = ""
    @State private var actualReps: String = ""
    @State private var actualDuration: String = ""
    @State private var feedback: Feedback = .neutral
    @State private var showComment = false
    @State private var comment: String = ""
    
    enum Feedback {
        case like, dislike, neutral
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Equipment image and name
                    VStack(alignment: .leading, spacing: 12) {
                        if let imageUrl = getEquipmentImageURL() {
                            CachedAsyncImage(url: imageUrl,
                                           content: { image in
                                               image
                                                   .resizable()
                                                   .aspectRatio(contentMode: .fit)
                                                   .frame(maxWidth: .infinity)
                                                   .clipShape(RoundedRectangle(cornerRadius: 12))
                                           },
                                           placeholder: {
                                               Rectangle()
                                                   .overlay(ProgressView())
                                                   .aspectRatio(16/9, contentMode: .fit)
                                                   .clipShape(RoundedRectangle(cornerRadius: 12))
                                           })
                        } else {
                            // Use icon as fallback if no image URL
                            Rectangle()
                                .overlay(
                                    EquipmentIconMapper.iconFor(equipment: equipment).createImage()
                                        .font(.system(size: 48))
                                        .foregroundStyle(Color(white: 0.2))
                                )
                                .aspectRatio(16/9, contentMode: .fit)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(equipment.name)
                                .font(.title2.bold())
                            
                            if let muscleGroup = equipment.muscleGroup {
                                Text(muscleGroup)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            
                            Text(equipment.type.rawValue.capitalized)
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    Capsule()
                                        .fill(Color.blue.opacity(0.1))
                                )
                                .foregroundStyle(.blue)
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(hex: "F9F9F9"))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    
                    // Exercise specifications
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Exercise Details")
                            .font(.headline)
                        
                        detailsGrid
                    }
                    
                    // Real metrics inputs
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Track Your Progress")
                            .font(.headline)
                        
                        metricsInputs
                    }
                    
                    // Feedback
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Feedback")
                            .font(.headline)
                        
                        feedbackControls
                    }
                    
                    // Notes
                    if let notes = equipment.notes, !notes.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Notes")
                                .font(.headline)
                            
                            Text(notes)
                                .font(.body)
                                .foregroundStyle(.secondary)
                        }
                    }
                    
                    Button(action: markCompleted) {
                        Text("Mark as Completed")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .padding(.top, 8)
                }
                .padding()
            }
            .navigationTitle("Exercise Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    // New function to get equipment image URL
    private func getEquipmentImageURL() -> URL? {
        guard let imageName = equipment.image, !imageName.isEmpty else { return nil }
        return URL.pocketBaseImageURL(collection: "equipment", recordId: equipment.id, filename: imageName)
    }
    
    private var detailsGrid: some View {
        VStack(spacing: 12) {
            if routineItem.sets > 0 {
                detailRow(label: "Sets", value: "\(routineItem.sets)")
            }
            
            if routineItem.reps > 0 {
                detailRow(label: "Reps", value: "\(routineItem.reps)")
            }
            
            if routineItem.rest > 0 {
                detailRow(label: "Rest", value: "\(routineItem.rest) sec")
            }
            
            if routineItem.duration > 0 {
                detailRow(label: "Duration", value: formatDuration(seconds: routineItem.duration))
            }
        }
        .padding()
        .background(Color(hex: "F9F9F9"))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private var metricsInputs: some View {
        VStack(spacing: 12) {
            if equipment.type == .strength && routineItem.reps > 0 {
                HStack {
                    Text("Weight:")
                        .frame(width: 80, alignment: .leading)
                    
                    TextField("Enter weight", text: $actualLoad)
                        .keyboardType(.decimalPad)
                        .padding(8)
                        .background(Color(white: 0.95))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    
                    Text("kg")
                }
                
                HStack {
                    Text("Actual reps:")
                        .frame(width: 80, alignment: .leading)
                    
                    TextField("Enter reps", text: $actualReps)
                        .keyboardType(.numberPad)
                        .padding(8)
                        .background(Color(white: 0.95))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
            
            if routineItem.duration > 0 {
                HStack {
                    Text("Duration:")
                        .frame(width: 80, alignment: .leading)
                    
                    TextField("Enter duration (sec)", text: $actualDuration)
                        .keyboardType(.numberPad)
                        .padding(8)
                        .background(Color(white: 0.95))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
        }
        .padding()
        .background(Color(hex: "F9F9F9"))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private var feedbackControls: some View {
        VStack(spacing: 16) {
            HStack(spacing: 24) {
                feedbackButton(type: .like, icon: "hand.thumbsup.fill")
                feedbackButton(type: .neutral, icon: "minus.circle.fill")
                feedbackButton(type: .dislike, icon: "hand.thumbsdown.fill")
            }
            .padding(.horizontal)
            .frame(maxWidth: .infinity)
            
            Button(action: {
                showComment.toggle()
            }) {
                HStack {
                    Text(showComment ? "Hide comment" : "Add comment")
                    Image(systemName: showComment ? "chevron.up" : "chevron.down")
                }
                .font(.subheadline)
                .foregroundStyle(.blue)
            }
            
            if showComment {
                TextEditor(text: $comment)
                    .padding(8)
                    .frame(minHeight: 100)
                    .background(Color(white: 0.95))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                    )
            }
        }
        .padding()
        .background(Color(hex: "F9F9F9"))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private func feedbackButton(type: Feedback, icon: String) -> some View {
        Button(action: {
            feedback = type
        }) {
            VStack {
                Image(systemName: icon)
                    .font(.system(size: 24))
                    .foregroundStyle(feedback == type ? Color.blue : Color.gray)
                
                Text(feedbackLabel(for: type))
                    .font(.caption)
                    .foregroundStyle(feedback == type ? Color.blue : Color.gray)
            }
            .frame(maxWidth: .infinity)
        }
    }
    
    private func detailRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
                .frame(width: 80, alignment: .leading)
            Spacer()
            Text(value)
                .bold()
        }
    }
    
    private func feedbackLabel(for type: Feedback) -> String {
        switch type {
        case .like:
            return "Good"
        case .neutral:
            return "OK"
        case .dislike:
            return "Hard"
        }
    }
    
    private func formatDuration(seconds: Int) -> String {
        let minutes = seconds / 60
        let remainingSeconds = seconds % 60
        return "\(minutes):\(String(format: "%02d", remainingSeconds))"
    }
    
    private func markCompleted() {
        // This would create a workout_entries record
        // For now, we'll just dismiss the sheet
        dismiss()
    }
}

#Preview {
    let eq1 = Equipment(id: "e1", name: "Barbell Bench Press", type: .strength, muscleGroup: "Chest", notes: nil, image: nil)
    let eq2 = Equipment(id: "e2", name: "Pull-ups", type: .strength, muscleGroup: "Back", notes: nil, image: nil)
    let eq3 = Equipment(id: "e3", name: "Treadmill", type: .cardio, muscleGroup: nil, notes: nil, image: nil)
    let days = [
        RoutineDay(id: "d1", routine: "r1", dayIndex: 1, title: "Day 1 - Push"),
        RoutineDay(id: "d2", routine: "r1", dayIndex: 2, title: "Day 2 - Pull")
    ]
    let items = [
        RoutineItem(id: "i1", routine_day: "d1", equipment: "e1", order: 0, sets: 3, reps: 10, rest: 60, duration: 0, expand: nil),
        RoutineItem(id: "i2", routine_day: "d2", equipment: "e2", order: 0, sets: 3, reps: 8, rest: 90, duration: 0, expand: nil),
        RoutineItem(id: "i3", routine_day: "d2", equipment: "e3", order: 1, sets: 0, reps: 0, rest: 0, duration: 1200, expand: nil)
    ]
    let bundle = RoutineBundle(
        routine: Routine(id: "r1", name: "PPL"),
        days: days,
        items: items,
        equipmentById: ["e1": eq1, "e2": eq2, "e3": eq3]
    )
    return NavigationStack { RoutineDetailView(bundle: bundle) }
}
