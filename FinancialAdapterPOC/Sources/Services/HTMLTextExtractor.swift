import Foundation

// MARK: - HTML to Plain Text Extractor

/// Lightweight HTML-to-text converter for SEC EDGAR press releases.
/// Uses regex-based stripping — no WebKit dependency.
public enum HTMLTextExtractor {

    /// Extract readable plain text from an HTML document.
    public static func extractText(from html: String) -> String {
        var text = html

        // Remove script and style blocks entirely
        text = text.replacingOccurrences(
            of: "<script[^>]*>[\\s\\S]*?</script>",
            with: "",
            options: .regularExpression
        )
        text = text.replacingOccurrences(
            of: "<style[^>]*>[\\s\\S]*?</style>",
            with: "",
            options: .regularExpression
        )

        // Remove HTML comments
        text = text.replacingOccurrences(
            of: "<!--[\\s\\S]*?-->",
            with: "",
            options: .regularExpression
        )

        // Convert block elements to newlines
        let blockTags = ["br", "p", "div", "h1", "h2", "h3", "h4", "h5", "h6", "li", "tr", "dt", "dd"]
        for tag in blockTags {
            text = text.replacingOccurrences(
                of: "</?\\s*\(tag)[^>]*>",
                with: "\n",
                options: [.regularExpression, .caseInsensitive]
            )
        }

        // Convert table cells to tab separation
        text = text.replacingOccurrences(
            of: "</?\\s*(?:td|th)[^>]*>",
            with: "\t",
            options: [.regularExpression, .caseInsensitive]
        )

        // Strip all remaining HTML tags
        text = text.replacingOccurrences(
            of: "<[^>]+>",
            with: "",
            options: .regularExpression
        )

        // Decode common HTML entities
        text = decodeHTMLEntities(text)

        // Collapse whitespace: multiple spaces/tabs -> single space per line
        text = text.replacingOccurrences(
            of: "[\\t ]+",
            with: " ",
            options: .regularExpression
        )

        // Collapse multiple blank lines -> max 2 newlines
        text = text.replacingOccurrences(
            of: "\\n{3,}",
            with: "\n\n",
            options: .regularExpression
        )

        // Trim each line and remove leading/trailing whitespace
        let lines = text.components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
        text = lines.joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        return text
    }

    /// Truncate text to fit within the model's context window.
    /// Keeps the beginning (headline financials) and end (guidance/outlook).
    public static func truncateForContext(_ text: String, maxCharacters: Int = 3600) -> String {
        guard text.count > maxCharacters else { return text }

        let headLength = maxCharacters * 2 / 3  // ~2400 chars from start
        let tailLength = maxCharacters - headLength - 60  // ~1140 chars from end

        let head = String(text.prefix(headLength))
        let tail = String(text.suffix(tailLength))

        return head + "\n\n... [middle section omitted for brevity] ...\n\n" + tail
    }

    private static func decodeHTMLEntities(_ text: String) -> String {
        var result = text
        let entities: [(String, String)] = [
            ("&amp;", "&"),
            ("&lt;", "<"),
            ("&gt;", ">"),
            ("&quot;", "\""),
            ("&apos;", "'"),
            ("&#39;", "'"),
            ("&nbsp;", " "),
            ("&#160;", " "),
            ("&mdash;", "\u{2014}"),
            ("&#8212;", "\u{2014}"),
            ("&ndash;", "\u{2013}"),
            ("&#8211;", "\u{2013}"),
            ("&ldquo;", "\u{201C}"),
            ("&rdquo;", "\u{201D}"),
            ("&lsquo;", "\u{2018}"),
            ("&rsquo;", "\u{2019}"),
            ("&bull;", "\u{2022}"),
            ("&hellip;", "\u{2026}"),
            ("&#xa0;", " "),
        ]
        for (entity, replacement) in entities {
            result = result.replacingOccurrences(of: entity, with: replacement, options: .caseInsensitive)
        }
        // Handle numeric entities like &#123;
        if let regex = try? NSRegularExpression(pattern: "&#(\\d+);") {
            let range = NSRange(result.startIndex..., in: result)
            let matches = regex.matches(in: result, range: range).reversed()
            for match in matches {
                if let codeRange = Range(match.range(at: 1), in: result),
                   let code = Int(result[codeRange]),
                   let scalar = Unicode.Scalar(code) {
                    let charRange = Range(match.range, in: result)!
                    result.replaceSubrange(charRange, with: String(scalar))
                }
            }
        }
        return result
    }
}
