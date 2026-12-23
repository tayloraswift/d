extension UInt128 {
    /// This value multiplied by `10^19`, which exceeds `Int64.max` but fits in `UInt64`,
    /// so `Decimal.Magnitude` comparisons can still match or cross over a power gap of 19.
    @inlinable var e19: Self { self * 10_000_000_000_000_000_000 }
}
