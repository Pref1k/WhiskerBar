// SystemStats.swift - CPU, memory, disk, battery and thermal state (public APIs).

import Cocoa
import IOKit.ps

final class SystemStats {
    private var prevTicks: [[UInt32]] = []

    /// 0...1, load across all cores since the previous call (first call: average since boot).
    func cpuUsage() -> Double {
        var cores: natural_t = 0
        var info: processor_info_array_t? = nil
        var count: mach_msg_type_number_t = 0
        guard host_processor_info(mach_host_self(), PROCESSOR_CPU_LOAD_INFO, &cores, &info, &count) == KERN_SUCCESS,
              let info = info else { return 0 }
        defer {
            vm_deallocate(mach_task_self_, vm_address_t(UInt(bitPattern: info)),
                          vm_size_t(count) * vm_size_t(MemoryLayout<integer_t>.stride))
        }
        let states = Int(CPU_STATE_MAX)
        var current: [[UInt32]] = []
        for i in 0..<Int(cores) {
            current.append((0..<states).map { UInt32(bitPattern: info[states * i + $0]) })
        }
        var busy: UInt64 = 0, total: UInt64 = 0
        for (i, c) in current.enumerated() {
            let p = i < prevTicks.count ? prevTicks[i] : [UInt32](repeating: 0, count: states)
            let d = (0..<states).map { UInt64(c[$0] &- p[$0]) }
            busy += d[Int(CPU_STATE_USER)] + d[Int(CPU_STATE_SYSTEM)] + d[Int(CPU_STATE_NICE)]
            total += d.reduce(0, +)
        }
        prevTicks = current
        return total > 0 ? Double(busy) / Double(total) : 0
    }

    /// Hottest CPU/SoC die sensor in °C, or nil if unavailable (see PrivateAPI/Temperature.swift).
    func temperature() -> Double? { TemperatureSensors.hottestDieCelsius() }

    static func thermalStateText() -> String {
        switch ProcessInfo.processInfo.thermalState {
        case .nominal: return "Nominal"
        case .fair: return "Fair"
        case .serious: return "Serious"
        case .critical: return "Critical"
        @unknown default: return "Unknown"
        }
    }

    /// Like Activity Monitor's "Memory Used": app memory + wired + compressed.
    func memory() -> (used: UInt64, total: UInt64) {
        let total = ProcessInfo.processInfo.physicalMemory
        var vm = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.stride / MemoryLayout<integer_t>.stride)
        let kr = withUnsafeMutablePointer(to: &vm) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }
        guard kr == KERN_SUCCESS else { return (0, total) }
        let page = UInt64(sysconf(_SC_PAGESIZE))
        let pages = Int64(vm.internal_page_count) - Int64(vm.purgeable_count)
                  + Int64(vm.wire_count) + Int64(vm.compressor_page_count)
        return (UInt64(max(0, pages)) * page, total)
    }

    func disk() -> (used: Int64, total: Int64)? {
        let url = FileManager.default.homeDirectoryForCurrentUser
        guard let v = try? url.resourceValues(forKeys: [.volumeTotalCapacityKey,
                                                         .volumeAvailableCapacityForImportantUsageKey]),
              let total = v.volumeTotalCapacity,
              let free = v.volumeAvailableCapacityForImportantUsage else { return nil }
        return (Int64(total) - free, Int64(total))
    }

    struct Battery {
        var percent: Int
        var onAC: Bool
        var charging: Bool
        var minutesToFull: Int?
        var secondsLeft: Double?
    }

    /// nil = this Mac has no internal battery.
    func battery() -> Battery? {
        guard let snap = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(snap)?.takeRetainedValue() as? [CFTypeRef] else { return nil }
        for ps in list {
            guard let d = IOPSGetPowerSourceDescription(snap, ps)?.takeUnretainedValue() as? [String: Any],
                  (d["Type"] as? String) == "InternalBattery" else { continue }
            let cur = d["Current Capacity"] as? Int ?? 0
            let max = d["Max Capacity"] as? Int ?? 100
            let onAC = (d["Power Source State"] as? String) == "AC Power"
            let charging = d["Is Charging"] as? Bool ?? false
            let toFull = d["Time to Full Charge"] as? Int
            var left: Double? = nil
            let est = IOPSGetTimeRemainingEstimate()
            if est >= 0 { left = est }
            else if let m = d["Time to Empty"] as? Int, m > 0 { left = Double(m) * 60 }
            return Battery(percent: max > 0 ? Int((Double(cur) / Double(max) * 100).rounded()) : cur,
                           onAC: onAC, charging: charging,
                           minutesToFull: (toFull ?? -1) > 0 ? toFull : nil,
                           secondsLeft: onAC ? nil : left)
        }
        return nil
    }
}
