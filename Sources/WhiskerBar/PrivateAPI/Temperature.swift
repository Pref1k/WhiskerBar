// Temperature.swift - temperature sensors (undocumented API, optional).

import Cocoa

// PRIVATE API NOTICE
// macOS has no public API for temperature sensors. This file reads them through undocumented
// IOHIDEventSystemClient functions (the same ones other system monitors use). If they are
// unavailable, temperature() returns nil and the stats window shows only the system thermal state.

@_silgen_name("IOHIDEventSystemClientCreate")
private func hidClientCreate(_ allocator: CFAllocator?) -> Unmanaged<AnyObject>?
@_silgen_name("IOHIDEventSystemClientSetMatching")
private func hidClientSetMatching(_ client: AnyObject, _ matching: CFDictionary) -> Int32
@_silgen_name("IOHIDEventSystemClientCopyServices")
private func hidClientCopyServices(_ client: AnyObject) -> Unmanaged<CFArray>?
@_silgen_name("IOHIDServiceClientCopyProperty")
private func hidServiceCopyProperty(_ service: AnyObject, _ key: CFString) -> Unmanaged<AnyObject>?
@_silgen_name("IOHIDServiceClientCopyEvent")
private func hidServiceCopyEvent(_ service: AnyObject, _ type: UInt32, _ options: UInt32, _ timestamp: UInt64) -> Unmanaged<AnyObject>?
@_silgen_name("IOHIDEventGetFloatValue")
private func hidEventFloat(_ event: AnyObject, _ field: Int32) -> Double

enum TemperatureSensors {
    private static var client: AnyObject?

    /// Hottest CPU/SoC die sensor in °C, or nil if this Mac exposes none.
    static func hottestDieCelsius() -> Double? {
        if client == nil { client = hidClientCreate(kCFAllocatorDefault)?.takeRetainedValue() }
        guard let client = client else { return nil }
        let match: [String: Any] = ["PrimaryUsagePage": 0xff00, "PrimaryUsage": 5]
        _ = hidClientSetMatching(client, match as CFDictionary)
        guard let services = hidClientCopyServices(client)?.takeRetainedValue() as? [AnyObject] else { return nil }
        var die: [Double] = [], all: [Double] = []
        for svc in services {
            let name = hidServiceCopyProperty(svc, "Product" as CFString)?.takeRetainedValue() as? String ?? ""
            guard let ev = hidServiceCopyEvent(svc, 15, 0, 0)?.takeRetainedValue() else { continue }   // 15 = temperature
            let v = hidEventFloat(ev, 15 << 16)
            guard v > 0, v < 130 else { continue }
            all.append(v)
            if name.contains("tdie") { die.append(v) }
        }
        return (die.isEmpty ? all : die).max()
    }
}
