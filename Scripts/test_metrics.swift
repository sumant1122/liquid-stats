import Foundation

func assertEqual(_ actual: Double, _ expected: Double, accuracy: Double = 0.001, _ message: String) {
    guard abs(actual - expected) <= accuracy else {
        fputs("FAIL: \(message) — expected \(expected), got \(actual)\n", stderr)
        exit(1)
    }
}

func assertEqualStr(_ actual: String, _ expected: String, _ message: String) {
    guard actual == expected else {
        fputs("FAIL: \(message) — expected \(expected), got \(actual)\n", stderr)
        exit(1)
    }
}

@main
struct TestRunner {
    static func main() {
        // 1. Apple Silicon 24 MHz timebase: numer = 125, denom = 3 (~41.6667 ns/tick)
        assertEqual(
            ProcessMonitor.ticksToNanoseconds(24_000_000, numer: 125, denom: 3),
            1_000_000_000.0,
            "Apple Silicon 24 MHz timebase conversion"
        )

        // 2. 1:1 timebase (e.g., x86_64)
        assertEqual(
            ProcessMonitor.ticksToNanoseconds(500_000, numer: 1, denom: 1),
            500_000.0,
            "1:1 timebase conversion"
        )

        // 3. Zero denominator guard
        assertEqual(
            ProcessMonitor.ticksToNanoseconds(1234, numer: 125, denom: 0),
            1234.0,
            "Zero denominator fallback"
        )

        // 4. Process name normalization
        assertEqualStr(ProcessMonitor.cleanProcessName("Google Chrome Helper (Renderer)"), "Google Chrome", "Renderer helper")
        assertEqualStr(ProcessMonitor.cleanProcessName("Electron Helper (GPU)"), "Electron GPU", "GPU helper")
        assertEqualStr(ProcessMonitor.cleanProcessName("Code Helper"), "Code", "Generic helper")
        assertEqualStr(ProcessMonitor.cleanProcessName("swiftc"), "swiftc", "Plain process name")

        // 5. Smoke-test ProcessMonitor sampling twice
        let pm = ProcessMonitor()
        _ = pm.sample()
        Thread.sleep(forTimeInterval: 0.25)
        let items = pm.sample()
        for item in items {
            assert(item.cpuPercent >= 0.0, "CPU percent should be non-negative")
        }

        print("All GlassHUD metrics tests passed!")
    }
}
