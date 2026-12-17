import CoreImage
import Flutter
import UIKit
import WebRTC
import flutter_webrtc

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let controller = window?.rootViewController as? FlutterViewController {
      LiveCameraFilters.register(with: controller.binaryMessenger)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

private enum LiveCameraFilter: String {
  case normal, beauty, bright, warm, cool, monochrome
}

private enum LiveCameraFilters {
  static func register(with messenger: FlutterBinaryMessenger) {
    let processors = NSMapTable<LocalVideoTrack, LiveCameraFilterProcessor>.weakToStrongObjects()
    let channel = FlutterMethodChannel(
      name: "devdrez.jota_store/live_camera_filter",
      binaryMessenger: messenger
    )
    channel.setMethodCallHandler { call, result in
      guard call.method == "setFilter" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard
        let arguments = call.arguments as? [String: String],
        let id = arguments["trackId"],
        let name = arguments["filter"],
        let filter = LiveCameraFilter(rawValue: name),
        let track = FlutterWebRTCPlugin.sharedSingleton()?.localTracks?[id] as? LocalVideoTrack
      else {
        result(false)
        return
      }
      if let processor = processors.object(forKey: track) {
        processor.setFilter(filter)
      } else {
        let processor = LiveCameraFilterProcessor(filter)
        track.addProcessing(processor)
        processors.setObject(processor, forKey: track)
      }
      result(true)
    }
  }
}

private final class LiveCameraFilterProcessor: NSObject, ExternalVideoProcessingDelegate {
  private let lock = NSLock()
  private var filter: LiveCameraFilter
  private lazy var context = CIContext(options: [.cacheIntermediates: false])
  private let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)
  private var pool: CVPixelBufferPool?
  private var poolWidth = 0
  private var poolHeight = 0

  init(_ filter: LiveCameraFilter) {
    self.filter = filter
    super.init()
  }

  func setFilter(_ filter: LiveCameraFilter) {
    lock.lock()
    self.filter = filter
    lock.unlock()
  }

  func onFrame(_ inputFrame: RTCVideoFrame) -> RTCVideoFrame {
    // WebRTC follows UIDevice even when Flutter locks the interface. Keep
    // portrait-up metadata without rotating or resampling the camera buffer.
    let degrees = inputFrame.buffer.width > inputFrame.buffer.height ? 90 : 0
    let rotation = RTCVideoRotation(rawValue: degrees) ?? inputFrame.rotation
    let frame = inputFrame.rotation == rotation ? inputFrame : RTCVideoFrame(
      buffer: inputFrame.buffer, rotation: rotation, timeStampNs: inputFrame.timeStampNs
    )
    lock.lock()
    let effect = filter
    lock.unlock()
    guard effect != .normal, let source = frame.buffer as? RTCCVPixelBuffer else { return frame }

    let input = CIImage(cvPixelBuffer: source.pixelBuffer)
    let width = CVPixelBufferGetWidth(source.pixelBuffer)
    let height = CVPixelBufferGetHeight(source.pixelBuffer)
    guard let output = makeOutput(width: width, height: height) else { return frame }
    context.render(apply(effect, to: input), to: output, bounds: input.extent, colorSpace: colorSpace)

    let buffer = RTCCVPixelBuffer(
      pixelBuffer: output,
      adaptedWidth: source.width,
      adaptedHeight: source.height,
      cropWidth: source.cropWidth,
      cropHeight: source.cropHeight,
      cropX: source.cropX,
      cropY: source.cropY
    )
    return RTCVideoFrame(buffer: buffer, rotation: frame.rotation, timeStampNs: frame.timeStampNs)
  }

  private func apply(_ effect: LiveCameraFilter, to input: CIImage) -> CIImage {
    switch effect {
    case .normal:
      return input
    case .beauty:
      return input
        .applyingFilter("CINoiseReduction", parameters: ["inputNoiseLevel": 0.025, "inputSharpness": 0.35])
        .applyingFilter("CIColorControls", parameters: [kCIInputBrightnessKey: 0.035])
    case .bright:
      return input.applyingFilter("CIExposureAdjust", parameters: [kCIInputEVKey: 0.35])
    case .warm, .cool:
      let bias = effect == .warm
        ? CIVector(x: 0.04, y: 0.008, z: -0.035, w: 0)
        : CIVector(x: -0.03, y: 0, z: 0.05, w: 0)
      return input.applyingFilter("CIColorMatrix", parameters: ["inputBiasVector": bias])
    case .monochrome:
      return input.applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 0])
    }
  }

  private func makeOutput(width: Int, height: Int) -> CVPixelBuffer? {
    if pool == nil || poolWidth != width || poolHeight != height {
      let attributes: [String: Any] = [
        kCVPixelBufferWidthKey as String: width,
        kCVPixelBufferHeightKey as String: height,
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        kCVPixelBufferIOSurfacePropertiesKey as String: [:] as [String: Any],
        kCVPixelBufferMetalCompatibilityKey as String: true,
      ]
      pool = nil
      CVPixelBufferPoolCreate(kCFAllocatorDefault, nil, attributes as CFDictionary, &pool)
      poolWidth = width
      poolHeight = height
    }
    guard let pool = pool else { return nil }
    let limits = [kCVPixelBufferPoolAllocationThresholdKey as String: 6] as CFDictionary
    var output: CVPixelBuffer?
    CVPixelBufferPoolCreatePixelBufferWithAuxAttributes(kCFAllocatorDefault, pool, limits, &output)
    return output
  }
}
