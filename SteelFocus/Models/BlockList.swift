import Foundation
import SwiftUI

// MARK: - Block Category (built-in)

struct BlockCategory: Identifiable, Codable {
    let id: String
    let name: String
    let icon: String
    let color: String
    let domains: [String]

    var swiftUIColor: Color {
        Color(hex: color) ?? .blue
    }
}

// MARK: - User-enabled categories & custom domains (persisted)

struct BlockListSettings: Codable {
    var enabledCategoryIds: Set<String>
    var customDomains: [String]

    static let `default` = BlockListSettings(
        enabledCategoryIds: ["social_media"],
        customDomains: []
    )
}

// MARK: - Loader

class BlockListStore: ObservableObject {
    static let shared = BlockListStore()

    @Published var categories: [BlockCategory] = []
    @Published var settings: BlockListSettings = .default

    private let settingsKey = "steelfocus_blocklist_settings"

    init() {
        loadDefaultCategories()
        loadSettings()
    }

    func loadDefaultCategories() {
        guard let url = Bundle.main.url(forResource: "DefaultBlockLists", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return }
        let decoded = try? JSONDecoder().decode([String: [BlockCategory]].self, from: data)
        categories = decoded?["categories"] ?? []
    }

    func loadSettings() {
        if let data = UserDefaults.standard.data(forKey: settingsKey),
           let decoded = try? JSONDecoder().decode(BlockListSettings.self, from: data) {
            settings = decoded
        }
    }

    func saveSettings() {
        if let data = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(data, forKey: settingsKey)
        }
    }

    func toggleCategory(_ id: String) {
        if settings.enabledCategoryIds.contains(id) {
            settings.enabledCategoryIds.remove(id)
        } else {
            settings.enabledCategoryIds.insert(id)
        }
        saveSettings()
    }

    func addCustomDomain(_ domain: String) {
        let cleaned = domain.lowercased()
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
            .replacingOccurrences(of: "www.", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, !settings.customDomains.contains(cleaned) else { return }
        settings.customDomains.append(cleaned)
        saveSettings()
    }

    func removeCustomDomain(_ domain: String) {
        settings.customDomains.removeAll { $0 == domain }
        saveSettings()
        // Immediately sync /etc/hosts so the domain is unblocked right now.
        // If blocking is active, rewrite with the updated list.
        // If blocking is off, ensure the hosts file has no stale SteelFocus entries.
        if AppSettings.shared.isBlockingEnabled {
            BlockEngine.shared.refreshIfActive()
        } else {
            _ = HostsFileManager.shared.removeBlocking()
        }
    }

    // All domains to block (enabled categories + custom)
    var allBlockedDomains: [String] {
        var domains = [String]()
        for category in categories where settings.enabledCategoryIds.contains(category.id) {
            domains.append(contentsOf: category.domains)
        }
        // Add www. variant for custom domains
        for domain in settings.customDomains {
            domains.append(domain)
            if !domain.hasPrefix("www.") {
                domains.append("www.\(domain)")
            }
        }
        return Array(Set(domains)).sorted()
    }

    func enabledCategories() -> [BlockCategory] {
        categories.filter { settings.enabledCategoryIds.contains($0.id) }
    }
}

// MARK: - Color Hex Extension

extension Color {
    init?(hex: String) {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        hexSanitized = hexSanitized.replacingOccurrences(of: "#", with: "")
        var rgb: UInt64 = 0
        guard Scanner(string: hexSanitized).scanHexInt64(&rgb) else { return nil }
        let r = Double((rgb >> 16) & 0xFF) / 255
        let g = Double((rgb >> 8) & 0xFF) / 255
        let b = Double(rgb & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
