import AppKit
import UniformTypeIdentifiers
import VConvCore

/// Dialogues d'ouverture et d'enregistrement.
@MainActor
enum Panels {
    /// Extensions reconnues par le script.
    static let videoExtensions = ["mp4", "m4v", "mov", "mkv", "avi", "wmv", "flv", "webm",
                                  "mts", "m2ts", "ts", "mpg", "mpeg", "3gp", "ogv", "ogg"]

    static func open() -> URL? {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.movie] + videoExtensions.compactMap { UTType(filenameExtension: $0) }
        panel.prompt = Texts().open.replacingOccurrences(of: "…", with: "")
        return panel.runModal() == .OK ? panel.url : nil
    }

    /// Pré-rempli avec `<nom>_conv.mp4` dans le dossier de la source.
    static func save(for source: URL) -> URL? {
        let panel = NSSavePanel()
        panel.directoryURL = source.deletingLastPathComponent()
        panel.nameFieldStringValue = source.deletingPathExtension().lastPathComponent + "_conv.mp4"
        panel.allowedContentTypes = [.mpeg4Movie]
        panel.canCreateDirectories = true
        panel.prompt = Texts().compressButton
        return panel.runModal() == .OK ? panel.url : nil
    }
}
