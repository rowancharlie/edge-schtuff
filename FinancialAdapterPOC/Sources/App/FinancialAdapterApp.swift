import SwiftUI
import FinancialAdapterLib

@main
struct FinancialAdapterApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    var body: some View {
        TabView {
            NavigationStack {
                DashboardView()
            }
            .tabItem { Label("Home", systemImage: "house") }

            NavigationStack {
                PortfolioDriftView()
            }
            .tabItem { Label("Portfolio Drift", systemImage: "chart.pie") }

            NavigationStack {
                EarningsSignalView()
            }
            .tabItem { Label("Earnings Signal", systemImage: "doc.text.magnifyingglass") }

            NavigationStack {
                RiskAssessmentView()
            }
            .tabItem { Label("Risk Assessment", systemImage: "shield.checkered") }
        }
        .frame(minWidth: 900, minHeight: 700)
    }
}
