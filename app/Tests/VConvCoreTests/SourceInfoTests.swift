import Foundation
import Testing
@testable import VConvCore

private let json = """
{
    "programs": [],
    "streams": [
        { "codec_name": "h264", "codec_type": "video", "width": 1920, "height": 1080 },
        { "codec_name": "aac", "codec_type": "audio" }
    ],
    "format": { "duration": "754.200000" }
}
""".data(using: .utf8)!

@Test func sourceInfoFromJSON() throws {
    let info = try SourceInfo.fromFFprobeJSON(json, fileSize: 2_254_857_830)
    #expect(info.width == 1920)
    #expect(info.height == 1080)
    #expect(info.videoCodec == "h264")
    #expect(info.duration == 754.2)
    #expect(info.fileSize == 2_254_857_830)
}

@Test func availableResolutionsLandscape() throws {
    let info = try SourceInfo.fromFFprobeJSON(json, fileSize: 1)
    #expect(info.availableResolutions == [.original, .p720, .p480])
}

@Test func availableResolutionsPortrait() {
    let info = SourceInfo(duration: 1, width: 1080, height: 1920, videoCodec: "h264", fileSize: 1)
    #expect(info.availableResolutions == [.original, .p720, .p480])
}

@Test func summaryFormat() throws {
    let info = try SourceInfo.fromFFprobeJSON(json, fileSize: 2_254_857_830)
    #expect(info.summary(language: .fr) == "12:34 · 1920×1080 · H.264 · 2,1 Go")
}

@Test func summaryCodecNamesAndUnknownDuration() {
    let hevc = SourceInfo(duration: 3723, width: 640, height: 360, videoCodec: "hevc", fileSize: 1536)
    #expect(hevc.summary(language: .fr) == "1:02:03 · 640×360 · H.265 · 1,5 Ko")
    let other = SourceInfo(duration: nil, width: 640, height: 360, videoCodec: "mpeg2video", fileSize: 500)
    #expect(other.summary(language: .fr) == "640×360 · MPEG2VIDEO · 500 o")
}

@Test func noVideoStreamThrows() {
    let audioOnly = """
    { "streams": [ { "codec_name": "aac", "codec_type": "audio" } ], "format": { "duration": "3.0" } }
    """.data(using: .utf8)!
    #expect(throws: (any Error).self) { try SourceInfo.fromFFprobeJSON(audioOnly, fileSize: 1) }
}

@Test func durationNotAvailable() throws {
    let raw = """
    { "streams": [ { "codec_name": "h264", "codec_type": "video", "width": 640, "height": 360 } ], "format": { "duration": "N/A" } }
    """.data(using: .utf8)!
    #expect(try SourceInfo.fromFFprobeJSON(raw, fileSize: 1).duration == nil)
}

@Test func effectiveResolutionKeepsPreference() {
    let small = SourceInfo(duration: 1, width: 640, height: 360, videoCodec: "h264", fileSize: 1)
    let big = SourceInfo(duration: 1, width: 1920, height: 1080, videoCodec: "h264", fileSize: 1)
    #expect(small.effectiveResolution(.p1080) == .original)
    #expect(big.effectiveResolution(.p720) == .p720)
    #expect(big.effectiveResolution(.p1080) == .original)
}

@Test func detectsHDR() throws {
    func probe(_ trc: String, _ pix: String) -> Data {
        """
        { "streams": [ { "codec_name": "hevc", "codec_type": "video", "width": 3840, "height": 2160,
          "pix_fmt": "\(pix)", "color_transfer": "\(trc)" } ], "format": { "duration": "30.0" } }
        """.data(using: .utf8)!
    }
    #expect(try SourceInfo.fromFFprobeJSON(probe("arib-std-b67", "yuv420p10le"), fileSize: 1).isHDR)
    #expect(try SourceInfo.fromFFprobeJSON(probe("smpte2084", "yuv420p10le"), fileSize: 1).isHDR)
    #expect(try !SourceInfo.fromFFprobeJSON(probe("bt709", "yuv420p10le"), fileSize: 1).isHDR)
    #expect(try !SourceInfo.fromFFprobeJSON(probe("smpte2084", "yuv420p"), fileSize: 1).isHDR)
    #expect(try !SourceInfo.fromFFprobeJSON(json, fileSize: 1).isHDR)
}
