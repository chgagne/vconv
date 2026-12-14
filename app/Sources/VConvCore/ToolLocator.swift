import Foundation

/// Trouve ffmpeg/ffprobe : une app lancée du Finder n'hérite pas du PATH du shell.
public struct ToolLocator: Sendable {
    public let searchPaths: [String]

    public init(searchPaths: [String] = ["/opt/homebrew/bin", "/usr/local/bin", "/usr/bin"]) {
        self.searchPaths = searchPaths
    }

    /// Premier exécutable de ce nom dans `searchPaths`.
    public func find(_ name: String) -> URL? {
        for dir in searchPaths {
            let path = (dir as NSString).appendingPathComponent(name)
            if FileManager.default.isExecutableFile(atPath: path) { return URL(fileURLWithPath: path) }
        }
        return nil
    }

    /// Environnement courant, PATH préfixé de `searchPaths`.
    public var environment: [String: String] {
        var env = ProcessInfo.processInfo.environment
        let current = env["PATH"] ?? "/usr/bin:/bin:/usr/sbin:/sbin"
        env["PATH"] = (searchPaths + [current]).joined(separator: ":")
        return env
    }
}
