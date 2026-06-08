import Foundation
import FoundationModels

// MARK: - Adapter Loading Utilities

/// The three financial analysis domains that can have custom adapters.
public enum AdapterDomain: String, CaseIterable, Identifiable {
    case portfolioDrift = "portfolio_drift"
    case earningsSignal = "earnings_signal"
    case riskAssessment = "risk_assessment"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .portfolioDrift: "Portfolio Drift"
        case .earningsSignal: "Earnings Signal"
        case .riskAssessment: "Risk Assessment"
        }
    }

    /// Adapter file names for each version within this domain.
    public func adapterName(version: Int) -> String {
        "\(rawValue)_v\(version)"
    }
}

/// Manages loading and caching of custom LoRA adapters for the financial domain.
@Observable
public final class AdapterManager {
    public private(set) var loadedAdapterName: String?
    public private(set) var errorMessage: String?

    public init() {}

    /// Known adapter versions for the portfolio drift use case (legacy).
    public enum AdapterVersion: String, CaseIterable, Identifiable {
        case v1 = "portfolio_drift_v1"
        case v2 = "portfolio_drift_v2"
        case v3 = "portfolio_drift_v3"

        public var id: String { rawValue }

        public var displayName: String {
            switch self {
            case .v1: "Mk. 1"
            case .v2: "Mk. 2"
            case .v3: "Mk. 3"
            }
        }

        public var subtitle: String {
            switch self {
            case .v1: "200 samples, 3 epochs"
            case .v2: "400 samples, 5 epochs"
            case .v3: "400 samples, 3 epochs"
            }
        }
    }

    /// Attempts to load a named adapter from the app's documents directory.
    /// Adapters are `.fmadapter` bundles exported from Apple's training toolkit.
    public func loadAdapter(named name: String) throws -> SystemLanguageModel? {
        guard let documentsURL = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        ).first else {
            errorMessage = "Could not access documents directory"
            return nil
        }

        let adapterURL = documentsURL
            .appendingPathComponent("Adapters")
            .appendingPathComponent(name)
            .appendingPathExtension("fmadapter")

        guard FileManager.default.fileExists(atPath: adapterURL.path) else {
            errorMessage = "Adapter '\(name)' not found. Using base model."
            return nil
        }

        let adapter = try SystemLanguageModel.Adapter(fileURL: adapterURL)
        loadedAdapterName = name
        return SystemLanguageModel(adapter: adapter)
    }

    /// Load a specific adapter version.
    public func loadAdapter(version: AdapterVersion) throws -> SystemLanguageModel? {
        try loadAdapter(named: version.rawValue)
    }

    /// Load an adapter for a specific domain and version number.
    public func loadAdapter(domain: AdapterDomain, version: Int) throws -> SystemLanguageModel? {
        try loadAdapter(named: domain.adapterName(version: version))
    }

    /// Check which adapter versions are available on disk (legacy — drift only).
    public func availableVersions() -> [AdapterVersion] {
        guard let documentsURL = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        ).first else { return [] }

        let adaptersDir = documentsURL.appendingPathComponent("Adapters")
        return AdapterVersion.allCases.filter { version in
            let url = adaptersDir
                .appendingPathComponent(version.rawValue)
                .appendingPathExtension("fmadapter")
            return FileManager.default.fileExists(atPath: url.path)
        }
    }

    /// Check which adapter versions (1-3) are available on disk for a domain.
    public func availableVersions(for domain: AdapterDomain) -> [Int] {
        guard let documentsURL = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        ).first else { return [] }

        let adaptersDir = documentsURL.appendingPathComponent("Adapters")
        return (1...3).filter { version in
            let url = adaptersDir
                .appendingPathComponent(domain.adapterName(version: version))
                .appendingPathExtension("fmadapter")
            return FileManager.default.fileExists(atPath: url.path)
        }
    }

    /// Returns the base system model (no adapter).
    public var baseModel: SystemLanguageModel {
        .default
    }
}
