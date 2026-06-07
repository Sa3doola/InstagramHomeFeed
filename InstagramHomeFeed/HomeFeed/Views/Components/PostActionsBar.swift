import UIKit

final class PostActionsBar: UIView {

    let heartButton: UIButton = {
        let button = UIButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 24, weight: .regular)
        button.setImage(UIImage(systemName: "heart", withConfiguration: config), for: .normal)
        button.tintColor = .label
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    let commentButton: UIButton = {
        let button = UIButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 24, weight: .regular)
        button.setImage(UIImage(systemName: "bubble.right", withConfiguration: config), for: .normal)
        button.tintColor = .label
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    let shareButton: UIButton = {
        let button = UIButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 24, weight: .regular)
        button.setImage(UIImage(systemName: "paperplane", withConfiguration: config), for: .normal)
        button.tintColor = .label
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    let bookmarkButton: UIButton = {
        let button = UIButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 24, weight: .regular)
        button.setImage(UIImage(systemName: "bookmark", withConfiguration: config), for: .normal)
        button.tintColor = .label
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupViews() {
        translatesAutoresizingMaskIntoConstraints = false

        let leftStack = UIStackView(arrangedSubviews: [heartButton, commentButton, shareButton])
        leftStack.axis = .horizontal
        leftStack.spacing = 16
        leftStack.alignment = .center
        leftStack.translatesAutoresizingMaskIntoConstraints = false

        addSubview(leftStack)
        addSubview(bookmarkButton)

        NSLayoutConstraint.activate([
            heartButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 44),
            heartButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
            commentButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 44),
            commentButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
            shareButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 44),
            shareButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),

            leftStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            leftStack.centerYAnchor.constraint(equalTo: centerYAnchor),

            bookmarkButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            bookmarkButton.centerYAnchor.constraint(equalTo: centerYAnchor),
            bookmarkButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 44),
            bookmarkButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44)
        ])
    }

    func setLiked(_ isLiked: Bool, animated: Bool = false) {
        let config = UIImage.SymbolConfiguration(pointSize: 24, weight: .regular)
        let imageName = isLiked ? "heart.fill" : "heart"
        heartButton.setImage(UIImage(systemName: imageName, withConfiguration: config), for: .normal)
        heartButton.tintColor = isLiked ? .systemRed : .label

        if animated && isLiked {
            UIView.animate(withDuration: 0.15, animations: {
                self.heartButton.transform = CGAffineTransform(scaleX: 1.3, y: 1.3)
            }, completion: { _ in
                UIView.animate(withDuration: 0.15) {
                    self.heartButton.transform = .identity
                }
            })
        }
    }
}
