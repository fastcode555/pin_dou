import Flutter
import UIKit
import Vision

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let registrar = registrar(forPlugin: "PindouSegmenter") {
      SubjectSegmenter.register(with: registrar.messenger())
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

/// Platform side of the `pindou/segmenter` channel on iOS: Vision's foreground
/// instance mask, iOS 17 and later. Work runs off the main thread; replies on it.
enum SubjectSegmenter {
  private static let queue = DispatchQueue(label: "pindou.segmenter", qos: .userInitiated)

  static func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "pindou/segmenter", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "available":
        if #available(iOS 17.0, *) { result(true) } else { result(false) }
      case "mask":
        guard #available(iOS 17.0, *) else {
          result(FlutterError(code: "unavailable", message: "needs iOS 17", details: nil))
          return
        }
        guard let args = call.arguments as? [String: Any],
              let width = args["width"] as? Int, let height = args["height"] as? Int,
              let rgba = args["rgba"] as? FlutterStandardTypedData,
              width > 0, height > 0, rgba.data.count == width * height * 4
        else {
          result(FlutterError(code: "bad_args", message: "width, height and rgba do not match", details: nil))
          return
        }
        queue.async {
          let reply: Any?
          do {
            reply = try foregroundMask(rgba.data, width: width, height: height)
          } catch {
            reply = FlutterError(code: "segment_failed", message: error.localizedDescription, details: nil)
          }
          DispatchQueue.main.async { result(reply) }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// The subjects' mask at the image's size, one byte per pixel, or nil when
  /// Vision finds no subject. Transparent pixels are seen on white.
  @available(iOS 17.0, *)
  private static func foregroundMask(_ rgba: Data, width: Int, height: Int) throws -> [String: Any]? {
    let rgb = CGColorSpace(name: CGColorSpace.sRGB)!
    guard let provider = CGDataProvider(data: rgba as CFData),
          let straight = CGImage(
            width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
            space: rgb, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.last.rawValue),
            provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent),
          let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: rgb, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
    else { throw SegmenterError.badImage }
    let rect = CGRect(x: 0, y: 0, width: width, height: height)
    context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    context.fill(rect)
    context.draw(straight, in: rect)
    guard let image = context.makeImage() else { throw SegmenterError.badImage }

    let request = VNGenerateForegroundInstanceMaskRequest()
    let handler = VNImageRequestHandler(cgImage: image, options: [:])
    try handler.perform([request])
    guard let observation = request.results?.first, !observation.allInstances.isEmpty else { return nil }
    let buffer = try observation.generateScaledMaskForImage(forInstances: observation.allInstances, from: handler)

    CVPixelBufferLockBaseAddress(buffer, .readOnly)
    defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
    guard CVPixelBufferGetPixelFormatType(buffer) == kCVPixelFormatType_OneComponent32Float,
          let base = CVPixelBufferGetBaseAddress(buffer)
    else { throw SegmenterError.unexpectedMask }
    let w = CVPixelBufferGetWidth(buffer), h = CVPixelBufferGetHeight(buffer)
    let rowBytes = CVPixelBufferGetBytesPerRow(buffer)
    var mask = [UInt8](repeating: 0, count: w * h)
    for y in 0..<h {
      let row = base.advanced(by: y * rowBytes).assumingMemoryBound(to: Float32.self)
      for x in 0..<w {
        mask[y * w + x] = UInt8(max(0, min(255, (row[x] * 255).rounded())))
      }
    }
    return ["width": w, "height": h, "mask": FlutterStandardTypedData(bytes: Data(mask))]
  }

  enum SegmenterError: Error {
    case badImage
    case unexpectedMask
  }
}
