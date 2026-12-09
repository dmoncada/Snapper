import Foundation
import ImageIO
import UniformTypeIdentifiers

extension Data {
  /// Creates a thumbnail for an aspect-fill square tile, encoded as JPEG or PNG when it has alpha.
  nonisolated func downsampled(
    forSquareTile pixelSize: Int
  ) throws(ImageDownsamplingError) -> Data {
    guard pixelSize > 0 else {
      throw .invalidTileSize
    }

    let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary

    guard
      let source = CGImageSourceCreateWithData(self as CFData, sourceOptions),
      let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
      let width = properties[kCGImagePropertyPixelWidth] as? Int,
      let height = properties[kCGImagePropertyPixelHeight] as? Int,
      Swift.min(width, height) > 0
    else {
      throw .invalidImage
    }

    let shortEdge = Swift.min(width, height)
    let longEdge = Swift.max(width, height)
    let tileSide = Double(pixelSize)
    let fillScale = Swift.min(1, tileSide / Double(shortEdge))

    // Bound the decoded size of very wide or tall covers.
    let maxPixelSize = Swift.min(Double(longEdge) * fillScale, tileSide * 2).rounded(.up)

    guard let thumbnailLimit = Int(exactly: maxPixelSize) else {
      throw .invalidTileSize
    }

    let options: [CFString: Any] = [
      kCGImageSourceThumbnailMaxPixelSize: thumbnailLimit,
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
    ]

    guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    else {
      throw .invalidImage
    }

    let format: UTType =
      switch thumbnail.alphaInfo {
      case .none, .noneSkipFirst, .noneSkipLast:
        .jpeg
      default:
        .png
      }

    let output = NSMutableData()
    let identifier = format.identifier

    guard
      let destination = CGImageDestinationCreateWithData(output, identifier as CFString, 1, nil)
    else {
      throw .encodingFailed
    }

    let encodingOptions =
      format == .jpeg
      ? [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary
      : nil

    CGImageDestinationAddImage(destination, thumbnail, encodingOptions)

    guard CGImageDestinationFinalize(destination) else {
      throw .encodingFailed
    }

    return output as Data
  }

  enum ImageDownsamplingError: Error {
    case invalidTileSize
    case invalidImage
    case encodingFailed
  }
}
