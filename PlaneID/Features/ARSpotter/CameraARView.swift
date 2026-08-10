import ARKit
import RealityKit
import SwiftUI
import simd

struct CameraARView: UIViewRepresentable {
    let onLookDirectionUpdate: (SIMD3<Double>) -> Void

    func makeUIView(context: Context) -> ARViewContainer {
        let container = ARViewContainer()
        container.onLookDirectionUpdate = onLookDirectionUpdate
        container.setup()
        return container
    }

    func updateUIView(_ uiView: ARViewContainer, context: Context) {}
}

final class ARViewContainer: UIView {
    var onLookDirectionUpdate: ((SIMD3<Double>) -> Void)?
    private var arView: ARView?
    private var displayLink: CADisplayLink?

    #if targetEnvironment(simulator)
    private let gradientLayer = CAGradientLayer()
    #endif

    func setup() {
        #if targetEnvironment(simulator)
        setupSimulatorMock()
        startSimulatorLookUpdates()
        #else
        setupDeviceAR()
        startDeviceLookUpdates()
        #endif
    }

    #if !targetEnvironment(simulator)
    private func setupDeviceAR() {
        let arView = ARView(frame: bounds)
        arView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(arView)
        self.arView = arView

        let config = ARWorldTrackingConfiguration()
        config.worldAlignment = .gravityAndHeading
        config.planeDetection = []
        arView.session.run(config, options: [.resetTracking, .removeExistingAnchors])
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
