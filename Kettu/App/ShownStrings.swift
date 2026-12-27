import KettuKit
import SwiftUI

// The interface's strings and formats in the shown language. These stand in for Foundation's own
// of the same name across the app, which read the language the app started in.

extension String {
  nonisolated init(localized key: String.LocalizationValue) {
    self.init(localized: key, bundle: ShownLanguage.resources(of: .main), locale: ShownLanguage.locale)
  }

  /// A resource made before the language changed, worded in the shown one.
  nonisolated init(shown resource: KettuTextResource) {
    self = resource.shown.string
  }
}

extension AttributedString {
  nonisolated init(localized key: String.LocalizationValue) {
    self.init(localized: key, bundle: ShownLanguage.resources(of: .main), locale: ShownLanguage.locale)
  }
}

/// A deferred UI string with the original key, default value, interpolation and locale.
/// Foundation's LocalizationValue is available one release before LocalizedStringResource.
nonisolated struct KettuTextResource: ExpressibleByStringInterpolation {
  typealias StringInterpolation = String.LocalizationValue.StringInterpolation

  let key: StaticString?
  let value: String.LocalizationValue
  var locale: Locale = .current

  init(_ value: String.LocalizationValue) {
    self.key = nil
    self.value = value
  }

  init(_ key: StaticString, defaultValue: String.LocalizationValue) {
    self.key = key
    value = defaultValue
  }

  init(stringLiteral value: String) { self.init(String.LocalizationValue(stringLiteral: value)) }

  init(stringInterpolation: StringInterpolation) {
    self.init(String.LocalizationValue(stringInterpolation: stringInterpolation))
  }

  var shown: Self {
    var resource = self
    resource.locale = ShownLanguage.locale
    return resource
  }

  @available(iOS 16.0, *)
  var native: LocalizedStringResource {
    if let key { return LocalizedStringResource(key, defaultValue: value, locale: locale) }
    return LocalizedStringResource(value, locale: locale)
  }

  var string: String {
    if #available(iOS 16.0, *) { return String(localized: native) }
    let bundle = ShownLanguage.resources(of: .main)
    if let key { return String(localized: key, defaultValue: value, bundle: bundle, locale: locale) }
    return String(localized: value, bundle: bundle, locale: locale)
  }

  var attributed: AttributedString {
    if #available(iOS 16.0, *) { return AttributedString(localized: native) }
    let bundle = ShownLanguage.resources(of: .main)
    if let key { return AttributedString(localized: key, defaultValue: value, bundle: bundle, locale: locale) }
    return AttributedString(localized: value, bundle: bundle, locale: locale)
  }
}

extension Text {
  @_disfavoredOverload
  nonisolated init(_ resource: KettuTextResource) {
    if #available(iOS 16.0, *) {
      self.init(resource.native)
    } else {
      self.init(resource.attributed)
    }
  }
}

extension Date {
  nonisolated func formatted<Style: Foundation.FormatStyle>(_ style: Style) -> Style.FormatOutput
  where Style.FormatInput == Date {
    style.locale(ShownLanguage.locale).format(self)
  }

  nonisolated func formatted(date: Date.FormatStyle.DateStyle, time: Date.FormatStyle.TimeStyle) -> String {
    Date.FormatStyle(date: date, time: time, locale: ShownLanguage.locale).format(self)
  }
}

@available(iOS 16.0, *)
extension Duration {
  nonisolated func formatted<Style: FormatStyle>(_ style: Style) -> Style.FormatOutput
  where Style.FormatInput == Duration {
    style.locale(ShownLanguage.locale).format(self)
  }
}

extension Range where Bound == Date {
  nonisolated func formatted<Style: FormatStyle>(_ style: Style) -> Style.FormatOutput
  where Style.FormatInput == Range<Date> {
    style.locale(ShownLanguage.locale).format(self)
  }
}

extension Sequence {
  nonisolated func formatted<Style: FormatStyle>(_ style: Style) -> Style.FormatOutput where Style.FormatInput == Self {
    style.locale(ShownLanguage.locale).format(self)
  }
}

extension BinaryInteger {
  nonisolated func formatted<Style: FormatStyle>(_ style: Style) -> Style.FormatOutput where Style.FormatInput == Self {
    style.locale(ShownLanguage.locale).format(self)
  }
}

extension BinaryFloatingPoint {
  nonisolated func formatted<Style: FormatStyle>(_ style: Style) -> Style.FormatOutput where Style.FormatInput == Self {
    style.locale(ShownLanguage.locale).format(self)
  }
}
