import SwiftUI

// Helper extension to create Color from hex string
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

/// A unified icon type that can represent either an SF Symbol or a custom asset
struct Icon: Equatable {
    enum Source: Equatable {
        case sfSymbol(name: String)
        case asset(name: String)
    }
    
    let source: Source
    let accessibilityLabel: String?
    
    init(sfSymbol name: String, accessibilityLabel: String? = nil) {
        self.source = .sfSymbol(name: name)
        self.accessibilityLabel = accessibilityLabel
    }
    
    init(assetName: String, accessibilityLabel: String? = nil) {
        self.source = .asset(name: assetName)
        self.accessibilityLabel = accessibilityLabel
    }
}

extension Icon {
    /// Creates a SwiftUI Image from the icon
    func createImage() -> some View {
        Group {
            switch source {
            case .sfSymbol(let name):
                Image(systemName: name)
                    .accessibilityLabel(accessibilityLabel ?? name)
            case .asset(let name):
                Image(name)
                    .resizable()
                    .scaledToFit()
                    .accessibilityLabel(accessibilityLabel ?? name)
            }
        }
    }
}

/// Icon mapping utility to get the appropriate icon for equipment
struct EquipmentIconMapper {
    /// Returns an appropriate icon for the given equipment
    static func iconFor(equipment: Equipment) -> Icon {
        // First check for exact name matches for custom icons
        if let customIcon = customIconMap[equipment.name.lowercased()] {
            return Icon(assetName: customIcon, accessibilityLabel: equipment.name)
        }
        
        // Then check by equipment type
        switch equipment.type {
        case .cardio:
            return Icon(sfSymbol: "heart.fill", accessibilityLabel: "Cardio exercise")
        case .strength:
            return Icon(sfSymbol: "dumbbell", accessibilityLabel: "Strength exercise")
        case .stretching:
            return Icon(sfSymbol: "figure.cooldown", accessibilityLabel: "Stretching exercise")
        case .free:
            // Check for keywords in the name
            return keywordBasedIcon(for: equipment.name)
        }
    }
    
    private static func keywordBasedIcon(for name: String) -> Icon {
        let key = name.lowercased()
        
        // Chest exercises
        if key.contains("bench press") || key.contains("chest press") || key.contains("push-up") || key.contains("pushup") || key.contains("chest fly") {
            return Icon(sfSymbol: "figure.strengthtraining.chest")
        }
        
        // Back exercises
        if key.contains("row") || key.contains("pull") || key.contains("lat") || key.contains("back") {
            return Icon(sfSymbol: "figure.strengthtraining.traditional")
        }
        
        // Leg exercises
        if key.contains("squat") || key.contains("leg") || key.contains("lunge") || key.contains("calf") || key.contains("deadlift") {
            return Icon(sfSymbol: "figure.strengthtraining.legs")
        }
        
        // Arm exercises
        if key.contains("curl") || key.contains("tricep") || key.contains("bicep") || key.contains("extension") || key.contains("press down") {
            return Icon(sfSymbol: "figure.strengthtraining.arms")
        }
        
        // Core exercises
        if key.contains("plank") || key.contains("crunch") || key.contains("situp") || key.contains("sit-up") || key.contains("ab") || key.contains("core") {
            return Icon(sfSymbol: "figure.core.training")
        }
        
        // Cardio
        if key.contains("run") || key.contains("sprint") || key.contains("jog") {
            return Icon(sfSymbol: "figure.run")
        }
        if key.contains("bike") || key.contains("cycle") {
            return Icon(sfSymbol: "bicycle")
        }
        if key.contains("swim") {
            return Icon(sfSymbol: "figure.pool.swim")
        }
        if key.contains("jump") || key.contains("skip") {
            return Icon(sfSymbol: "figure.jumprope")
        }
        
        // Default fallback
        return Icon(sfSymbol: "figure.walk", accessibilityLabel: name)
    }
    
    // Map of lowercase equipment names to asset names
    private static let customIconMap: [String: String] = [
        // English names
        "barbell bench press": "bench_press",
        "dumbbell curl": "curlTumbado",
        "lying dumbbell curl": "curlTumbado",
        "lat pulldown": "jalonesPolea",
        "pulldown": "jalonesPolea",
        "leg press": "leg_press",
        "cable row": "cable_row",
        "machine row": "remoMaquina",
        "shoulder press": "shoulder_press",
        "tricep pulldown": "pullTriceps",
        "tricep pushdown": "pullTriceps",
        "quadriceps": "quadriceps",
        "quad extension": "quadriceps",
        "lunges": "zancadas",
        "treadmill": "cinta",
        "running": "cinta",
        "elliptical": "eliptica",

        
        // Spanish names (matching your SVG asset names)
        "cinta": "cinta",
        "curl tumbado": "curlTumbado",
        "curl femoral tumbado": "curlTumbado",
        "elíptica": "eliptica",
        "eliptica": "eliptica",
        "jalones polea": "jalonesPolea",
        "jalones": "jalonesPolea",
        "pull triceps": "pullTriceps",
        "triceps": "pullTriceps",
        "cuádriceps": "quadriceps",
        "remo máquina": "remoMaquina",
        "remo maquina": "remoMaquina",
        "zancadas": "zancadas",
        "aductor": "adductor",
        "abductor": "adductor",
        
        // Common variations
        "treadmill run": "cinta",
        "elliptical machine": "eliptica",
        "lat pulls": "jalonesPolea",
        "seated row": "remoMaquina",
        "tricep extension": "pullTriceps",
        "leg extension": "quadriceps",
        "forward lunges": "zancadas",
        "walking lunges": "zancadas"
    ]
}

// MARK: - PocketBase Image URL Helper
extension URL {
    static func pocketBaseImageURL(collection: String, recordId: String, filename: String) -> URL? {
        let baseURL = AppConfig.pocketBaseURL
        return baseURL.appendingPathComponent("/api/files/\(collection)/\(recordId)/\(filename)")
    }
}
