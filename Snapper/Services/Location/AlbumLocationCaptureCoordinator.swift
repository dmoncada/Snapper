import CoreLocation
import Logging
import Observation
import SwiftData

@MainActor
@Observable
final class AlbumLocationCaptureCoordinator {
  private let logger: Logger
  private let locator: LocationProviding
  private let storeLocator: RecordStoreLocating

  private var captureTask: Task<Void, Never>?
  private var needsCapturePass = false

  private var isLinking = false
  private var needsLinkPass = false

  init(
    logger: Logger = .current,
    locator: LocationProviding = .null,
    storeLocator: RecordStoreLocating = .null,
  ) {
    self.logger = logger
    self.locator = locator
    self.storeLocator = storeLocator
  }

  private let pending: String = AlbumLocationStatus.pending.rawValue

  @discardableResult
  func resumePending(in context: ModelContext) -> Task<Void, Never> {
    resumeStoreLookup(in: context)
    needsCapturePass = true

    if let captureTask { return captureTask }

    let task = Task {
      repeat {
        needsCapturePass = false

        do {
          let descriptor = FetchDescriptor<Snap>(
            predicate: #Predicate { $0.locationStatusRaw == pending },
            sortBy: [SortDescriptor(\.capturedAt)],
          )

          let ids = try context.fetch(descriptor).map(\.id)

          for id in ids {
            await captureLocation(for: id, in: context)
          }
        } catch {
          logger.error("Unable to read pending location captures: \(error.localizedDescription)")
        }
      } while needsCapturePass

      captureTask = nil
    }

    captureTask = task

    return task
  }

  private func captureLocation(
    for id: UUID,
    in context: ModelContext,
  ) async {
    guard
      let snap = context.fetchSnap(id: id),
      snap.locationStatus == .pending
    else { return }

    let capturedAt = snap.capturedAt
    let freshnessWindow: TimeInterval = 120
    let requestStartedAt = Date.now

    guard requestStartedAt.timeIntervalSince(capturedAt) < freshnessWindow else {
      saveCapture(.unavailable, fix: nil, for: id, in: context)
      return
    }

    do {
      let location = try await locator.getLocation()
      let requestFinishedAt = Date.now

      if location.isValid(at: capturedAt, within: freshnessWindow) {
        saveCapture(.captured, fix: location, for: id, in: context)
      } else {
        saveCapture(.unavailable, fix: nil, for: id, in: context)
      }

      shareCapture(
        location,
        requestedFrom: requestStartedAt,
        through: requestFinishedAt,
        excluding: id,
        in: context,
      )
    } catch LocationError.permissionDenied, LocationError.permissionRestricted {
      saveCapture(.denied, fix: nil, for: id, in: context)
    } catch is CancellationError {
      return  // No-op.
    } catch {
      logger.error("Location request failed: \(error.localizedDescription)")
      saveCapture(.unavailable, fix: nil, for: id, in: context)
    }
  }

  private func shareCapture(
    _ location: CLLocation,
    requestedFrom requestStartedAt: Date,
    through requestFinishedAt: Date,
    excluding originalId: UUID,
    in context: ModelContext,
  ) {
    let sharingWindow: TimeInterval = 10

    let earliestCapture = max(
      requestStartedAt,
      location.timestamp.subtracting(.seconds(sharingWindow)),
    )

    let latestCapture = min(
      requestFinishedAt,
      location.timestamp.adding(.seconds(sharingWindow)),
    )

    guard earliestCapture <= latestCapture else { return }

    let descriptor = FetchDescriptor<Snap>(
      predicate: #Predicate {
        true
          && $0.locationStatusRaw == pending
          && $0.capturedAt >= earliestCapture
          && $0.capturedAt <= latestCapture
          && $0.id != originalId
      }
    )

    do {
      for snap in try context.fetch(descriptor) {
        if location.isValid(at: snap.capturedAt, within: sharingWindow) {
          saveCapture(.captured, fix: location, for: snap.id, in: context)
        }
      }
    } catch {
      logger.error("Unable to read pending snaps for sharing: \(error.localizedDescription)")
    }
  }

  private func saveCapture(
    _ outcome: AlbumLocationStatus,
    fix: CLLocation?,
    for id: UUID,
    in context: ModelContext,
  ) {
    guard
      let current = context.fetchSnap(id: id),
      current.locationStatus == .pending
    else { return }

    let prevStatus = current.locationStatusRaw
    let prevLatitude = current.latitude
    let prevLongitude = current.longitude
    let prevAccuracy = current.locationAccuracy
    let prevAutoStoreLookup = current.autoStoreLookupPending

    current.locationStatus = outcome
    current.latitude = fix?.coordinate.latitude
    current.longitude = fix?.coordinate.longitude
    current.locationAccuracy = fix?.horizontalAccuracy

    if fix == nil {
      current.autoStoreLookupPending = false
    }

    do {
      try context.save()
    } catch {
      current.locationStatusRaw = prevStatus
      current.latitude = prevLatitude
      current.longitude = prevLongitude
      current.locationAccuracy = prevAccuracy
      current.autoStoreLookupPending = prevAutoStoreLookup
      logger.error("Could not save location for snap \(id): \(error.localizedDescription)")
      return
    }

    if current.autoStoreLookupPending {
      resumeStoreLookup(in: context)
    }
  }

  private func resumeStoreLookup(in context: ModelContext) {
    needsLinkPass = true

    if isLinking { return }
    isLinking = true

    Task {
      repeat {
        needsLinkPass = false

        do {
          let captured = AlbumLocationStatus.captured.rawValue

          let descriptor = FetchDescriptor<Snap>(
            predicate: #Predicate { $0.autoStoreLookupPending && $0.locationStatusRaw == captured },
            sortBy: [SortDescriptor(\.capturedAt)],
          )

          let ids = try context.fetch(descriptor).map(\.id)

          for id in ids {
            do {
              try await linkStore(for: id, in: context)
            } catch {
              logger.error("Automatic store lookup failed: \(error.localizedDescription)")
            }
          }
        } catch {
          logger.error("Unable to read pending store lookups: \(error.localizedDescription)")
        }
      } while needsLinkPass

      isLinking = false
    }
  }

  private func linkStore(
    for id: UUID,
    in context: ModelContext,
  ) async throws {
    guard
      let snap = context.fetchSnap(id: id),
      snap.autoStoreLookupPending,
      let location = snap.location
    else { return }

    let accuracy = snap.locationAccuracy

    let stores = try await storeLocator.locate(
      near: location,
      within: RecordStoreLinkPolicy.searchRadius,
      limit: RecordStoreLinkPolicy.candidateLimit,
    )

    let placeId = RecordStoreLinkPolicy.eligiblePlaceId(
      among: stores,
      near: location,
      accuracy: accuracy,
    )

    // An edit or deletion can happen while MapKit is resolving.
    guard
      let current = context.fetchSnap(id: id),
      current.autoStoreLookupPending,
      current.storePlaceId == nil,
      current.latitude == location.coordinate.latitude,
      current.longitude == location.coordinate.longitude
    else { return }

    current.storePlaceId = placeId
    current.autoStoreLookupPending = false

    do {
      try context.save()
    } catch {
      current.storePlaceId = nil
      current.autoStoreLookupPending = true

      throw error
    }
  }
}

extension CLLocation {
  fileprivate func isValid(at capturedAt: Date, within window: TimeInterval) -> Bool {
    horizontalAccuracy.isFinite
      && horizontalAccuracy >= 0
      && CLLocationCoordinate2DIsValid(coordinate)
      && abs(timestamp.timeIntervalSince(capturedAt)) <= window
  }
}

extension ModelContext {
  fileprivate func fetchSnap(id: UUID) -> Snap? {
    fetchSingle(where: #Predicate { $0.id == id })
  }
}
