struct AlbumSearchCandidate: Identifiable, Equatable {
  let response: AlbumSearchResultDto
  let barcode: String?

  var id: Int { response.id }
}
