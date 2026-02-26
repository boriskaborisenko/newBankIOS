import Foundation

enum CardCurrency: String, CaseIterable, Codable, Identifiable {
    case usd = "USD"
    case eur = "EUR"
    case uah = "UAH"
    case mdl = "MDL"
    case ron = "RON"

    var id: String { rawValue }

    var displayTitle: String {
        rawValue
    }

    private var localeIdentifier: String {
        switch self {
        case .usd:
            return "en_US"
        case .eur:
            return "de_DE"
        case .uah:
            return "uk_UA"
        case .mdl:
            return "ro_MD"
        case .ron:
            return "ro_RO"
        }
    }

    var locale: Locale {
        Locale(identifier: localeIdentifier)
    }

    var preferredSymbol: String {
        switch self {
        case .usd:
            return "$"
        case .eur:
            return "€"
        case .uah:
            return "₴"
        case .mdl:
            return "MDL"
        case .ron:
            return "RON"
        }
    }

    var usesPrefixSymbol: Bool {
        self == .usd
    }
}

enum CurrencyAmountFormatter {
    private static let fixedDisplayLocale = Locale(identifier: "en_US_POSIX")

    static func format(
        _ amount: Decimal,
        currency: CardCurrency,
        minimumFractionDigits: Int = 2,
        maximumFractionDigits: Int = 2
    ) -> String {
        let isNegative = amount < 0
        let absoluteAmount = absDecimal(amount)

        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = fixedDisplayLocale
        formatter.decimalSeparator = "."
        formatter.groupingSeparator = " "
        formatter.usesGroupingSeparator = true
        formatter.groupingSize = 3
        formatter.secondaryGroupingSize = 3
        formatter.minimumFractionDigits = minimumFractionDigits
        formatter.maximumFractionDigits = maximumFractionDigits

        let number = NSDecimalNumber(decimal: absoluteAmount)
        let numericPart = formatter.string(from: number) ?? number.stringValue

        let withCurrency: String
        if currency.usesPrefixSymbol {
            withCurrency = "\(currency.preferredSymbol)\(numericPart)"
        } else {
            withCurrency = "\(numericPart) \(currency.preferredSymbol)"
        }

        return isNegative ? "-\(withCurrency)" : withCurrency
    }

    static func formatSigned(
        amount: Decimal,
        isIncome: Bool,
        currency: CardCurrency
    ) -> String {
        let absoluteAmount = absDecimal(amount)
        if isIncome {
            return "+\(format(absoluteAmount, currency: currency))"
        }
        return format(absoluteAmount * -1, currency: currency)
    }

    private static func absDecimal(_ value: Decimal) -> Decimal {
        value < 0 ? value * -1 : value
    }
}

enum LegacyMoneyParser {
    static func parseBalance(_ rawValue: String) -> Decimal? {
        parseSigned(rawValue).map(absDecimal)
    }

    static func parseSigned(_ rawValue: String) -> Decimal? {
        let negative = rawValue.contains("-")
        let normalized = normalizeNumericString(rawValue)
        guard !normalized.isEmpty else { return nil }

        let number = NSDecimalNumber(string: normalized, locale: Locale(identifier: "en_US_POSIX"))
        guard number != .notANumber else { return nil }

        var decimal = number.decimalValue
        if negative {
            decimal *= -1
        }
        return decimal
    }

    private static func absDecimal(_ value: Decimal) -> Decimal {
        value < 0 ? value * -1 : value
    }

    private static func normalizeNumericString(_ rawValue: String) -> String {
        let allowed = Set("0123456789.,")
        var cleaned = rawValue.filter { allowed.contains($0) }

        guard !cleaned.isEmpty else { return "" }

        let lastDot = cleaned.lastIndex(of: ".")
        let lastComma = cleaned.lastIndex(of: ",")

        let decimalSeparatorIndex: String.Index?
        switch (lastDot, lastComma) {
        case let (dot?, comma?):
            decimalSeparatorIndex = dot > comma ? dot : comma
        case let (dot?, nil):
            decimalSeparatorIndex = dot
        case let (nil, comma?):
            decimalSeparatorIndex = comma
        case (nil, nil):
            decimalSeparatorIndex = nil
        }

        if let decimalSeparatorIndex {
            let intPartRaw = cleaned[..<decimalSeparatorIndex]
            let fracPartRaw = cleaned[cleaned.index(after: decimalSeparatorIndex)...]

            let intPart = intPartRaw.filter(\.isNumber)
            let fracPart = fracPartRaw.filter(\.isNumber)

            if fracPart.isEmpty {
                return String(intPart)
            }
            return "\(intPart).\(fracPart)"
        }

        cleaned = String(cleaned.filter(\.isNumber))
        return cleaned
    }
}
