import Foundation
import SwiftUI

/// Catálogo oficial de aplicativos compatíveis, com foco prioritário na Amazon Shopping.
struct AppTemplate: Identifiable, Hashable {
    let id: String
    let name: String
    let subtitle: String
    let url: URL
    let defaultColor: SpaceColor
    let defaultIcon: SpaceIcon
    let isAmazonPriority: Bool

    static let amazonBrazil = AppTemplate(
        id: "amazon-br",
        name: "Amazon Shopping",
        subtitle: "amazon.com.br • Prioritário (sessão isolada)",
        url: URL(string: "https://www.amazon.com.br")!,
        defaultColor: .electricBlue,
        defaultIcon: .shoppingBag,
        isAmazonPriority: true
    )

    static let amazonUS = AppTemplate(
        id: "amazon-us",
        name: "Amazon Global",
        subtitle: "amazon.com • Conta internacional isolada",
        url: URL(string: "https://www.amazon.com")!,
        defaultColor: .cyan,
        defaultIcon: .storefront,
        isAmazonPriority: true
    )

    static let mercadoLivre = AppTemplate(
        id: "mercadolivre",
        name: "Mercado Livre",
        subtitle: "mercadolivre.com.br",
        url: URL(string: "https://www.mercadolivre.com.br")!,
        defaultColor: .amber,
        defaultIcon: .tag,
        isAmazonPriority: false
    )

    static let shopee = AppTemplate(
        id: "shopee",
        name: "Shopee",
        subtitle: "shopee.com.br",
        url: URL(string: "https://shopee.com.br")!,
        defaultColor: .coral,
        defaultIcon: .shoppingBag,
        isAmazonPriority: false
    )

    static let magalu = AppTemplate(
        id: "magalu",
        name: "Magalu",
        subtitle: "magazineluiza.com.br",
        url: URL(string: "https://www.magazineluiza.com.br")!,
        defaultColor: .indigo,
        defaultIcon: .storefront,
        isAmazonPriority: false
    )

    static let allTemplates: [AppTemplate] = [
        amazonBrazil,
        amazonUS,
        mercadoLivre,
        shopee,
        magalu
    ]
}

/// Cores de identificação visual para cada instância isolada.
enum SpaceColor: String, CaseIterable, Codable, Identifiable {
    case electricBlue
    case cyan
    case indigo
    case emerald
    case amber
    case violet
    case coral
    case slate

    var id: String { rawValue }

    var labelPt: String {
        switch self {
        case .electricBlue: return "Azul Elétrico"
        case .cyan: return "Ciano"
        case .indigo: return "Índigo"
        case .emerald: return "Esmeralda"
        case .amber: return "Âmbar"
        case .violet: return "Violeta"
        case .coral: return "Coral"
        case .slate: return "Grafite"
        }
    }

    var swiftUIColor: Color {
        switch self {
        case .electricBlue: return Color(hex: 0x3B82F6)
        case .cyan: return Color(hex: 0x06B6D4)
        case .indigo: return Color(hex: 0x6366F1)
        case .emerald: return Color(hex: 0x10B981)
        case .amber: return Color(hex: 0xF59E0B)
        case .violet: return Color(hex: 0x8B5CF6)
        case .coral: return Color(hex: 0xF43F5E)
        case .slate: return Color(hex: 0x64748B)
        }
    }
}

/// Ícones SF Symbols personalizáveis para distinguir instâncias.
enum SpaceIcon: String, CaseIterable, Codable, Identifiable {
    case shoppingBag = "bag.fill"
    case workCase = "briefcase.fill"
    case shield = "shield.checkered"
    case star = "star.fill"
    case home = "house.fill"
    case storefront = "storefront.fill"
    case tag = "tag.fill"
    case bolt = "bolt.fill"

    var id: String { rawValue }

    var labelPt: String {
        switch self {
        case .shoppingBag: return "Sacola"
        case .workCase: return "Trabalho"
        case .shield: return "Escudo"
        case .star: return "Estrela"
        case .home: return "Pessoal"
        case .storefront: return "Loja"
        case .tag: return "Etiqueta"
        case .bolt: return "Rápido"
        }
    }
}

/// Estado real da sessão isolada de uma instância (consultado diretamente no WKWebsiteDataStore).
enum SpaceSessionStatus: Equatable {
    case activeSession(cookieCount: Int)
    case readyNoSession
    case clearing

    var badgeText: String {
        switch self {
        case .activeSession(let count):
            return count > 0 ? "Sessão ativa (\(count) cookies)" : "Sessão ativa"
        case .readyNoSession:
            return "Pronto para login"
        case .clearing:
            return "Limpando dados…"
        }
    }

    var isActive: Bool {
        if case .activeSession = self { return true }
        return false
    }
}

/// Representa uma instância isolada real vinculada a um WKWebsiteDataStore(forIdentifier: id) no iOS 17+.
struct SpaceInstance: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    let appName: String
    let startURL: URL
    var lastVisitedURL: URL?
    var color: SpaceColor
    var icon: SpaceIcon
    let createdAt: Date
    var lastOpenedAt: Date?
    let isAmazonPriority: Bool

    var activeURL: URL {
        lastVisitedURL ?? startURL
    }

    var domainDisplay: String {
        startURL.host ?? startURL.absoluteString
    }

    var deepLinkURL: URL {
        URL(string: "multispace://open?id=\(id.uuidString)")!
    }

    /// Formata nomes padrão sequenciais como "Amazon 01", "Amazon 02", "Amazon 03".
    static func defaultName(appName: String, isAmazonPriority: Bool, existingCount: Int) -> String {
        let ordinal = String(format: "%02d", existingCount + 1)
        if isAmazonPriority && appName.lowercased().contains("amazon") {
            return "Amazon \(ordinal)"
        }
        return "\(appName) \(ordinal)"
    }
}

/// Diagnóstico real do dispositivo iPhone 12 / iOS sem simular APIs inexistentes.
struct IOSDeviceCapabilities: Equatable {
    let deviceModel: String
    let iosVersion: String
    let supportsIsolatedWebKitContainers: Bool
    let isNativeAmazonAppInstalled: Bool
    let activeWebKitStoreUUIDs: [UUID]
    let keychainProtected: Bool

    var isolationSummary: String {
        "iPhone com iOS \(iosVersion): contêineres WKWebsiteDataStore(forIdentifier:) nativos da Apple ativos. " +
        "Cada instância possui cookies, sessões e cache 100% independentes e persistentes, sem modificar o aplicativo original da Amazon."
    }

    var appleSandboxLimitationNote: String {
        "O iOS não permite clonar ou criar perfis múltiplos do binário nativo da App Store (restrição de sandbox da Apple). " +
        "Por isso, o MultiSpace oferece 1 acesso direto ao app nativo oficial da Amazon + instâncias ilimitadas e 100% isoladas da Amazon oficial em contêineres WebKit dedicados."
    }
}

enum SpaceFilter: String, CaseIterable, Identifiable {
    case all = "Todos"
    case amazon = "Amazon"
    case others = "Outros"

    var id: String { rawValue }
}

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }
}
