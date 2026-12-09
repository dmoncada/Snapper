import Foundation

enum HistoryAlbumImageLoader {
  @concurrent
  static func load(from url: URL?, tilePixels: Int) async -> Data? {
    guard let url else { return nil }

    let request = URLRequest(url: url)

    do {
      let (data, response) = try await URLSession.shared.data(for: request)
      try Task.checkCancellation()

      guard
        let response = response as? HTTPURLResponse,
        200 ..< 300 ~= response.statusCode
      else { return nil }

      return try data.downsampled(forSquareTile: tilePixels)
    } catch {
      return nil
    }
  }
}
