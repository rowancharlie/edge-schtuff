import SwiftUI
import Charts

// MARK: - Investment Dashboard

public struct DashboardView: View {
    @State private var session = PortfolioDriftSession()
    @State private var selectedAccount: AccountFilter = .all
    @State private var selectedTimeRange: TimeRange = .oneYear

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                accountHeader
                accountCards
                allocationChart
                performanceChart
                holdingsTable
                aiDriftSection
            }
            .padding()
        }
        .navigationTitle("Portfolio")
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Picker("Account", selection: $selectedAccount) {
                    ForEach(AccountFilter.allCases) { filter in
                        Text(filter.label).tag(filter)
                    }
                }
                .pickerStyle(.segmented)
            }
            ToolbarItem(placement: .automatic) {
                NavigationLink {
                    InvestmentAssistantView()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "brain.head.profile.fill")
                        Text("Assistant")
                    }
                }
            }
        }
    }

    // MARK: - Account Header

    private var accountHeader: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Meridian Family Trust")
                .font(.title2.bold())
            Text("Account #•••• 8472  •  Last updated Mar 4, 2026")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Account Value Cards

    private var accountCards: some View {
        let data = selectedAccount.accountData
        return HStack(spacing: 12) {
            ValueCard(
                title: "Total Value",
                value: data.totalValue,
                format: .currency,
                change: data.dayChange,
                changePercent: data.dayChangePercent
            )
            ValueCard(
                title: "Today's Return",
                value: data.dayChange,
                format: .currency,
                change: nil,
                changePercent: data.dayChangePercent
            )
            ValueCard(
                title: "Total Return",
                value: data.totalReturn,
                format: .currency,
                change: nil,
                changePercent: data.totalReturnPercent
            )
            ValueCard(
                title: "Cash Available",
                value: data.cashAvailable,
                format: .currency,
                change: nil,
                changePercent: nil
            )
        }
    }

    // MARK: - Allocation Donut Chart

    private var allocationChart: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Asset Allocation")
                .font(.headline)

            HStack(spacing: 24) {
                Chart(selectedAccount.allocationSlices, id: \.label) { slice in
                    SectorMark(
                        angle: .value("Allocation", slice.value),
                        innerRadius: .ratio(0.6),
                        angularInset: 1.5
                    )
                    .foregroundStyle(by: .value("Category", slice.label))
                    .cornerRadius(4)
                }
                .chartLegend(position: .trailing, alignment: .top)
                .frame(height: 200)

                VStack(alignment: .leading, spacing: 8) {
                    ForEach(selectedAccount.allocationSlices, id: \.label) { slice in
                        HStack {
                            Text(slice.label)
                                .font(.caption)
                            Spacer()
                            Text(String(format: "%.1f%%", slice.value))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                            Text(slice.value > slice.target ? "▲" : slice.value < slice.target ? "▼" : "—")
                                .font(.caption2)
                                .foregroundStyle(slice.value > slice.target ? .orange : slice.value < slice.target ? .red : .green)
                        }
                    }
                }
                .frame(width: 180)
            }
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Performance Line Chart

    private var performanceChart: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Performance")
                    .font(.headline)
                Spacer()
                Picker("Range", selection: $selectedTimeRange) {
                    ForEach(TimeRange.allCases) { range in
                        Text(range.label).tag(range)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 300)
            }

            Chart(selectedTimeRange.performanceData, id: \.date) { point in
                LineMark(
                    x: .value("Date", point.date),
                    y: .value("Value", point.value)
                )
                .foregroundStyle(.blue.gradient)
                .interpolationMethod(.catmullRom)

                AreaMark(
                    x: .value("Date", point.date),
                    y: .value("Value", point.value)
                )
                .foregroundStyle(.blue.opacity(0.08).gradient)
                .interpolationMethod(.catmullRom)
            }
            .chartYAxis {
                AxisMarks(format: .currency(code: "USD").precision(.fractionLength(0)))
            }
            .chartYScale(domain: .automatic(includesZero: false))
            .frame(height: 220)
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Holdings Table

    private var holdingsTable: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Holdings")
                    .font(.headline)
                Spacer()
                Text("\(selectedAccount.holdings.count) positions")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // Table header
            HStack(spacing: 0) {
                Text("Symbol").frame(width: 70, alignment: .leading)
                Text("Company").frame(maxWidth: .infinity, alignment: .leading)
                Text("Value").frame(width: 100, alignment: .trailing)
                Text("Current %").frame(width: 80, alignment: .trailing)
                Text("Target %").frame(width: 80, alignment: .trailing)
                Text("Drift").frame(width: 70, alignment: .trailing)
                Text("Day Change").frame(width: 90, alignment: .trailing)
            }
            .font(.caption.bold())
            .foregroundStyle(.secondary)
            .padding(.horizontal, 8)

            Divider()

            ForEach(selectedAccount.holdings, id: \.ticker) { holding in
                holdingRow(holding)
            }
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
    }

    private func holdingRow(_ holding: HoldingDisplay) -> some View {
        HStack(spacing: 0) {
            Text(holding.ticker)
                .font(.subheadline.bold())
                .frame(width: 70, alignment: .leading)
            Text(holding.company)
                .font(.caption)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(holding.value, format: .currency(code: "USD").precision(.fractionLength(0)))
                .font(.caption.monospacedDigit())
                .frame(width: 100, alignment: .trailing)
            Text(String(format: "%.1f%%", holding.current))
                .font(.caption.monospacedDigit())
                .frame(width: 80, alignment: .trailing)
            Text(String(format: "%.1f%%", holding.target))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 80, alignment: .trailing)
            Text(String(format: "%+.1f%%", holding.current - holding.target))
                .font(.caption.monospacedDigit().bold())
                .foregroundStyle(driftColor(holding.current - holding.target))
                .frame(width: 70, alignment: .trailing)
            Text(String(format: "%+.2f%%", holding.dayChange))
                .font(.caption.monospacedDigit())
                .foregroundStyle(holding.dayChange >= 0 ? .green : .red)
                .frame(width: 90, alignment: .trailing)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
    }

    private func driftColor(_ drift: Double) -> Color {
        if abs(drift) <= 1.0 { return .green }
        if abs(drift) <= 3.0 { return .orange }
        return .red
    }

    // MARK: - AI Drift Analysis Section

    private var aiDriftSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "brain")
                    .foregroundStyle(.purple)
                Text("AI Drift Analysis")
                    .font(.headline)
                Spacer()
                Button {
                    Task { await session.analyzeDrift(accountType: selectedAccount.rawValue) }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "sparkles")
                        Text("Analyze")
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(.purple)
                .disabled(session.isAnalyzing || !session.isModelAvailable)
            }

            Text("Powered by on-device Apple Intelligence — your data never leaves this device")
                .font(.caption2)
                .foregroundStyle(.secondary)

            if let error = session.errorMessage {
                Text(error)
                    .foregroundStyle(.red)
                    .font(.caption)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
            }

            if session.isAnalyzing {
                if let partial = session.partialReport {
                    streamingResults(partial)
                } else {
                    HStack {
                        ProgressView()
                            .controlSize(.small)
                        Text("Analyzing portfolio drift...")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 12)
                }
            } else if let report = session.lastReport {
                completedResults(report)
            } else if !session.isModelAvailable {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle")
                        .foregroundStyle(.orange)
                    Text("Apple Intelligence is required. Enable it in System Settings → Apple Intelligence & Siri.")
                        .font(.caption)
                }
                .padding(8)
                .background(.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
    }

    private func streamingResults(_ partial: PortfolioDriftReport.PartiallyGenerated) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                ProgressView().controlSize(.small)
                Text("Generating report...").font(.caption).foregroundStyle(.secondary)
            }
            if let summary = partial.summary {
                Text(summary).font(.callout).padding(8)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
            }
            if let analyses = partial.analyses, !analyses.isEmpty {
                ForEach(Array(analyses.enumerated()), id: \.offset) { _, a in
                    HStack {
                        Text(a.ticker ?? "...").font(.caption.bold())
                        if let s = a.status {
                            Text(s).font(.caption2)
                                .foregroundStyle(s == "over-allocated" ? .orange : s == "under-allocated" ? .red : .green)
                        }
                        Spacer()
                        if let d = a.driftPercentage {
                            Text(String(format: "%+.1f%%", d)).font(.caption.monospacedDigit())
                        }
                    }
                }
            }
        }
    }

    private func completedResults(_ report: PortfolioDriftReport) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(report.summary)
                .font(.callout)
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.purple.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))

            if !report.actions.isEmpty {
                Text("Recommended Actions")
                    .font(.subheadline.bold())
                    .padding(.top, 4)

                ForEach(report.actions, id: \.ticker) { action in
                    HStack(spacing: 8) {
                        Image(systemName: action.action == "buy" ? "arrow.up.circle.fill" : action.action == "sell" ? "arrow.down.circle.fill" : "pause.circle.fill")
                            .foregroundStyle(action.action == "buy" ? .green : action.action == "sell" ? .red : .secondary)
                        VStack(alignment: .leading) {
                            Text("\(action.action.uppercased()) \(action.ticker)")
                                .font(.caption.bold())
                            Text(action.reasoning)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(String(format: "%.1f%%", action.adjustmentPercentage))
                            .font(.caption.monospacedDigit())
                    }
                    .padding(6)
                    .background(.background, in: RoundedRectangle(cornerRadius: 6))
                }
            }
        }
    }
}

// MARK: - Supporting Types

struct ValueCard: View {
    let title: String
    let value: Double
    let format: ValueFormat
    let change: Double?
    let changePercent: Double?

    enum ValueFormat {
        case currency, percent
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)

            switch format {
            case .currency:
                Text(value, format: .currency(code: "USD").precision(.fractionLength(0)))
                    .font(.title3.bold().monospacedDigit())
            case .percent:
                Text(String(format: "%.2f%%", value))
                    .font(.title3.bold().monospacedDigit())
            }

            if let pct = changePercent {
                Text(String(format: "%+.2f%%", pct))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(pct >= 0 ? .green : .red)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct HoldingDisplay: Hashable {
    let ticker: String
    let company: String
    let value: Double
    let current: Double
    let target: Double
    let dayChange: Double
}

struct AllocationSlice {
    let label: String
    let value: Double
    let target: Double
}

struct PerformancePoint {
    let date: Date
    let value: Double
}

// MARK: - Account Filter

enum AccountFilter: String, CaseIterable, Identifiable {
    case all, retirement, taxable
    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: "All Accounts"
        case .retirement: "Retirement"
        case .taxable: "Taxable"
        }
    }

    var accountData: AccountData {
        switch self {
        case .all:
            AccountData(
                totalValue: 12_847_500,
                dayChange: 34_218,
                dayChangePercent: 0.27,
                totalReturn: 3_247_500,
                totalReturnPercent: 33.84,
                cashAvailable: 142_300
            )
        case .retirement:
            AccountData(
                totalValue: 5_230_000,
                dayChange: 11_506,
                dayChangePercent: 0.22,
                totalReturn: 1_430_000,
                totalReturnPercent: 37.63,
                cashAvailable: 0
            )
        case .taxable:
            AccountData(
                totalValue: 7_617_500,
                dayChange: 22_712,
                dayChangePercent: 0.30,
                totalReturn: 1_817_500,
                totalReturnPercent: 31.35,
                cashAvailable: 142_300
            )
        }
    }

    var holdings: [HoldingDisplay] {
        switch self {
        case .all:
            [
                HoldingDisplay(ticker: "AAPL", company: "Apple Inc.", value: 1_824_345, current: 14.2, target: 10.0, dayChange: 0.82),
                HoldingDisplay(ticker: "NVDA", company: "NVIDIA Corp.", value: 1_516_005, current: 11.8, target: 8.0, dayChange: 1.43),
                HoldingDisplay(ticker: "MSFT", company: "Microsoft Corp.", value: 1_169_122, current: 9.1, target: 10.0, dayChange: -0.31),
                HoldingDisplay(ticker: "SPY", company: "S&P 500 ETF", value: 1_053_495, current: 8.2, target: 12.0, dayChange: 0.18),
                HoldingDisplay(ticker: "BND", company: "Vanguard Bond ETF", value: 912_173, current: 7.1, target: 10.0, dayChange: -0.05),
                HoldingDisplay(ticker: "BRK.B", company: "Berkshire Hathaway", value: 835_088, current: 6.5, target: 5.0, dayChange: 0.44),
                HoldingDisplay(ticker: "QQQ", company: "Nasdaq-100 ETF", value: 719_460, current: 5.6, target: 4.0, dayChange: 0.67),
                HoldingDisplay(ticker: "GLD", company: "SPDR Gold Trust", value: 693_765, current: 5.4, target: 4.0, dayChange: -0.12),
                HoldingDisplay(ticker: "GOOGL", company: "Alphabet Inc.", value: 680_918, current: 5.3, target: 6.0, dayChange: -0.55),
                HoldingDisplay(ticker: "AMZN", company: "Amazon.com Inc.", value: 603_833, current: 4.7, target: 5.0, dayChange: 0.39),
                HoldingDisplay(ticker: "TLT", company: "iShares 20+ Yr Treasury", value: 552_443, current: 4.3, target: 6.0, dayChange: 0.08),
                HoldingDisplay(ticker: "JPM", company: "JPMorgan Chase & Co.", value: 488_205, current: 3.8, target: 4.0, dayChange: 0.62),
                HoldingDisplay(ticker: "VNQ", company: "Vanguard Real Estate ETF", value: 411_120, current: 3.2, target: 3.0, dayChange: -0.28),
                HoldingDisplay(ticker: "UNH", company: "UnitedHealth Group", value: 372_578, current: 2.9, target: 4.0, dayChange: -1.15),
                HoldingDisplay(ticker: "XOM", company: "Exxon Mobil Corp.", value: 334_035, current: 2.6, target: 2.0, dayChange: 0.71),
                HoldingDisplay(ticker: "COST", company: "Costco Wholesale", value: 231_255, current: 1.8, target: 1.5, dayChange: 0.33),
                HoldingDisplay(ticker: "PG", company: "Procter & Gamble", value: 179_865, current: 1.4, target: 2.5, dayChange: 0.11),
            ]
        case .retirement:
            [
                HoldingDisplay(ticker: "SPY", company: "S&P 500 ETF", value: 967_550, current: 18.5, target: 20.0, dayChange: 0.18),
                HoldingDisplay(ticker: "BND", company: "Vanguard Bond ETF", value: 774_040, current: 14.8, target: 18.0, dayChange: -0.05),
                HoldingDisplay(ticker: "MSFT", company: "Microsoft Corp.", value: 643_290, current: 12.3, target: 10.0, dayChange: -0.31),
                HoldingDisplay(ticker: "TLT", company: "iShares 20+ Yr Treasury", value: 428_860, current: 8.2, target: 10.0, dayChange: 0.08),
                HoldingDisplay(ticker: "GLD", company: "SPDR Gold Trust", value: 376_560, current: 7.2, target: 5.0, dayChange: -0.12),
                HoldingDisplay(ticker: "AGG", company: "iShares Core Agg Bond", value: 339_950, current: 6.5, target: 8.0, dayChange: 0.02),
                HoldingDisplay(ticker: "GOOGL", company: "Alphabet Inc.", value: 319_030, current: 6.1, target: 6.0, dayChange: -0.55),
                HoldingDisplay(ticker: "JPM", company: "JPMorgan Chase & Co.", value: 282_420, current: 5.4, target: 5.0, dayChange: 0.62),
                HoldingDisplay(ticker: "UNH", company: "UnitedHealth Group", value: 251_040, current: 4.8, target: 6.0, dayChange: -1.15),
                HoldingDisplay(ticker: "ABBV", company: "AbbVie Inc.", value: 235_350, current: 4.5, target: 0.0, dayChange: 0.88),
                HoldingDisplay(ticker: "VNQ", company: "Vanguard Real Estate ETF", value: 214_430, current: 4.1, target: 4.0, dayChange: -0.28),
                HoldingDisplay(ticker: "VWO", company: "Vanguard EM ETF", value: 203_970, current: 3.9, target: 5.0, dayChange: -0.44),
                HoldingDisplay(ticker: "PG", company: "Procter & Gamble", value: 193_510, current: 3.7, target: 3.0, dayChange: 0.11),
            ]
        case .taxable:
            [
                HoldingDisplay(ticker: "AAPL", company: "Apple Inc.", value: 1_828_200, current: 24.0, target: 15.0, dayChange: 0.82),
                HoldingDisplay(ticker: "NVDA", company: "NVIDIA Corp.", value: 1_515_883, current: 19.9, target: 12.0, dayChange: 1.43),
                HoldingDisplay(ticker: "BRK.B", company: "Berkshire Hathaway", value: 837_925, current: 11.0, target: 8.0, dayChange: 0.44),
                HoldingDisplay(ticker: "QQQ", company: "Nasdaq-100 ETF", value: 716_045, current: 9.4, target: 6.0, dayChange: 0.67),
                HoldingDisplay(ticker: "AMZN", company: "Amazon.com Inc.", value: 601_783, current: 7.9, target: 8.0, dayChange: 0.39),
                HoldingDisplay(ticker: "META", company: "Meta Platforms Inc.", value: 434_198, current: 5.7, target: 8.0, dayChange: 0.91),
                HoldingDisplay(ticker: "XOM", company: "Exxon Mobil Corp.", value: 335_170, current: 4.4, target: 3.0, dayChange: 0.71),
                HoldingDisplay(ticker: "GLD", company: "SPDR Gold Trust", value: 319_935, current: 4.2, target: 4.0, dayChange: -0.12),
                HoldingDisplay(ticker: "CRM", company: "Salesforce Inc.", value: 319_935, current: 4.2, target: 4.0, dayChange: 0.55),
                HoldingDisplay(ticker: "COST", company: "Costco Wholesale", value: 228_525, current: 3.0, target: 2.0, dayChange: 0.33),
                HoldingDisplay(ticker: "PFE", company: "Pfizer Inc.", value: 159_968, current: 2.1, target: 0.0, dayChange: -0.68),
                HoldingDisplay(ticker: "BND", company: "Vanguard Bond ETF", value: 137_115, current: 1.8, target: 8.0, dayChange: -0.05),
                HoldingDisplay(ticker: "VWO", company: "Vanguard EM ETF", value: 99_028, current: 1.3, target: 2.0, dayChange: -0.44),
                HoldingDisplay(ticker: "SPY", company: "S&P 500 ETF", value: 83_793, current: 1.1, target: 5.0, dayChange: 0.18),
            ]
        }
    }

    var allocationSlices: [AllocationSlice] {
        switch self {
        case .all:
            [
                AllocationSlice(label: "US Equities", value: 52.3, target: 46.0),
                AllocationSlice(label: "Fixed Income", value: 11.4, target: 16.0),
                AllocationSlice(label: "Index ETFs", value: 13.8, target: 16.0),
                AllocationSlice(label: "Intl / EM", value: 2.1, target: 3.0),
                AllocationSlice(label: "Real Assets", value: 8.6, target: 7.0),
                AllocationSlice(label: "Alternatives", value: 5.4, target: 4.0),
                AllocationSlice(label: "Cash", value: 1.1, target: 1.0),
            ]
        case .retirement:
            [
                AllocationSlice(label: "US Equities", value: 36.8, target: 30.0),
                AllocationSlice(label: "Fixed Income", value: 29.5, target: 36.0),
                AllocationSlice(label: "Index ETFs", value: 18.5, target: 20.0),
                AllocationSlice(label: "Intl / EM", value: 3.9, target: 5.0),
                AllocationSlice(label: "Real Assets", value: 4.1, target: 4.0),
                AllocationSlice(label: "Gold", value: 7.2, target: 5.0),
            ]
        case .taxable:
            [
                AllocationSlice(label: "US Equities", value: 64.3, target: 46.0),
                AllocationSlice(label: "Fixed Income", value: 1.8, target: 8.0),
                AllocationSlice(label: "Index ETFs", value: 10.5, target: 11.0),
                AllocationSlice(label: "Intl / EM", value: 1.3, target: 2.0),
                AllocationSlice(label: "Real Assets", value: 4.2, target: 4.0),
                AllocationSlice(label: "Tax-Loss Candidates", value: 6.5, target: 3.0),
            ]
        }
    }
}

struct AccountData {
    let totalValue: Double
    let dayChange: Double
    let dayChangePercent: Double
    let totalReturn: Double
    let totalReturnPercent: Double
    let cashAvailable: Double
}

// MARK: - Time Range

enum TimeRange: String, CaseIterable, Identifiable {
    case oneMonth = "1M"
    case threeMonth = "3M"
    case oneYear = "1Y"
    case threeYear = "3Y"

    var id: String { rawValue }
    var label: String { rawValue }

    var performanceData: [PerformancePoint] {
        let calendar = Calendar.current
        let today = Date()
        let points: [(Int, Double)]

        switch self {
        case .oneMonth:
            points = [
                (-30, 12_710_000), (-27, 12_680_000), (-24, 12_750_000), (-21, 12_690_000),
                (-18, 12_720_000), (-15, 12_780_000), (-12, 12_760_000), (-9, 12_810_000),
                (-6, 12_790_000), (-3, 12_830_000), (0, 12_847_500),
            ]
        case .threeMonth:
            points = [
                (-90, 12_100_000), (-80, 12_180_000), (-70, 12_050_000), (-60, 12_220_000),
                (-50, 12_350_000), (-40, 12_410_000), (-30, 12_500_000), (-20, 12_580_000),
                (-10, 12_720_000), (0, 12_847_500),
            ]
        case .oneYear:
            points = [
                (-365, 10_800_000), (-330, 10_650_000), (-300, 10_900_000), (-270, 11_100_000),
                (-240, 11_350_000), (-210, 11_200_000), (-180, 11_500_000), (-150, 11_800_000),
                (-120, 11_950_000), (-90, 12_100_000), (-60, 12_300_000), (-30, 12_600_000),
                (0, 12_847_500),
            ]
        case .threeYear:
            points = [
                (-1095, 9_600_000), (-1000, 9_200_000), (-900, 9_800_000), (-800, 10_100_000),
                (-700, 9_900_000), (-600, 10_400_000), (-500, 10_800_000), (-400, 11_100_000),
                (-300, 10_900_000), (-200, 11_500_000), (-100, 12_100_000), (0, 12_847_500),
            ]
        }

        return points.map { offset, value in
            PerformancePoint(
                date: calendar.date(byAdding: .day, value: offset, to: today)!,
                value: value
            )
        }
    }
}

// MARK: - Previews

#Preview("Dashboard — All Accounts") {
    NavigationStack {
        DashboardView()
    }
    .frame(width: 950, height: 900)
}

#Preview("Value Cards") {
    HStack(spacing: 12) {
        ValueCard(title: "Total Value", value: 12_847_500, format: .currency, change: 34_218, changePercent: 0.27)
        ValueCard(title: "Today's Return", value: 34_218, format: .currency, change: nil, changePercent: 0.27)
        ValueCard(title: "Total Return", value: 3_247_500, format: .currency, change: nil, changePercent: 33.84)
        ValueCard(title: "Cash Available", value: 142_300, format: .currency, change: nil, changePercent: nil)
    }
    .padding()
    .frame(width: 900)
}

#Preview("Holdings Table") {
    let holdings: [HoldingDisplay] = [
        HoldingDisplay(ticker: "AAPL", company: "Apple Inc.", value: 1_824_345, current: 14.2, target: 10.0, dayChange: 0.82),
        HoldingDisplay(ticker: "NVDA", company: "NVIDIA Corp.", value: 1_516_005, current: 11.8, target: 8.0, dayChange: 1.43),
        HoldingDisplay(ticker: "MSFT", company: "Microsoft Corp.", value: 1_169_122, current: 9.1, target: 10.0, dayChange: -0.31),
        HoldingDisplay(ticker: "SPY", company: "S&P 500 ETF", value: 1_053_495, current: 8.2, target: 12.0, dayChange: 0.18),
        HoldingDisplay(ticker: "BND", company: "Vanguard Bond ETF", value: 912_173, current: 7.1, target: 10.0, dayChange: -0.05),
    ]
    ScrollView {
        VStack(alignment: .leading, spacing: 12) {
            Text("Holdings").font(.headline)
            ForEach(holdings, id: \.ticker) { h in
                HStack(spacing: 0) {
                    Text(h.ticker).font(.subheadline.bold()).frame(width: 70, alignment: .leading)
                    Text(h.company).font(.caption).frame(maxWidth: .infinity, alignment: .leading)
                    Text(h.value, format: .currency(code: "USD").precision(.fractionLength(0)))
                        .font(.caption.monospacedDigit()).frame(width: 100, alignment: .trailing)
                    Text(String(format: "%.1f%%", h.current)).font(.caption.monospacedDigit()).frame(width: 80, alignment: .trailing)
                    Text(String(format: "%.1f%%", h.target)).font(.caption.monospacedDigit()).foregroundStyle(.secondary).frame(width: 80, alignment: .trailing)
                    Text(String(format: "%+.1f%%", h.current - h.target))
                        .font(.caption.monospacedDigit().bold())
                        .foregroundStyle(abs(h.current - h.target) <= 1 ? .green : abs(h.current - h.target) <= 3 ? .orange : .red)
                        .frame(width: 70, alignment: .trailing)
                }
                .padding(.horizontal, 8).padding(.vertical, 4)
            }
        }
        .padding()
    }
    .frame(width: 700, height: 250)
}

#Preview("Allocation Chart") {
    let slices = [
        AllocationSlice(label: "US Equities", value: 52.3, target: 46.0),
        AllocationSlice(label: "Fixed Income", value: 11.4, target: 16.0),
        AllocationSlice(label: "Index ETFs", value: 13.8, target: 16.0),
        AllocationSlice(label: "Intl / EM", value: 2.1, target: 3.0),
        AllocationSlice(label: "Real Assets", value: 8.6, target: 7.0),
        AllocationSlice(label: "Alternatives", value: 5.4, target: 4.0),
    ]
    Chart(slices, id: \.label) { slice in
        SectorMark(angle: .value("Allocation", slice.value), innerRadius: .ratio(0.6), angularInset: 1.5)
            .foregroundStyle(by: .value("Category", slice.label))
            .cornerRadius(4)
    }
    .chartLegend(position: .trailing)
    .padding()
    .frame(width: 500, height: 300)
}
