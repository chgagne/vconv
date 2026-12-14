import SwiftUI
import VConvCore

struct ContentView: View {
    @Bindable var model: AppModel
    @State private var dropTargeted = false

    var body: some View {
        VStack(spacing: 0) {
            Group {
                if let problem = model.setupProblem {
                    SetupProblemView(message: problem) { model.checkSetup() }
                } else {
                    switch model.phase {
                    case .empty: EmptyStateView(targeted: dropTargeted) { model.chooseFile() }
                    case .ready(let url, let info): ReadyView(model: model, url: url, info: info)
                    case .encoding(let src, let dst, let permil, let speed, let eta):
                        EncodingView(source: src, destination: dst, permil: permil, speed: speed, eta: eta) {
                            model.cancel()
                        }
                    case .finished(let url, let a, let b): FinishedView(model: model, output: url, inputBytes: a, outputBytes: b)
                    case .failed(let message, let details): FailedView(model: model, message: message, details: details)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            if let notice = model.notice {
                Text(notice)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 12)
            }
        }
        .padding(20)
        .frame(width: 480, height: 360)
        .dropDestination(for: URL.self) { urls, _ in
            guard !model.isEncoding, model.setupProblem == nil else { NSSound.beep(); return false }
            model.open(urls)
            return true
        } isTargeted: { dropTargeted = $0 && !model.isEncoding }
    }
}

private struct SetupProblemView: View {
    let message: String
    let retry: () -> Void
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle").font(.system(size: 40)).foregroundStyle(.orange)
            Text(message).multilineTextAlignment(.center).textSelection(.enabled)
            Button(Texts().checkAgain, action: retry)
        }
    }
}

private struct EmptyStateView: View {
    private let tx = Texts()
    let targeted: Bool
    let open: () -> Void
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "arrow.down.circle").font(.system(size: 44, weight: .light))
            Text(tx.dropHere).font(.title3)
            Text(tx.or).foregroundStyle(.secondary)
            Button(tx.open, action: open).keyboardShortcut("o")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                .foregroundStyle(targeted ? Color.accentColor : Color.secondary.opacity(0.4))
        )
    }
}

private struct ReadyView: View {
    @Bindable var model: AppModel
    let url: URL
    let info: SourceInfo
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(url.lastPathComponent).font(.headline).lineLimit(1).truncationMode(.middle)
                Text(info.summary()).foregroundStyle(.secondary)
            }
            if info.isHDR {
                Toggle(model.tx.hevcOption, isOn: .constant(true)).disabled(true)
                Text(model.tx.hdrNote).font(.callout).foregroundStyle(.secondary)
            } else {
                Toggle(model.tx.hevcOption, isOn: $model.hevc)
            }
            Toggle(model.tx.hardwareOption, isOn: $model.hardware)
            Picker(model.tx.maxResolution, selection: Binding(
                get: { info.effectiveResolution(model.maxResolution) },
                set: { model.maxResolution = $0 })) {
                ForEach(MaxResolution.allCases, id: \.self) { r in
                    Text(model.tx.resolution(r)).tag(r)
                        .selectionDisabled(!info.availableResolutions.contains(r))
                }
            }
            .pickerStyle(.menu)
            .fixedSize()
            Spacer()
            HStack {
                Spacer()
                Button(model.tx.otherFile) { model.chooseFile() }
                Button(model.tx.compress) { model.compress() }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
            }
        }
    }
}

private struct EncodingView: View {
    private let tx = Texts()
    let source: URL
    let destination: URL
    let permil: Int?
    let speed: String
    let eta: Int?
    let cancel: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(verbatim: "\(source.lastPathComponent) → \(destination.lastPathComponent)")
                .font(.headline).lineLimit(2).truncationMode(.middle)
            if let permil {
                HStack {
                    ProgressView(value: Double(permil), total: 1000)
                    Text(tx.percent(permil / 10)).monospacedDigit().frame(width: 48, alignment: .trailing)
                }
            } else {
                ProgressView().progressViewStyle(.linear)
            }
            Text(statusLine).foregroundStyle(.secondary).monospacedDigit()
            Spacer()
            HStack {
                Spacer()
                Button(tx.cancel, action: cancel).keyboardShortcut(.cancelAction)
            }
        }
    }

    /// « 3,2× · reste 0:04:12 »
    private var statusLine: String {
        var parts: [String] = []
        if !speed.isEmpty && speed != "?" && speed != "N/A" { parts.append(tx.speed(speed)) }
        if let eta {
            parts.append(tx.timeLeft(eta))
        }
        return parts.isEmpty ? tx.starting : parts.joined(separator: " · ")
    }
}

private struct FinishedView: View {
    let model: AppModel
    let output: URL
    let inputBytes: Int64
    let outputBytes: Int64
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "checkmark.circle").font(.system(size: 44, weight: .light)).foregroundStyle(.green)
            Text(output.lastPathComponent).font(.headline).lineLimit(1).truncationMode(.middle)
            Text(sizes).foregroundStyle(.secondary)
            Spacer()
            HStack {
                Spacer()
                Button(model.tx.showInFinder) { model.revealInFinder() }
                Button(model.tx.otherFile) { model.chooseFile() }.keyboardShortcut(.defaultAction)
            }
        }
    }

    /// « 2,1 Go → 412 Mo (20 %) »
    private var sizes: String {
        let pct = inputBytes > 0 ? Int((Double(outputBytes) / Double(inputBytes) * 100).rounded()) : 0
        return model.tx.sizes(inputBytes, outputBytes, percent: pct)
    }
}

private struct FailedView: View {
    let model: AppModel
    let message: String
    let details: String
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(model.tx.failedTitle, systemImage: "xmark.octagon").font(.headline).foregroundStyle(.red)
            Text(message).textSelection(.enabled)
            if !details.isEmpty {
                DisclosureGroup(model.tx.details) {
                    ScrollView {
                        Text(details).font(.caption.monospaced()).textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxHeight: 120)
                }
            }
            Spacer()
            HStack {
                Spacer()
                Button(model.tx.otherFile) { model.chooseFile() }.keyboardShortcut(.defaultAction)
            }
        }
    }
}
