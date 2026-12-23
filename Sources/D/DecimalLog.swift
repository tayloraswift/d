import RealModule

@frozen public struct DecimalLog {
    public var value: Double?

    @inlinable public init(value: Double = 0) {
        self.value = value
    }
}
extension DecimalLog {
    @inlinable public func raise(scaling value: Decimal) -> Double {
        guard let log: Double = self.value else {
            return 0
        }

        if  log == 0 {
            return Double.init(value)
        } else {
            return Double.init(value.units) * Double.exp10(Double.init(value.power) + log)
        }
    }
}
extension DecimalLog {
    @inlinable public static func += (self: inout Self, change: Decimal) {
        guard let value: Double = self.value else {
            return
        }

        let factor: Decimal = Self.onePlus(change)
        if  factor.units <= 0 {
            // We cannot take the logarithm of a non-positive number.
            self.value = nil
            return
        }

        self.value = .log10(Double.init(factor.units)) + Double.init(factor.power) + value
    }

    @inlinable static func onePlus(_ change: Decimal) -> Decimal {
        switch change.power {
        case 0: .init(units: 1 + change.units, power: 0)
        case -1: .init(units: 10 + change.units, power: -1)
        case -2: .init(units: 100 + change.units, power: -2)
        case -3: .init(units: 1_000 + change.units, power: -3)
        case -4: .init(units: 10_000 + change.units, power: -4)
        default: 1 + change
        }
    }
}
