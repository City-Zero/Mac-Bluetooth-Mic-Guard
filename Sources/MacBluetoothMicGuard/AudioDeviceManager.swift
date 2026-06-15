import AudioToolbox
import Foundation

struct AudioInputDevice: Equatable {
    let id: AudioDeviceID
    let name: String
    let manufacturer: String
    let uid: String

    var displayName: String {
        manufacturer.isEmpty ? name : "\(name) - \(manufacturer)"
    }

    var looksBuiltIn: Bool {
        let value = "\(name) \(manufacturer) \(uid)".lowercased()
        return value.contains("built-in")
            || value.contains("builtin")
            || value.contains("internal")
            || value.contains("内建")
            || value.contains("内置")
            || value.contains("macbook")
            || value.contains("imac")
    }
}

final class AudioDeviceManager {
    func inputDevices() -> [AudioInputDevice] {
        var property = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        var dataSize: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &property, 0, nil, &dataSize) == noErr else {
            return []
        }

        let count = Int(dataSize) / MemoryLayout<AudioDeviceID>.size
        var ids = [AudioDeviceID](repeating: 0, count: count)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &property, 0, nil, &dataSize, &ids) == noErr else {
            return []
        }

        return ids.compactMap { id in
            guard hasInputStreams(id) else { return nil }
            return AudioInputDevice(
                id: id,
                name: stringProperty(id, selector: kAudioObjectPropertyName),
                manufacturer: stringProperty(id, selector: kAudioObjectPropertyManufacturer),
                uid: stringProperty(id, selector: kAudioDevicePropertyDeviceUID)
            )
        }
        .sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
    }

    func defaultInputDeviceID() -> AudioDeviceID? {
        var property = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultInputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var id = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        let status = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &property, 0, nil, &size, &id)
        return status == noErr && id != 0 ? id : nil
    }

    func setDefaultInputDevice(_ id: AudioDeviceID) throws {
        var property = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultInputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var mutableID = id
        let size = UInt32(MemoryLayout<AudioDeviceID>.size)
        let status = AudioObjectSetPropertyData(AudioObjectID(kAudioObjectSystemObject), &property, 0, nil, size, &mutableID)
        guard status == noErr else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(status)) }
    }

    func device(uid: String) -> AudioInputDevice? {
        inputDevices().first { $0.uid == uid }
    }

    func defaultBuiltInInputDevice() -> AudioInputDevice? {
        let devices = inputDevices()
        return devices.first { $0.looksBuiltIn }
            ?? devices.first { $0.name.localizedCaseInsensitiveContains("MacBook") }
            ?? devices.first
    }

    private func hasInputStreams(_ id: AudioDeviceID) -> Bool {
        var property = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreamConfiguration,
            mScope: kAudioDevicePropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )
        var dataSize: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(id, &property, 0, nil, &dataSize) == noErr, dataSize > 0 else {
            return false
        }

        let rawPointer = UnsafeMutableRawPointer.allocate(
            byteCount: Int(dataSize),
            alignment: MemoryLayout<AudioBufferList>.alignment
        )
        defer { rawPointer.deallocate() }

        let audioBufferListPointer = rawPointer.bindMemory(to: AudioBufferList.self, capacity: 1)
        let status = AudioObjectGetPropertyData(id, &property, 0, nil, &dataSize, audioBufferListPointer)
        guard status == noErr else { return false }

        let bufferList = UnsafeMutableAudioBufferListPointer(audioBufferListPointer)
        return bufferList.contains { $0.mNumberChannels > 0 }
    }

    private func stringProperty(_ id: AudioDeviceID, selector: AudioObjectPropertySelector) -> String {
        var property = AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        let status = AudioObjectGetPropertyData(id, &property, 0, nil, &size, &value)
        guard status == noErr, let value else { return "" }
        return value.takeUnretainedValue() as String
    }
}
