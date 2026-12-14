import Foundation
import Testing
@testable import VConvCore

@Test func argumentsDefault() {
    let args = EncodeOptions().arguments(
        source: URL(fileURLWithPath: "/a/in.mkv"),
        destination: URL(fileURLWithPath: "/b/out.mp4"),
        overwrite: false)
    #expect(args == ["--machine", "-o", "/b/out.mp4", "--", "/a/in.mkv"])
}

@Test func argumentsAll() {
    let opts = EncodeOptions(hevc: true, hardware: true, maxResolution: .p720)
    let args = opts.arguments(
        source: URL(fileURLWithPath: "/a/in.mkv"),
        destination: URL(fileURLWithPath: "/b/out.mp4"),
        overwrite: true)
    #expect(args == ["--machine", "-x", "-H", "-r", "720", "-f", "-o", "/b/out.mp4", "--", "/a/in.mkv"])
}
