import Foundation

/// Plafond de résolution (côté court de l'image) ; `.original` : aucun.
public enum MaxResolution: Int, CaseIterable, Sendable {
    case original = 0, p2160 = 2160, p1440 = 1440, p1080 = 1080, p720 = 720, p480 = 480

    public var label: String { self == .original ? "Originale" : "\(rawValue)p" }
}

/// Les quelques choix offerts par l'app, traduits en arguments du script.
public struct EncodeOptions: Equatable, Sendable {
    public var hevc: Bool
    public var hardware: Bool
    public var maxResolution: MaxResolution

    public init(hevc: Bool = false, hardware: Bool = false, maxResolution: MaxResolution = .original) {
        self.hevc = hevc
        self.hardware = hardware
        self.maxResolution = maxResolution
    }

    public func arguments(source: URL, destination: URL, overwrite: Bool) -> [String] {
        var args = ["--machine"]
        if hevc { args.append("-x") }
        if hardware { args.append("-H") }
        if maxResolution != .original { args += ["-r", String(maxResolution.rawValue)] }
        if overwrite { args.append("-f") }
        args += ["-o", destination.path, "--", source.path]
        return args
    }
}
