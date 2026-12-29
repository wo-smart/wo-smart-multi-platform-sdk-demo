import Foundation
import SwiftUI
import UIKit
import WSBleSDK

struct AvatarPreset: Identifiable {
    let id: Int
    let emoji: String
    let colors: [Color]
}

struct LocalUserProfile: Codable, Equatable {
    var nickname: String = "Alex"
    var gender: String = "male" // "male" | "female"
    var birthYear: Int = 1998
    var heightCm: Int = 175
    var weightKg: Int = 67
    var stepGoal: Int = 8000
    var sleepGoalHours: Double = 8.0
    var calorieGoal: Int = 400
    var avatarPresetId: Int = 0
    var avatarImageFileName: String? = nil
    var autoSyncOnConnect: Bool = true
    var preferMetric: Bool = true
    var preferCelsius: Bool = true
    var prefer24Hour: Bool = true

    var wsGender: WSGender {
        gender == "female" ? .female : .male
    }

    var age: Int {
        let currentYear = Calendar.current.component(.year, from: Date())
        return max(1, min(120, currentYear - birthYear))
    }

    var bmi: Double {
        let meters = Double(max(100, heightCm)) / 100.0
        return Double(max(25, weightKg)) / (meters * meters)
    }

    var bmiFormatted: String {
        String(format: "%.1f", bmi)
    }

    var bmiStatusText: String {
        let value = bmi
        if value < 18.5 { return DisplayLabels.t("偏轻", "Underweight") }
        if value < 24.0 { return DisplayLabels.t("正常", "Normal") }
        if value < 28.0 { return DisplayLabels.t("偏重", "Overweight") }
        return DisplayLabels.t("超重", "Obese")
    }

    var genderDisplayText: String {
        gender == "female" ? DisplayLabels.t("女", "Female") : DisplayLabels.t("男", "Male")
    }

    static let presets: [AvatarPreset] = [
        AvatarPreset(id: 0, emoji: "🏃", colors: [Color(hex: 0x2563EB), Color(hex: 0x4F46E5)]),
        AvatarPreset(id: 1, emoji: "🌿", colors: [Color(hex: 0x10B981), Color(hex: 0x0D9488)]),
        AvatarPreset(id: 2, emoji: "🌅", colors: [Color(hex: 0xF59E0B), Color(hex: 0xF43F5E)]),
        AvatarPreset(id: 3, emoji: "🧘", colors: [Color(hex: 0x7C3AED), Color(hex: 0xEC4899)]),
        AvatarPreset(id: 4, emoji: "🌊", colors: [Color(hex: 0x0EA5E9), Color(hex: 0x2563EB)]),
    ]

    var activePreset: AvatarPreset {
        Self.presets.first { $0.id == avatarPresetId } ?? Self.presets[0]
    }
}

enum UserProfileStore {
    private static let storageKey = "fitkeep_local_user_profile_v1"
    private static let avatarFileName = "fitkeep_avatar.jpg"

    static func load() -> LocalUserProfile {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode(LocalUserProfile.self, from: data) else {
            return LocalUserProfile()
        }
        return decoded
    }

    static func save(_ profile: LocalUserProfile) {
        if let data = try? JSONEncoder().encode(profile) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    static func avatarURL(fileName: String?) -> URL? {
        guard let fileName, !fileName.isEmpty,
              let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return nil
        }
        return docs.appendingPathComponent(fileName)
    }

    static func loadAvatarImage(fileName: String?) -> UIImage? {
        guard let url = avatarURL(fileName: fileName),
              let data = try? Data(contentsOf: url) else {
            return nil
        }
        return UIImage(data: data)
    }

    static func saveAvatarImage(_ image: UIImage) -> String? {
        guard let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return nil
        }
        let resized = downsampleImage(image, maxDimension: 512)
        guard let data = resized.jpegData(compressionQuality: 0.82) else { return nil }
        let url = docs.appendingPathComponent(avatarFileName)
        do {
            try data.write(to: url, options: .atomic)
            return avatarFileName
        } catch {
            return nil
        }
    }

    static func removeAvatarImage(fileName: String?) {
        guard let url = avatarURL(fileName: fileName) else { return }
        try? FileManager.default.removeItem(at: url)
    }

    private static func downsampleImage(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let maxSide = max(size.width, size.height)
        guard maxSide > maxDimension, maxSide > 0 else { return image }
        let scale = maxDimension / maxSide
        let target = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: target)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }
}
