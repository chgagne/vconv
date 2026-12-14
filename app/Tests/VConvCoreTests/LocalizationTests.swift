import Foundation
import Testing
@testable import VConvCore

@Test func languageFollowsSystemPreferences() {
    #expect(AppLanguage.preferred(from: ["fr-CA"]) == .fr)
    #expect(AppLanguage.preferred(from: ["fr-FR", "en-US"]) == .fr)
    #expect(AppLanguage.preferred(from: ["en-US", "fr-CA"]) == .en)
    #expect(AppLanguage.preferred(from: ["es-ES", "fr-CA"]) == .fr)
}

@Test func englishIsTheDefault() {
    #expect(AppLanguage.preferred(from: ["es-ES"]) == .en)
    #expect(AppLanguage.preferred(from: ["de", "ja"]) == .en)
    #expect(AppLanguage.preferred(from: []) == .en)
}

@Test func everyTextExistsInBothLanguages() {
    let en = Texts(.en), fr = Texts(.fr)
    let pairs = zip(en.allForTesting, fr.allForTesting)
    for (e, f) in pairs {
        #expect(!e.isEmpty)
        #expect(!f.isEmpty)
    }
    #expect(en.allForTesting.count == fr.allForTesting.count)
    #expect(en.dropHere == "Drop a video here")
    #expect(fr.dropHere == "Glisser une vidéo ici")
    #expect(en.timeLeft(252) == "0:04:12 left")
    #expect(fr.timeLeft(252) == "reste 0:04:12")
    #expect(en.speed("3.2x") == "3.2×")
    #expect(fr.speed("3.2x") == "3,2×")
    #expect(en.percent(48) == "48%")
    #expect(fr.percent(48) == "48 %")
    #expect(en.resolution(.original) == "Original")
    #expect(fr.resolution(.original) == "Originale")
    #expect(fr.resolution(.p720) == "720p")
}

@Test func bytesFollowLanguage() {
    #expect(SourceInfo.formatBytes(2_254_857_830, language: .fr) == "2,1 Go")
    #expect(SourceInfo.formatBytes(2_254_857_830, language: .en) == "2.1 GB")
    #expect(SourceInfo.formatBytes(500, language: .fr) == "500 o")
    #expect(SourceInfo.formatBytes(500, language: .en) == "500 B")
    #expect(SourceInfo.formatBytes(1536, language: .en) == "1.5 KB")
}

@Test func summaryFollowsLanguage() {
    let info = SourceInfo(duration: 754.2, width: 1920, height: 1080, videoCodec: "h264", fileSize: 2_254_857_830)
    #expect(info.summary(language: .fr) == "12:34 · 1920×1080 · H.264 · 2,1 Go")
    #expect(info.summary(language: .en) == "12:34 · 1920×1080 · H.264 · 2.1 GB")
}
