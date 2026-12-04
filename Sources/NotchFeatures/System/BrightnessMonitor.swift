// SPDX-License-Identifier: MIT
import Foundation
import NotchCore

/// Watches readable displays without announcing their initial values or newly connected displays.
@MainActor
public final class BrightnessMonitor {
    public var onActivity: ((Activity) -> Void)?
    public private(set) var isRunning = false

    private let read: @MainActor () -> [UInt32: Float]
    private var last: [UInt32: Float] = [:]
    private var task: Task<Void, Never>?

    public init(read: @escaping @MainActor () -> [UInt32: Float]) {
        self.read = read
    }

    public func start() {
        guard !isRunning else { return }
        isRunning = true
        last = valid(read())
        task = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(250))
                guard !Task.isCancelled, let self else { return }
                self.poll()
            }
        }
    }

    public func stop() {
        task?.cancel()
        task = nil
        isRunning = false
        last = [:]
    }

    func poll() {
        guard isRunning else { return }
        let current = valid(read())
        // Sort for a stable choice if more than one display changes at once.
        for id in current.keys.sorted() {
            guard let level = current[id], let previous = last[id], level != previous else { continue }
            onActivity?(Self.activity(for: level))
            break
        }
        last = current
    }

    private func valid(_ levels: [UInt32: Float]) -> [UInt32: Float] {
        levels.filter { $0.value.isFinite && (0...1).contains($0.value) }
    }

    nonisolated static func activity(for value: Float) -> Activity {
        let level = Double(min(max(value, 0), 1))
        return Activity(
            feature: nil, symbol: "sun.max.fill", title: "\(Int((level * 100).rounded()))%",
            level: level, duration: .milliseconds(1500))
    }
}
