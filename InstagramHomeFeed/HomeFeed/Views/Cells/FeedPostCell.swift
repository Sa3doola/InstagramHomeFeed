import UIKit
import AVFoundation

protocol FeedPostCellDelegate: AnyObject {
    func feedPostCell(_ cell: FeedPostCell, didDoubleTapLikeAt point: CGPoint)
    func feedPostCell(_ cell: FeedPostCell, didTapLikeButton button: UIButton)
    func feedPostCellDidToggleCaption(_ cell: FeedPostCell)
    func feedPostCell(_ cell: FeedPostCell, didTapFullScreenWithPlayer player: AVPlayer, sourceFrame: CGRect)
}

final class FeedPostCell: UICollectionViewCell {

    static let reuseIdentifier = "FeedPostCell"

    weak var delegate: FeedPostCellDelegate?

    // MARK: - Subviews

    private let postHeaderView = PostHeaderView()

    let mediaContainer: UIView = {
        let view = UIView()
        view.clipsToBounds = true
        view.backgroundColor = .systemGray6
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let mediaImageView: UIImageView = {
        let iv = UIImageView()
        iv.contentMode = .scaleAspectFill
        iv.clipsToBounds = true
        iv.translatesAutoresizingMaskIntoConstraints = false
        return iv
    }()

    private let playerContainerView = PlayerContainerView()

    private let thumbnailImageView: UIImageView = {
        let iv = UIImageView()
        iv.contentMode = .scaleAspectFill
        iv.clipsToBounds = true
        iv.translatesAutoresizingMaskIntoConstraints = false
        return iv
    }()

    private let loadingSpinner: UIActivityIndicatorView = {
        let spinner = UIActivityIndicatorView(style: .medium)
        spinner.color = .white
        spinner.hidesWhenStopped = true
        spinner.translatesAutoresizingMaskIntoConstraints = false
        return spinner
    }()

    private let muteButton: UIButton = {
        let button = UIButton(type: .custom)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.backgroundColor = UIColor.black.withAlphaComponent(0.6)
        button.layer.cornerRadius = 15
        button.clipsToBounds = true
        let config = UIImage.SymbolConfiguration(pointSize: 14, weight: .medium)
        button.setImage(UIImage(systemName: "speaker.slash.fill", withConfiguration: config), for: .normal)
        button.tintColor = .white
        button.isHidden = true
        return button
    }()

    private let expandButton: UIButton = {
        let button = UIButton(type: .custom)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.backgroundColor = UIColor.black.withAlphaComponent(0.6)
        button.layer.cornerRadius = 15
        button.clipsToBounds = true
        let config = UIImage.SymbolConfiguration(pointSize: 12, weight: .medium)
        button.setImage(UIImage(systemName: "arrow.up.left.and.arrow.down.right", withConfiguration: config), for: .normal)
        button.tintColor = .white
        button.isHidden = true
        return button
    }()

    private let actionsBar = PostActionsBar()

    private let likesLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 14, weight: .bold)
        label.textColor = .label
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let captionView = ExpandableCaptionView()

    private let separator: UIView = {
        let view = UIView()
        view.backgroundColor = .separator
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    // MARK: - State

    var heartButton: UIButton { actionsBar.heartButton }
    private var currentPost: FeedPost?
    private var mediaContainerHeightConstraint: NSLayoutConstraint?
    private var imageLoadTaskId: UUID?
    private var thumbnailLoadTaskId: UUID?

    // MARK: - Init

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
        setupGestures()
        setupActions()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Setup

    private func setupViews() {
        contentView.backgroundColor = .systemBackground

        contentView.addSubview(postHeaderView)
        contentView.addSubview(mediaContainer)
        contentView.addSubview(actionsBar)
        contentView.addSubview(likesLabel)
        contentView.addSubview(captionView)
        contentView.addSubview(separator)

        mediaContainer.addSubview(mediaImageView)
        mediaContainer.addSubview(playerContainerView)
        mediaContainer.addSubview(thumbnailImageView)
        mediaContainer.addSubview(loadingSpinner)
        mediaContainer.addSubview(muteButton)
        mediaContainer.addSubview(expandButton)

        captionView.delegate = self

        mediaImageView.pinToEdges(of: mediaContainer)
        playerContainerView.pinToEdges(of: mediaContainer)
        thumbnailImageView.pinToEdges(of: mediaContainer)

        NSLayoutConstraint.activate([
            // Header
            postHeaderView.topAnchor.constraint(equalTo: contentView.topAnchor),
            postHeaderView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            postHeaderView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            postHeaderView.heightAnchor.constraint(equalToConstant: 54),

            // Media container
            mediaContainer.topAnchor.constraint(equalTo: postHeaderView.bottomAnchor),
            mediaContainer.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            mediaContainer.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),

            // Loading spinner
            loadingSpinner.centerXAnchor.constraint(equalTo: mediaContainer.centerXAnchor),
            loadingSpinner.centerYAnchor.constraint(equalTo: mediaContainer.centerYAnchor),

            // Mute button
            muteButton.bottomAnchor.constraint(equalTo: mediaContainer.bottomAnchor, constant: -12),
            muteButton.trailingAnchor.constraint(equalTo: mediaContainer.trailingAnchor, constant: -12),
            muteButton.widthAnchor.constraint(equalToConstant: 30),
            muteButton.heightAnchor.constraint(equalToConstant: 30),

            // Expand button
            expandButton.topAnchor.constraint(equalTo: mediaContainer.topAnchor, constant: 12),
            expandButton.trailingAnchor.constraint(equalTo: mediaContainer.trailingAnchor, constant: -12),
            expandButton.widthAnchor.constraint(equalToConstant: 30),
            expandButton.heightAnchor.constraint(equalToConstant: 30),

            // Actions bar
            actionsBar.topAnchor.constraint(equalTo: mediaContainer.bottomAnchor),
            actionsBar.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            actionsBar.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            actionsBar.heightAnchor.constraint(equalToConstant: 44),

            // Likes label
            likesLabel.topAnchor.constraint(equalTo: actionsBar.bottomAnchor, constant: 4),
            likesLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            likesLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),

            // Caption
            captionView.topAnchor.constraint(equalTo: likesLabel.bottomAnchor, constant: 4),
            captionView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            captionView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),

            // Separator
            separator.topAnchor.constraint(equalTo: captionView.bottomAnchor, constant: 12),
            separator.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            separator.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            separator.heightAnchor.constraint(equalToConstant: 0.5),
            separator.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
        ])
    }

    private func setupGestures() {
        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(handleDoubleTap(_:)))
        doubleTap.numberOfTapsRequired = 2
        mediaContainer.addGestureRecognizer(doubleTap)

        let singleTap = UITapGestureRecognizer(target: self, action: #selector(handleSingleTap(_:)))
        singleTap.numberOfTapsRequired = 1
        singleTap.require(toFail: doubleTap)
        mediaContainer.addGestureRecognizer(singleTap)

        mediaContainer.isUserInteractionEnabled = true
    }

    private func setupActions() {
        actionsBar.heartButton.addTarget(self, action: #selector(heartButtonTapped(_:)), for: .touchUpInside)
        muteButton.addTarget(self, action: #selector(muteButtonTapped), for: .touchUpInside)
        expandButton.addTarget(self, action: #selector(expandButtonTapped), for: .touchUpInside)
    }

    // MARK: - Configure

    func configure(with viewModel: PostCellViewModel) {
        currentPost = viewModel.post

        postHeaderView.configure(username: viewModel.username, avatarURL: viewModel.avatarURL)

        // Media container height
        mediaContainerHeightConstraint?.isActive = false
        mediaContainerHeightConstraint = mediaContainer.heightAnchor.constraint(
            equalTo: mediaContainer.widthAnchor,
            multiplier: 1.0 / viewModel.aspectRatio
        )
        mediaContainerHeightConstraint?.priority = .defaultHigh
        mediaContainerHeightConstraint?.isActive = true

        switch viewModel.mediaType {
        case .image:
            mediaImageView.isHidden = false
            playerContainerView.isHidden = true
            thumbnailImageView.isHidden = true
            muteButton.isHidden = true
            expandButton.isHidden = true

            imageLoadTaskId = ImageLoaderService.shared.loadImage(from: viewModel.mediaURL) { [weak self] image in
                self?.mediaImageView.image = image
            }

        case .video:
            mediaImageView.isHidden = true
            playerContainerView.isHidden = false
            thumbnailImageView.isHidden = false
            thumbnailImageView.alpha = 1
            muteButton.isHidden = false
            expandButton.isHidden = false

            if let thumbURL = viewModel.thumbnailURL {
                thumbnailLoadTaskId = ImageLoaderService.shared.loadImage(from: thumbURL) { [weak self] image in
                    self?.thumbnailImageView.image = image
                }
            }
            updateMuteButton(isMuted: VideoPlaybackManager.shared.isMuted)
        }

        actionsBar.setLiked(viewModel.isLiked)
        likesLabel.text = viewModel.likesText
        captionView.configure(username: viewModel.username, caption: viewModel.caption)
    }

    // MARK: - Player Management

    func attachPlayer(_ player: AVPlayer, layer: AVPlayerLayer) {
        playerContainerView.attachLayer(layer)
    }

    func detachPlayer() {
        playerContainerView.detachLayer()
    }

    func hideThumbnail(animated: Bool) {
        loadingSpinner.stopAnimating()
        if animated {
            UIView.animate(withDuration: 0.3) {
                self.thumbnailImageView.alpha = 0
            }
        } else {
            thumbnailImageView.alpha = 0
        }
    }

    func showLoadingSpinner() {
        loadingSpinner.startAnimating()
    }

    func hideLoadingSpinner() {
        loadingSpinner.stopAnimating()
    }

    func showThumbnail() {
        thumbnailImageView.alpha = 1
    }

    func updateMuteButton(isMuted: Bool) {
        let config = UIImage.SymbolConfiguration(pointSize: 14, weight: .medium)
        let symbolName = isMuted ? "speaker.slash.fill" : "speaker.fill"
        muteButton.setImage(UIImage(systemName: symbolName, withConfiguration: config), for: .normal)
    }

    func updateLikeState(isLiked: Bool, likeCount: Int, animated: Bool) {
        actionsBar.setLiked(isLiked, animated: animated)
        likesLabel.text = "\(likeCount) likes"
    }

    // MARK: - Reuse

    override func prepareForReuse() {
        super.prepareForReuse()

        if let taskId = imageLoadTaskId {
            ImageLoaderService.shared.cancel(taskId: taskId)
            imageLoadTaskId = nil
        }
        if let taskId = thumbnailLoadTaskId {
            ImageLoaderService.shared.cancel(taskId: taskId)
            thumbnailLoadTaskId = nil
        }

        VideoPlaybackManager.shared.detachFromCell(self)

        loadingSpinner.stopAnimating()
        mediaImageView.image = nil
        thumbnailImageView.image = nil
        thumbnailImageView.alpha = 1

        actionsBar.setLiked(false)
        captionView.resetState()

        muteButton.isHidden = true
        expandButton.isHidden = true
        playerContainerView.isHidden = true
        mediaImageView.isHidden = false

        currentPost = nil
    }

    // MARK: - Gestures

    @objc private func handleDoubleTap(_ gesture: UITapGestureRecognizer) {
        let point = gesture.location(in: mediaContainer)
        delegate?.feedPostCell(self, didDoubleTapLikeAt: point)
    }

    @objc private func handleSingleTap(_ gesture: UITapGestureRecognizer) {
        guard currentPost?.mediaType == .video else { return }
        let isMuted = VideoPlaybackManager.shared.toggleMute()
        updateMuteButton(isMuted: isMuted)
        showMuteIndicator(isMuted: isMuted)
    }

    @objc private func heartButtonTapped(_ button: UIButton) {
        delegate?.feedPostCell(self, didTapLikeButton: button)
    }

    @objc private func muteButtonTapped() {
        let isMuted = VideoPlaybackManager.shared.toggleMute()
        updateMuteButton(isMuted: isMuted)
        showMuteIndicator(isMuted: isMuted)
    }

    @objc private func expandButtonTapped() {
        guard let player = VideoPlaybackManager.shared.currentPlayer,
              VideoPlaybackManager.shared.currentCell === self else { return }
        let sourceFrame = mediaContainer.convert(mediaContainer.bounds, to: nil)
        delegate?.feedPostCell(self, didTapFullScreenWithPlayer: player, sourceFrame: sourceFrame)
    }

    // MARK: - Mute Indicator

    private func showMuteIndicator(isMuted: Bool) {
        let config = UIImage.SymbolConfiguration(pointSize: 50, weight: .medium)
        let symbolName = isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill"
        let indicatorView = UIImageView(image: UIImage(systemName: symbolName, withConfiguration: config))
        indicatorView.tintColor = .white
        indicatorView.layer.shadowColor = UIColor.black.cgColor
        indicatorView.layer.shadowOpacity = 0.5
        indicatorView.layer.shadowOffset = .zero
        indicatorView.layer.shadowRadius = 10
        indicatorView.sizeToFit()
        indicatorView.center = CGPoint(x: mediaContainer.bounds.midX, y: mediaContainer.bounds.midY)
        indicatorView.transform = CGAffineTransform(scaleX: 0.5, y: 0.5)
        indicatorView.alpha = 0
        mediaContainer.addSubview(indicatorView)

        UIView.animate(withDuration: 0.15, animations: {
            indicatorView.transform = .identity
            indicatorView.alpha = 1
        }) { _ in
            UIView.animate(withDuration: 0.3, delay: 0.3, animations: {
                indicatorView.alpha = 0
            }) { _ in
                indicatorView.removeFromSuperview()
            }
        }
    }
}

// MARK: - ExpandableCaptionViewDelegate

extension FeedPostCell: ExpandableCaptionViewDelegate {
    func expandableCaptionViewDidToggle(_ view: ExpandableCaptionView) {
        delegate?.feedPostCellDidToggleCaption(self)
    }
}
