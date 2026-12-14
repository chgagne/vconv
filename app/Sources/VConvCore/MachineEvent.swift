import Foundation

/// Une ligne du protocole `vconv --machine` (champs séparés par des tabulations).
public enum MachineEvent: Equatable, Sendable {
    case batch(count: Int)
    case start(index: Int, input: String, output: String, duration: Double?)
    case progress(index: Int, permil: Int?, speed: String, eta: Int?)
    case done(index: Int, inputBytes: Int64, outputBytes: Int64, seconds: Double)
    case skip(index: Int, input: String, reason: String)
    case fail(index: Int, input: String, message: String)
    case end(ok: Int, skipped: Int, failed: Int)

    /// `nil` si la ligne n'a pas une forme connue.
    public static func parse(_ line: String) -> MachineEvent? {
        let f = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
        guard let kind = f.first else { return nil }
        func int(_ i: Int) -> Int? { Int(f[i]) }
        func optional(_ v: Int?) -> Int?? { v.map { $0 < 0 ? nil : $0 } }
        switch (kind, f.count) {
        case ("BATCH", 2):
            return int(1).map { .batch(count: $0) }
        case ("START", 5):
            guard let i = int(1), let d = Double(f[4]) else { return nil }
            return .start(index: i, input: f[2], output: f[3], duration: d < 0 ? nil : d)
        case ("PROG", 5):
            guard let i = int(1), let p = optional(int(2)), let e = optional(int(4)) else { return nil }
            return .progress(index: i, permil: p, speed: f[3], eta: e)
        case ("DONE", 5):
            guard let i = int(1), let a = Int64(f[2]), let b = Int64(f[3]), let s = Double(f[4])
            else { return nil }
            return .done(index: i, inputBytes: a, outputBytes: b, seconds: s)
        case ("SKIP", 4):
            return int(1).map { .skip(index: $0, input: f[2], reason: f[3]) }
        case ("FAIL", 4):
            return int(1).map { .fail(index: $0, input: f[2], message: f[3]) }
        case ("END", 4):
            guard let a = int(1), let b = int(2), let c = int(3) else { return nil }
            return .end(ok: a, skipped: b, failed: c)
        default:
            return nil
        }
    }
}
