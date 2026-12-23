import Combine
import Foundation
import UIKit

/// ViewModel MVVM central do MultiSpace para iPhone (iOS 17+).
@MainActor
final class MultiSpaceViewModel: ObservableObject {
    @Published private(set) var instances: [SpaceInstance] = []
    @Published private(set) var sessionStatuses: [UUID: SpaceSessionStatus] = [:]
    @Published private(set) var capabilities: IOSDeviceCapabilities
    @Published var selectedFilter: SpaceFilter = .all
    @Published var searchQuery: String = ""
    @Published var activeInstance: SpaceInstance?
    @Published var bannerMessage: String?

    private let persistence: SpacePersistence
    let isolationEngine: WebKitIsolationControlling

    init(
        persistence: SpacePersistence = KeychainSpaceStore(),
        isolationEngine: WebKitIsolationControlling? = nil
    ) {
        let engine = isolationEngine ?? WebKitIsolationEngine()
        self.persistence = persistence
        self.isolationEngine = engine
        self.capabilities = IOSDeviceCapabilities(
            deviceModel: UIDevice.current.model,
            iosVersion: UIDevice.current.systemVersion,
            supportsIsolatedWebKitContainers: true,
            isNativeAmazonAppInstalled: engine.isNativeAmazonAppInstalled(),
            activeWebKitStoreUUIDs: [],
            keychainProtected: persistence.isHardwareProtected
        )

        loadInitialInstances()
        Task {
            await refreshDiagnosticsAndStatuses()
        }
    }

    var filteredInstances: [SpaceInstance] {
        instances.filter { item in
            let matchesFilter: Bool = {
                switch selectedFilter {
                case .all: return true
                case .amazon: return item.isAmazonPriority
                case .others: return !item.isAmazonPriority
                }
            }()

            let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let matchesQuery = query.isEmpty ||
                item.name.lowercased().contains(query) ||
                item.appName.lowercased().contains(query) ||
                item.domainDisplay.lowercased().contains(query)

            return matchesFilter && matchesQuery
        }
    }

    private func loadInitialInstances() {
        var loaded = persistence.loadInstances()
        if loaded.isEmpty {
            // Cria inicialmente 2 espaços prontos para a Amazon oficial (sem dados fictícios de login).
            let amazon01 = SpaceInstance(
                id: UUID(),
                name: "Amazon 01",
                appName: AppTemplate.amazonBrazil.name,
                startURL: AppTemplate.amazonBrazil.url,
                lastVisitedURL: nil,
                color: .electricBlue,
                icon: .shoppingBag,
                createdAt: Date(),
                lastOpenedAt: nil,
                isAmazonPriority: true
            )
            let amazon02 = SpaceInstance(
                id: UUID(),
                name: "Amazon 02",
                appName: AppTemplate.amazonBrazil.name,
                startURL: AppTemplate.amazonBrazil.url,
                lastVisitedURL: nil,
                color: .cyan,
                icon: .workCase,
                createdAt: Date(),
                lastOpenedAt: nil,
                isAmazonPriority: true
            )
            loaded = [amazon01, amazon02]
            persist(loaded)
        }
        instances = sortInstances(loaded)
    }

    func refreshDiagnosticsAndStatuses() async {
        let activeUUIDs = await isolationEngine.allActiveContainerIDs()
        var updatedStatuses: [UUID: SpaceSessionStatus] = [:]

        for instance in instances {
            updatedStatuses[instance.id] = await isolationEngine.inspectSessionStatus(for: instance.id)
        }

        sessionStatuses = updatedStatuses
        capabilities = IOSDeviceCapabilities(
            deviceModel: UIDevice.current.model,
            iosVersion: UIDevice.current.systemVersion,
            supportsIsolatedWebKitContainers: true,
            isNativeAmazonAppInstalled: isolationEngine.isNativeAmazonAppInstalled(),
            activeWebKitStoreUUIDs: activeUUIDs,
            keychainProtected: persistence.isHardwareProtected
        )
    }

    /// Cria uma nova instância isolada (ex.: Amazon 03, Amazon 04 ou outro app compatível).
    @discardableResult
    func createInstance(
        appName: String,
        url: URL,
        customName: String? = nil,
        color: SpaceColor? = nil,
        icon: SpaceIcon? = nil,
        isAmazonPriority: Bool
    ) -> SpaceInstance {
        let sameAppCount = instances.filter {
            $0.isAmazonPriority == isAmazonPriority &&
            $0.appName.caseInsensitiveCompare(appName) == .orderedSame
        }.count

        let resolvedName: String = {
            if let trimmed = customName?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty {
                return trimmed
            }
            return SpaceInstance.defaultName(
                appName: appName,
                isAmazonPriority: isAmazonPriority,
                existingCount: sameAppCount
            )
        }()

        let palette = SpaceColor.allCases
        let resolvedColor = color ?? palette[instances.count % palette.count]
        let resolvedIcon = icon ?? (isAmazonPriority ? .shoppingBag : .shield)

        let newInstance = SpaceInstance(
            id: UUID(),
            name: resolvedName,
            appName: appName,
            startURL: url,
            lastVisitedURL: nil,
            color: resolvedColor,
            icon: resolvedIcon,
            createdAt: Date(),
            lastOpenedAt: nil,
            isAmazonPriority: isAmazonPriority
        )

        instances = sortInstances(instances + [newInstance])
        sessionStatuses[newInstance.id] = .readyNoSession
        persist(instances)
        showMessage("Instância isolada \"\(resolvedName)\" criada com contêiner exclusivo.")
        return newInstance
    }

    func openInstance(_ instance: SpaceInstance) {
        if let idx = instances.firstIndex(where: { $0.id == instance.id }) {
            instances[idx].lastOpenedAt = Date()
            persist(instances)
            activeInstance = instances[idx]
        } else {
            activeInstance = instance
        }
    }

    func updateLastVisitedURL(for instanceID: UUID, url: URL) {
        guard let idx = instances.firstIndex(where: { $0.id == instanceID }) else { return }
        if instances[idx].lastVisitedURL != url {
            instances[idx].lastVisitedURL = url
            persist(instances)
        }
    }

    func renameAndCustomize(
        instance: SpaceInstance,
        newName: String,
        newColor: SpaceColor,
        newIcon: SpaceIcon
    ) {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            showMessage("Informe um nome válido para a instância.")
            return
        }
        guard let idx = instances.firstIndex(where: { $0.id == instance.id }) else { return }
        instances[idx].name = trimmed
        instances[idx].color = newColor
        instances[idx].icon = newIcon
        persist(instances)
        showMessage("Instância atualizada para \"\(trimmed)\".")
    }

    /// Limpa cookies, sessões e dados somente desta instância sem afetar nenhuma outra.
    func clearInstanceData(_ instance: SpaceInstance) async {
        sessionStatuses[instance.id] = .clearing
        do {
            try await isolationEngine.clearInstanceData(for: instance.id)
            if let idx = instances.firstIndex(where: { $0.id == instance.id }) {
                instances[idx].lastVisitedURL = nil
                persist(instances)
            }
            await refreshDiagnosticsAndStatuses()
            showMessage("Dados de \"\(instance.name)\" limpos sem afetar as demais instâncias.")
        } catch {
            await refreshDiagnosticsAndStatuses()
            showMessage("Falha ao limpar dados de \"\(instance.name)\": \(error.localizedMessage)")
        }
    }

    /// Exclui permanentemente a instância e remove seu contêiner WebKit isolado.
    func deleteInstance(_ instance: SpaceInstance) async {
        if activeInstance?.id == instance.id {
            activeInstance = nil
        }
        try? await isolationEngine.clearInstanceData(for: instance.id)
        instances.removeAll { $0.id == instance.id }
        sessionStatuses.removeValue(forKey: instance.id)
        persist(instances)
        await refreshDiagnosticsAndStatuses()
        showMessage("Instância \"\(instance.name)\" excluída com segurança.")
    }

    func openNativeAmazonApp() {
        let openedNative = isolationEngine.openNativeAmazonApp()
        if openedNative {
            showMessage("Abrindo o aplicativo oficial da Amazon Shopping instalado no iPhone.")
        } else {
            showMessage("App oficial da Amazon não detectado. Abrindo na App Store.")
        }
    }

    /// Processa links profundos (atalhos na Tela de Início / Siri): `multispace://open?id=<UUID>`
    @discardableResult
    func handleDeepLink(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == "multispace",
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let idString = components.queryItems?.first(where: { $0.name == "id" })?.value,
              let targetUUID = UUID(uuidString: idString),
              let found = instances.first(where: { $0.id == targetUUID })
        else {
            return false
        }
        openInstance(found)
        return true
    }

    func showMessage(_ message: String) {
        bannerMessage = message
    }

    func dismissMessage() {
        bannerMessage = nil
    }

    private func sortInstances(_ list: [SpaceInstance]) -> [SpaceInstance] {
        list.sorted { lhs, rhs in
            if lhs.isAmazonPriority != rhs.isAmazonPriority {
                return lhs.isAmazonPriority && !rhs.isAmazonPriority
            }
            return lhs.createdAt < rhs.createdAt
        }
    }

    private func persist(_ list: [SpaceInstance]) {
        do {
            try persistence.saveInstances(list)
        } catch {
            showMessage("Aviso ao salvar no Keychain: \(error.localizedDescription)")
        }
    }
}

private extension Error {
    var localizedMessage: String {
        (self as? LocalizedError)?.errorDescription ?? localizedDescription
    }
}
