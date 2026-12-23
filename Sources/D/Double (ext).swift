import RealModule

extension Double {
    @inlinable static func exactPowerOfTen(_ exponent: Int64) -> Double? {
        switch exponent {
        case 00: 1e00
        case 01: 1e01
        case 02: 1e02
        case 03: 1e03
        case 04: 1e04
        case 05: 1e05
        case 06: 1e06
        case 07: 1e07
        case 08: 1e08
        case 09: 1e09
        case 10: 1e10
        case 11: 1e11
        case 12: 1e12
        case 13: 1e13
        case 14: 1e14
        case 15: 1e15
        case 16: 1e16
        case 17: 1e17
        case 18: 1e18
        case 19: 1e19
        case 20: 1e20
        case 21: 1e21
        case 22: 1e22
        default: nil
        }
    }

    @inlinable public init(_ decimal: Decimal) {
        if  decimal.power == 0 {
            self = Double.init(decimal.units)
        } else if 1 ... 22 ~= decimal.power,
            let scale: Double = Self.exactPowerOfTen(decimal.power) {
            self = Double.init(decimal.units) * scale
        } else if -22 ... -1 ~= decimal.power,
            let scale: Double = Self.exactPowerOfTen(-decimal.power) {
            self = Double.init(decimal.units) / scale
        } else {
            // This is not very numerically stable, unfortunately. We should be using `scalbn`,
            // but that is not available in Swift WebAssembly.
            self = Double.init(decimal.units) * Double.exp10(Double.init(decimal.power))
        }
    }
}
extension Double {
    @usableFromInline func fallback(prefix: NumericSignDisplay, suffix: String = "") -> String {
        if self < 0 {
            "\u{2212}\(-self)\(suffix)"
        } else if self == 0 {
            "0\(suffix)"
        } else if case .plus = prefix {
            "+\(self)\(suffix)"
        } else {
            "\(self)\(suffix)"
        }
    }
}
extension Double: DecimalFormattable {
    @inlinable public var zero: Bool { self == 0 }
    @inlinable public var sign: Bool? { self.zero ? nil : 0 < self }

    @inlinable public func delta(to next: Double) -> (sign: Bool?, magnitude: Double) {
        if self == next {
            (nil, 0)
        } else if self < next {
            (true, next - self)
        } else {
            (false, self - next)
        }
    }

    public func format(
        power: Int,
        stride: Int?,
        places: Int?,
        prefix: NumericSignDisplay,
        suffix: String = ""
    ) -> String {
        guard
        let places: Int,
        let decimal: Decimal = .init(rounding: self, places: power + places) else {
            let value: Double = self * .pow(10.0, Double(power))
            return value.fallback(prefix: prefix, suffix: suffix)
        }

        if  case .plus = prefix, decimal.units == 0,
            let sign: Bool = self.sign {
            // special case to ensure sign is shown for zero when requested
            return places > 0 ? """
            \(sign ? "+" : "\u{2212}")0.\(String.init(repeating: "0", count: places))\(suffix)
            """ : """
            \(sign ? "+" : "\u{2212}")0\(suffix)
            """
        } else {
            return decimal.format(
                power: power,
                stride: stride,
                places: places,
                prefix: prefix,
                suffix: suffix
            )
        }
    }
}
extension Double {
    @inlinable func format<Notation>(
        notation _: Notation.Type,
        prefix: NumericSignDisplay,
        digits: Int
    ) -> String where Notation: DynamicMagnitudeNotation {
        guard
        let decimal: Decimal = .init(rounding: self, digits: digits) else {
            return self.fallback(prefix: prefix)
        }

        if  case .plus = prefix, decimal.units == 0,
            let sign: Bool = self.sign {
            // special case to ensure sign is shown for zero when requested
            return """
            \(sign ? "+" : "\u{2212}")0
            """
        } else {
            return decimal.format(notation: Notation.self, prefix: prefix)
        }
    }
}
