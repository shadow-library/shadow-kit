import Observation

/// Starts the root of a split view's detail stack where the system does not: on an iPad, SwiftUI may never start the tasks of a root that took the place of a stack with a page
/// pushed on it, and the root would load forever. A root that is on screen but not running gets a new stack, which starts it.
@Observable
public final class DetailRoots<Place: Hashable> {
  /// Goes into the identity of the stack, beside its root.
  public private(set) var stack = 0
  @ObservationIgnored private var running: [Place: Int] = [:]
  @ObservationIgnored private var watch: Task<Void, Never>?
  @ObservationIgnored private let settleTime: Duration

  public init(settleTime: Duration = .milliseconds(300)) {
    self.settleTime = settleTime
  }

  public func isRunning(_ place: Place) -> Bool { running[place] != nil }

  /// Lasts as long as the root is on screen: call it from a `task` of the root.
  public func run(_ place: Place) async {
    running[place, default: 0] += 1
    defer { running[place] = running[place].flatMap { $0 > 1 ? $0 - 1 : nil } }
    while !Task.isCancelled { try? await Task.sleep(for: .seconds(3_600)) }
  }

  /// Call it when a root takes the place of a stack with pages on it. `isShown` tells whether the root is still the one on screen, with nothing on it.
  public func watch(_ place: Place, while isShown: @escaping () -> Bool) {
    watch?.cancel()
    watch = Task { [weak self, settleTime] in
      for _ in 0..<10 {
        try? await Task.sleep(for: settleTime)
        guard !Task.isCancelled, isShown(), let self, !isRunning(place) else { return }
        stack += 1
      }
    }
  }
}
