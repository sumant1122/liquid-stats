import Foundation
import SwiftUI
import Combine

private struct MetricsSnapshot: Sendable {
    let cpu: CPUStats
    let gpu: GPUStats
    let memory: MemoryStats
    let network: NetworkStats
    let disk: DiskStats?
    let battery: BatteryStats
    let topProcesses: [ProcessItem]
    let health: SystemHealthStats
}

private final class MetricsSampler: @unchecked Sendable {
    private let queue = DispatchQueue(label: "com.liquidstats.sampler", qos: .utility)
    private let cpuMonitor = CPUMonitor()
    private let gpuMonitor = GPUMonitor()
    private let memoryMonitor = MemoryMonitor()
    private let networkMonitor = NetworkMonitor()
    private let diskMonitor = DiskMonitor()
    private let batteryMonitor = BatteryMonitor()
    private let processMonitor = ProcessMonitor()
    private let healthMonitor = SystemHealthMonitor()
    private var tickCount = 0

    func sampleAsync() async -> MetricsSnapshot {
        await withCheckedContinuation { continuation in
            queue.async { [self] in
                let includeDisk = tickCount % 5 == 0
                tickCount += 1
                let snapshot = MetricsSnapshot(
                    cpu: cpuMonitor.sample(),
                    gpu: gpuMonitor.sample(),
                    memory: memoryMonitor.sample(),
                    network: networkMonitor.sample(),
                    disk: includeDisk ? diskMonitor.sample() : nil,
                    battery: batteryMonitor.sample(),
                    topProcesses: processMonitor.sample(),
                    health: healthMonitor.sample()
                )
                continuation.resume(returning: snapshot)
            }
        }
    }
}

@MainActor
public final class SystemMonitor: ObservableObject {
    @Published public var cpu: CPUStats = CPUStats()
    @Published public var gpu: GPUStats = GPUStats()
    @Published public var memory: MemoryStats = MemoryStats()
    @Published public var network: NetworkStats = NetworkStats()
    @Published public var disk: DiskStats = DiskStats()
    @Published public var battery: BatteryStats = BatteryStats()
    @Published public var topProcesses: [ProcessItem] = []
    @Published public var health: SystemHealthStats = SystemHealthStats()
    
    @Published public var refreshInterval: Double = 1.0 {
        didSet {
            restartTimer()
        }
    }
    
    @Published public var isCompactMode: Bool = false {
        didSet {
            onModeChanged?(isCompactMode)
        }
    }
    @Published public var isPinned: Bool = true {
        didSet {
            onPinChanged?(isPinned)
        }
    }
    
    public var onPinChanged: ((Bool) -> Void)?
    public var onModeChanged: ((Bool) -> Void)?
    public var onCloseRequested: (() -> Void)?
    
    private let sampler = MetricsSampler()
    private var timerTask: Task<Void, Never>?
    
    public init() {
        refreshAll()
        startTimer()
    }
    
    deinit {
        timerTask?.cancel()
    }
    
    public func refreshAll() {
        Task { [weak self] in
            guard let self else { return }
            let snapshot = await self.sampler.sampleAsync()
            guard !Task.isCancelled else { return }
            self.apply(snapshot)
        }
    }

    private func apply(_ snapshot: MetricsSnapshot) {
        self.cpu = snapshot.cpu
        self.gpu = snapshot.gpu
        self.memory = snapshot.memory
        self.network = snapshot.network
        if let disk = snapshot.disk {
            self.disk = disk
        }
        self.battery = snapshot.battery
        self.topProcesses = snapshot.topProcesses
        self.health = snapshot.health
    }
    
    private func startTimer() {
        timerTask?.cancel()
        let interval = self.refreshInterval
        
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
                guard !Task.isCancelled else { break }
                self?.refreshAll()
            }
        }
    }
    
    private func restartTimer() {
        startTimer()
    }
}
