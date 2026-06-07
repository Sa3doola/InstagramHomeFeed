import UIKit

final class CircularAvatarImageView: UIImageView {

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        contentMode = .scaleAspectFill
        clipsToBounds = true
        layer.borderWidth = 0.5
        layer.borderColor = UIColor.systemGray4.cgColor
        backgroundColor = .systemGray5
        translatesAutoresizingMaskIntoConstraints = false

        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: CircularAvatarImageView, _: UITraitCollection) in
            view.layer.borderColor = UIColor.systemGray4.cgColor
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.width / 2
    }
}
