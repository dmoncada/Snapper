import CoreGraphics

struct HistoryGridLayout {
  let columns: Int
  let side: CGFloat

  init(size: CGSize, albumCount: Int) {
    columns = albumCount <= 4 ? 2 : 3
    side = max(size.width, size.height) * CGFloat(2).squareRoot()
  }

  var tileSide: CGFloat {
    side / CGFloat(columns)
  }

  func tilePixels(displayScale: CGFloat) -> Int {
    max(1, Int((tileSide * displayScale).rounded(.up)))
  }
}
