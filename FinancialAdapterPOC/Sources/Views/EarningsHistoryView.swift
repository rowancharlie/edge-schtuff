import SwiftUI
import Charts

// MARK: - Earnings History View (Phase 2)

/// Displays historical XBRL financial data (EPS, Revenue, Net Income) from SEC EDGAR.
public struct EarningsHistoryView: View {
    let financials: XBRLFinancials
    @State private var selectedMetric: HistoryMetric = .revenue

    public init(financials: XBRLFinancials) {
        self.financials = financials
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headerSection
                metricPicker
                chartSection
                tableSection
            }
            .padding()
        }
        .navigationTitle("\(financials.ticker) Financials")
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(financials.companyName)
                .font(.title2.bold())
            Text("Historical financial data from SEC EDGAR (XBRL)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Metric Picker

    private var metricPicker: some View {
        Picker("Metric", selection: $selectedMetric) {
            ForEach(HistoryMetric.allCases) { metric in
                Text(metric.label).tag(metric)
            }
        }
        .pickerStyle(.segmented)
    }

    // MARK: - Chart

    private var chartSection: some View {
        let data = dataForMetric(selectedMetric)
        // Filter to quarterly only (exclude FY annuals which dwarf quarterly bars)
        let quarterlyData = data.filter { $0.fiscalPeriod != "FY" }
        let recentData = Array(quarterlyData.suffix(12))

        return VStack(alignment: .leading, spacing: 8) {
            if recentData.isEmpty {
                Text("No data available for this metric.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
            } else {
                Chart(recentData) { point in
                    BarMark(
                        x: .value("Period", point.id),
                        y: .value(selectedMetric.label, point.value)
                    )
                    .foregroundStyle(.blue.gradient)
                    .cornerRadius(4)
                }
                .chartYAxis {
                    AxisMarks { value in
                        AxisValueLabel {
                            if let v = value.as(Double.self) {
                                Text(formatAxisValue(v, metric: selectedMetric))
                            }
                        }
                        AxisGridLine()
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .automatic) { value in
                        AxisValueLabel(anchor: .top) {
                            if let label = value.as(String.self) {
                                Text(shortLabel(label))
                                    .font(.caption2)
                            }
                        }
                    }
                }
                .chartYScale(domain: .automatic(includesZero: true))
                .frame(height: 220)
                .padding(.top, 8)
            }
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
    }

    /// Shorten "2024-Q1" to "Q1'24" for compact x-axis labels.
    private func shortLabel(_ label: String) -> String {
        let parts = label.split(separator: "-")
        guard parts.count == 2 else { return label }
        let year = String(parts[0].suffix(2))
        return "\(parts[1])'\(year)"
    }

    // MARK: - Table

    private var tableSection: some View {
        let data = dataForMetric(selectedMetric)
        let recentData = Array(data.suffix(12).reversed())

        return VStack(alignment: .leading, spacing: 8) {
            Text("Quarterly Data")
                .font(.headline)

            if recentData.isEmpty {
                Text("No data available.")
                    .foregroundStyle(.secondary)
            } else {
                // Header
                HStack(spacing: 0) {
                    Text("Period").frame(width: 80, alignment: .leading)
                    Text("End Date").frame(width: 100, alignment: .leading)
                    Text(selectedMetric.label).frame(maxWidth: .infinity, alignment: .trailing)
                    Text("Filed").frame(width: 100, alignment: .trailing)
                }
                .font(.caption.bold())
                .foregroundStyle(.secondary)
                .padding(.horizontal, 8)

                Divider()

                ForEach(recentData) { point in
                    HStack(spacing: 0) {
                        Text(point.id)
                            .font(.caption.bold())
                            .frame(width: 80, alignment: .leading)
                        Text(point.periodEnd)
                            .font(.caption.monospacedDigit())
                            .frame(width: 100, alignment: .leading)
                        Text(formatValue(point.value, metric: selectedMetric))
                            .font(.caption.monospacedDigit())
                            .frame(maxWidth: .infinity, alignment: .trailing)
                        Text(point.filed)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .frame(width: 100, alignment: .trailing)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                }
            }
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Helpers

    private func dataForMetric(_ metric: HistoryMetric) -> [XBRLDataPoint] {
        switch metric {
        case .revenue: financials.revenue
        case .eps: financials.eps
        case .netIncome: financials.netIncome
        }
    }

    private func formatValue(_ value: Double, metric: HistoryMetric) -> String {
        switch metric {
        case .eps:
            return String(format: "$%.2f", value)
        case .revenue, .netIncome:
            if abs(value) >= 1_000_000_000 {
                return String(format: "$%.1fB", value / 1_000_000_000)
            } else if abs(value) >= 1_000_000 {
                return String(format: "$%.0fM", value / 1_000_000)
            }
            return String(format: "$%.0f", value)
        }
    }

    private func formatAxisValue(_ value: Double, metric: HistoryMetric) -> String {
        switch metric {
        case .eps:
            return String(format: "$%.1f", value)
        case .revenue, .netIncome:
            if abs(value) >= 1_000_000_000 {
                return String(format: "%.0fB", value / 1_000_000_000)
            } else if abs(value) >= 1_000_000 {
                return String(format: "%.0fM", value / 1_000_000)
            }
            return String(format: "%.0f", value)
        }
    }
}

// MARK: - Supporting Types

enum HistoryMetric: String, CaseIterable, Identifiable {
    case revenue = "Revenue"
    case eps = "EPS"
    case netIncome = "Net Income"

    var id: String { rawValue }
    var label: String { rawValue }
}

// MARK: - Previews

#Preview("Earnings History") {
    NavigationStack {
        EarningsHistoryView(financials: XBRLFinancials(
            ticker: "AAPL",
            companyName: "Apple Inc.",
            eps: [
                XBRLDataPoint(id: "2024-Q1", periodEnd: "2023-12-30", value: 2.18, fiscalPeriod: "Q1", fiscalYear: 2024, filed: "2024-02-02"),
                XBRLDataPoint(id: "2024-Q2", periodEnd: "2024-03-30", value: 1.53, fiscalPeriod: "Q2", fiscalYear: 2024, filed: "2024-05-02"),
                XBRLDataPoint(id: "2024-Q3", periodEnd: "2024-06-29", value: 1.40, fiscalPeriod: "Q3", fiscalYear: 2024, filed: "2024-08-01"),
                XBRLDataPoint(id: "2024-FY", periodEnd: "2024-09-28", value: 6.08, fiscalPeriod: "FY", fiscalYear: 2024, filed: "2024-11-01"),
                XBRLDataPoint(id: "2025-Q1", periodEnd: "2024-12-28", value: 2.40, fiscalPeriod: "Q1", fiscalYear: 2025, filed: "2025-01-30"),
            ],
            revenue: [
                XBRLDataPoint(id: "2024-Q1", periodEnd: "2023-12-30", value: 119_575_000_000, fiscalPeriod: "Q1", fiscalYear: 2024, filed: "2024-02-02"),
                XBRLDataPoint(id: "2024-Q2", periodEnd: "2024-03-30", value: 90_753_000_000, fiscalPeriod: "Q2", fiscalYear: 2024, filed: "2024-05-02"),
                XBRLDataPoint(id: "2024-Q3", periodEnd: "2024-06-29", value: 85_777_000_000, fiscalPeriod: "Q3", fiscalYear: 2024, filed: "2024-08-01"),
                XBRLDataPoint(id: "2024-FY", periodEnd: "2024-09-28", value: 391_035_000_000, fiscalPeriod: "FY", fiscalYear: 2024, filed: "2024-11-01"),
                XBRLDataPoint(id: "2025-Q1", periodEnd: "2024-12-28", value: 124_300_000_000, fiscalPeriod: "Q1", fiscalYear: 2025, filed: "2025-01-30"),
            ],
            netIncome: [
                XBRLDataPoint(id: "2024-Q1", periodEnd: "2023-12-30", value: 33_916_000_000, fiscalPeriod: "Q1", fiscalYear: 2024, filed: "2024-02-02"),
                XBRLDataPoint(id: "2024-Q2", periodEnd: "2024-03-30", value: 23_636_000_000, fiscalPeriod: "Q2", fiscalYear: 2024, filed: "2024-05-02"),
                XBRLDataPoint(id: "2024-Q3", periodEnd: "2024-06-29", value: 21_448_000_000, fiscalPeriod: "Q3", fiscalYear: 2024, filed: "2024-08-01"),
                XBRLDataPoint(id: "2024-FY", periodEnd: "2024-09-28", value: 93_736_000_000, fiscalPeriod: "FY", fiscalYear: 2024, filed: "2024-11-01"),
                XBRLDataPoint(id: "2025-Q1", periodEnd: "2024-12-28", value: 36_330_000_000, fiscalPeriod: "Q1", fiscalYear: 2025, filed: "2025-01-30"),
            ]
        ))
    }
    .frame(width: 700, height: 700)
}
