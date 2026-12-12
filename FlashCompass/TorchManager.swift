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
        AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
    }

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
                try device.setTorchModeOn(level: min(max(level, 0.05), 1.0))
                isOn = true
            }
            device.unlockForConfiguration()
        } catch {
            available = false
        }
    }

    private func applyLevel() {
        guard isOn, let device, device.hasTorch, device.torchMode == .on else { return }
        // May fail under thermal duress (AVErrorTorchLevelUnavailable); next toggle recovers.
        try? device.setTorchModeOn(level: min(max(level, 0.05), 1.0))
    }
}
