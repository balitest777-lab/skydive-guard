import Foundation
import AVFoundation
import Speech
@main struct SpeechFiles {
    static func main() async throws {
        let goals:[Command?]=[.add(10),.set(300),.remaining,.resume,.quit,.add(20),nil]
        var errors=0
        for language in [Language.en,Language.ru] {
            for (i,goal) in goals.enumerated() {
                guard let (model,analyzer)=await LocalModel.make(language),
                      let fmt=await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith:[model]) else {
                    print("Missing dictation model",language); exit(2)
                }
                let af=try AVAudioFile(forReading:URL(fileURLWithPath:"build/voice/\(language.rawValue)\(i).aiff"))
                let from=af.processingFormat,converter=PacketSource(fmt)
                let (stream,feed)=AsyncStream.makeStream(of:AnalyzerInput.self)
                let reader=Task { () throws -> [String] in
                    var parts=[String]()
                    for try await item in model.results where item.isFinal {parts.append(String(item.text.characters))}
                    return parts
                }
                try await analyzer.start(inputSequence:stream)
                while af.framePosition<af.length {
                    let pcm=AVAudioPCMBuffer(pcmFormat:from,frameCapacity:2048)!
                    try af.read(into:pcm)
                    if let packet=converter.packet(pcm) {feed.yield(packet)}
                }
                precondition(converter.pulse.read().0>0)
                feed.finish()
                try await analyzer.finalizeAndFinishThroughEndOfInput()
                let parts=try await reader.value
                let matches=parts.compactMap{Command.parse($0,language:language)}
                let ok=matches == (goal.map{[$0]} ?? []) && !parts.isEmpty
                if !ok {errors+=1}
                print(ok ? "OK":"FAILED",language,i,parts,matches)
                fflush(stdout)
            }
        }
        if errors>0 {exit(1)}
    }
}
