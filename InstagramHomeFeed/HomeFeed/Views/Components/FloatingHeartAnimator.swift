import UIKit

final class FloatingHeartAnimator {

    static func animateHeart(
        from tapPoint: CGPoint,
        in sourceView: UIView,
        toLikeButton likeButton: UIButton,
        alreadyLiked: Bool,
        completion: @escaping () -> Void
    ) {
        let heartConfig = UIImage.SymbolConfiguration(pointSize: 80, weight: .regular)
        let heartView = UIImageView(image: UIImage(systemName: "heart.fill", withConfiguration: heartConfig))
        heartView.tintColor = .white
        heartView.frame.size = CGSize(width: 80, height: 80)

        heartView.layer.shadowColor = UIColor.black.cgColor
        heartView.layer.shadowOpacity = 0.5
        heartView.layer.shadowOffset = .zero
        heartView.layer.shadowRadius = 10

        sourceView.addSubview(heartView)
        heartView.center = tapPoint
        heartView.transform = CGAffineTransform(scaleX: 0.1, y: 0.1)
        heartView.alpha = 1

        // Phase 1 — Pop in
        UIView.animate(
            withDuration: 0.35,
            delay: 0,
            usingSpringWithDamping: 0.5,
            initialSpringVelocity: 0.8,
            options: .curveEaseOut,
            animations: {
                heartView.transform = .identity
            }
        )

        if !alreadyLiked {
            // Phase 2 — Fly to like button
            let target = likeButton.superview!.convert(likeButton.center, to: sourceView)
            UIView.animate(
                withDuration: 0.4,
                delay: 0.2,
                options: .curveEaseIn,
                animations: {
                    heartView.center = target
                    heartView.transform = CGAffineTransform(scaleX: 0.15, y: 0.15)
                    heartView.alpha = 0
                },
                completion: { _ in
                    heartView.removeFromSuperview()
                }
            )

            // Pulse the like button
            UIView.animate(
                withDuration: 0.15,
                delay: 0.55,
                animations: {
                    likeButton.transform = CGAffineTransform(scaleX: 1.3, y: 1.3)
                },
                completion: { _ in
                    UIView.animate(withDuration: 0.15) {
                        likeButton.transform = .identity
                    }
                    completion()
                }
            )
        } else {
            // Already liked — fade out in place
            UIView.animate(
                withDuration: 0.3,
                delay: 0.3,
                animations: {
                    heartView.alpha = 0
                    heartView.transform = CGAffineTransform(scaleX: 1.3, y: 1.3)
                },
                completion: { _ in
                    heartView.removeFromSuperview()
                    completion()
                }
            )
        }
    }
}
