//
//  TorchManager.swift
//  FlashCompass
//

import AVFoundation
import Combine

@MainActor
final class TorchManager: ObservableObject {
    @Published private(set) var isOn = false
    @Published private(set) var available = true
    @Published var level: Float = 1.0 {
        didSet { applyLevel() }
    }

    private var device: AVCaptureDevice? {
        AVCaptureDevice.default(.builtInWideAngleCamera, .video, .back)
    }

    var maxLevel: Float { device?.maxTorchLevel ?? 1.0 }

    func toggle() {
        guard let device, device.hasTorch else {
            available = false
            return
        }
        do {
            try device.lockForConfiguration()
            if isOn {
                device.torchMode = .off
                isOn = false
            } else {
                let clamped = min(max(level, 0.05), device.maxTorchLevel)
                device.setTorchMode(.on, level: clamped, completionHandler: nil)
                device.torchMode = .on
                isOn = true
            }
            device.unlockForConfiguration()
        } catch {
            available = false
        }
    }

    private func applyLevel() {
        guard isOn, let device, device.hasTorch, device.torchMode == .on else { return }
        let clamped = min(max(level, 0.05), device.maxTorchLevel)
        device.setTorchMode(.on, level: clamped, completionHandler: nil)
    }
}
