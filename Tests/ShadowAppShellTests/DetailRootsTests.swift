import Foundation
import Testing

@testable import ShadowAppShell

@MainActor
@Suite("DetailRoots", TestTimeLimit.standard)
struct DetailRootsTests {
  private let roots = DetailRoots<String>(settleTime: .milliseconds(5))

  @Test("should give a root that never started a new stack, until it runs")
  func shouldRenewTheStack() async throws {
    roots.watch("trash") { true }
    try await wait { roots.stack > 0 }
    let task = Task { await roots.run("trash") }
    defer { task.cancel() }
    try await wait { roots.isRunning("trash") }
    let stack = roots.stack
    try await Task.sleep(for: .milliseconds(60))
    #expect(roots.stack == stack)
  }

  @Test("should leave a root alone that runs, or that is no longer on screen")
  func shouldLeaveARunningRootAlone() async throws {
    let task = Task { await roots.run("trash") }
    try await wait { roots.isRunning("trash") }
    roots.watch("trash") { true }
    try await Task.sleep(for: .milliseconds(60))
    roots.watch("home") { false }
    try await Task.sleep(for: .milliseconds(60))
    #expect(roots.stack == 0)
    task.cancel()
    try await wait { !roots.isRunning("trash") }
  }

  @Test("should watch only the root that came last")
  func shouldWatchTheLastRoot() async throws {
    let task = Task { await roots.run("home") }
    defer { task.cancel() }
    try await wait { roots.isRunning("home") }
    roots.watch("trash") { true }
    roots.watch("home") { true }
    try await Task.sleep(for: .milliseconds(60))
    #expect(roots.stack == 0)
  }

  private func wait(until condition: () -> Bool) async throws {
    for _ in 0..<200 where !condition() { try await Task.sleep(for: .milliseconds(10)) }
    #expect(condition())
  }
}
