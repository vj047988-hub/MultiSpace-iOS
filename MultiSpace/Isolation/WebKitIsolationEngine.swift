import Foundation
import UIKit
import WebKit

/// Contrato do motor de isolamento WebKit do iOS 17+.
@MainActor
protocol WebKitIsolationControlling {
    func dataStore(for instanceID: UUID) -> WKWebsiteDataStore
    func makeConfiguration(for instanceID: UUID) -> WKWebViewConfiguration
    func inspectSessionStatus(for instanceID: UUID) async -> SpaceSessionStatus
    func clearInstanceData(for instanceID: UUID) async throws
    func allActiveContainerIDs() async -> [UUID]
    func isNativeAmazonAppInstalled() -> Bool
    func openNativeAmazonApp() -> Bool
}

/// Motor real de isolamento baseado na API oficial iOS 17+ `WKWebsiteDataStore(forIdentifier: UUID)`.
/// Cada instância recebe um diretório de armazenamento persistente e completamente isolado pelo sistema,
/// mantendo cookies, sessões de login, IndexedDB, LocalStorage e cache separados após fechar o app.
@MainActor
final class WebKitIsolationEngine: WebKitIsolationControlling {
    static let nativeAmazonSchemeURL = URL(string: "amzn://")!
    static let amazonAppStoreURL = URL(string: "https://apps.apple.com/br/app/amazon-shopping/id297606951")!

    /// Retorna o contêiner persistente oficial do iOS 17+ vinculado exclusivamente ao UUID da instância.
    func dataStore(for instanceID: UUID) -> WKWebsiteDataStore {
        WKWebsiteDataStore(forIdentifier: instanceID)
    }

    /// Cria a configuração isolada do WKWebView para a instância especificada.
    func makeConfiguration(for instanceID: UUID) -> WKWebViewConfiguration {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = dataStore(for: instanceID)
        config.allowsInlineMediaPlayback = true
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        config.defaultWebpagePreferences.preferredContentMode = .mobile
        config.applicationNameForUserAgent = "Version/17.5 Mobile/15E148 Safari/604.1"
        return config
    }

    /// Verifica em tempo real quantos cookies/registros persistentes existem somente neste contêiner.
    func inspectSessionStatus(for instanceID: UUID) async -> SpaceSessionStatus {
        let activeIDs = await allActiveContainerIDs()
        guard activeIDs.contains(instanceID) else {
            return .readyNoSession
        }

        let store = dataStore(for: instanceID)
        let cookies = await store.httpCookieStore.allCookies()
        if !cookies.isEmpty {
            return .activeSession(cookieCount: cookies.count)
        }

        let records = await store.dataRecords(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes())
        if !records.isEmpty {
            return .activeSession(cookieCount: 0)
        }
        return .readyNoSession
    }

    /// Apaga todos os dados, cookies, sessões e cache APENAS da instância informada,
    /// sem afetar nenhum outro contêiner isolado.
    func clearInstanceData(for instanceID: UUID) async throws {
        let store = dataStore(for: instanceID)
        await store.removeData(
            ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(),
            modifiedSince: .distantPast
        )
        try await WKWebsiteDataStore.remove(forIdentifier: instanceID)
    }

    /// Lista todos os UUIDs de contêineres WebKit persistentes gerenciados pelo iOS neste app.
    func allActiveContainerIDs() async -> [UUID] {
        await WKWebsiteDataStore.allDataStoreIdentifiers
    }

    func isNativeAmazonAppInstalled() -> Bool {
        UIApplication.shared.canOpenURL(Self.nativeAmazonSchemeURL)
    }

    @discardableResult
    func openNativeAmazonApp() -> Bool {
        if UIApplication.shared.canOpenURL(Self.nativeAmazonSchemeURL) {
            UIApplication.shared.open(Self.nativeAmazonSchemeURL)
            return true
        }
        UIApplication.shared.open(Self.amazonAppStoreURL)
        return false
    }
}
