import ARKit
import AVFoundation
import RealityKit
import SwiftUI
import simd

struct CameraARView: UIViewRepresentable {
    var isMacroCameraEnabled: Bool
    let onLookDirectionUpdate: (SIMD3<Double>) -> Void

    func makeUIView(context: Context) -> ARViewContainer {
        let container = ARViewContainer()
        container.onLookDirectionUpdate = onLookDirectionUpdate
        container.setup(macroCameraEnabled: isMacroCameraEnabled)
        return container
    }

    func updateUIView(_ uiView: ARViewContainer, context: Context) {
        uiView.onLookDirectionUpdate = onLookDirectionUpdate
        uiView.setMacroCameraEnabled(isMacroCameraEnabled)
    }
}

final class ARViewContainer: UIView {
    var onLookDirectionUpdate: ((SIMD3<Double>) -> Void)?
    private var arView: ARView?
    private var displayLink: CADisplayLink?
    private var isMacroCameraEnabled = false

    #if targetEnvironment(simulator)
    private let gradientLayer = CAGradientLayer()
    #endif

    func setup(macroCameraEnabled: Bool) {
        isMacroCameraEnabled = macroCameraEnabled
        #if targetEnvironment(simulator)
        setupSimulatorMock()
        startSimulatorLookUpdates()
        #else
        setupDeviceAR()
        startDeviceLookUpdates()
        #endif
    }

    func setMacroCameraEnabled(_ enabled: Bool) {
        guard enabled != isMacroCameraEnabled else { return }
        isMacroCameraEnabled = enabled
        #if !targetEnvironment(simulator)
        applyCameraConfiguration()
        #endif
    }

    #if !targetEnvironment(simulator)
    private func setupDeviceAR() {
        let arView = ARView(frame: bounds)
        arView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(arView)
        self.arView = arView
        applyCameraConfiguration()
    }

    private func applyCameraConfiguration() {
        guard let arView else { return }

        let config = ARWorldTrackingConfiguration()
        config.worldAlignment = .gravityAndHeading
        config.planeDetection = []
        applyMacroCameraPreference(to: config)
        arView.session.run(config, options: [.resetTracking, .removeExistingAnchors])
    }

    /// Macro switching uses the ultra-wide lens, which focuses on nearby glass
    /// instead of aircraft seen through a window.
    private func applyMacroCameraPreference(to config: ARWorldTrackingConfiguration) {
        if !isMacroCameraEnabled, let wideFormat = Self.preferredWideAngleFormat() {
            config.videoFormat = wideFormat
        }

        guard let device = ARWorldTrackingConfiguration.configurableCaptureDeviceForPrimaryCamera,
              device.isVirtualDevice
        else { return }

        do {
            try device.lockForConfiguration()
            defer { device.unlockForConfiguration() }

            let behavior: AVCaptureDevice.PrimaryConstituentDeviceSwitchingBehavior =
                isMacroCameraEnabled ? .auto : .locked
            device.setPrimaryConstituentDeviceSwitchingBehavior(
                behavior,
                restrictedSwitchingBehaviorConditions: []
            )
        } catch {
            // Keep the AR session running if the device rejects the switch lock.
        }
    }

    private static func preferredWideAngleFormat() -> ARConfiguration.VideoFormat? {
        let formats = ARWorldTrackingConfiguration.supportedVideoFormats
        let defaultFormat = ARWorldTrackingConfiguration().videoFormat
        return formats.first(where: {
            $0.captureDeviceType == .builtInWideAngleCamera
                && $0.imageResolution == defaultFormat.imageResolution
                && $0.framesPerSecond == defaultFormat.framesPerSecond
        }) ?? formats.first(where: { $0.captureDeviceType == .builtInWideAngleCamera })
    }

    private func startDeviceLookUpdates() {
        displayLink = CADisplayLink(target: self, selector: #selector(updateLookDirection))
        displayLink?.add(to: .main, forMode: .common)
    }

    @objc private func updateLookDirection() {
        guard let camera = arView?.session.currentFrame?.camera else { return }
        let transform = camera.transform
        // Camera forward in ARKit is -Z in local space.
        let forward = -SIMD3<Double>(
            Double(transform.columns.2.x),
            Double(transform.columns.2.y),
            Double(transform.columns.2.z)
        )
        onLookDirectionUpdate?(forward)
    }
    #endif

    #if targetEnvironment(simulator)
    private func setupSimulatorMock() {
        gradientLayer.colors = [
            UIColor(red: 0.05, green: 0.08, blue: 0.12, alpha: 1).cgColor,
            UIColor(red: 0.12, green: 0.18, blue: 0.22, alpha: 1).cgColor
        ]
        gradientLayer.startPoint = CGPoint(x: 0, y: 0)
        gradientLayer.endPoint = CGPoint(x: 1, y: 1)
        layer.addSublayer(gradientLayer)
    }

    private func startSimulatorLookUpdates() {
        // Fixed forward vector approximating NE traffic lock in mock data.
        let forward = SIMD3<Double>(0.66, 0.37, -0.66)
        onLookDirectionUpdate?(forward)

        displayLink = CADisplayLink(target: self, selector: #selector(simulatorTick))
        displayLink?.add(to: .main, forMode: .common)
    }

    @objc private func simulatorTick() {
        let forward = SIMD3<Double>(0.66, 0.37, -0.66)
        onLookDirectionUpdate?(forward)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradientLayer.frame = bounds
    }
    #endif

    deinit {
        displayLink?.invalidate()
    }
}
