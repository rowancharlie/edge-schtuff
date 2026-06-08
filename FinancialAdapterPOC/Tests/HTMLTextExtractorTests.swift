import Testing
@testable import FinancialAdapterLib

@Suite("HTML Text Extractor")
struct HTMLTextExtractorTests {

    @Test("Strips basic HTML tags")
    func stripsBasicTags() {
        let html = "<p>Hello <b>world</b></p>"
        let text = HTMLTextExtractor.extractText(from: html)
        #expect(text.contains("Hello"))
        #expect(text.contains("world"))
        #expect(!text.contains("<"))
    }

    @Test("Removes script and style blocks")
    func removesScriptAndStyle() {
        let html = """
        <html>
        <head><style>body { color: red; }</style></head>
        <body>
        <script>alert('test');</script>
        <p>Important text</p>
        </body>
        </html>
        """
        let text = HTMLTextExtractor.extractText(from: html)
        #expect(text.contains("Important text"))
        #expect(!text.contains("alert"))
        #expect(!text.contains("color: red"))
    }

    @Test("Decodes HTML entities")
    func decodesEntities() {
        let html = "Revenue &amp; Earnings &gt; $1B &mdash; record"
        let text = HTMLTextExtractor.extractText(from: html)
        #expect(text.contains("Revenue & Earnings"))
        #expect(text.contains("> $1B"))
        #expect(text.contains("\u{2014}"))  // em dash
    }

    @Test("Converts block elements to newlines")
    func blockElementsToNewlines() {
        let html = "<div>First</div><div>Second</div><p>Third</p>"
        let text = HTMLTextExtractor.extractText(from: html)
        #expect(text.contains("First"))
        #expect(text.contains("Second"))
        #expect(text.contains("Third"))
    }

    @Test("Handles nested tags")
    func handlesNestedTags() {
        let html = "<div><p><span class='highlight'><b>Nested</b> content</span></p></div>"
        let text = HTMLTextExtractor.extractText(from: html)
        #expect(text.contains("Nested content"))
        #expect(!text.contains("<"))
    }

    @Test("Handles empty input")
    func handlesEmptyInput() {
        let text = HTMLTextExtractor.extractText(from: "")
        #expect(text.isEmpty)
    }

    @Test("Handles plain text input")
    func handlesPlainText() {
        let text = HTMLTextExtractor.extractText(from: "Just plain text")
        #expect(text == "Just plain text")
    }

    @Test("Truncation preserves text under limit")
    func truncationPreservesShortText() {
        let text = "Short text"
        let result = HTMLTextExtractor.truncateForContext(text, maxCharacters: 100)
        #expect(result == text)
    }

    @Test("Truncation shortens long text")
    func truncationShortensLongText() {
        let text = String(repeating: "A", count: 5000)
        let result = HTMLTextExtractor.truncateForContext(text, maxCharacters: 3600)
        #expect(result.count < 5000)
        #expect(result.contains("... [middle section omitted for brevity] ..."))
    }

    @Test("Removes HTML comments")
    func removesComments() {
        let html = "<p>Before</p><!-- This is a comment --><p>After</p>"
        let text = HTMLTextExtractor.extractText(from: html)
        #expect(text.contains("Before"))
        #expect(text.contains("After"))
        #expect(!text.contains("comment"))
    }
}
