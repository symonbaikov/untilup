import Foundation

/// A number over time, through keys. It passes them without stopping, turns round softly at the highest and the lowest,
/// and never goes beyond them (cubic, monotone).
public struct Track: Sendable {
    /// Two keys at the same time cut: what comes after starts afresh.
    private var runs: [Run] = []

    private struct Run: Sendable {
        var times: [Double], values: [Double], slopes: [Double]
    }

    /// `flying`: moving already at the first key.
    public init(_ keys: [(Double, Double)], flying: Bool = false) {
        var times: [Double] = [], values: [Double] = []
        func close() { if !times.isEmpty { runs.append(Self.run(times, values, flying: flying)) } }
        for (time, value) in keys {
            precondition(time >= times.last ?? time, "keys out of order at \(time)")
            if time == times.last {
                close()
                times = []
                values = []
            }
            times.append(time)
            values.append(value)
        }
        close()
    }

    private static func run(_ t: [Double], _ v: [Double], flying: Bool) -> Run {
        var slopes = [Double](repeating: 0, count: t.count)
        if t.count > 1 {
            let d = (1..<t.count).map { (v[$0] - v[$0 - 1]) / (t[$0] - t[$0 - 1]) }
            if flying { slopes[0] = d[0] }
            for i in 1..<max(1, t.count - 1) where d[i - 1] * d[i] > 0 {
                let a = t[i] - t[i - 1], b = t[i + 1] - t[i]
                slopes[i] = 3 * (a + b) / ((2 * b + a) / d[i - 1] + (b + 2 * a) / d[i])
            }
        }
        return Run(times: t, values: v, slopes: slopes)
    }

    public func value(at time: Double) -> Double {
        guard let run = runs.last(where: { $0.times[0] <= time }) ?? runs.first else { return 0 }
        guard time > run.times[0] else { return run.values[0] }
        guard let next = run.times.firstIndex(where: { $0 > time }) else { return run.values.last! }
        let i = next - 1, h = run.times[next] - run.times[i], u = (time - run.times[i]) / h
        let a = u * u * (3 - 2 * u), p = u * (1 - u) * (1 - u) * h, q = u * u * (1 - u) * h
        return run.values[i] * (1 - a) + run.values[next] * a + run.slopes[i] * p - run.slopes[next] * q
    }
}

/// From 0 to 1, soft at both ends.
func ramp(_ time: Double, _ from: Double, _ to: Double) -> Double {
    let u = min(1, max(0, (time - from) / (to - from)))
    return u * u * u * (u * (u * 6 - 15) + 10)
}
