import Foundation

/// How a typed city becomes an Apple Maps search. Apple Maps finds places worldwide by their
/// English or local name, but short Korean names land elsewhere ("서울" finds a region of the
/// Philippines, "제주" finds Jeddah). So Hangul is romanized ("seoul", "jeju"), searched near
/// Korea, and only a match in Korea is taken; a place abroad is found by its English name.
public enum CityQuery {
    public struct Plan: Equatable, Sendable {
        /// What to search for.
        public var text: String
        /// Bias the search to the Korean peninsula.
        public var nearKorea: Bool
        /// Only a result in this country (ISO 3166 code) counts.
        public var country: String?
    }

    public static func containsHangul(_ text: String) -> Bool {
        text.unicodeScalars.contains {
            (0xAC00...0xD7A3).contains($0.value) // syllables
                || (0x1100...0x11FF).contains($0.value) // jamo
                || (0x3130...0x318F).contains($0.value) // compatibility jamo
        }
    }

    public static func plan(for typed: String) -> Plan {
        let text = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard containsHangul(text),
              let latin = text.applyingTransform(.toLatin, reverse: false)?
                  .applyingTransform(.stripDiacritics, reverse: false)
        else { return Plan(text: text, nearKorea: false, country: nil) }
        return Plan(text: latin.lowercased(), nearKorea: true, country: "KR")
    }
}
