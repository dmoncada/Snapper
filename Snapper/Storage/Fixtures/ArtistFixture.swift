import Foundation

struct ArtistFixture: Codable {
  var discogsId: Int
  var name: String
  var altName: String?
  var thumbnailUrl: URL?

  init(artist: Artist) {
    discogsId = artist.discogsId
    name = artist.name
    altName = artist.altName
    thumbnailUrl = artist.thumbnailUrl
  }

  func makeModel() -> Artist {
    .init(
      discogsId: discogsId,
      name: name,
      altName: altName,
      thumbnailUrl: thumbnailUrl,
    )
  }
}
