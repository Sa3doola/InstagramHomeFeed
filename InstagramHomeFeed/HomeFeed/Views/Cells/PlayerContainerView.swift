import UIKit
import AVFoundation

final class PlayerContainerView: UIView {

    override class var layerClass: AnyClass {
        AVPlayerLayer.self
    }

    var playerLayer: AVPlayerLayer {
        layer as! AVPlayerLayer
    }

    private var externalLayer: AVPlayerLayer?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .black
        translatesAutoresizingMaskIntoConstraints = false
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func attachLayer(_ layer: AVPlayerLayer) {
        detachLayer()
        externalLayer = layer
        layer.videoGravity = .resizeAspectFill
        layer.frame = bounds
        self.layer.addSublayer(layer)
    }

    func detachLayer() {
        externalLayer?.removeFromSuperlayer()
        externalLayer = nil
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        externalLayer?.frame = bounds
        CATransaction.commit()
    }
}
