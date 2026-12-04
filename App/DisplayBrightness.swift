// SPDX-License-Identifier: MIT
#if !APP_STORE
    import CoreGraphics
    import Darwin

    /// DisplayServices reads the brightness on Apple Silicon as well as Intel. It is private, so
    /// the GitHub edition resolves it at runtime and quietly stops if macOS no longer provides it.
    @MainActor
    enum DisplayBrightness {
        private typealias Reader = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
        private static let reader: Reader? = {
            guard
                let framework = dlopen(
                    "/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_LAZY),
                let symbol = dlsym(framework, "DisplayServicesGetBrightness")
            else { return nil }
            return unsafeBitCast(symbol, to: Reader.self)
        }()

        static func read() -> [UInt32: Float] {
            guard let reader else { return [:] }
            var displays = [CGDirectDisplayID](repeating: 0, count: 32)
            var count: UInt32 = 0
            guard CGGetOnlineDisplayList(UInt32(displays.count), &displays, &count) == .success else { return [:] }
            var levels: [UInt32: Float] = [:]
            for display in displays.prefix(Int(count)) {
                var level: Float = 0
                if reader(display, &level) == 0, level.isFinite, (0...1).contains(level) {
                    levels[display] = level
                }
            }
            return levels
        }
    }
#endif
