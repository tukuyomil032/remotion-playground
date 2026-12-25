import AVFoundation
import ScreenCaptureKit

/// Films one window at 60 fps with ScreenCaptureKit, without the pointer.
/// The movie starts at the host time given to `mark`.
final class Recorder: NSObject, SCStreamOutput {
    private let url: URL
    private let queue = DispatchQueue(label: "stage.recorder")
    private var stream: SCStream?
    private var writer: AVAssetWriter!
    private var input: AVAssetWriterInput!
    private var startTime: CMTime?
    private var lastBefore: CMSampleBuffer?
    private var times: [Double] = []

    init(url: URL) { self.url = url }

    func start(windowID: CGWindowID) async throws {
        try? FileManager.default.removeItem(at: url)
        let content = try await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: true)
        guard let window = content.windows.first(where: { $0.windowID == windowID }) else {
            throw CocoaError(.fileNoSuchFile)
        }
        let filter = SCContentFilter(desktopIndependentWindow: window)
        let configuration = SCStreamConfiguration()
        configuration.width = Int(window.frame.width * CGFloat(filter.pointPixelScale))
        configuration.height = Int(window.frame.height * CGFloat(filter.pointPixelScale))
        configuration.minimumFrameInterval = CMTime(value: 1, timescale: 60)
        configuration.queueDepth = 8
        configuration.showsCursor = false
        configuration.ignoreShadowsSingleWindow = true
        configuration.pixelFormat = kCVPixelFormatType_32BGRA
        configuration.colorSpaceName = CGColorSpace.sRGB

        writer = try AVAssetWriter(url: url, fileType: .mov)
        input = AVAssetWriterInput(
            mediaType: .video,
            outputSettings: [
                AVVideoCodecKey: AVVideoCodecType.hevc,
                AVVideoWidthKey: configuration.width, AVVideoHeightKey: configuration.height,
                AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 120_000_000],
            ])
        input.expectsMediaDataInRealTime = true
        writer.add(input)
        writer.startWriting()

        let stream = SCStream(filter: filter, configuration: configuration, delegate: nil)
        try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: queue)
        try await stream.startCapture()
        self.stream = stream
    }

    func mark(_ hostTime: CMTime) {
        queue.sync {
            writer.startSession(atSourceTime: hostTime)
            startTime = hostTime
            // The still picture before the first change.
            if let lastBefore, let first = try? CMSampleBuffer(
                copying: lastBefore,
                withNewTiming: [CMSampleTimingInfo(duration: .invalid, presentationTimeStamp: hostTime, decodeTimeStamp: .invalid)])
            {
                input.append(first)
            }
        }
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer buffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard
            let info = (CMSampleBufferGetSampleAttachmentsArray(buffer, createIfNecessary: false)
                as? [[SCStreamFrameInfo: Any]])?.first,
            (info[.status] as? Int) == SCFrameStatus.complete.rawValue
        else { return }
        guard let startTime else { lastBefore = buffer; return }
        guard buffer.presentationTimeStamp > startTime else { return }
        if input.isReadyForMoreMediaData, input.append(buffer) {
            times.append((buffer.presentationTimeStamp - startTime).seconds)
        }
    }

    /// Ends the movie and reports the frames and the gaps between them.
    func finish(seconds: Double) async throws -> String {
        try await stream?.stopCapture()
        queue.sync {
            input.markAsFinished()
            writer.endSession(atSourceTime: startTime! + CMTime(seconds: seconds, preferredTimescale: 600))
        }
        await writer.finishWriting()
        let gaps = zip(times.dropFirst(), times).map { $0 - $1 }
        let late = gaps.filter { $0 > 1.5 / 60 }
        return String(
            format: "%@ frames=%d of %.0f late gaps=%d longest=%.0fms status=%d", url.lastPathComponent, times.count,
            seconds * 60, late.count, (gaps.max() ?? 0) * 1000, writer.status.rawValue)
    }
}
