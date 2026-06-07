import UIKit

final class SwipeToDismissInteractionController: UIPercentDrivenInteractiveTransition {

    var interactionInProgress = false

    private weak var viewController: UIViewController?
    private var panGesture: UIPanGestureRecognizer?

    func attach(to viewController: UIViewController) {
        self.viewController = viewController
        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        viewController.view.addGestureRecognizer(pan)
        panGesture = pan
    }

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        guard let view = gesture.view else { return }

        let tx = gesture.translation(in: view).x
        let progress = min(abs(tx) / view.bounds.width, 1.0)

        switch gesture.state {
        case .began:
            interactionInProgress = true
            viewController?.dismiss(animated: true)

        case .changed:
            let scale = 1.0 - (progress * 0.15)
            view.transform = CGAffineTransform(translationX: tx, y: 0).scaledBy(x: scale, y: scale)
            view.layer.cornerRadius = progress * 16
            view.clipsToBounds = true
            update(progress)

        case .ended, .cancelled:
            let velocity = abs(gesture.velocity(in: view).x)
            if progress > 0.3 || velocity > 800 {
                finish()
            } else {
                cancel()
                UIView.animate(
                    withDuration: 0.3,
                    delay: 0,
                    usingSpringWithDamping: 0.85,
                    initialSpringVelocity: 0,
                    options: [],
                    animations: {
                        view.transform = .identity
                        view.layer.cornerRadius = 0
                    }
                )
            }
            interactionInProgress = false

        default:
            break
        }
    }
}
