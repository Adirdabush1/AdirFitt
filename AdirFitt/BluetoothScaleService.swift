import Foundation
import CoreBluetooth
import Combine

class BluetoothScaleService: NSObject, ObservableObject {
    @Published var isScanning = false
    @Published var isConnected = false
    @Published var weightGrams: Double = 0
    @Published var isStable = false
    @Published var discoveredScales: [CBPeripheral] = []
    @Published var statusMessage = "Not connected"

    private var centralManager: CBCentralManager!
    private var connectedPeripheral: CBPeripheral?

    // Standard BLE Weight Scale Service
    private let weightScaleServiceUUID = CBUUID(string: "181D")
    private let weightMeasurementUUID = CBUUID(string: "2A9D")

    // Common kitchen scale services (generic BLE scales)
    private let genericScaleServiceUUIDs: [CBUUID] = [
        CBUUID(string: "181D"),  // Weight Scale
        CBUUID(string: "FFF0"),  // Common Chinese scale service
        CBUUID(string: "FFE0"),  // Another common scale service
    ]

    private let genericWeightCharUUIDs: [CBUUID] = [
        CBUUID(string: "2A9D"),  // Standard weight measurement
        CBUUID(string: "FFF1"),  // Common custom weight char
        CBUUID(string: "FFF4"),  // Another common weight char
        CBUUID(string: "FFE1"),  // Another common weight char
    ]

    override init() {
        super.init()
        centralManager = CBCentralManager(delegate: self, queue: nil)
    }

    func startScanning() {
        guard centralManager.state == .poweredOn else {
            statusMessage = "Bluetooth is off"
            return
        }
        discoveredScales = []
        isScanning = true
        statusMessage = "Scanning..."
        // Scan for all peripherals, we'll filter by name
        centralManager.scanForPeripherals(withServices: nil, options: [
            CBCentralManagerScanOptionAllowDuplicatesKey: false
        ])

        // Stop scanning after 10 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in
            if self?.isScanning == true && self?.isConnected == false {
                self?.stopScanning()
                if self?.discoveredScales.isEmpty == true {
                    self?.statusMessage = "No scales found"
                }
            }
        }
    }

    func stopScanning() {
        centralManager.stopScan()
        isScanning = false
    }

    func connect(to peripheral: CBPeripheral) {
        stopScanning()
        statusMessage = "Connecting..."
        connectedPeripheral = peripheral
        peripheral.delegate = self
        centralManager.connect(peripheral, options: nil)
    }

    func disconnect() {
        if let peripheral = connectedPeripheral {
            centralManager.cancelPeripheralConnection(peripheral)
        }
        connectedPeripheral = nil
        isConnected = false
        weightGrams = 0
        isStable = false
        statusMessage = "Disconnected"
    }

    private func isLikelyScale(_ peripheral: CBPeripheral) -> Bool {
        guard let name = peripheral.name?.lowercased() else { return false }
        let scaleKeywords = ["scale", "weight", "kitchen", "food", "balance",
                             "etekcity", "greater goods", "ozeri", "eatsmart",
                             "acaia", "hario", "brewista", "felicita",
                             "mi scale", "xiaomi", "bf700", "bf105"]
        return scaleKeywords.contains { name.contains($0) }
    }
}

// MARK: - CBCentralManagerDelegate
extension BluetoothScaleService: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            statusMessage = "Ready to scan"
        case .poweredOff:
            statusMessage = "Turn on Bluetooth"
        case .unauthorized:
            statusMessage = "Bluetooth permission needed"
        case .unsupported:
            statusMessage = "Bluetooth not supported"
        default:
            statusMessage = "Bluetooth unavailable"
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi RSSI: NSNumber) {
        // Check if it looks like a scale
        if isLikelyScale(peripheral) {
            if !discoveredScales.contains(where: { $0.identifier == peripheral.identifier }) {
                discoveredScales.append(peripheral)
                statusMessage = "Found: \(peripheral.name ?? "Scale")"
            }
        }
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        isConnected = true
        statusMessage = "Connected: \(peripheral.name ?? "Scale")"
        peripheral.discoverServices(nil)
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        statusMessage = "Connection failed"
        isConnected = false
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        isConnected = false
        statusMessage = "Disconnected"
        weightGrams = 0
    }
}

// MARK: - CBPeripheralDelegate
extension BluetoothScaleService: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let services = peripheral.services else { return }
        for service in services {
            peripheral.discoverCharacteristics(nil, for: service)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard let characteristics = service.characteristics else { return }
        for characteristic in characteristics {
            // Subscribe to notifications for weight-related characteristics
            if genericWeightCharUUIDs.contains(characteristic.uuid) ||
               characteristic.properties.contains(.notify) {
                peripheral.setNotifyValue(true, for: characteristic)
            }
            if characteristic.properties.contains(.read) {
                peripheral.readValue(for: characteristic)
            }
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard let data = characteristic.value, !data.isEmpty else { return }
        parseWeightData(data, from: characteristic)
    }

    private func parseWeightData(_ data: Data, from characteristic: CBCharacteristic) {
        let bytes = [UInt8](data)

        if characteristic.uuid == weightMeasurementUUID {
            // Standard BLE Weight Scale format
            parseStandardWeight(bytes)
        } else {
            // Generic scale - try common formats
            parseGenericWeight(bytes)
        }
    }

    private func parseStandardWeight(_ bytes: [UInt8]) {
        guard bytes.count >= 3 else { return }
        let flags = bytes[0]
        let isKg = (flags & 0x01) == 0

        let rawValue = UInt16(bytes[1]) | (UInt16(bytes[2]) << 8)

        DispatchQueue.main.async {
            if isKg {
                // Resolution is 0.005 kg = 5 grams
                self.weightGrams = Double(rawValue) * 5.0
            } else {
                // Imperial - resolution 0.01 lb
                self.weightGrams = Double(rawValue) * 0.01 * 453.592
            }
            self.isStable = true
        }
    }

    private func parseGenericWeight(_ bytes: [UInt8]) {
        // Many cheap BLE scales send weight as 2 bytes (little endian) in grams or 0.1g
        guard bytes.count >= 2 else { return }

        // Try to find weight value - common patterns:
        var weight: Double = 0

        if bytes.count >= 4 {
            // Some scales: [header, sign, weight_hi, weight_lo]
            let rawValue = UInt16(bytes[bytes.count - 2]) << 8 | UInt16(bytes[bytes.count - 1])
            weight = Double(rawValue) / 10.0  // Often in 0.1g units
        } else {
            let rawValue = UInt16(bytes[0]) | (UInt16(bytes[1]) << 8)
            weight = Double(rawValue) / 10.0
        }

        if weight > 0 && weight < 10000 {
            DispatchQueue.main.async {
                self.weightGrams = weight
                self.isStable = true
            }
        }
    }
}
