// Ролик из записи движка: cut запись.avi ролик.mp4 первый_кадр сколько_кадров [Мбит/с]
// Берёт из AVI готовые кадры и звук, выравнивает громкость и пишет H.264 + AAC. Сборка: swiftc -O tools/film/cut.swift -o папка/cut
import AVFoundation
import ImageIO

let args = CommandLine.arguments
let data = try! Data(contentsOf: URL(fileURLWithPath: args[1]), options: .alwaysMapped)
let first = Int(args[3])!, count = Int(args[4])!, mbit = args.count > 5 ? Int(args[5])! : 32

func u32(_ i: Int) -> Int { Int(data[i]) | Int(data[i + 1]) << 8 | Int(data[i + 2]) << 16 | Int(data[i + 3]) << 24 }
func u16(_ i: Int) -> Int { Int(data[i]) | Int(data[i + 1]) << 8 }
func tag(_ i: Int) -> String { String(bytes: data[i..<i + 4], encoding: .ascii) ?? "" }

var frames: [Range<Int>] = [], sounds: [Range<Int>] = []
var rate = 48000, bits = 32, channels = 2, kind = ""
func walk(_ from: Int, _ to: Int) {
    var i = from
    while i + 8 <= to {
        let t = tag(i), n = u32(i + 4), body = i + 8
        if t == "RIFF" || t == "LIST" { walk(body + 4, min(body + n, to)) }
        else if t == "strh" { kind = tag(body) }
        else if t == "strf" && kind == "auds" { channels = u16(body + 2); rate = u32(body + 4); bits = u16(body + 14) }
        else if t == "00db" || t == "00dc" { frames.append(body..<body + n) }
        else if t == "01wb" { sounds.append(body..<body + n) }
        i = body + n + (n & 1)
    }
}
walk(0, data.count)
let last = min(first + count, frames.count, sounds.count)
print("в записи кадров \(frames.count), звук \(rate) Гц, \(bits) бит, каналов \(channels); беру \(first)..<\(last)")

var pcm: [Float] = []
for i in first..<last {
    let r = sounds[i]
    if bits == 32 { for j in stride(from: r.lowerBound, to: r.upperBound, by: 4) { pcm.append(Float(Int32(truncatingIfNeeded: u32(j))) / 2147483648) } }
    else { for j in stride(from: r.lowerBound, to: r.upperBound, by: 2) { pcm.append(Float(Int16(truncatingIfNeeded: u16(j))) / 32768) } }
}
// Громкость: самое громкое место у -1,5 дБ, но не больше +12 дБ. Мягкое начало и конец.
let peak = pcm.map { abs($0) }.max() ?? 0
let rms = sqrt(pcm.reduce(0) { $0 + $1 * $1 } / Float(max(pcm.count, 1)))
let gain = min(0.84 / max(peak, 1e-6), 4.0)
print(String(format: "звук: пик %.1f дБ, средний %.1f дБ, прибавка %.1f дБ", 20 * log10(peak), 20 * log10(rms), 20 * log10(gain)))
let total = pcm.count / channels, up = rate / 4, down = rate * 6 / 10
for i in 0..<total { let k = gain * min(1, Float(i) / Float(up)) * min(1, Float(total - i) / Float(down)); for c in 0..<channels { pcm[i * channels + c] *= k } }

func picture(_ r: Range<Int>) -> CGImage {
    CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithData(data.subdata(in: r) as CFData, nil)!, 0, nil)!
}
let probe = picture(frames[first]), w = probe.width, h = probe.height
let out = URL(fileURLWithPath: args[2]); try? FileManager.default.removeItem(at: out)
let writer = try! AVAssetWriter(outputURL: out, fileType: .mp4)
writer.shouldOptimizeForNetworkUse = true
let video = AVAssetWriterInput(mediaType: .video, outputSettings: [
    AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: w, AVVideoHeightKey: h,
    AVVideoColorPropertiesKey: [AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2, AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2, AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2],
    AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: mbit * 1_000_000, AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel, AVVideoExpectedSourceFrameRateKey: 60, AVVideoMaxKeyFrameIntervalKey: 60]])
let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: video, sourcePixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: w, kCVPixelBufferHeightKey as String: h])
let audio = AVAssetWriterInput(mediaType: .audio, outputSettings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: rate, AVNumberOfChannelsKey: channels, AVEncoderBitRateKey: 256_000])
writer.add(video); writer.add(audio)
guard writer.startWriting() else { fatalError("\(writer.error!)") }
writer.startSession(atSourceTime: .zero)

var fmt: CMAudioFormatDescription?
var asbd = AudioStreamBasicDescription(mSampleRate: Double(rate), mFormatID: kAudioFormatLinearPCM, mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked, mBytesPerPacket: UInt32(4 * channels), mFramesPerPacket: 1, mBytesPerFrame: UInt32(4 * channels), mChannelsPerFrame: UInt32(channels), mBitsPerChannel: 32, mReserved: 0)
CMAudioFormatDescriptionCreate(allocator: nil, asbd: &asbd, layoutSize: 0, layout: nil, magicCookieSize: 0, magicCookie: nil, extensions: nil, formatDescriptionOut: &fmt)
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let group = DispatchGroup()
group.enter()
var n = 0
video.requestMediaDataWhenReady(on: DispatchQueue(label: "v")) {
    while video.isReadyForMoreMediaData {
        if n >= last - first { video.markAsFinished(); group.leave(); return }
        autoreleasepool {
            var pb: CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &pb)
            CVPixelBufferLockBaseAddress(pb!, [])
            let c = CGContext(data: CVPixelBufferGetBaseAddress(pb!), width: w, height: h, bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(pb!), space: space, bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
            // Кадры пишутся как есть, без пересчёта цвета: в записи уже то, что видно на экране.
            c.draw(picture(frames[first + n]).copy(colorSpace: space)!, in: CGRect(x: 0, y: 0, width: w, height: h))
            CVPixelBufferUnlockBaseAddress(pb!, [])
            adaptor.append(pb!, withPresentationTime: CMTime(value: CMTimeValue(n), timescale: 60))
        }
        n += 1
    }
}
group.enter()
var at = 0
audio.requestMediaDataWhenReady(on: DispatchQueue(label: "a")) {
    while audio.isReadyForMoreMediaData {
        if at >= total { audio.markAsFinished(); group.leave(); return }
        let m = min(4096, total - at)
        var block: CMBlockBuffer?, buf: CMSampleBuffer?
        CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: m * channels * 4, blockAllocator: nil, customBlockSource: nil, offsetToData: 0, dataLength: m * channels * 4, flags: 0, blockBufferOut: &block)
        pcm.withUnsafeBytes { p in _ = CMBlockBufferReplaceDataBytes(with: p.baseAddress! + at * channels * 4, blockBuffer: block!, offsetIntoDestination: 0, dataLength: m * channels * 4) }
        CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator: nil, dataBuffer: block!, formatDescription: fmt!, sampleCount: m, presentationTimeStamp: CMTime(value: CMTimeValue(at), timescale: CMTimeScale(rate)), packetDescriptions: nil, sampleBufferOut: &buf)
        audio.append(buf!)
        at += m
    }
}
group.wait()
let done = DispatchSemaphore(value: 0)
writer.finishWriting { done.signal() }
done.wait()
print(writer.status == .completed ? "готово: \(w)x\(h), \(last - first) кадров, \(String(format: "%.1f", Double(last - first) / 60)) с" : "ОШИБКА \(String(describing: writer.error))")
