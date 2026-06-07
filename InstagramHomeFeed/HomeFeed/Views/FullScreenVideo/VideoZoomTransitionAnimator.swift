import UIKit

final class VideoZoomTransitionAnimator: NSObject, UIViewControllerAnimatedTransitioning {

    let isPresenting: Bool
    let sourceFrame: CGRect

    init(isPresenting: Bool, sourceFrame: CGRect) {
        self.isPresenting = isPresenting
        self.sourceFrame = sourceFrame
        super.init()
    }

    func transitionDuration(using transitionContext: (any UIViewControllerContextTransitioning)?) -> TimeInterval {
        0.45
    }

    func animateTransition(using transitionContext: any UIViewControllerContextTransitioning) {
        if isPresenting {
            animatePresentation(using: transitionContext)
        } else {
            animateDismissal(using: transitionContext)
        }
    }

    private func animatePresentation(using transitionContext: UIViewControllerContextTransitioning) {
        guard let toView = transitionContext.view(forKey: .to) else {
            transitionContext.completeTransition(false)
            return
        }

        let containerView = transitionContext.containerView
        let finalFrame = containerView.bounds

        let snapshot = UIView(frame: sourceFrame)
        snapshot.backgroundColor = .black
        snapshot.clipsToBounds = true

        let overlay = UIView(frame: containerView.bounds)
        overlay.backgroundColor = .black
        overlay.alpha = 0

        toView.frame = finalFrame
        toView.alpha = 0

        containerView.addSubview(overlay)
        containerView.addSubview(snapshot)
        containerView.addSubview(toView)

        let duration = transitionDuration(using: transitionContext)

        UIView.animate(
            withDuration: duration,
            delay: 0,
            usingSpringWithDamping: 0.85,
            initialSpringVelocity: 0,
            options: .curveEaseInOut,
            animations: {
                snapshot.frame = finalFrame
                overlay.alpha = 1
            },
            completion: { _ in
                toView.alpha = 1
                snapshot.removeFromSuperview()
                overlay.removeFromSuperview()
                transitionContext.completeTransition(!transitionContext.transitionWasCancelled)
            }
        )
    }

    private func animateDismissal(using transitionContext: UIViewControllerContextTransitioning) {
        guard let fromView = transitionContext.view(forKey: .from) else {
            transitionContext.completeTransition(false)
            return
        }

        let containerView = transitionContext.containerView

        let overlay = UIView(frame: containerView.bounds)
        overlay.backgroundColor = .black
        overlay.alpha = 1

        // Capture the actual video frame as a snapshot instead of a plain black view
        let snapshot: UIView
        if let captured = fromView.snapshotView(afterScreenUpdates: false) {
            captured.frame = fromView.frame
            captured.clipsToBounds = true
            snapshot = captured
        } else {
            let fallback = UIView(frame: fromView.frame)
            fallback.backgroundColor = .black
            fallback.clipsToBounds = true
            snapshot = fallback
        }

        containerView.insertSubview(overlay, belowSubview: fromView)
        containerView.insertSubview(snapshot, belowSubview: fromView)
        fromView.isHidden = true

        let duration = transitionDuration(using: transitionContext)

        UIView.animate(
            withDuration: duration,
            delay: 0,
            usingSpringWithDamping: 0.85,
            initialSpringVelocity: 0,
            options: .curveEaseInOut,
            animations: {
                snapshot.frame = self.sourceFrame
                overlay.alpha = 0
            },
            completion: { _ in
                overlay.removeFromSuperview()
                snapshot.removeFromSuperview()
                if transitionContext.transitionWasCancelled {
                    fromView.isHidden = false
                } else {
                    fromView.removeFromSuperview()
                }
                transitionContext.completeTransition(!transitionContext.transitionWasCancelled)
            }
        )
    }
}
