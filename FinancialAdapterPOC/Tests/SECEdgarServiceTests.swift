import Testing
import Foundation
@testable import FinancialAdapterLib

@Suite("SEC EDGAR Service")
struct SECEdgarServiceTests {

    @Test("SECCompanyInfo pads CIK to 10 digits")
    func cikPadding() {
        let info = SECCompanyInfo(cik: "320193", ticker: "AAPL", name: "Apple Inc.")
        #expect(info.paddedCIK == "0000320193")
        #expect(info.paddedCIK.count == 10)
    }

    @Test("SECCompanyInfo handles already-padded CIK")
    func cikAlreadyPadded() {
        let info = SECCompanyInfo(cik: "0000320193", ticker: "AAPL", name: "Apple Inc.")
        #expect(info.paddedCIK == "0000320193")
    }

    @Test("SECCompanyInfo handles short CIK")
    func cikShort() {
        let info = SECCompanyInfo(cik: "51143", ticker: "IBM", name: "IBM")
        #expect(info.paddedCIK == "0000051143")
        #expect(info.paddedCIK.count == 10)
    }

    @Test("SECFiling strips dashes from accession number")
    func accessionNoDashes() {
        let filing = SECFiling(
            accessionNumber: "0000320193-25-000012",
            filingDate: "2025-01-30",
            form: "8-K",
            primaryDocument: "aapl-20250128.htm"
        )
        #expect(filing.accessionNoDashes == "000032019325000012")
        #expect(!filing.accessionNoDashes.contains("-"))
    }

    @Test("SECEdgarError descriptions are non-empty")
    func errorDescriptions() {
        let errors: [SECEdgarError] = [
            .tickerNotFound("XYZ"),
            .noFilingsFound("XYZ"),
            .parseError("bad data"),
            .networkError("timeout"),
            .httpError(404, "https://example.com"),
        ]
        for error in errors {
            #expect(error.errorDescription != nil)
            #expect(!error.errorDescription!.isEmpty)
        }
    }

    @Test("CompanyTickerEntry decodes correctly")
    func companyTickerDecoding() throws {
        let json = """
        {"cik_str": 320193, "ticker": "AAPL", "title": "Apple Inc."}
        """
        let entry = try JSONDecoder().decode(CompanyTickerEntry.self, from: Data(json.utf8))
        #expect(entry.cikStr == 320193)
        #expect(entry.ticker == "AAPL")
        #expect(entry.title == "Apple Inc.")
    }

    @Test("XBRLCompanyConcept decodes sample response")
    func xbrlConceptDecoding() throws {
        let json = """
        {
            "entityName": "Apple Inc.",
            "units": {
                "USD/shares": [
                    {
                        "end": "2024-12-28",
                        "val": 2.40,
                        "form": "10-Q",
                        "filed": "2025-01-30",
                        "fp": "Q1",
                        "fy": 2025,
                        "frame": "CY2024Q4I"
                    }
                ]
            }
        }
        """
        let concept = try JSONDecoder().decode(XBRLCompanyConcept.self, from: Data(json.utf8))
        #expect(concept.entityName == "Apple Inc.")
        #expect(concept.units["USD/shares"]?.count == 1)
        #expect(concept.units["USD/shares"]?.first?.val == 2.40)
        #expect(concept.units["USD/shares"]?.first?.fp == "Q1")
        #expect(concept.units["USD/shares"]?.first?.fy == 2025)
    }

    @Test("XBRLDataPoint has correct id format")
    func xbrlDataPointId() {
        let point = XBRLDataPoint(
            id: "2025-Q1",
            periodEnd: "2024-12-28",
            value: 2.40,
            fiscalPeriod: "Q1",
            fiscalYear: 2025,
            filed: "2025-01-30"
        )
        #expect(point.id == "2025-Q1")
        #expect(point.fiscalYear == 2025)
    }

    @Test("EarningsDataSource enum cases exist")
    func dataSourceCases() {
        let edgar = EarningsDataSource.edgar(filingDate: "2025-01-30", accession: "0000320193-25-000012")
        let mock = EarningsDataSource.mock
        let unavailable = EarningsDataSource.unavailable

        // Just verify they can be constructed
        switch edgar {
        case .edgar(let date, let acc):
            #expect(date == "2025-01-30")
            #expect(acc == "0000320193-25-000012")
        default:
            Issue.record("Expected .edgar case")
        }

        switch mock {
        case .mock: break
        default: Issue.record("Expected .mock case")
        }

        switch unavailable {
        case .unavailable: break
        default: Issue.record("Expected .unavailable case")
        }
    }

    @Test("CompanySubmissions decodes parallel arrays")
    func submissionsDecoding() throws {
        let json = """
        {
            "cik": "320193",
            "entityType": "operating",
            "name": "Apple Inc.",
            "filings": {
                "recent": {
                    "accessionNumber": ["0000320193-25-000012", "0000320193-25-000010"],
                    "filingDate": ["2025-01-30", "2025-01-15"],
                    "form": ["8-K", "4"],
                    "primaryDocument": ["aapl-20250128.htm", "xslF345X05-20250115.htm"],
                    "primaryDocDescription": ["CURRENT REPORT", "STATEMENT OF CHANGES"]
                }
            }
        }
        """
        let submissions = try JSONDecoder().decode(CompanySubmissions.self, from: Data(json.utf8))
        #expect(submissions.cik == "320193")
        #expect(submissions.filings.recent.accessionNumber.count == 2)
        #expect(submissions.filings.recent.form[0] == "8-K")
        #expect(submissions.filings.recent.form[1] == "4")
    }
}
