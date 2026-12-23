@usableFromInline protocol DecimalArithmetic {
    associatedtype Units: FixedWidthInteger & ExpressibleByIntegerLiteral
        where Units.Magnitude == UInt64
    var units: Units { get }
    var power: Int64 { get }
    var sign: Bool? { get }
}
extension DecimalArithmetic {
    #if compiler(>=6.3)
    @inline(always)
    #endif
    @inlinable static func normalize(
        units: inout Units,
        power: inout Int64
    ) {
        if  units == 0 {
            power = 0
            return
        }

        while case (let q, remainder: 0) = units.quotientAndRemainder(dividingBy: 10) {
            units = q
            power += 1
        }
    }
}
extension DecimalArithmetic {
    @inlinable static subscript(power power: Int64) -> Units {
        switch power {
        case 00: 1
        case 01: 10
        case 02: 100
        case 03: 1000
        case 04: 10000
        case 05: 100000
        case 06: 1000000
        case 07: 10000000
        case 08: 100000000
        case 09: 1000000000
        case 10: 10000000000
        case 11: 100000000000
        case 12: 1000000000000
        case 13: 10000000000000
        case 14: 100000000000000
        case 15: 1000000000000000
        case 16: 10000000000000000
        case 17: 100000000000000000
        case 18: 1000000000000000000
        default: Decimal.unrepresentable(power: power)
        }
    }

    /// Scale both decimals to a common power for addition or subtraction. The returned power
    /// is the smaller of the two original powers.
    #if compiler(>=6.3)
    @inline(always)
    #endif
    @inlinable static func || (
        a: Self,
        b: Self
    ) -> ((Units, Units), power: Int64) {
        if a.power == b.power {
            ((a.units, b.units), a.power)
        } else if a.power < b.power {
            ((a.units, b.units * self[power: b.power - a.power]), a.power)
        } else {
            ((a.units * self[power: a.power - b.power], b.units), b.power)
        }
    }

    /// `10^19`, which exceeds `Int64.max` but fits in `UInt64`, so `Decimal.Magnitude`
    /// comparisons can still match or cross over a power gap of 19.
    @inlinable static var tenToThe19: UInt128 { 10_000_000_000_000_000_000 }

    #if compiler(>=6.3)
    @inline(always)
    #endif
    @inlinable static func equals(_ a: Self, _ b: Self) -> Bool {
        if  a.power == b.power {
            return a.units == b.units
        }

        let (smaller, larger): (Self, Self) = a.power < b.power ? (a, b) : (b, a)
        let delta: UInt64 = UInt64.init(bitPattern: larger.power)
            &- UInt64.init(bitPattern: smaller.power)
        if  delta <= 18 {
            let scale: Units = self[power: Int64.init(bitPattern: delta)]
            return Int128.init(smaller.units) == Int128.init(larger.units) &* Int128.init(scale)
        } else if !Units.isSigned, delta == 19 {
            return UInt128.init(UInt64.init(truncatingIfNeeded: smaller.units))
                == UInt128.init(UInt64.init(truncatingIfNeeded: larger.units))
                &* Self.tenToThe19
        } else {
            // For `Int64`, `|units| <= 2^63 < 10^19`; for `UInt64`, `units < 2^64 < 10^20`.
            // Two non-zero values separated by a wider power gap can never be equal.
            return smaller.units == 0 && larger.units == 0
        }
    }

    #if compiler(>=6.3)
    @inline(always)
    #endif
    @inlinable public static func less(_ a: Self, _ b: Self) -> Bool {
        if  a.power == b.power {
            return a.units < b.units
        }

        // Keep both directions separate rather than swapping operands and flipping the result;
        // folding them adds ~0.5 ns/op on mixed-power comparisons.
        if  a.power < b.power {
            let delta: UInt64 = UInt64.init(bitPattern: b.power)
                &- UInt64.init(bitPattern: a.power)
            if  delta <= 18 {
                let scale: Units = self[power: Int64.init(bitPattern: delta)]
                return Int128.init(a.units) < Int128.init(b.units) &* Int128.init(scale)
            } else if !Units.isSigned, delta == 19 {
                return UInt128.init(UInt64.init(truncatingIfNeeded: a.units))
                    < UInt128.init(UInt64.init(truncatingIfNeeded: b.units))
                    &* Self.tenToThe19
            } else {
                return Self.lessWide(signs: (a.sign, b.sign), ascending: true)
            }
        } else {
            let delta: UInt64 = UInt64.init(bitPattern: a.power)
                &- UInt64.init(bitPattern: b.power)
            if  delta <= 18 {
                let scale: Units = self[power: Int64.init(bitPattern: delta)]
                return Int128.init(a.units) &* Int128.init(scale) < Int128.init(b.units)
            } else if !Units.isSigned, delta == 19 {
                return UInt128.init(UInt64.init(truncatingIfNeeded: a.units))
                    &* Self.tenToThe19
                    < UInt128.init(UInt64.init(truncatingIfNeeded: b.units))
            } else {
                return Self.lessWide(signs: (a.sign, b.sign), ascending: false)
            }
        }
    }

    /// Compares two values whose power gap is at least 19 (`Int64`) or 20 (`UInt64`), where
    /// the smaller-power value is strictly smaller in magnitude whenever both are non-zero.
    @inlinable static func lessWide(
        signs: (a: Bool?, b: Bool?),
        ascending: Bool
    ) -> Bool {
        switch signs {
        case (nil, nil):
            false
        case (nil, let b?):
            b
        case (let a?, nil):
            !a
        case (let a?, let b?):
            a == b ? (a ? ascending : !ascending) : !a
        }
    }
}
