import Foundation

// MARK: - Domain Models
struct Routine: Codable, Equatable, Identifiable, Sendable {
    let id: String
    let name: String
}

struct RoutineDay: Codable, Equatable, Identifiable, Sendable {
    let id: String
    let routine: String
    let dayIndex: Int
    let title: String
}

struct RoutineItemExpand: Codable, Equatable, Sendable {
    let routine_day: RoutineDay?
    let equipment: Equipment?
}

struct RoutineItem: Codable, Equatable, Identifiable, Sendable {
    let id: String
    let routine_day: String
    let equipment: String
    let order: Int
    let sets: Int
    let reps: Int
    let rest: Int
    let duration: Int
    let expand: RoutineItemExpand?
}

struct Equipment: Codable, Equatable, Identifiable, Sendable {
    enum EquipmentType: String, Codable { case cardio, strength, stretching, free }

    let id: String
    let name: String
    let type: EquipmentType
    let muscleGroup: String?
    let notes: String?
    let image: String?
}

// Bundle of everything required to render a routine locally
struct RoutineBundle: Codable, Equatable, Sendable {
    let routine: Routine
    let days: [RoutineDay]
    let items: [RoutineItem]
    let equipmentById: [String: Equipment]
}
