import Foundation
import WebKit
import XCTest
@testable import MultiSpace

@MainActor
final class MultiSpaceTests: XCTestCase {

    private final class InMemorySpaceStore: SpacePersistence {
        var stored: [SpaceInstance] = []
        var isHardwareProtected: Bool { true }
        func loadInstances() -> [SpaceInstance] { stored }
        func saveInstances(_ instances: [SpaceInstance]) throws { stored = instances }
    }

    private final class FakeWebKitIsolationEngine: WebKitIsolationControlling {
        var cookiesByID: [UUID: Int] = [:]
        var clearedIDs: [UUID] = []
        var nativeAmazonInstalled = true
        var nativeAmazonOpenCalls = 0

        func dataStore(for instanceID: UUID) -> WKWebsiteDataStore {
            WKWebsiteDataStore.nonPersistent()
        }

        func makeConfiguration(for instanceID: UUID) -> WKWebViewConfiguration {
            let config = WKWebViewConfiguration()
            config.websiteDataStore = dataStore(for: instanceID)
            return config
        }

        func inspectSessionStatus(for instanceID: UUID) async -> SpaceSessionStatus {
            if let count = cookiesByID[instanceID], count > 0 {
                return .activeSession(cookieCount: count)
            }
            return .readyNoSession
        }

        func clearInstanceData(for instanceID: UUID) async throws {
            clearedIDs.append(instanceID)
            cookiesByID.removeValue(forKey: instanceID)
        }

        func allActiveContainerIDs() async -> [UUID] {
            Array(cookiesByID.keys)
        }

        func isNativeAmazonAppInstalled() -> Bool { nativeAmazonInstalled }

        func openNativeAmazonApp() -> Bool {
            nativeAmazonOpenCalls += 1
            return nativeAmazonInstalled
        }
    }

    func testDefaultAmazonInstancesAndSequentialCreation() {
        let store = InMemorySpaceStore()
        let engine = FakeWebKitIsolationEngine()
        let vm = MultiSpaceViewModel(persistence: store, isolationEngine: engine)

        XCTAssertEqual(vm.instances.count, 2)
        XCTAssertEqual(vm.instances[0].name, "Amazon 01")
        XCTAssertEqual(vm.instances[1].name, "Amazon 02")
        XCTAssertNotEqual(vm.instances[0].id, vm.instances[1].id)

        let third = vm.createInstance(
            appName: AppTemplate.amazonBrazil.name,
            url: AppTemplate.amazonBrazil.url,
            isAmazonPriority: true
        )
        XCTAssertEqual(third.name, "Amazon 03")
        XCTAssertEqual(vm.instances.count, 3)
        XCTAssertEqual(store.stored.count, 3)
    }

    func testClearInstanceDataOnlyWipesTargetContainer() async {
        let store = InMemorySpaceStore()
        let engine = FakeWebKitIsolationEngine()
        let vm = MultiSpaceViewModel(persistence: store, isolationEngine: engine)

        let amazon01 = vm.instances[0]
        let amazon02 = vm.instances[1]
        engine.cookiesByID[amazon01.id] = 12
        engine.cookiesByID[amazon02.id] = 9

        await vm.refreshDiagnosticsAndStatuses()
        XCTAssertEqual(vm.sessionStatuses[amazon01.id], .activeSession(cookieCount: 12))
        XCTAssertEqual(vm.sessionStatuses[amazon02.id], .activeSession(cookieCount: 9))

        await vm.clearInstanceData(amazon02)

        XCTAssertEqual(engine.clearedIDs, [amazon02.id])
        XCTAssertEqual(vm.sessionStatuses[amazon01.id], .activeSession(cookieCount: 12))
        XCTAssertEqual(vm.sessionStatuses[amazon02.id], .readyNoSession)
    }

    func testRenameCustomizeAndDeepLinkOpenExactInstance() {
        let store = InMemorySpaceStore()
        let engine = FakeWebKitIsolationEngine()
        let vm = MultiSpaceViewModel(persistence: store, isolationEngine: engine)

        let target = vm.instances[1]
        vm.renameAndCustomize(
            instance: target,
            newName: "Amazon Trabalho",
            newColor: .emerald,
            newIcon: .shield
        )

        XCTAssertEqual(vm.instances[1].name, "Amazon Trabalho")
        XCTAssertEqual(vm.instances[1].color, .emerald)
        XCTAssertEqual(vm.instances[1].icon, .shield)

        let handled = vm.handleDeepLink(target.deepLinkURL)
        XCTAssertTrue(handled)
        XCTAssertEqual(vm.activeInstance?.id, target.id)
    }

    func testDeleteInstanceRemovesContainerAndPersistedMetadata() async {
        let store = InMemorySpaceStore()
        let engine = FakeWebKitIsolationEngine()
        let vm = MultiSpaceViewModel(persistence: store, isolationEngine: engine)

        let toDelete = vm.instances[1]
        await vm.deleteInstance(toDelete)

        XCTAssertEqual(vm.instances.count, 1)
        XCTAssertEqual(store.stored.count, 1)
        XCTAssertEqual(engine.clearedIDs, [toDelete.id])
    }
}
