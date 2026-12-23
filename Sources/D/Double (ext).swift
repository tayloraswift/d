import RealModule

extension Double {
    @inlinable public init(_ decimal: Decimal) {
        switch decimal.power {
        case 0:
            self = Double.init(decimal.units)
        case -1:
            self = Double.init(decimal.units) / 1e1
        case -2:
            self = Double.init(decimal.units) / 1e2
        case -3:
            self = Double.init(decimal.units) / 1e3
        case -4:
            self = Double.init(decimal.units) / 1e4
        case -5:
            self = Double.init(decimal.units) / 1e5
        case -6:
            self = Double.init(decimal.units) / 1e6
        case 1:
            self = Double.init(decimal.units) * 1e1
        case 2:
            self = Double.init(decimal.units) * 1e2
        case 3:
            self = Double.init(decimal.units) * 1e3
        case 4:
            self = Double.init(decimal.units) * 1e4
        case 5:
            self = Double.init(decimal.units) * 1e5
        case 6:
            self = Double.init(decimal.units) * 1e6
        default:
            // This is not very numerically stable, unfortunately. We should be using `scalbn`, but
            // that is not available in Swift WebAssembly.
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
