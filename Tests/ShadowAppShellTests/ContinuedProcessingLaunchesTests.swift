import ShadowTestSupport
import Testing

@testable import ShadowAppShell

@Suite("ContinuedProcessingLaunches", TestTimeLimit.quick)
@MainActor
struct ContinuedProcessingLaunchesTests {
  private final class System {
    var answer = true
    private(set) var asked: [String] = []

    func register(_ identifier: String) -> Bool {
      asked.append(identifier)
      return answer
    }
  }

  private let system = System()

  private func launches(under wildcards: String...) -> ContinuedProcessingLaunches {
    var launches = ContinuedProcessingLaunches()
    for wildcard in wildcards { launches.set({ _ in }, under: wildcard) }
    return launches
  }

  @Test func shouldRegisterEachIdentifierItselfAndNeverTheWildcard() {
    var launches = launches(under: "com.example.app.job.*")
    let first = launches.prepare("com.example.app.job.a", register: system.register)
    let second = launches.prepare("com.example.app.job.b", register: system.register)
    #expect(first && second)
    #expect(system.asked == ["com.example.app.job.a", "com.example.app.job.b"])
  }

  @Test func shouldRegisterAnIdentifierOnceHoweverOftenItIsSubmitted() {
    var launches = launches(under: "com.example.app.job.*")
    for _ in 0..<3 {
      let mayBeSubmitted = launches.prepare("com.example.app.job.a", register: system.register)
      #expect(mayBeSubmitted)
    }
    #expect(system.asked == ["com.example.app.job.a"])
  }

  @Test func shouldRefuseASubmissionTheSystemTookNoHandlerForAndAskAgainNextTime() {
    var launches = launches(under: "com.example.app.job.*")
    system.answer = false
    let refused = launches.prepare("com.example.app.job.a", register: system.register)
    #expect(!refused)
    system.answer = true
    let taken = launches.prepare("com.example.app.job.a", register: system.register)
    #expect(taken)
    #expect(system.asked.count == 2)
  }

  @Test func shouldRefuseAnIdentifierUnderNoWildcardWithoutAskingTheSystem() {
    var launches = launches(under: "com.example.app.job.*")
    let refused = launches.prepare("com.example.app.download.a", register: system.register)
    #expect(!refused)
    #expect(launches.launch(for: "com.example.app.download.a") == nil)
    #expect(system.asked.isEmpty)
  }

  @Test func shouldLaunchThroughTheLatestHandlerOfItsOwnWildcard() throws {
    var launches = ContinuedProcessingLaunches()
    var launched: [String] = []
    launches.set({ _ in launched.append("replaced") }, under: "com.example.app.job.*")
    launches.set({ _ in launched.append("download") }, under: "com.example.app.download.*")
    launches.set({ _ in launched.append("job") }, under: "com.example.app.job.*")
    let launch = try #require(launches.launch(for: "com.example.app.job.a"))
    launch(SilentTask())
    #expect(launched == ["job"])
  }
}

private final class SilentTask: ContinuedProcessingTask {
  let identifier = "com.example.app.job.a"

  func onExpiration(_ handler: @escaping @MainActor () -> Void) {}
  func report(_ units: ContinuedProcessingUnits) {}
  func update(title: String, subtitle: String) {}
  func complete(success: Bool) {}
}
