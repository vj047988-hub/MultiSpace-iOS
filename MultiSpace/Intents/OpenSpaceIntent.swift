import AppIntents
import Foundation

/// App Intent oficial da Apple (iOS 17+) que permite criar atalhos na Tela de Início do iPhone 12
/// ou comandos da Siri para abrir diretamente uma instância isolada específica (ex.: Amazon 01, Amazon 02).
struct OpenSpaceInstanceIntent: AppIntent {
    static var title: LocalizedStringResource = "Abrir instância no MultiSpace"
    static var description = IntentDescription(
        "Abre uma instância isolada específica do MultiSpace (como Amazon 01 ou Amazon 02)."
    )
    static var openAppWhenRun: Bool = true

    @Parameter(title: "Nome da instância", default: "Amazon 01")
    var instanceName: String

    @MainActor
    func perform() async throws -> some IntentResult {
        let store = KeychainSpaceStore()
        let instances = store.loadInstances()
        if let target = instances.first(where: {
            $0.name.caseInsensitiveCompare(instanceName) == .orderedSame
        }) ?? instances.first {
            NotificationCenter.default.post(
                name: .multiSpaceOpenInstanceID,
                object: target.id
            )
        }
        return .result()
    }
}

struct MultiSpaceShortcutsProvider: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenSpaceInstanceIntent(),
            phrases: [
                "Abrir instância no \(.applicationName)",
                "Abrir Amazon no \(.applicationName)"
            ],
            shortTitle: "Abrir Instância",
            systemImageName: "square.stack.3d.up.fill"
        )
    }
}

extension Notification.Name {
    static let multiSpaceOpenInstanceID = Notification.Name("multiSpaceOpenInstanceID")
}
