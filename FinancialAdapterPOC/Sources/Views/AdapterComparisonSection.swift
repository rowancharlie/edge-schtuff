import SwiftUI
import FoundationModels

// MARK: - Reusable Adapter Comparison Section

/// A reusable section that shows adapter availability and provides a side-by-side
/// comparison layout for base model vs adapter output. Embed this in any feature view.
public struct AdapterComparisonSection<BaseContent: View, AdapterContent: View>: View {
    let domain: AdapterDomain
    @Binding var isExpanded: Bool
    let isRunning: Bool
    let onRun: (SystemLanguageModel?) -> Void
    @ViewBuilder let baseContent: () -> BaseContent
    @ViewBuilder let adapterContent: () -> AdapterContent

    @State private var adapterManager = AdapterManager()
    @State private var availableVersions: [Int] = []
    @State private var selectedVersion: Int = 1

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Toggle header
            Button {
                withAnimation { isExpanded.toggle() }
            } label: {
                HStack {
                    Image(systemName: "arrow.triangle.branch")
                        .foregroundStyle(.purple)
                    Text("Compare Adapters")
                        .font(.headline)
                    Spacer()
                    Text(isExpanded ? "Hide" : "Show")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isExpanded {
                Divider()

                // Adapter status
                adapterStatusBar

                // Run controls
                HStack {
                    if !availableVersions.isEmpty {
                        Picker("Adapter", selection: $selectedVersion) {
                            ForEach(availableVersions, id: \.self) { v in
                                Text("v\(v)").tag(v)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(maxWidth: 200)
                    }

                    Spacer()

                    Button {
                        let model = try? adapterManager.loadAdapter(
                            domain: domain,
                            version: selectedVersion
                        )
                        onRun(model)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "play.fill")
                            Text("Run Comparison")
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.purple)
                    .disabled(isRunning)
                }

                // Side-by-side results
                HStack(alignment: .top, spacing: 16) {
                    // Base model panel
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 4) {
                            Image(systemName: "cpu")
                                .foregroundStyle(.blue)
                            Text("Base Model")
                                .font(.subheadline.bold())
                        }
                        baseContent()
                    }
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .padding()
                    .background(.blue.opacity(0.05), in: RoundedRectangle(cornerRadius: 10))

                    // Adapter panel
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.triangle.branch")
                                .foregroundStyle(.purple)
                            Text("\(domain.displayName) Adapter v\(selectedVersion)")
                                .font(.subheadline.bold())
                        }
                        adapterContent()
                    }
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .padding()
                    .background(.purple.opacity(0.05), in: RoundedRectangle(cornerRadius: 10))
                }
            }
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
        .task { availableVersions = adapterManager.availableVersions(for: domain) }
    }

    private var adapterStatusBar: some View {
        HStack(spacing: 8) {
            Label("\(domain.displayName) adapters:", systemImage: "folder")
                .font(.caption.bold())

            ForEach(1...3, id: \.self) { v in
                let isAvailable = availableVersions.contains(v) || v == 1
                HStack(spacing: 2) {
                    Image(systemName: isAvailable ? "checkmark.circle.fill" : "xmark.circle")
                        .foregroundStyle(isAvailable ? .green : .secondary)
                    Text("v\(v)")
                        .font(.caption)
                }
            }

            Spacer()
        }
    }
}
