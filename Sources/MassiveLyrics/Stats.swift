import Darwin
import Foundation
import IOKit
import IOKit.ps

/// Auslastung des Macs für die Kerbe.
struct Stats: Equatable { var cpu = 0.0, gpu = 0.0, memory = 0.0, disk = 0.0
    private static var before: (Double, Double)?
    static func now() -> Stats {
        var s = Stats()
        var c = host_cpu_load_info(), n = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info>.size / 4)
        let host = mach_host_self(); defer { mach_port_deallocate(mach_task_self_, host) }
        if withUnsafeMutablePointer(to: &c, { $0.withMemoryRebound(to: integer_t.self, capacity: Int(n)) { host_statistics(host, HOST_CPU_LOAD_INFO, $0, &n) } }) == KERN_SUCCESS {
            let busy = Double(c.cpu_ticks.0) + Double(c.cpu_ticks.1) + Double(c.cpu_ticks.3), all = busy + Double(c.cpu_ticks.2)
            if let b = before, all > b.1 { s.cpu = min(1, max(0, (busy - b.0) / (all - b.1))) }
            before = (busy, all)
        }
        var v = vm_statistics64(), m = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / 4)
        if withUnsafeMutablePointer(to: &v, { $0.withMemoryRebound(to: integer_t.self, capacity: Int(m)) { host_statistics64(host, HOST_VM_INFO64, $0, &m) } }) == KERN_SUCCESS {
            s.memory = min(1, (Double(v.active_count) + Double(v.wire_count) + Double(v.compressor_page_count)) * Double(sysconf(_SC_PAGESIZE)) / Double(ProcessInfo.processInfo.physicalMemory))
        }
        if let r = try? URL(fileURLWithPath: "/").resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey]), let t = r.volumeTotalCapacity, let f = r.volumeAvailableCapacityForImportantUsage, t > 0 { s.disk = 1 - Double(f) / Double(t) }
        var it = io_iterator_t()
        if IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOAccelerator"), &it) == KERN_SUCCESS {
            while case let e = IOIteratorNext(it), e != 0 {
                if let p = IORegistryEntryCreateCFProperty(e, "PerformanceStatistics" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? [String: Any], let u = p["Device Utilization %"] as? NSNumber { s.gpu = max(s.gpu, u.doubleValue / 100) }
                IOObjectRelease(e)
            }
            IOObjectRelease(it)
        }
        return s
    }
    static var onBattery: Bool {
        guard let i = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(), let t = IOPSGetProvidingPowerSourceType(i)?.takeUnretainedValue() else { return false }
        return t as String == kIOPSBatteryPowerValue
    }
}
