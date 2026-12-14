import Testing
@testable import VConvCore

@Test func parsesEachEventKind() {
    #expect(MachineEvent.parse("BATCH\t3") == .batch(count: 3))
    #expect(MachineEvent.parse("START\t1\t/a/in.mkv\t/a/in_conv.mp4\t754.200")
        == .start(index: 1, input: "/a/in.mkv", output: "/a/in_conv.mp4", duration: 754.2))
    #expect(MachineEvent.parse("PROG\t1\t480\t3.2x\t252")
        == .progress(index: 1, permil: 480, speed: "3.2x", eta: 252))
    #expect(MachineEvent.parse("DONE\t1\t2254857830\t432013312\t187")
        == .done(index: 1, inputBytes: 2_254_857_830, outputBytes: 432_013_312, seconds: 187))
    #expect(MachineEvent.parse("SKIP\t2\tb.mkv\tla sortie existe déjà")
        == .skip(index: 2, input: "b.mkv", reason: "la sortie existe déjà"))
    #expect(MachineEvent.parse("FAIL\t3\tc.mp4\tInvalid data found when processing input")
        == .fail(index: 3, input: "c.mp4", message: "Invalid data found when processing input"))
    #expect(MachineEvent.parse("END\t1\t1\t1") == .end(ok: 1, skipped: 1, failed: 1))
}

@Test func parsesUnknownDuration() {
    #expect(MachineEvent.parse("START\t1\tx.h264\tx_conv.mp4\t-1")
        == .start(index: 1, input: "x.h264", output: "x_conv.mp4", duration: nil))
}

@Test func parsesUnknownProgress() {
    #expect(MachineEvent.parse("PROG\t1\t-1\t2.1x\t-1")
        == .progress(index: 1, permil: nil, speed: "2.1x", eta: nil))
}

@Test func rejectsGarbage() {
    #expect(MachineEvent.parse("hello") == nil)
    #expect(MachineEvent.parse("PROG\t1") == nil)
    #expect(MachineEvent.parse("BATCH\tdeux") == nil)
    #expect(MachineEvent.parse("") == nil)
}
