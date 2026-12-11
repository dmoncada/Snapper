import CoreLocation

@MainActor
final class LiveUpdatesLocationProvider: NSObject, LocationProviding {
  private let timeout: Duration
  private let locationManager = CLLocationManager()
  private var authorizationRequests: [UUID: AsyncStream<LocationAuthorization>.Continuation] = [:]

  init(timeout: Duration = .seconds(10)) {
    self.timeout = timeout
    super.init()
    self.locationManager.delegate = self
  }

  var authorization: LocationAuthorization {
    switch locationManager.authorizationStatus {
    case .authorizedAlways, .authorizedWhenInUse: .authorized
    case .denied: .denied
    case .restricted: .restricted
    case .notDetermined: .unknown
    @unknown default: .unknown
    }
  }

  @discardableResult
  func requestAuthorization() async -> LocationAuthorization {
    let currentAuthorization = authorization

    guard locationManager.authorizationStatus == .notDetermined else {
      return currentAuthorization
    }

    let id = UUID()
    let (updates, continuation) = AsyncStream<LocationAuthorization>.makeStream()

    authorizationRequests[id] = continuation
    defer {
      authorizationRequests[id] = nil
    }

    if authorizationRequests.count == 1 {
      locationManager.requestWhenInUseAuthorization()
    }

    var iterator = updates.makeAsyncIterator()
    return await iterator.next(isolation: #isolation) ?? .unknown
  }

  func getLocation() async throws -> CLLocation {
    let authorization = await requestAuthorization()
    try Task.checkCancellation()

    switch authorization {
    case .authorized:
      break

    case .denied:
      let servicesEnabled = await Self.locationServicesEnabled()
      try Task.checkCancellation()

      throw servicesEnabled
        ? LocationError.permissionDenied
        : LocationError.servicesDisabled

    case .restricted:
      throw LocationError.permissionRestricted

    case .servicesDisabled:
      throw LocationError.servicesDisabled

    case .unknown:
      throw LocationError.unavailable
    }

    return try await withThrowingTaskGroup(of: CLLocation.self) { group in
      defer {
        group.cancelAll()
      }
      group.addTask {
        try await Self.firstLocation()
      }
      group.addTask { [timeout] in
        try await Task.sleep(for: timeout)
        throw LocationError.unavailable
      }

      guard let location = try await group.next() else {
        throw LocationError.unavailable
      }

      try Task.checkCancellation()

      return location
    }
  }

  @concurrent
  private static func locationServicesEnabled() async -> Bool {
    CLLocationManager.locationServicesEnabled()
  }

  private static func firstLocation() async throws -> CLLocation {
    for try await update in CLLocationUpdate.liveUpdates() {
      try Task.checkCancellation()

      if update.authorizationDeniedGlobally {
        throw LocationError.servicesDisabled
      }
      if update.authorizationRestricted {
        throw LocationError.permissionRestricted
      }
      if update.authorizationDenied {
        throw LocationError.permissionDenied
      }
      if update.serviceSessionRequired {
        throw LocationError.unavailable
      }

      if let location = update.location,
        location.horizontalAccuracy.isFinite,
        location.horizontalAccuracy >= 0,
        CLLocationCoordinate2DIsValid(location.coordinate)
      {
        return location
      }
    }

    throw LocationError.unavailable
  }
}

extension LiveUpdatesLocationProvider: CLLocationManagerDelegate {
  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    if manager.authorizationStatus == .notDetermined {
      return
    }

    let result = authorization

    for continuation in authorizationRequests.values {
      continuation.yield(result)
      continuation.finish()
    }

    authorizationRequests.removeAll()
  }
}

extension LocationProviding where Self == LiveUpdatesLocationProvider {
  static var live: Self {
    Self()
  }
}
