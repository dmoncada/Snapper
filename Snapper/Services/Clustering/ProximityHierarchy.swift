import Foundation

nonisolated struct ProximityHierarchy: Sendable {
  struct Node: Sendable {
    let point: ClusterPoint
    let leaves: [Int]
  }

  private struct Cell: Hashable {
    let column: Int
    let row: Int
  }

  static let levels = -8 ... 40
  let nodes: [Node]
  private let bands: [[Int]]

  subscript(level: Int) -> [Int] {
    bands[level - Self.levels.lowerBound]
  }

  @concurrent
  static func build(
    points: [ClusterPoint],
    radius: Double,
  ) async throws -> Self {
    var nodes = points.enumerated().map { Node(point: $0.element, leaves: [$0.offset]) }
    var current = Array(nodes.indices)
    var bands: [[Int]] = []

    for level in levels {
      try Task.checkCancellation()

      if current.count > 1 {
        let reach = radius * pow(2, Double(level) / 2)
        current = try group(current, radius: reach, nodes: &nodes)
      }

      bands.append(current)
    }

    return Self(
      nodes: nodes,
      bands: bands,
    )
  }

  private static func group(
    _ current: [Int],
    radius: Double,
    nodes: inout [Node],
  ) throws -> [Int] {
    let columns = max(1, Int(ClusterPoint.worldWidth / radius))
    let cellWidth = ClusterPoint.worldWidth / Double(columns)
    let cellHeight = radius

    let cells = current.map { index in
      Cell(
        column: min(columns - 1, Int(nodes[index].point.x / cellWidth)),
        row: Int(floor(nodes[index].point.y / cellHeight)),
      )
    }

    var buckets: [Cell: [Int]] = [:]

    for (index, cell) in cells.enumerated() {
      buckets[cell, default: []].append(index)
    }

    var claimed = Array(repeating: false, count: current.count)
    var result: [Int] = []

    let squaredRadius = radius * radius

    for seed in current.indices {
      if seed.isMultiple(of: 256) {
        try Task.checkCancellation()
      }

      guard !claimed[seed] else {
        continue
      }

      claimed[seed] = true

      let seedIndex = current[seed]
      let origin = nodes[seedIndex].point
      let cell = cells[seed]
      var group = [seedIndex]

      for columnOffset in -1 ... 1 {
        let column = (cell.column + columnOffset + columns) % columns

        for rowOffset in -1 ... 1 {
          let neighbor = Cell(
            column: column,
            row: cell.row + rowOffset,
          )

          for candidate in buckets[neighbor] ?? [] where claimed[candidate] == false {
            let index = current[candidate]
            let point = nodes[index].point

            let dx = ClusterPoint.horizontalDelta(
              from: origin.x,
              to: point.x,
            )

            let dy = point.y - origin.y

            if dx * dx + dy * dy <= squaredRadius {
              claimed[candidate] = true
              group.append(index)
            }
          }
        }
      }

      guard group.count > 1 else {
        result.append(seedIndex)
        continue
      }

      var leaves: [Int] = []
      var weightedX = 0.0
      var weightedY = 0.0

      for index in group {
        let child = nodes[index]
        let weight = Double(child.leaves.count)

        leaves.append(contentsOf: child.leaves)

        weightedX +=
          ClusterPoint.horizontalDelta(
            from: origin.x,
            to: child.point.x,
          ) * weight

        weightedY += child.point.y * weight
      }

      let count = Double(leaves.count)

      result.append(nodes.count)

      nodes.append(
        Node(
          point: ClusterPoint(
            x: origin.x + weightedX / count,
            y: weightedY / count,
          ),
          leaves: leaves,
        )
      )
    }

    return result
  }
}
