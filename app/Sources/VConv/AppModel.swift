import AppKit
import Observation
import VConvCore

/// État de la fenêtre unique : vide, prêt, encodage, terminé, échec.
@MainActor @Observable
final class AppModel {
    static let shared = AppModel()

    enum Phase {
        case empty
        case ready(URL, SourceInfo)
        case encoding(URL, URL, permil: Int?, speed: String, eta: Int?)
        case finished(URL, inputBytes: Int64, outputBytes: Int64)
        case failed(String, details: String)
    }

    var phase: Phase = .empty
    /// Message discret sous le contenu (fichier refusé, un seul fichier retenu…).
    var notice: String?
    /// Vrai si ffmpeg/ffprobe sont introuvables ou si le script manque.
    private(set) var setupProblem: String?

    // Options mémorisées entre les lancements.
    var hevc: Bool { didSet { defaults.set(hevc, forKey: "hevc") } }
    var hardware: Bool { didSet { defaults.set(hardware, forKey: "hardware") } }
    var maxResolution: MaxResolution { didSet { defaults.set(maxResolution.rawValue, forKey: "maxResolution") } }

    @ObservationIgnored private let defaults = UserDefaults.standard
    @ObservationIgnored private let locator = ToolLocator()
    @ObservationIgnored private var runner: ConversionRunner?
    @ObservationIgnored private var encodingTask: Task<Void, Never>?
    @ObservationIgnored private var cancelled = false
    @ObservationIgnored private var lastSource: (URL, SourceInfo)?

    var isEncoding: Bool { if case .encoding = phase { true } else { false } }

    init() {
        hevc = defaults.bool(forKey: "hevc")
        hardware = defaults.bool(forKey: "hardware")
        maxResolution = MaxResolution(rawValue: defaults.integer(forKey: "maxResolution")) ?? .original
        checkSetup()
    }

    /// Script du bundle, ou `VCONV_SCRIPT` (pratique pour `swift run`).
    private static func scriptURL() -> URL? {
        if let url = Bundle.main.url(forResource: "vconv", withExtension: nil) { return url }
        if let path = ProcessInfo.processInfo.environment["VCONV_SCRIPT"],
           FileManager.default.isExecutableFile(atPath: path) { return URL(fileURLWithPath: path) }
        return nil
    }

    func checkSetup() {
        if locator.find("ffmpeg") == nil || locator.find("ffprobe") == nil {
            setupProblem = "ffmpeg est introuvable.\nInstaller ffmpeg : brew install ffmpeg"
        } else if let script = Self.scriptURL() {
            setupProblem = nil
            runner = ConversionRunner(script: script, locator: locator)
        } else {
            setupProblem = "Le script vconv est absent de l'application."
        }
    }

    /// Plusieurs fichiers : seul le premier est retenu.
    func open(_ urls: [URL]) {
        guard let first = urls.first else { return }
        open(first)
        if urls.count > 1 {
            notice = "Un seul fichier à la fois : seul « \(first.lastPathComponent) » est retenu."
        }
    }

    func open(_ url: URL) {
        guard !isEncoding else { NSSound.beep(); return }
        guard let runner else { return }
        notice = nil
        var isDir: ObjCBool = false
        if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue {
            notice = "Choisir un fichier vidéo, pas un dossier."
            return
        }
        Task {
            do {
                let info = try await runner.probe(url)
                if !info.availableResolutions.contains(maxResolution) { maxResolution = .original }
                lastSource = (url, info)
                phase = .ready(url, info)
            } catch {
                lastSource = nil
                phase = .empty
                notice = "« \(url.lastPathComponent) » n'est pas une vidéo lisible."
            }
        }
    }

    var options: EncodeOptions { EncodeOptions(hevc: hevc, hardware: hardware, maxResolution: maxResolution) }

    /// Panneau d'enregistrement, puis lancement.
    func compress() {
        guard case .ready(let source, let info) = phase, let runner else { return }
        guard let destination = Panels.save(for: source) else { return }
        notice = nil
        cancelled = false
        phase = .encoding(source, destination, permil: nil, speed: "", eta: nil)
        // L'utilisateur a confirmé l'écrasement dans le panneau : -f.
        let args = options.arguments(source: source, destination: destination, overwrite: true)
        let activity = ProcessInfo.processInfo.beginActivity(
            options: [.userInitiated, .idleSystemSleepDisabled], reason: "Compression vidéo")
        encodingTask = Task {
            var failMessage: String?
            var sizes: (Int64, Int64)?
            do {
                for try await event in runner.run(arguments: args) {
                    switch event {
                    case .progress(_, let permil, let speed, let eta):
                        phase = .encoding(source, destination, permil: permil, speed: speed, eta: eta)
                    case .done(_, let a, let b, _):
                        sizes = (a, b)
                    case .fail(_, _, let message):
                        failMessage = message
                    default:
                        break
                    }
                }
                let (a, b) = sizes ?? (info.fileSize, 0)
                phase = .finished(destination, inputBytes: a, outputBytes: b)
            } catch let failure as ConversionFailure {
                if cancelled {
                    phase = .ready(source, info)
                    notice = "Compression annulée."
                } else {
                    phase = .failed(failMessage ?? "La compression a échoué.", details: failure.stderrTail)
                }
            } catch {
                phase = .failed("Impossible de lancer la compression.", details: error.localizedDescription)
            }
            ProcessInfo.processInfo.endActivity(activity)
            encodingTask = nil
            if !NSApp.isActive { NSApp.requestUserAttention(.informationalRequest) }
        }
    }

    func cancel() {
        guard isEncoding else { return }
        cancelled = true
        runner?.cancel()
    }

    /// Annule et attend la fin du script (au plus `timeout` secondes).
    func cancelAndWait(timeout: Double = 3) async {
        cancel()
        guard let task = encodingTask else { return }
        let deadline = Date().addingTimeInterval(timeout)
        while encodingTask != nil && Date() < deadline { try? await Task.sleep(for: .milliseconds(50)) }
        _ = task
    }

    func reset() {
        guard !isEncoding else { return }
        notice = nil
        phase = .empty
    }

    func chooseFile() {
        guard !isEncoding, let url = Panels.open() else { return }
        open(url)
    }

    func revealInFinder() {
        if case .finished(let url, _, _) = phase {
            NSWorkspace.shared.activateFileViewerSelecting([url])
        }
    }
}
