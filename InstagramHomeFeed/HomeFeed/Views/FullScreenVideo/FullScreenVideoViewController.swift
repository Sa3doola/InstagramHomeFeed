import UIKit
import AVFoundation

final class FullScreenVideoViewController: UIViewController {

    // MARK: - Properties

    private let player: AVPlayer
    private let playerLayer: AVPlayerLayer
    private let post: FeedPost
    private let sourceFrame: CGRect

    private let swipeToDismiss = SwipeToDismissInteractionController()
    private var timeObserver: Any?
    private var controlsTimer: Timer?
    private var controlsVisible = true
    private var hasHandedOff = false

    var onDismiss: ((AVPlayer, AVPlayerLayer) -> Void)?

    // MARK: - Views

    private let playerView: UIView = {
        let view = UIView()
        view.backgroundColor = .black
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let controlsOverlay: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let closeButton: UIButton = {
        let button = UIButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 28, weight: .medium)
        button.setImage(UIImage(systemName: "xmark.circle.fill", withConfiguration: config), for: .normal)
        button.tintColor = .white
        button.alpha = 0.85
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let playPauseButton: UIButton = {
        let button = UIButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 60, weight: .regular)
        button.setImage(UIImage(systemName: "pause.circle.fill", withConfiguration: config), for: .normal)
        button.tintColor = .white
        button.alpha = 0.85
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let timelineSlider: UISlider = {
        let slider = UISlider()
        slider.minimumTrackTintColor = .white
        slider.maximumTrackTintColor = UIColor.white.withAlphaComponent(0.3)
        slider.translatesAutoresizingMaskIntoConstraints = false
        return slider
    }()

    private let currentTimeLabel: UILabel = {
        let label = UILabel()
        label.text = "0:00"
        label.font = .systemFont(ofSize: 12)
        label.textColor = .white
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let durationLabel: UILabel = {
        let label = UILabel()
        label.text = "0:00"
        label.font = .systemFont(ofSize: 12)
        label.textColor = .white
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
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
        return button
    }()

    // MARK: - Init

    init(player: AVPlayer, playerLayer: AVPlayerLayer, post: FeedPost, sourceFrame: CGRect) {
        self.player = player
        self.playerLayer = playerLayer
        self.post = post
        self.sourceFrame = sourceFrame
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .custom
        transitioningDelegate = self
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        setupViews()
        setupActions()
        setupPlayerLayer()
        setupTimeObserver()
        updateMuteButton()

        swipeToDismiss.attach(to: self)
        scheduleControlsHide()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        playerLayer.frame = playerView.bounds
        CATransaction.commit()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // Works for both close-button and swipe-to-dismiss.
        // Only hands off if the transition completes (not cancelled).
        transitionCoordinator?.animate(alongsideTransition: nil) { [weak self] context in
            if !context.isCancelled {
                self?.performHandOff()
            }
        }
    }

    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var shouldAutorotate: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .allButUpsideDown }

    // MARK: - Setup

    private func setupViews() {
        view.addSubview(playerView)
        view.addSubview(controlsOverlay)

        controlsOverlay.addSubview(closeButton)
        controlsOverlay.addSubview(playPauseButton)
        controlsOverlay.addSubview(timelineSlider)
        controlsOverlay.addSubview(currentTimeLabel)
        controlsOverlay.addSubview(durationLabel)
        controlsOverlay.addSubview(muteButton)

        playerView.pinToEdges(of: view)
        controlsOverlay.pinToEdges(of: view)

        NSLayoutConstraint.activate([
            closeButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            closeButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            closeButton.widthAnchor.constraint(equalToConstant: 44),
            closeButton.heightAnchor.constraint(equalToConstant: 44),

            playPauseButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            playPauseButton.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            playPauseButton.widthAnchor.constraint(equalToConstant: 80),
            playPauseButton.heightAnchor.constraint(equalToConstant: 80),

            currentTimeLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            currentTimeLabel.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),

            durationLabel.trailingAnchor.constraint(equalTo: muteButton.leadingAnchor, constant: -12),
            durationLabel.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),

            timelineSlider.leadingAnchor.constraint(equalTo: currentTimeLabel.trailingAnchor, constant: 8),
            timelineSlider.trailingAnchor.constraint(equalTo: durationLabel.leadingAnchor, constant: -8),
            timelineSlider.centerYAnchor.constraint(equalTo: currentTimeLabel.centerYAnchor),

            muteButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            muteButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12),
            muteButton.widthAnchor.constraint(equalToConstant: 30),
            muteButton.heightAnchor.constraint(equalToConstant: 30)
        ])

        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(toggleControls))
        controlsOverlay.addGestureRecognizer(tapGesture)
    }

    private func setupActions() {
        closeButton.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        playPauseButton.addTarget(self, action: #selector(playPauseTapped), for: .touchUpInside)
        muteButton.addTarget(self, action: #selector(muteTapped), for: .touchUpInside)
        timelineSlider.addTarget(self, action: #selector(sliderValueChanged(_:)), for: .valueChanged)
        timelineSlider.addTarget(self, action: #selector(sliderTouchBegan), for: .touchDown)
        timelineSlider.addTarget(self, action: #selector(sliderTouchEnded), for: [.touchUpInside, .touchUpOutside])
    }

    private func setupPlayerLayer() {
        playerLayer.videoGravity = .resizeAspect
        playerView.layer.addSublayer(playerLayer)
    }

    private func setupTimeObserver() {
        let interval = CMTime(seconds: 0.5, preferredTimescale: CMTimeScale(NSEC_PER_SEC))
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            guard let self = self else { return }
            self.currentTimeLabel.text = time.formattedString

            if let duration = self.player.currentItem?.duration, duration.isValid, !duration.isIndefinite {
                let durationSeconds = CMTimeGetSeconds(duration)
                let currentSeconds = CMTimeGetSeconds(time)
                self.durationLabel.text = duration.formattedString
                if durationSeconds > 0, !self.timelineSlider.isTracking {
                    self.timelineSlider.value = Float(currentSeconds / durationSeconds)
                }
            }
        }
    }

    // MARK: - Controls

    @objc private func toggleControls() {
        controlsVisible.toggle()
        UIView.animate(withDuration: 0.25) {
            self.closeButton.alpha = self.controlsVisible ? 0.85 : 0
            self.playPauseButton.alpha = self.controlsVisible ? 0.85 : 0
            self.timelineSlider.alpha = self.controlsVisible ? 1 : 0
            self.currentTimeLabel.alpha = self.controlsVisible ? 1 : 0
            self.durationLabel.alpha = self.controlsVisible ? 1 : 0
        }
        if controlsVisible {
            scheduleControlsHide()
        } else {
            controlsTimer?.invalidate()
        }
    }

    private func scheduleControlsHide() {
        controlsTimer?.invalidate()
        controlsTimer = Timer.scheduledTimer(withTimeInterval: 3, repeats: false) { [weak self] _ in
            guard let self = self, self.controlsVisible else { return }
            self.controlsVisible = false
            UIView.animate(withDuration: 0.25) {
                self.closeButton.alpha = 0
                self.playPauseButton.alpha = 0
                self.timelineSlider.alpha = 0
                self.currentTimeLabel.alpha = 0
                self.durationLabel.alpha = 0
            }
        }
    }

    @objc private func closeTapped() {
        dismiss(animated: true)
    }

    @objc private func playPauseTapped() {
        if player.rate > 0 {
            player.pause()
            let config = UIImage.SymbolConfiguration(pointSize: 60, weight: .regular)
            playPauseButton.setImage(UIImage(systemName: "play.circle.fill", withConfiguration: config), for: .normal)
        } else {
            player.play()
            let config = UIImage.SymbolConfiguration(pointSize: 60, weight: .regular)
            playPauseButton.setImage(UIImage(systemName: "pause.circle.fill", withConfiguration: config), for: .normal)
            scheduleControlsHide()
        }
    }

    @objc private func muteTapped() {
        let isMuted = VideoPlaybackManager.shared.toggleMute()
        player.isMuted = isMuted
        updateMuteButton()
    }

    private func updateMuteButton() {
        let isMuted = VideoPlaybackManager.shared.isMuted
        let config = UIImage.SymbolConfiguration(pointSize: 14, weight: .medium)
        let symbolName = isMuted ? "speaker.slash.fill" : "speaker.fill"
        muteButton.setImage(UIImage(systemName: symbolName, withConfiguration: config), for: .normal)
    }

    @objc private func sliderValueChanged(_ slider: UISlider) {
        guard let duration = player.currentItem?.duration, duration.isValid, !duration.isIndefinite else { return }
        let durationSeconds = CMTimeGetSeconds(duration)
        let newTime = CMTime(seconds: Double(slider.value) * durationSeconds, preferredTimescale: 600)
        player.seek(to: newTime, toleranceBefore: .zero, toleranceAfter: .zero)
    }

    @objc private func sliderTouchBegan() {
        player.pause()
    }

    @objc private func sliderTouchEnded() {
        player.play()
        let config = UIImage.SymbolConfiguration(pointSize: 60, weight: .regular)
        playPauseButton.setImage(UIImage(systemName: "pause.circle.fill", withConfiguration: config), for: .normal)
    }

    private func performHandOff() {
        guard !hasHandedOff else { return }
        hasHandedOff = true

        if let observer = timeObserver {
            player.removeTimeObserver(observer)
            timeObserver = nil
        }
        controlsTimer?.invalidate()

        // Remove player layer from this view and hand it back to the feed cell
        playerLayer.removeFromSuperlayer()
        onDismiss?(player, playerLayer)
    }

    deinit {
        // Safety net: if viewWillDisappear path didn't fire (edge case)
        performHandOff()
    }
}

// MARK: - UIViewControllerTransitioningDelegate

extension FullScreenVideoViewController: UIViewControllerTransitioningDelegate {

    func animationController(
        forPresented presented: UIViewController,
        presenting: UIViewController,
        source: UIViewController
    ) -> (any UIViewControllerAnimatedTransitioning)? {
        VideoZoomTransitionAnimator(isPresenting: true, sourceFrame: sourceFrame)
    }

    func animationController(forDismissed dismissed: UIViewController) -> (any UIViewControllerAnimatedTransitioning)? {
        VideoZoomTransitionAnimator(isPresenting: false, sourceFrame: sourceFrame)
    }

    func interactionControllerForDismissal(
        using animator: any UIViewControllerAnimatedTransitioning
    ) -> (any UIViewControllerInteractiveTransitioning)? {
        swipeToDismiss.interactionInProgress ? swipeToDismiss : nil
    }
}
