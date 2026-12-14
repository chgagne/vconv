import Foundation

public struct SourceInfoError: Error, Sendable, Equatable {
    public let message: String
}

/// Ce que l'app affiche d'une vidéo source, lu par ffprobe.
public struct SourceInfo: Equatable, Sendable {
    public let duration: Double?
    public let width: Int
    public let height: Int
    public let videoCodec: String
    public let fileSize: Int64
    public let pixelFormat: String?
    public let colorTransfer: String?

    public init(duration: Double?, width: Int, height: Int, videoCodec: String, fileSize: Int64,
                pixelFormat: String? = nil, colorTransfer: String? = nil) {
        self.duration = duration
        self.width = width
        self.height = height
        self.videoCodec = videoCodec
        self.fileSize = fileSize
        self.pixelFormat = pixelFormat
        self.colorTransfer = colorTransfer
    }

    /// HDR (PQ ou HLG) en 10 bits ou plus : le script l'encode en H.265 10 bits.
    public var isHDR: Bool {
        guard let trc = colorTransfer, trc == "smpte2084" || trc == "arib-std-b67",
              let pix = pixelFormat else { return false }
        return ["10le", "10be", "12le", "12be"].contains { pix.hasSuffix($0) }
    }

    private struct Probe: Decodable {
        struct Stream: Decodable {
            let codec_type: String?
            let codec_name: String?
            let width: Int?
            let height: Int?
            let pix_fmt: String?
            let color_transfer: String?
        }
        struct Format: Decodable { let duration: String? }
        let streams: [Stream]?
        let format: Format?
    }

    /// JSON de `ffprobe -show_entries format=duration:stream=codec_type,codec_name,width,height -of json`.
    public static func fromFFprobeJSON(_ data: Data, fileSize: Int64) throws -> SourceInfo {
        let probe = try JSONDecoder().decode(Probe.self, from: data)
        guard let v = probe.streams?.first(where: { $0.codec_type == "video" }),
              let w = v.width, let h = v.height, w > 0, h > 0
        else { throw SourceInfoError(message: "Aucune piste vidéo dans ce fichier.") }
        let d = probe.format?.duration.flatMap(Double.init).flatMap { $0 > 0 ? $0 : nil }
        return SourceInfo(duration: d, width: w, height: h,
                          videoCodec: v.codec_name ?? "?", fileSize: fileSize,
                          pixelFormat: v.pix_fmt, colorTransfer: v.color_transfer)
    }

    /// `.original` puis les plafonds strictement sous le côté court de la source.
    public var availableResolutions: [MaxResolution] {
        let short = min(width, height)
        return [.original] + MaxResolution.allCases.filter { $0 != .original && $0.rawValue < short }
    }

    /// Le plafond réellement appliqué : la préférence si elle réduit cette source,
    /// sinon `.original` (la préférence mémorisée, elle, ne change pas).
    public func effectiveResolution(_ preferred: MaxResolution) -> MaxResolution {
        availableResolutions.contains(preferred) ? preferred : .original
    }

    /// « 12:34 · 1920×1080 · H.264 · 2,1 Go » (français), « … · 2.1 GB » (anglais)
    public func summary(language: AppLanguage = .current) -> String {
        var parts: [String] = []
        if let duration { parts.append(Self.formatDuration(duration)) }
        parts.append("\(width)×\(height)")
        parts.append(Self.codecName(videoCodec))
        parts.append(Self.formatBytes(fileSize, language: language))
        return parts.joined(separator: " · ")
    }

    public static func codecName(_ codec: String) -> String {
        switch codec {
        case "h264": return "H.264"
        case "hevc": return "H.265"
        default: return codec.uppercased()
        }
    }

    /// « 12:34 », ou « 1:02:03 » au-delà d'une heure.
    public static func formatDuration(_ seconds: Double) -> String {
        let s = Int(seconds.rounded(.down))
        let (h, m, r) = (s / 3600, s % 3600 / 60, s % 60)
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, r) : String(format: "%d:%02d", m, r)
    }

    /// Unités de 1024, une décimale : « 2,1 Go », « 500 o » ; « 2.1 GB », « 500 B ».
    public static func formatBytes(_ bytes: Int64, language: AppLanguage = .current) -> String {
        let units = language == .fr ? ["o", "Ko", "Mo", "Go", "To"] : ["B", "KB", "MB", "GB", "TB"]
        var v = Double(bytes)
        var i = 0
        while v >= 1024 && i < units.count - 1 { v /= 1024; i += 1 }
        if i == 0 { return "\(bytes) \(units[0])" }
        let s = String(format: "%.1f %@", v, units[i])
        return language == .fr ? s.replacingOccurrences(of: ".", with: ",") : s
    }
}
