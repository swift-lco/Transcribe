import Arguments
import Foundation
import Transcribe
import TranscribeApple
import Writers

enum TranscribeTextFormat: String, Sendable, ArgumentValue {
    case text
    case timed
    case json
}

enum TranscribeTextOptionsError: Error, LocalizedError, Sendable {
    case missingAudioFile

    var errorDescription: String? {
        switch self {
        case .missingAudioFile:
            "audio-file is required"
        }
    }
}

/// Transcription only: no diarization, no speaker evidence.
struct TranscribeTextOptions: Sendable, ArgumentParsed {
    typealias ArgumentPayload = Payload

    let file: URL
    let localeIdentifier: String
    /// nil picks the model from the locale at run time.
    let model: AppleTranscriptionModel?
    let format: TranscribeTextFormat
    /// nil writes to standard output.
    let output: URL?

    init(arguments: Payload) throws {
        let audioFile = arguments.audioFile.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !audioFile.isEmpty else {
            throw TranscribeTextOptionsError.missingAudioFile
        }

        file = expandedURL(audioFile)

        let locale = arguments.locale?.trimmingCharacters(
            in: .whitespacesAndNewlines
        ) ?? ""
        localeIdentifier = locale.isEmpty ? "nl-NL" : locale
        model = arguments.model?.model
        format = arguments.format

        let output = arguments.output?.trimmingCharacters(
            in: .whitespacesAndNewlines
        ) ?? ""
        self.output = output.isEmpty ? nil : expandedURL(output)
    }

    struct Payload: ArgumentGroup {
        @Arg(
            "audio-file",
            help: "Audio or video file to transcribe.",
            default: ""
        )
        var audioFile: String

        @Opt("locale", short: "l", help: "Locale identifier. Defaults to nl-NL.")
        var locale: String?

        @Opt("model", short: "m", help: "Apple model: speech or dictation. Defaults to speech where the locale supports it, else dictation.")
        var model: TranscribeModelArgument?

        @Opt(
            "format",
            short: "f",
            default: .text,
            help: "Output: text (one segment per line), timed ([hh:mm:ss] per segment), or json (Transcription)."
        )
        var format: TranscribeTextFormat

        @Opt("output", short: "o", help: "Write to this path instead of standard output.")
        var output: String?

        init() {}
    }
}

enum TranscribeTextRunner {
    static func run(_ options: TranscribeTextOptions) async throws {
        let model: AppleTranscriptionModel

        if let requested = options.model {
            model = requested
        } else {
            model = await AppleTranscriber.preferredModel(
                localeIdentifier: options.localeIdentifier
            )
        }

        let result = try await AppleTranscriber().transcribe(
            file: options.file,
            localeIdentifier: options.localeIdentifier,
            model: model
        )

        let rendered = try render(
            result.transcription,
            format: options.format
        )

        if let output = options.output {
            try FileWriter(output).write(
                rendered,
                options: .overwriteWithoutBackup
            )
        } else {
            print(rendered, terminator: "")
        }
    }

    static func render(
        _ transcription: Transcription,
        format: TranscribeTextFormat
    ) throws -> String {
        switch format {
        case .text:
            return paragraphs(
                sentences(transcription.segments)
            ).map {
                $0.map(\.text).joined(separator: " ") + "\n\n"
            }.joined()

        case .timed:
            return sentences(transcription.segments).map { sentence in
                guard let start = sentence.start else {
                    return "[--:--:--] \(sentence.text)\n"
                }
                return "[\(timestamp(start))] \(sentence.text)\n"
            }.joined()

        case .json:
            let encoder = JSONEncoder()
            encoder.outputFormatting = [
                .prettyPrinted,
                .sortedKeys,
                .withoutEscapingSlashes,
            ]
            let data = try encoder.encode(transcription)
            return String(decoding: data, as: UTF8.self) + "\n"
        }
    }

    struct Sentence {
        var text: String
        var start: TimeInterval?
        var end: TimeInterval?
    }

    /// Joins transcriber segments, which are often fragments of a
    /// sentence, and splits them again where a sentence ends.
    static func sentences(
        _ segments: [TranscriptionSegment]
    ) -> [Sentence] {
        var sentences: [Sentence] = []
        var current = Sentence(text: "")

        func flush() {
            current.text = current.text.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            if !current.text.isEmpty {
                sentences.append(current)
            }
            current = Sentence(text: "")
        }

        for segment in segments {
            let text = segment.text.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            guard !text.isEmpty else {
                continue
            }

            if current.text.isEmpty {
                current.start = segment.range?.start
            } else {
                current.text += " "
            }
            current.text += text
            if let range = segment.range {
                current.end = range.start + range.duration
            }

            if let last = text.last, ".?!".contains(last) {
                flush()
            }
        }
        flush()

        return sentences
    }

    /// Breaks on a pause of two seconds or more, or after six sentences.
    static func paragraphs(
        _ sentences: [Sentence]
    ) -> [[Sentence]] {
        var paragraphs: [[Sentence]] = []
        var current: [Sentence] = []

        for sentence in sentences {
            if let previous = current.last {
                let pause = (sentence.start ?? 0) - (previous.end ?? 0)
                if pause >= 2 || current.count >= 6 {
                    paragraphs.append(current)
                    current = []
                }
            }
            current.append(sentence)
        }
        if !current.isEmpty {
            paragraphs.append(current)
        }

        return paragraphs
    }

    static func timestamp(
        _ seconds: TimeInterval
    ) -> String {
        let total = max(0, Int(seconds.rounded(.down)))
        return String(
            format: "%02d:%02d:%02d",
            total / 3600,
            (total / 60) % 60,
            total % 60
        )
    }
}

private func expandedURL(_ value: String) -> URL {
    URL(
        fileURLWithPath: NSString(string: value).expandingTildeInPath
    )
}
