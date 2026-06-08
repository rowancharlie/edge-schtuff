import Testing
@testable import FinancialAdapterLib

@Suite("Earnings Models")
struct EarningsModelsTests {

    @Test("FinancialFigure can be created with valid values")
    func financialFigureCreation() {
        let figure = FinancialFigure(
            metric: "Revenue",
            reportedValue: "$94.9 billion",
            context: "Up 5% YoY, all-time Q1 record",
            vsExpectations: "beat"
        )
        #expect(figure.metric == "Revenue")
        #expect(figure.reportedValue == "$94.9 billion")
        #expect(figure.context.contains("5%"))
        #expect(figure.vsExpectations == "beat")
    }

    @Test("NotableSignal can be created with valid values")
    func notableSignalCreation() {
        let signal = NotableSignal(
            reasoning: "Services hit $24.2B, a new record driven by 1B paid subscriptions",
            category: "positive-surprise",
            headline: "Services revenue hits all-time record"
        )
        #expect(signal.category == "positive-surprise")
        #expect(signal.headline.contains("record"))
        #expect(!signal.reasoning.isEmpty)
    }

    @Test("EarningsSignalReport can hold figures and signals")
    func earningsSignalReportCreation() {
        let figures = [
            FinancialFigure(
                metric: "Revenue",
                reportedValue: "$94.9 billion",
                context: "Up 5% YoY",
                vsExpectations: "beat"
            ),
            FinancialFigure(
                metric: "EPS",
                reportedValue: "$1.64",
                context: "vs $1.58 consensus",
                vsExpectations: "beat"
            ),
        ]
        let signals = [
            NotableSignal(
                reasoning: "New buyback program signals confidence",
                category: "shareholder-action",
                headline: "$100B share repurchase authorized"
            ),
        ]
        let report = EarningsSignalReport(
            ticker: "AAPL",
            summary: "Apple reported record Q1 results",
            figures: figures,
            guidanceReasoning: "Management raised Q2 guidance above consensus",
            guidanceDirection: "raised",
            sentimentReasoning: "Record revenue, EPS beat, raised guidance",
            sentiment: "bullish",
            signals: signals
        )
        #expect(report.ticker == "AAPL")
        #expect(report.figures.count == 2)
        #expect(report.signals.count == 1)
        #expect(report.guidanceDirection == "raised")
        #expect(report.sentiment == "bullish")
        #expect(report.summary.contains("record"))
    }

    @Test("EarningsSignalReport supports all sentiment values")
    func sentimentValues() {
        let sentiments = ["bullish", "bearish", "neutral"]
        for sentiment in sentiments {
            let report = EarningsSignalReport(
                ticker: "TEST",
                summary: "Test",
                figures: [],
                guidanceReasoning: "Test",
                guidanceDirection: "maintained",
                sentimentReasoning: "Test",
                sentiment: sentiment,
                signals: []
            )
            #expect(report.sentiment == sentiment)
        }
    }

    @Test("EarningsSignalReport supports all guidance directions")
    func guidanceDirectionValues() {
        let directions = ["raised", "maintained", "lowered", "not-provided"]
        for direction in directions {
            let report = EarningsSignalReport(
                ticker: "TEST",
                summary: "Test",
                figures: [],
                guidanceReasoning: "Test",
                guidanceDirection: direction,
                sentimentReasoning: "Test",
                sentiment: "neutral",
                signals: []
            )
            #expect(report.guidanceDirection == direction)
        }
    }

    @Test("NotableSignal supports all category values")
    func signalCategoryValues() {
        let categories = [
            "positive-surprise", "negative-surprise", "guidance-change",
            "strategic-shift", "risk-warning", "shareholder-action",
        ]
        for category in categories {
            let signal = NotableSignal(
                reasoning: "Test reasoning",
                category: category,
                headline: "Test headline"
            )
            #expect(signal.category == category)
        }
    }
}
