import AppKit
import AVFoundation
import ScreenCaptureKit

/// Films one window and the windows attached to it, popovers included, at 60 fps.
/// Filming an area of the screen instead dropped half the frames.
final class FilmRecorder: NSObject, SCStreamOutput, @unchecked Sendable {
    private let url: URL
    private let queue = DispatchQueue(label: "film.recorder")
    private var stream: SCStream?
    private var writer: AVAssetWriter!
    private var input: AVAssetWriterInput!
    private var startTime: CMTime?
    private var lastBefore: CMSampleBuffer?
    private var times: [Double] = []
    /// Pictures that arrived but the encoder had no room for.
    private var refused = 0

    init(url: URL) { self.url = url }

    @MainActor
    func start(windowID: CGWindowID) async throws {
        try? FileManager.default.removeItem(at: url)
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
        guard let window = content.windows.first(where: { $0.windowID == windowID }) else {
            throw CocoaError(.fileNoSuchFile)
        }
        let filter = SCContentFilter(desktopIndependentWindow: window)
        let scale = Double(ProcessInfo.processInfo.environment["FILM_SCALE"] ?? "") ?? 1.6  // 2304 pixels wide: room for the camera to push in
        let configuration = SCStreamConfiguration()
        configuration.includeChildWindows = true
        configuration.ignoreShadowsSingleWindow = false
        configuration.width = Int(window.frame.width * scale)
        configuration.height = Int(window.frame.height * scale)
        configuration.minimumFrameInterval = CMTime(
            value: 1, timescale: Int32(ProcessInfo.processInfo.environment["FILM_RATE"] ?? "") ?? 60)
        configuration.queueDepth = 8
        configuration.showsCursor = false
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
            let timing = CMSampleTimingInfo(
                duration: .invalid, presentationTimeStamp: hostTime, decodeTimeStamp: .invalid)
            if let lastBefore, let first = try? CMSampleBuffer(copying: lastBefore, withNewTiming: [timing]) {
                input.append(first)
            }
        }
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer buffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard
            let info =
                (CMSampleBufferGetSampleAttachmentsArray(buffer, createIfNecessary: false)
                    as? [[SCStreamFrameInfo: Any]])?.first,
            (info[.status] as? Int) == SCFrameStatus.complete.rawValue
        else { return }
        guard let startTime else {
            lastBefore = buffer
            return
        }
        guard buffer.presentationTimeStamp > startTime else { return }
        if input.isReadyForMoreMediaData, input.append(buffer) {
            times.append((buffer.presentationTimeStamp - startTime).seconds)
        } else {
            refused += 1
        }
    }

    /// Ends the movie and reports the frames and the gaps between them.
    @MainActor
    func finish(seconds: Double) async throws -> String {
        try await stream?.stopCapture()
        queue.sync {
            input.markAsFinished()
            writer.endSession(atSourceTime: startTime! + CMTime(seconds: seconds, preferredTimescale: 600))
        }
        await writer.finishWriting()
        let gaps = zip(times.dropFirst(), times).map { $0 - $1 }
        return String(
            format: "%@ frames=%d of %.0f late gaps=%d longest=%.0fms refused=%d status=%d", url.lastPathComponent, times.count,
            seconds * 60, gaps.filter { $0 > 1.5 / 60 }.count, (gaps.max() ?? 0) * 1000, refused, writer.status.rawValue)
    }
}
