import Foundation
import Testing
@testable import VConvCore

@Test func locatesFfmpeg() {
    #expect(ToolLocator().find("ffmpeg") != nil)
    #expect(ToolLocator(searchPaths: ["/nonexistent"]).find("ffmpeg") == nil)
}

@Test func environmentPrefixesPath() {
    let env = ToolLocator(searchPaths: ["/x/bin", "/y/bin"]).environment
    #expect(env["PATH"]?.hasPrefix("/x/bin:/y/bin") == true)
}
