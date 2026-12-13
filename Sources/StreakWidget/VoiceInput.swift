@preconcurrency import AVFoundation
import Foundation
@preconcurrency import Speech

/// Turns speech into text for the add field. Recognition runs on this Mac in the language set in
/// System Settings; the audio is never saved or sent anywhere.
///
/// macOS 26 and later use SpeechAnalyzer (SpeechTranscriber, or DictationTranscriber where the
/// newer model is missing). Earlier versions use SFSpeechRecognizer with on-device recognition
/// required, so nothing goes to Apple's servers either way.
@MainActor
final class VoiceInput: ObservableObject {
    enum Phase: Equatable {
        case idle
        /// Waiting for permission or the speech model.
        case preparing
        case listening
        case failed(String)
    }

    @Published private(set) var phase: Phase = .idle
    /// What has been heard so far in this take.
    @Published private(set) var text = ""

    private var session: (any DictationSession)?

    var isActive: Bool { phase == .preparing || phase == .listening }

    func toggle() {
        if isActive { stop() } else { start() }
    }

    func start() {
        guard !isActive else { return }
        text = ""
        phase = .preparing
        Task {
            guard await Self.microphoneAllowed() else {
                phase = .failed("Microphone access is off. Turn it on in System Settings, Privacy & Security, Microphone.")
                return
            }
            let update: @Sendable (String) -> Void = { [weak self] heard in
                Task { @MainActor in self?.text = heard }
            }
            do {
                let session: any DictationSession
                if #available(macOS 26.0, *), let modern = try await AnalyzerSession.make(locale: .current) {
                    session = modern
                } else {
                    guard await Self.speechAllowed() else {
                        phase = .failed("Speech recognition is off. Turn it on in System Settings, Privacy & Security, Speech Recognition.")
                        return
                    }
                    session = try RecognizerSession(locale: .current)
                }
                // Stopped while getting ready: don't open the microphone after all.
                guard phase == .preparing else { return }
                self.session = session
                try session.start(onText: update)
                phase = .listening
            } catch {
                self.session = nil
                phase = .failed(Self.describe(error))
            }
        }
    }

    /// Stops listening; the last words heard are kept in `text`.
    func stop() {
        let session = self.session
        self.session = nil
        if phase != .idle { phase = .idle }
        guard let session else { return }
        Task {
            let final = await session.finish()
            if let final, !final.isEmpty { text = final }
        }
    }

    private static func describe(_ error: Error) -> String {
        if let voice = error as? VoiceError { return voice.description }
        return "Voice input stopped: \(error.localizedDescription)"
    }

    private static func microphoneAllowed() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized: return true
        case .notDetermined: return await AVCaptureDevice.requestAccess(for: .audio)
        default: return false
        }
    }

    private static func speechAllowed() async -> Bool {
        switch SFSpeechRecognizer.authorizationStatus() {
        case .authorized: return true
        case .notDetermined:
            return await withCheckedContinuation { done in
                SFSpeechRecognizer.requestAuthorization { done.resume(returning: $0 == .authorized) }
            }
        default: return false
        }
    }
}

enum VoiceError: Error, CustomStringConvertible {
    case languageNotSupported(String)
    case noMicrophone

    var description: String {
        switch self {
        case .languageNotSupported(let name):
            "Voice input does not support \(name) on this Mac yet. Type the item, or press Fn twice for dictation."
        case .noMicrophone:
            "No microphone found."
        }
    }
}

/// One take of listening.
@MainActor
private protocol DictationSession: AnyObject {
    func start(onText: @escaping @Sendable (String) -> Void) throws
    /// Stops the microphone and returns the final text, if the recognizer gives one.
    func finish() async -> String?
}

// MARK: - macOS 26: SpeechAnalyzer

@available(macOS 26.0, *)
@MainActor
private final class AnalyzerSession: DictationSession {
    private let analyzer: SpeechAnalyzer
    private let module: any SpeechModule
    private let format: AVAudioFormat
    private let engine = AVAudioEngine()
    private var input: AsyncStream<AnalyzerInput>.Continuation?
    private var reader: Task<Void, Never>?
    private let heard = Heard()

    private init(module: any SpeechModule, format: AVAudioFormat) {
        self.module = module
        self.format = format
        analyzer = SpeechAnalyzer(modules: [module])
    }

    /// Nil when neither transcriber supports the language, so the caller can use the older path.
    static func make(locale: Locale) async throws -> AnalyzerSession? {
        let module: any SpeechModule
        if SpeechTranscriber.isAvailable, let supported = await SpeechTranscriber.supportedLocale(equivalentTo: locale) {
            module = SpeechTranscriber(locale: supported, preset: .progressiveTranscription)
        } else if let supported = await DictationTranscriber.supportedLocale(equivalentTo: locale) {
            module = DictationTranscriber(locale: supported, preset: .progressiveShortDictation)
        } else {
            return nil
        }
        // The language model is a system download the first time a language is used.
        if let request = try await AssetInventory.assetInstallationRequest(supporting: [module]) {
            try await request.downloadAndInstall()
        }
        guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [module]) else {
            return nil
        }
        return AnalyzerSession(module: module, format: format)
    }

    func start(onText: @escaping @Sendable (String) -> Void) throws {
        let (stream, continuation) = AsyncStream<AnalyzerInput>.makeStream()
        input = continuation
        let heard = self.heard

        reader = Task { [module] in
            do {
                if let transcriber = module as? SpeechTranscriber {
                    for try await result in transcriber.results {
                        onText(await heard.add(String(result.text.characters), final: result.isFinal))
                    }
                } else if let dictation = module as? DictationTranscriber {
                    for try await result in dictation.results {
                        onText(await heard.add(String(result.text.characters), final: result.isFinal))
                    }
                }
            } catch {
                NSLog("StreakWidget: voice results ended (\(error.localizedDescription))")
            }
        }

        let node = engine.inputNode
        let micFormat = node.outputFormat(forBus: 0)
        guard micFormat.sampleRate > 0 else { throw VoiceError.noMicrophone }
        let converter = AVAudioConverter(from: micFormat, to: format)
        let target = format
        node.installTap(onBus: 0, bufferSize: 4096, format: micFormat) { buffer, _ in
            guard let converted = Self.convert(buffer, with: converter, to: target) else { return }
            continuation.yield(AnalyzerInput(buffer: converted))
        }
        engine.prepare()
        try engine.start()
        Task { [analyzer] in
            do { try await analyzer.start(inputSequence: stream) } catch {
                NSLog("StreakWidget: voice analyzer stopped (\(error.localizedDescription))")
            }
        }
    }

    func finish() async -> String? {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        input?.finish()
        try? await analyzer.finalizeAndFinishThroughEndOfInput()
        await reader?.value
        return await heard.text
    }

    nonisolated private static func convert(_ buffer: AVAudioPCMBuffer, with converter: AVAudioConverter?,
                                            to format: AVAudioFormat) -> AVAudioPCMBuffer? {
        guard let converter, buffer.format != format else { return buffer }
        let ratio = format.sampleRate / buffer.format.sampleRate
        let capacity = AVAudioFrameCount((Double(buffer.frameLength) * ratio).rounded(.up)) + 16
        guard let out = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity) else { return nil }
        // The converter calls this block synchronously, inside convert(to:), on this thread.
        nonisolated(unsafe) var fed = false
        var error: NSError?
        let status = converter.convert(to: out, error: &error) { _, inputStatus in
            if fed {
                inputStatus.pointee = .noDataNow
                return nil
            }
            fed = true
            inputStatus.pointee = .haveData
            return buffer
        }
        return status == .error ? nil : out
    }
}

/// Finished phrases plus the phrase still being heard.
private actor Heard {
    private var finished = ""
    private var current = ""

    func add(_ phrase: String, final: Bool) -> String {
        if final {
            finished = Self.join(finished, phrase)
            current = ""
        } else {
            current = phrase
        }
        return text
    }

    var text: String { Self.join(finished, current) }

    private static func join(_ a: String, _ b: String) -> String {
        let a = a.trimmingCharacters(in: .whitespaces), b = b.trimmingCharacters(in: .whitespaces)
        if a.isEmpty { return b }
        if b.isEmpty { return a }
        return a + " " + b
    }
}

// MARK: - macOS 14 and 15: SFSpeechRecognizer

@MainActor
private final class RecognizerSession: DictationSession {
    private let recognizer: SFSpeechRecognizer
    private let request = SFSpeechAudioBufferRecognitionRequest()
    private let engine = AVAudioEngine()
    private var task: SFSpeechRecognitionTask?
    private var latest = ""

    init(locale: Locale) throws {
        guard let recognizer = SFSpeechRecognizer(locale: locale), recognizer.supportsOnDeviceRecognition else {
            throw VoiceError.languageNotSupported(locale.localizedString(forIdentifier: locale.identifier) ?? locale.identifier)
        }
        self.recognizer = recognizer
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = true
        request.addsPunctuation = true
    }

    func start(onText: @escaping @Sendable (String) -> Void) throws {
        task = recognizer.recognitionTask(with: request) { [weak self] result, _ in
            guard let result else { return }
            let text = result.bestTranscription.formattedString
            onText(text)
            Task { @MainActor in self?.latest = text }
        }
        let node = engine.inputNode
        let format = node.outputFormat(forBus: 0)
        guard format.sampleRate > 0 else { throw VoiceError.noMicrophone }
        let request = self.request
        node.installTap(onBus: 0, bufferSize: 2048, format: format) { buffer, _ in
            request.append(buffer)
        }
        engine.prepare()
        try engine.start()
    }

    func finish() async -> String? {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        request.endAudio()
        // Give the recognizer a moment to settle the last words.
        try? await Task.sleep(for: .milliseconds(400))
        task?.finish()
        return latest
    }
}
