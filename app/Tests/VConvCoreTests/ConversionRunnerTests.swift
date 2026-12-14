import Foundation
import Testing
@testable import VConvCore

/// Le script du dépôt : app/Tests/VConvCoreTests/ → ../../../vconv
private let script = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("vconv")

private func tempDir() throws -> URL {
    let d = FileManager.default.temporaryDirectory
        .appendingPathComponent("vconv-tests-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
    return d
}

private func makeClip(_ url: URL, seconds: Int = 2, size: String = "640x360") throws {
    let p = Process()
    p.executableURL = ToolLocator().find("ffmpeg")!
    p.arguments = ["-nostdin", "-v", "error", "-y",
                   "-f", "lavfi", "-i", "testsrc2=size=\(size):rate=25:duration=\(seconds)",
                   "-f", "lavfi", "-i", "sine=frequency=440:duration=\(seconds)",
                   "-c:v", "libx264", "-preset", "ultrafast", "-c:a", "aac", "-shortest", url.path]
    try p.run()
    p.waitUntilExit()
    #expect(p.terminationStatus == 0)
}

private func runner() -> ConversionRunner { ConversionRunner(script: script, locator: ToolLocator()) }

@Test func runsRealScriptOnClip() async throws {
    let d = try tempDir()
    let src = d.appendingPathComponent("clip.mkv"), dst = d.appendingPathComponent("out.mp4")
    try makeClip(src)
    var events: [MachineEvent] = []
    for try await e in runner().run(arguments: EncodeOptions().arguments(source: src, destination: dst, overwrite: false)) {
        events.append(e)
    }
    #expect(events.first == .batch(count: 1))
    #expect(events.contains { if case .start(1, _, _, _) = $0 { true } else { false } })
    #expect(events.contains { if case .progress(1, _, _, _) = $0 { true } else { false } })
    #expect(events.contains { if case .done(1, _, _, _) = $0 { true } else { false } })
    #expect(events.last == .end(ok: 1, skipped: 0, failed: 0))
    #expect(FileManager.default.fileExists(atPath: dst.path))
}

@Test func probeReadsClip() async throws {
    let d = try tempDir()
    let src = d.appendingPathComponent("clip.mkv")
    try makeClip(src)
    let info = try await runner().probe(src)
    #expect(info.width == 640 && info.height == 360)
    #expect(abs((info.duration ?? 0) - 2) < 0.2)
    #expect(info.videoCodec == "h264")
    #expect(info.fileSize > 0)
}

@Test func probeRejectsNonVideo() async throws {
    let d = try tempDir()
    let src = d.appendingPathComponent("notes.mp4")
    try "pas une vidéo".write(to: src, atomically: true, encoding: .utf8)
    await #expect(throws: (any Error).self) { try await runner().probe(src) }
}

@Test func cancelStopsAndCleans() async throws {
    let d = try tempDir()
    let src = d.appendingPathComponent("long.mkv"), dst = d.appendingPathComponent("out.mp4")
    try makeClip(src, seconds: 20, size: "1280x720")
    let r = runner()
    var args = EncodeOptions().arguments(source: src, destination: dst, overwrite: false)
    args.insert(contentsOf: ["-p", "veryslow"], at: 1)
    var cancelledAt: Date?
    var failure: ConversionFailure?
    do {
        for try await e in r.run(arguments: args) {
            if case .progress = e, cancelledAt == nil { cancelledAt = Date(); r.cancel() }
        }
    } catch let f as ConversionFailure {
        failure = f
    }
    #expect(failure != nil)
    let start = try #require(cancelledAt)
    #expect(Date().timeIntervalSince(start) < 3)
    #expect(!FileManager.default.fileExists(atPath: dst.path))
}

@Test func failureCarriesStderr() async throws {
    let d = try tempDir()
    let src = d.appendingPathComponent("bad.mp4"), dst = d.appendingPathComponent("out.mp4")
    try "pas une vidéo".write(to: src, atomically: true, encoding: .utf8)
    var failure: ConversionFailure?
    var sawFail = false
    do {
        for try await e in runner().run(arguments: EncodeOptions().arguments(source: src, destination: dst, overwrite: false)) {
            if case .fail = e { sawFail = true }
        }
    } catch let f as ConversionFailure {
        failure = f
    }
    #expect(sawFail)
    #expect(failure?.exitCode != 0)
    #expect(failure?.stderrTail.isEmpty == false)
}
