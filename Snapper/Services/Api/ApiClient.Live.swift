import Alamofire
import Foundation

nonisolated struct AlamofireApiClient: ApiClient {
  private let baseUrl: URL
  private let session: Session
  private let decoder: JSONDecoder

  init(baseUrl: URL = .apiBaseUrl) {
    self.baseUrl = baseUrl

    self.decoder = Self.makeDecoder()

    let retryPolicy = Alamofire.RetryPolicy(
      retryLimit: 3,
      exponentialBackoffBase: 2,
      exponentialBackoffScale: 0.5,
      retryableHTTPMethods: [.get],
      retryableHTTPStatusCodes: [408, 429, 500, 502, 503, 504],
      retryableURLErrorCodes: [
        .timedOut,
        .cannotFindHost,
        .cannotConnectToHost,
        .networkConnectionLost,
        .dnsLookupFailed,
        .notConnectedToInternet,
      ],
    )

    let retryAfter = Alamofire.Retrier { request, _, _, completion in
      guard
        request.request?.httpMethod == "GET",
        request.retryCount < 3,
        let response = request.response,
        [408, 429, 500, 502, 503, 504].contains(response.statusCode),
        let header = response.value(forHTTPHeaderField: "Retry-After"),
        let seconds = Int(header.trimmingCharacters(in: .whitespacesAndNewlines)),
        seconds >= 0
      else {
        completion(.doNotRetry)
        return
      }

      completion(.retryWithDelay(TimeInterval(seconds)))
    }

    session = Self.makeSession(
      timeout: 15,
      interceptor: Alamofire.Interceptor(
        retriers: [
          retryAfter,
          retryPolicy,
        ]
      ),
    )
  }

  func health() async throws {
    _ =
      try await session.request(
        baseUrl.appending(path: "health"),
        headers: [
          .accept("application/json"),
          .contentType("application/json"),
        ],
      )
      .validate(statusCode: 200 ..< 300)
      .serializingData(emptyResponseCodes: Set(200 ..< 300))
      .value
  }

  func searchAlbums(
    term: String? = nil,
    barcode: String? = nil,
    limit: Int = 10,
  ) async throws -> [AlbumSearchResultDto] {
    assert(term != nil || barcode != nil, "Term and barcode cannot both be nil.")

    var parameters = ["limit": String(limit)]

    if let term { parameters["term"] = term }
    if let barcode { parameters["barcode"] = barcode }

    let albums =
      try await session.request(
        baseUrl.appending(path: "search"),
        parameters: parameters,
        encoder: URLEncodedFormParameterEncoder.default,
        headers: [
          .accept("application/json"),
          .contentType("application/json"),
        ],
      )
      .validate(statusCode: 200 ..< 300)
      .serializingDecodable([AlbumSearchResultDto].self, decoder: decoder)
      .value

    return albums
  }

  func fetchAlbum(id: Int) async throws -> AlbumDetailResponseDto {
    try await session.request(
      baseUrl.appending(path: "albums/\(id)"),
      headers: [.accept("application/json")],
    )
    .validate(statusCode: 200 ..< 300)
    .serializingDecodable(AlbumDetailResponseDto.self, decoder: decoder)
    .value
  }

  func fetchAlbumTracks(id: Int) async throws -> AlbumTracksResponseDto {
    try await session.request(
      baseUrl.appending(path: "albums/\(id)/tracks"),
      headers: [.accept("application/json")],
    )
    .validate(statusCode: 200 ..< 300)
    .serializingDecodable(AlbumTracksResponseDto.self, decoder: decoder)
    .value
  }

  func fetchAlbumSummary(id: Int) async throws -> WikipediaResponseDto {
    try await fetchWikipediaSummary(path: "albums/\(id)/wiki")
  }

  func fetchArtistSummary(id: Int) async throws -> WikipediaResponseDto {
    try await fetchWikipediaSummary(path: "artists/\(id)/wiki")
  }

  private func fetchWikipediaSummary(path: String) async throws -> WikipediaResponseDto {
    try await session.request(
      baseUrl.appending(path: path),
      headers: [.accept("application/json")],
    )
    .validate(statusCode: 200 ..< 300)
    .serializingDecodable(WikipediaResponseDto.self, decoder: decoder)
    .value
  }

  private static func makeDecoder() -> JSONDecoder {
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    return decoder
  }

  private static func makeSession(
    timeout: TimeInterval,
    interceptor: (any RequestInterceptor)? = nil,
  ) -> Session {
    let configuration = URLSessionConfiguration.default

    configuration.urlCache = URLCache(
      memoryCapacity: 20 * StorageUnit.mb,
      diskCapacity: 100 * StorageUnit.mb,
    )

    configuration.requestCachePolicy = .useProtocolCachePolicy
    configuration.timeoutIntervalForRequest = timeout
    configuration.timeoutIntervalForResource = timeout * 2
    configuration.waitsForConnectivity = true

    return Session(
      configuration: configuration,
      interceptor: interceptor,
    )
  }
}

extension ApiClient where Self == AlamofireApiClient {
  static var live: Self { Self() }

  static func live(_ baseUrl: URL) -> Self {
    Self(baseUrl: baseUrl)
  }
}

#if DEBUG
import Playgrounds

#Playground("Search albums API") {
  let client: ApiClient = .live

  _ = try await client.searchAlbums(
    term: nil,
    barcode: "843563174807",
    limit: 10,
  )
}
#Playground("Fetch detail API") {
  let client: ApiClient = .live

  _ = try await client.fetchAlbum(
    id: 13_691_819
  )
}
#Playground("Fetch tracks API") {
  let client: ApiClient = .live

  _ = try await client.fetchAlbumTracks(
    id: 13_691_819
  )
}
#endif
