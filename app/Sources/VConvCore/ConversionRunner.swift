import Foundation
import Synchronization

/// Le script s'est terminé avec un code non nul (échec ou annulation).
public struct ConversionFailure: Error, Sendable {
    public let exitCode: Int32
    public let stderrTail: String
}

/// ffmpeg/ffprobe introuvables, ou ffprobe n'a rien pu lire.
public struct ToolError: Error, Sendable, Equatable {
    public let message: String
    public static let ffmpegMissing = ToolError(message: "ffmpeg est introuvable. Installer ffmpeg : brew install ffmpeg")
}

/// `Process` n'est pas Sendable ; on ne le touche que par ses méthodes sûres entre fils.
private final class ProcessBox: @unchecked Sendable {
    let process = Process()
}

/// Données écrites par un fil puis lues après `DispatchGroup.wait()`.
private final class DataBox: @unchecked Sendable {
    var data = Data()
}

/// Lance le script `vconv --machine` et ffprobe.
public final class ConversionRunner: Sendable {
    private let script: URL
    private let locator: ToolLocator
    private let current = Mutex<ProcessBox?>(nil)

    public init(script: URL, locator: ToolLocator) {
        self.script = script
        self.locator = locator
    }

    /// Infos de la source par ffprobe.
    public func probe(_ source: URL) async throws -> SourceInfo {
        guard let ffprobe = locator.find("ffprobe") else { throw ToolError.ffmpegMissing }
        let size = (try? FileManager.default.attributesOfItem(atPath: source.path)[.size] as? NSNumber)?.int64Value ?? 0
        let (status, out, _) = try await Self.capture(ffprobe, [
            "-v", "error",
            "-show_entries", "format=duration:stream=codec_type,codec_name,width,height,pix_fmt,color_transfer",
            "-of", "json", source.path,
        ], environment: locator.environment)
        guard status == 0 else {
            throw SourceInfoError(message: "Ce fichier n'est pas une vidéo lisible.")
        }
        return try SourceInfo.fromFFprobeJSON(out, fileSize: size)
    }

    /// Événements du script, ligne par ligne. Se termine normalement si le script
    /// sort avec 0, sinon lève `ConversionFailure` (20 dernières lignes de stderr).
    public func run(arguments: [String]) -> AsyncThrowingStream<MachineEvent, Error> {
        let (stream, continuation) = AsyncThrowingStream<MachineEvent, Error>.makeStream()
        let box = ProcessBox()
        let p = box.process
        p.executableURL = script
        p.arguments = arguments
        p.environment = locator.environment
        let out = Pipe(), err = Pipe()
        p.standardOutput = out
        p.standardError = err
        p.standardInput = FileHandle.nullDevice

        let (exitStream, exitCont) = AsyncStream<Int32>.makeStream()
        p.terminationHandler = { proc in
            exitCont.yield(proc.terminationStatus)
            exitCont.finish()
        }
        let (errStream, errCont) = AsyncStream<Data>.makeStream()
        let errHandle = err.fileHandleForReading
        DispatchQueue.global().async {
            errCont.yield(errHandle.readDataToEndOfFile())
            errCont.finish()
        }

        do {
            try p.run()
        } catch {
            continuation.finish(throwing: error)
            return stream
        }
        current.withLock { $0 = box }

        let reader = Task { [self] in
            do {
                for try await line in out.fileHandleForReading.bytes.lines {
                    if let e = MachineEvent.parse(line) { continuation.yield(e) }
                }
            } catch {}
            var status: Int32 = -1
            for await s in exitStream { status = s }
            var errData = Data()
            for await d in errStream { errData = d }
            current.withLock { if $0 === box { $0 = nil } }
            if status == 0 {
                continuation.finish()
            } else {
                let lines = String(decoding: errData, as: UTF8.self)
                    .split(separator: "\n", omittingEmptySubsequences: true).suffix(20)
                continuation.finish(throwing: ConversionFailure(exitCode: status, stderrTail: lines.joined(separator: "\n")))
            }
        }
        continuation.onTermination = { reason in
            if case .cancelled = reason, box.process.isRunning { box.process.terminate() }
            _ = reader
        }
        return stream
    }

    /// SIGTERM au script en cours ; il supprime lui-même le fichier partiel.
    public func cancel() {
        current.withLock { box in
            if let box, box.process.isRunning { box.process.terminate() }
        }
    }

    /// Lance un outil et attend sa fin ; rend (code, stdout, stderr).
    static func capture(_ tool: URL, _ args: [String], environment: [String: String]) async throws -> (Int32, Data, Data) {
        try await withCheckedThrowingContinuation { cont in
            DispatchQueue.global().async {
                let p = Process()
                p.executableURL = tool
                p.arguments = args
                p.environment = environment
                let out = Pipe(), err = Pipe()
                p.standardOutput = out
                p.standardError = err
                p.standardInput = FileHandle.nullDevice
                do { try p.run() } catch { cont.resume(throwing: error); return }
                let group = DispatchGroup()
                let errData = DataBox()
                group.enter()
                DispatchQueue.global().async { errData.data = err.fileHandleForReading.readDataToEndOfFile(); group.leave() }
                let outData = out.fileHandleForReading.readDataToEndOfFile()
                group.wait()
                p.waitUntilExit()
                cont.resume(returning: (p.terminationStatus, outData, errData.data))
            }
        }
    }
}
