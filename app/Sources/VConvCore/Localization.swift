import Foundation

/// Langues de l'interface. Choisie d'après les préférences du système ;
/// anglais si aucune langue préférée n'est prise en charge.
public enum AppLanguage: String, CaseIterable, Sendable {
    case en, fr

    public static func preferred(from preferences: [String] = Locale.preferredLanguages) -> AppLanguage {
        let match = Bundle.preferredLocalizations(from: allCases.map(\.rawValue), forPreferences: preferences)
        return match.first.flatMap(AppLanguage.init(rawValue:)) ?? .en
    }

    public static let current = preferred()
}

/// Tous les textes de l'application, en anglais et en français.
public struct Texts: Sendable {
    public let language: AppLanguage
    public init(_ language: AppLanguage = .current) { self.language = language }

    private func t(_ en: String, _ fr: String) -> String { language == .fr ? fr : en }

    // Fenêtre vide
    public var dropHere: String { t("Drop a video here", "Glisser une vidéo ici") }
    public var or: String { t("or", "ou") }
    public var open: String { t("Open…", "Ouvrir…") }

    // Fichier choisi
    public var hevcOption: String {
        t("H.265 (more compact, less compatible with older devices)",
          "H.265 (plus compact, moins compatible avec les vieux appareils)")
    }
    public var hardwareOption: String {
        t("Fast encoding (hardware, larger file)", "Encodage rapide (matériel, fichier plus gros)")
    }
    public var hdrNote: String {
        t("HDR video: saved as H.265 10-bit to keep HDR.",
          "Vidéo HDR : enregistrée en H.265 10 bits pour garder le HDR.")
    }
    public var maxResolution: String { t("Max resolution:", "Résolution max :") }
    public func resolution(_ r: MaxResolution) -> String {
        r == .original ? t("Original", "Originale") : "\(r.rawValue)p"
    }
    public var otherFile: String { t("Other File", "Autre fichier") }
    public var compress: String { t("Compress…", "Compresser…") }
    public var compressButton: String { t("Compress", "Compresser") }

    // Encodage
    public var cancel: String { t("Cancel", "Annuler") }
    public var starting: String { t("Starting…", "Démarrage…") }
    public func speed(_ raw: String) -> String {
        let s = raw.replacingOccurrences(of: "x", with: "×")
        return language == .fr ? s.replacingOccurrences(of: ".", with: ",") : s
    }
    public func timeLeft(_ seconds: Int) -> String {
        let hms = String(format: "%d:%02d:%02d", seconds / 3600, seconds % 3600 / 60, seconds % 60)
        return t("\(hms) left", "reste \(hms)")
    }
    public func percent(_ value: Int) -> String { t("\(value)%", "\(value) %") }

    // Fin
    public var showInFinder: String { t("Show in Finder", "Afficher dans le Finder") }
    public func sizes(_ before: Int64, _ after: Int64, percent pct: Int) -> String {
        "\(SourceInfo.formatBytes(before, language: language)) → "
            + "\(SourceInfo.formatBytes(after, language: language)) (\(percent(pct)))"
    }

    // Échec et messages
    public var failedTitle: String { t("Compression failed", "La compression a échoué") }
    public var failedMessage: String {
        t("The video could not be compressed.", "La vidéo n'a pas pu être compressée.")
    }
    public var launchFailed: String { t("Could not start the compression.", "Impossible de lancer la compression.") }
    public var details: String { t("Details", "Détails") }
    public var cancelled: String { t("Compression cancelled.", "Compression annulée.") }
    public func onlyOneFile(_ name: String) -> String {
        t("One file at a time: only “\(name)” was kept.",
          "Un seul fichier à la fois : seul « \(name) » est retenu.")
    }
    public var notAFolder: String { t("Choose a video file, not a folder.", "Choisir un fichier vidéo, pas un dossier.") }
    public func unreadable(_ name: String) -> String {
        t("“\(name)” is not a readable video.", "« \(name) » n'est pas une vidéo lisible.")
    }
    public var ffmpegMissing: String {
        t("ffmpeg was not found.\nInstall it with: brew install ffmpeg",
          "ffmpeg est introuvable.\nInstaller ffmpeg : brew install ffmpeg")
    }
    public var scriptMissing: String {
        t("The vconv script is missing from the application.", "Le script vconv est absent de l'application.")
    }
    public var checkAgain: String { t("Check Again", "Vérifier de nouveau") }
    public var activityReason: String { t("Video compression", "Compression vidéo") }

    // Quitter pendant un encodage
    public var quitTitle: String { t("A compression is in progress.", "Une compression est en cours.") }
    public var quitMessage: String {
        t("Quitting will cancel it and delete the unfinished file.",
          "Quitter l'annulera et supprimera le fichier inachevé.")
    }
    public var keepCompressing: String { t("Continue Compressing", "Continuer la compression") }
    public var quit: String { t("Quit", "Quitter") }

    /// Pour les tests : chaque texte sans paramètre.
    var allForTesting: [String] {
        [dropHere, or, open, hevcOption, hardwareOption, hdrNote, maxResolution, otherFile, compress,
         compressButton, cancel, starting, showInFinder, failedTitle, failedMessage, launchFailed, details,
         cancelled, notAFolder, ffmpegMissing, scriptMissing, checkAgain, activityReason, quitTitle,
         quitMessage, keepCompressing, quit, resolution(.original), timeLeft(1), percent(1),
         onlyOneFile("x"), unreadable("x"), speed("1.0x")]
    }
}
