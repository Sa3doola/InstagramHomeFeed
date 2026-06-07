import UIKit

protocol ExpandableCaptionViewDelegate: AnyObject {
    func expandableCaptionViewDidToggle(_ view: ExpandableCaptionView)
}

final class ExpandableCaptionView: UIView {

    weak var delegate: ExpandableCaptionViewDelegate?

    private let captionLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 2
        label.lineBreakMode = .byTruncatingTail
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let moreButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("more", for: .normal)
        button.setTitleColor(.systemGray, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 14)
        button.contentHorizontalAlignment = .leading
        button.translatesAutoresizingMaskIntoConstraints = false
        button.isHidden = true
        return button
    }()

    private var isExpanded = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupViews() {
        translatesAutoresizingMaskIntoConstraints = false

        addSubview(captionLabel)
        addSubview(moreButton)

        NSLayoutConstraint.activate([
            captionLabel.topAnchor.constraint(equalTo: topAnchor),
            captionLabel.leadingAnchor.constraint(equalTo: leadingAnchor),
            captionLabel.trailingAnchor.constraint(equalTo: trailingAnchor),

            moreButton.topAnchor.constraint(equalTo: captionLabel.bottomAnchor, constant: 2),
            moreButton.leadingAnchor.constraint(equalTo: leadingAnchor),
            moreButton.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        moreButton.addTarget(self, action: #selector(toggleExpansion), for: .touchUpInside)
    }

    func configure(username: String, caption: String) {
        let attributedString = NSMutableAttributedString()

        let usernameAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 14, weight: .bold),
            .foregroundColor: UIColor.label
        ]
        attributedString.append(NSAttributedString(string: username, attributes: usernameAttrs))
        attributedString.append(NSAttributedString(string: " ", attributes: usernameAttrs))

        let captionAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 14, weight: .regular),
            .foregroundColor: UIColor.label
        ]
        attributedString.append(NSAttributedString(string: caption, attributes: captionAttrs))

        captionLabel.attributedText = attributedString
        isExpanded = false
        captionLabel.numberOfLines = 2
        moreButton.setTitle("more", for: .normal)
    }

    func resetState() {
        isExpanded = false
        captionLabel.numberOfLines = 2
        moreButton.setTitle("more", for: .normal)
        moreButton.isHidden = true
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        updateMoreButtonVisibility()
    }

    private func updateMoreButtonVisibility() {
        guard !isExpanded, captionLabel.bounds.width > 0 else {
            if isExpanded {
                moreButton.isHidden = false
            }
            return
        }

        guard let attributedText = captionLabel.attributedText else {
            moreButton.isHidden = true
            return
        }

        let maxSize = CGSize(width: captionLabel.bounds.width, height: .greatestFiniteMagnitude)
        let fullRect = attributedText.boundingRect(
            with: maxSize,
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            context: nil
        )
        let constrainedSize = captionLabel.sizeThatFits(maxSize)
        let isTruncated = ceil(fullRect.height) > ceil(constrainedSize.height) + 1

        moreButton.isHidden = !isTruncated
    }

    @objc private func toggleExpansion() {
        isExpanded.toggle()
        captionLabel.numberOfLines = isExpanded ? 0 : 2
        moreButton.setTitle(isExpanded ? "less" : "more", for: .normal)
        delegate?.expandableCaptionViewDidToggle(self)
    }
}
