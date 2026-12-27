import Foundation

/// Only fixed patterns go through this adapter. Keep every capture in the
/// original string, including the start index of a slice and unmatched optional groups.
public struct KettuMatch {
  public let range: Range<String.Index>
  let groups: [Substring?]

  public subscript(_ index: Int) -> Substring { groups[index]! }
  subscript(optional index: Int) -> Substring? { groups[index] }

  @available(iOS 16.0, *)
  init(_ match: Regex<AnyRegexOutput>.Match) {
    range = match.range
    groups = match.output.map(\.substring)
  }

  fileprivate init(_ match: NSTextCheckingResult, in input: LegacyRegexInput) {
    let captures = (0..<match.numberOfRanges).map { input.capture(match.range(at: $0)) }
    let whole = captures[0]!
    range = whole.startIndex..<whole.endIndex
    groups = captures
  }
}

extension StringProtocol where SubSequence == Substring {
  public func kettuWholeMatch(of pattern: StaticString) -> KettuMatch? {
    if #available(iOS 16.0, *) {
      return self[...].wholeMatch(of: try! Regex(pattern.description)).map(KettuMatch.init)
    }
    return LegacyRegexInput(self[...], pattern: pattern, whole: true).first()
  }

  public func kettuFirstMatch(of pattern: StaticString) -> KettuMatch? {
    if #available(iOS 16.0, *) {
      return self[...].firstMatch(of: try! Regex(pattern.description)).map(KettuMatch.init)
    }
    return LegacyRegexInput(self[...], pattern: pattern).first()
  }

  func kettuPrefixMatch(of pattern: StaticString) -> KettuMatch? {
    if #available(iOS 16.0, *) {
      return self[...].prefixMatch(of: try! Regex(pattern.description)).map(KettuMatch.init)
    }
    return LegacyRegexInput(self[...], pattern: pattern).first(options: .anchored)
  }

  func kettuMatches(of pattern: StaticString) -> [KettuMatch] {
    if #available(iOS 16.0, *) {
      return self[...].matches(of: try! Regex(pattern.description)).map(KettuMatch.init)
    }
    return LegacyRegexInput(self[...], pattern: pattern).matches()
  }

  public func kettuReplacing(_ pattern: StaticString, with replacement: String) -> String {
    if #available(iOS 16.0, *) {
      return String(self[...].replacing(try! Regex(pattern.description), with: replacement))
    }
    return kettuReplacing(pattern) { _ in replacement }
  }

  public func kettuReplacing(_ pattern: StaticString, with replacement: (KettuMatch) -> String) -> String {
    if #available(iOS 16.0, *) {
      return String(self[...].replacing(try! Regex(pattern.description)) { replacement(KettuMatch($0)) })
    }
    var result = ""
    var start = startIndex
    for match in kettuMatches(of: pattern) {
      result += self[start..<match.range.lowerBound]
      result += replacement(match)
      start = match.range.upperBound
    }
    result += self[start...]
    return result
  }

  public func kettuSplit(separator pattern: StaticString) -> [Substring] {
    if #available(iOS 16.0, *) {
      return self[...].split(separator: try! Regex(pattern.description))
    }
    var result: [Substring] = []
    var start = startIndex
    for match in kettuMatches(of: pattern) {
      if start < match.range.lowerBound { result.append(self[start..<match.range.lowerBound]) }
      start = match.range.upperBound
    }
    if start < endIndex { result.append(self[start...]) }
    return result
  }
}

/// Foundation matches Unicode scalars, Swift Regex matches Characters. For the character
/// classes used here, project a cluster onto a single scalar and retain the original indices.
/// No projected text is ever returned to a caller.
private struct LegacyRegexInput {
  let source: Substring
  let text: String
  let indices: [String.Index]
  let regex: NSRegularExpression

  static func compile(_ pattern: StaticString, whole: Bool) -> NSRegularExpression {
    var rule = pattern.description
    // Swift's end anchor is absolute. ICU's $ also matches before a final newline.
    if rule.hasSuffix("$") { rule = String(rule.dropLast()) + #"\z"# }
    rule = rule.replacingOccurrences(of: "$|", with: #"\z|"#)
    rule = rule.replacingOccurrences(of: "$)", with: #"\z)"#)
    if whole { rule = #"\A(?:"# + rule + #")\z"# }
    return try! NSRegularExpression(pattern: rule, options: .useUnicodeWordBoundaries)
  }

  init(_ source: Substring, pattern: StaticString, whole: Bool = false) {
    self.init(source, regex: Self.compile(pattern, whole: whole))
  }

  init(_ source: Substring, regex: NSRegularExpression) {
    self.source = source
    self.regex = regex
    let rule = regex.pattern

    if source.utf8.allSatisfy({ $0 < 128 && $0 != 13 }) {
      text = String(source)
      indices = []
      return
    }
    let numeric = rule.contains(#"\d"#)
    let insensitive = rule.contains("(?i")
    var projected = ""
    var offsets: [String.Index] = []
    for index in source.indices {
      let character = source[index]
      let scalar = Self.scalar(for: character, numeric: numeric, insensitive: insensitive)
      offsets.append(index)
      if scalar.value > 0xffff { offsets.append(index) }
      projected.unicodeScalars.append(scalar)
    }
    offsets.append(source.endIndex)
    text = projected
    indices = offsets
  }

  private static func scalar(for character: Character, numeric: Bool, insensitive: Bool) -> Unicode.Scalar {
    // Swift's \d uses Character.isNumber, while [0-9] must only accept ASCII digits.
    if character.isASCII { return character.unicodeScalars.first! }
    if numeric, character.isNumber { return "١" }
    let first = character.unicodeScalars.first!
    // ICU folds these into ASCII ranges that Swift's case-insensitive ranges exclude.
    if insensitive, first.value == 0x212A || first.value == 0x017F { return "é" }
    if character.unicodeScalars.count == 1 { return first }
    if character.isNewline { return "\n" }
    if character.isWhitespace { return "\u{a0}" }
    switch first.properties.generalCategory {
    case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter: return "é"
    case .decimalNumber, .letterNumber, .otherNumber: return "١"
    default: return "\u{fffc}"
    }
  }

  func capture(_ range: NSRange) -> Substring? {
    guard range.location != NSNotFound else { return nil }
    if indices.isEmpty { return source[Range(range, in: source)!] }
    return source[indices[range.location]..<indices[NSMaxRange(range)]]
  }

  func first(options: NSRegularExpression.MatchingOptions = []) -> KettuMatch? {
    regex.firstMatch(in: text, options: options, range: NSRange(location: 0, length: text.utf16.count))
      .map { KettuMatch($0, in: self) }
  }

  func matches() -> [KettuMatch] {
    regex.matches(in: text, range: NSRange(location: 0, length: text.utf16.count))
      .map { KettuMatch($0, in: self) }
  }
}

/// The static command, model and workflow tables compile each fixed expression only once.
public struct KettuPattern {
  public let firstMatch: (String) -> KettuMatch?

  public init(_ pattern: StaticString) {
    if #available(iOS 16.0, *) {
      let regex = try! Regex(pattern.description)
      firstMatch = { $0.firstMatch(of: regex).map(KettuMatch.init) }
    } else {
      let regex = LegacyRegexInput.compile(pattern, whole: false)
      firstMatch = { LegacyRegexInput($0[...], regex: regex).first() }
    }
  }

  public func containsMatch(in text: String) -> Bool { firstMatch(text) != nil }
}

extension String {
  /// Match complete characters, including when the source contains combining marks or CRLF.
  public func kettuReplacingLiteral(_ target: String, with replacement: String) -> String {
    if #available(iOS 16.0, *) { return replacing(target, with: replacement) }
    guard !target.isEmpty else { return self }
    var result = ""
    var rest = self[...]
    while let first = rest.first {
      if rest.starts(with: target) {
        result += replacement
        rest = rest.dropFirst(target.count)
      } else {
        result.append(first)
        rest = rest.dropFirst()
      }
    }
    return result
  }
}
