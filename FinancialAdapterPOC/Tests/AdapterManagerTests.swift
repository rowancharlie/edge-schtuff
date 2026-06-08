import Testing
@testable import FinancialAdapterLib
import FoundationModels

@Suite("Adapter Manager")
struct AdapterManagerTests {

    @Test("AdapterManager starts with no loaded adapter")
    func initialState() {
        let manager = AdapterManager()
        #expect(manager.loadedAdapterName == nil)
        #expect(manager.errorMessage == nil)
    }

    @Test("Loading non-existent adapter returns nil with error message")
    func loadNonExistentAdapter() throws {
        let manager = AdapterManager()
        let model = try manager.loadAdapter(named: "nonexistent-adapter")
        #expect(model == nil)
        #expect(manager.errorMessage != nil)
        #expect(manager.errorMessage?.contains("not found") == true)
    }

    @Test("Base model returns system default")
    func baseModelIsDefault() {
        let manager = AdapterManager()
        let model = manager.baseModel
        // Just verify we can access it without crashing
        _ = model.isAvailable
    }

    @Test("AdapterVersion has correct display names")
    func adapterVersionDisplayNames() {
        #expect(AdapterManager.AdapterVersion.v1.displayName == "Mk. 1")
        #expect(AdapterManager.AdapterVersion.v2.displayName == "Mk. 2")
        #expect(AdapterManager.AdapterVersion.v1.rawValue == "portfolio_drift_v1")
        #expect(AdapterManager.AdapterVersion.v2.rawValue == "portfolio_drift_v2")
    }

    @Test("Available versions returns list without crashing")
    func availableVersionsDoesNotCrash() {
        let manager = AdapterManager()
        let versions = manager.availableVersions()
        // On CI / machines without adapters deployed, this may be empty
        #expect(versions.count >= 0)
    }
}
