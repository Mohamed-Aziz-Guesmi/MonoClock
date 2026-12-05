import UIKit

protocol ControlsOverlayDelegate: AnyObject {
    func controlsDidSelectMode(_ mode: AppMode)
    func controlsDidToggle24Hour()
    func controlsDidToggleSeconds()
    func controlsDidToggleDim()
    func controlsDidTapTimerSet()
    func controlsDidTapTimerStartPause()
    func controlsDidTapTimerReset()
    func controlsDidTapChronoLap()
    func controlsDidTapChronoStartPause()
    func controlsDidTapChronoReset()
}

final class ControlsOverlayView: UIView {
    weak var delegate: ControlsOverlayDelegate?

    // MARK: - Top Mode Bar
    private let topBar = UIView()
    private var modeButtons: [UIButton] = []
    private let modeIndicator = UIView()

    // MARK: - Bottom Contextual Controls
    private let bottomStack = UIStackView()

    // Clock buttons
    private let formatButton = UIButton(type: .system)
    private let secondsButton = UIButton(type: .system)
    private let dimButton = UIButton(type: .system)

    // Timer buttons
    private let timerSetButton = UIButton(type: .system)
    private let timerPrimaryButton = UIButton(type: .system)
    private let timerResetButton = UIButton(type: .system)

    // Chrono buttons
    private let chronoLapButton = UIButton(type: .system)
    private let chronoPrimaryButton = UIButton(type: .system)
    private let chronoResetButton = UIButton(type: .system)

    private var currentMode: AppMode = .clock
    private var isControlsVisible: Bool = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupViews()
    }

    /// Pass touches outside buttons through to the parent view so tapping empty black space hides the overlay.
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard isControlsVisible, alpha > 0.05 else { return nil }
        let hitView = super.hitTest(point, with: event)
        if hitView === self || hitView === topBar || hitView === bottomStack {
            return nil
        }
        return hitView
    }

    private func setupViews() {
        backgroundColor = .clear
        alpha = 0

        // Top mode selector
        topBar.translatesAutoresizingMaskIntoConstraints = false
        addSubview(topBar)

        let modeStack = UIStackView()
        modeStack.axis = .horizontal
        modeStack.distribution = .equalSpacing
        modeStack.alignment = .center
        modeStack.spacing = 28
        modeStack.translatesAutoresizingMaskIntoConstraints = false
        topBar.addSubview(modeStack)

        for mode in AppMode.allCases {
            let button = UIButton(type: .system)
            button.tag = mode.rawValue
            button.contentEdgeInsets = UIEdgeInsets(top: 10, left: 6, bottom: 10, right: 6)
            button.addTarget(self, action: #selector(modeButtonTapped(_:)), for: .touchUpInside)
            modeButtons.append(button)
            modeStack.addArrangedSubview(button)
        }

        modeIndicator.backgroundColor = .white
        modeIndicator.layer.cornerRadius = 1
        topBar.addSubview(modeIndicator)

        // Bottom contextual bar
        bottomStack.axis = .horizontal
        bottomStack.distribution = .equalCentering
        bottomStack.alignment = .center
        bottomStack.spacing = 20
        bottomStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(bottomStack)

        configureSecondaryButton(formatButton, title: "24H", action: #selector(toggle24HourTapped))
        configureSecondaryButton(secondsButton, title: "SEC", action: #selector(toggleSecondsTapped))
        configureSecondaryButton(dimButton, title: "DIM", action: #selector(toggleDimTapped))

        configureSecondaryButton(timerSetButton, title: "SET", action: #selector(timerSetTapped))
        configurePrimaryPillButton(timerPrimaryButton, title: "START", action: #selector(timerStartPauseTapped))
        configureSecondaryButton(timerResetButton, title: "RESET", action: #selector(timerResetTapped))

        configureSecondaryButton(chronoLapButton, title: "LAP", action: #selector(chronoLapTapped))
        configurePrimaryPillButton(chronoPrimaryButton, title: "START", action: #selector(chronoStartPauseTapped))
        configureSecondaryButton(chronoResetButton, title: "RESET", action: #selector(chronoResetTapped))

        let topAnchorGuide: NSLayoutYAxisAnchor
        let bottomAnchorGuide: NSLayoutYAxisAnchor
        if #available(iOS 11.0, *) {
            topAnchorGuide = safeAreaLayoutGuide.topAnchor
            bottomAnchorGuide = safeAreaLayoutGuide.bottomAnchor
        } else {
            topAnchorGuide = topAnchor
            bottomAnchorGuide = bottomAnchor
        }

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: topAnchorGuide, constant: 14),
            topBar.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20),
            topBar.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20),
            topBar.heightAnchor.constraint(equalToConstant: 44),

            modeStack.centerXAnchor.constraint(equalTo: topBar.centerXAnchor),
            modeStack.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),

            bottomStack.bottomAnchor.constraint(equalTo: bottomAnchorGuide, constant: -20),
            bottomStack.centerXAnchor.constraint(equalTo: centerXAnchor),
            bottomStack.heightAnchor.constraint(equalToConstant: 44)
        ])

        updateModeButtonStyles()
        rebuildBottomControls(for: .clock)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        positionModeIndicator(animated: false)
    }

    // MARK: - Public API

    var visible: Bool {
        return isControlsVisible
    }

    func setVisible(_ visible: Bool, animated: Bool) {
        isControlsVisible = visible
        let targetAlpha: CGFloat = visible ? 1.0 : 0.0
        if animated {
            UIView.animate(withDuration: 0.24, delay: 0, options: [.beginFromCurrentState, .curveEaseOut], animations: {
                self.alpha = targetAlpha
            }, completion: nil)
        } else {
            alpha = targetAlpha
        }
    }

    func setMode(_ mode: AppMode, animated: Bool) {
        currentMode = mode
        updateModeButtonStyles()
        rebuildBottomControls(for: mode)
        layoutIfNeeded()
        positionModeIndicator(animated: animated)
    }

    func updateClockState(use24Hour: Bool, showSeconds: Bool, dimmed: Bool) {
        setStyledTitle(use24Hour ? "24H" : "12H", on: formatButton, active: true)
        setStyledTitle("SEC", on: secondsButton, active: showSeconds)
        setStyledTitle("DIM", on: dimButton, active: dimmed)
    }

    func updateTimerState(state: TimerEngine.State) {
        switch state {
        case .running:
            setStyledTitle("PAUSE", on: timerPrimaryButton, active: true)
            timerSetButton.isEnabled = false
            timerSetButton.alpha = 0.28
            timerResetButton.isEnabled = true
            timerResetButton.alpha = 1.0
        case .paused:
            setStyledTitle("RESUME", on: timerPrimaryButton, active: true)
            timerSetButton.isEnabled = true
            timerSetButton.alpha = 1.0
            timerResetButton.isEnabled = true
            timerResetButton.alpha = 1.0
        case .idle:
            setStyledTitle("START", on: timerPrimaryButton, active: true)
            timerSetButton.isEnabled = true
            timerSetButton.alpha = 1.0
            timerResetButton.isEnabled = false
            timerResetButton.alpha = 0.28
        case .finished:
            setStyledTitle("RESTART", on: timerPrimaryButton, active: true)
            timerSetButton.isEnabled = true
            timerSetButton.alpha = 1.0
            timerResetButton.isEnabled = true
            timerResetButton.alpha = 1.0
        }
    }

    func updateChronoState(isRunning: Bool, hasStarted: Bool) {
        setStyledTitle(isRunning ? "PAUSE" : (hasStarted ? "RESUME" : "START"), on: chronoPrimaryButton, active: true)
        chronoLapButton.isEnabled = isRunning
        chronoLapButton.alpha = isRunning ? 1.0 : 0.28
        chronoResetButton.isEnabled = hasStarted
        chronoResetButton.alpha = hasStarted ? 1.0 : 0.28
    }

    // MARK: - Styling Helpers

    private func configureSecondaryButton(_ button: UIButton, title: String, action: Selector) {
        button.contentEdgeInsets = UIEdgeInsets(top: 10, left: 16, bottom: 10, right: 16)
        button.addTarget(self, action: action, for: .touchUpInside)
        setStyledTitle(title, on: button, active: false)
    }

    private func configurePrimaryPillButton(_ button: UIButton, title: String, action: Selector) {
        button.contentEdgeInsets = UIEdgeInsets(top: 9, left: 26, bottom: 9, right: 26)
        button.layer.cornerRadius = 18
        button.layer.borderWidth = 1.0
        button.layer.borderColor = UIColor(white: 1.0, alpha: 0.45).cgColor
        button.backgroundColor = UIColor(white: 1.0, alpha: 0.06)
        button.addTarget(self, action: action, for: .touchUpInside)
        setStyledTitle(title, on: button, active: true)
    }

    private func setStyledTitle(_ title: String, on button: UIButton, active: Bool) {
        let color = active ? UIColor.white : UIColor(white: 1.0, alpha: 0.42)
        let attributed = NSAttributedString(
            string: title,
            attributes: [
                .font: UIFont.systemFont(ofSize: 13, weight: active ? .medium : .regular),
                .foregroundColor: color,
                .kern: 1.8
            ]
        )
        button.setAttributedTitle(attributed, for: .normal)
    }

    private func updateModeButtonStyles() {
        for button in modeButtons {
            guard let mode = AppMode(rawValue: button.tag) else { continue }
            let isSelected = (mode == currentMode)
            setStyledTitle(mode.title, on: button, active: isSelected)
        }
    }

    private func positionModeIndicator(animated: Bool) {
        guard currentMode.rawValue < modeButtons.count else { return }
        let selectedButton = modeButtons[currentMode.rawValue]
        let converted = selectedButton.convert(selectedButton.bounds, to: topBar)
        guard converted.width > 0 else { return }

        let indicatorWidth: CGFloat = 18
        let targetFrame = CGRect(
            x: converted.midX - indicatorWidth * 0.5,
            y: converted.maxY - 3,
            width: indicatorWidth,
            height: 1.5
        )

        if animated {
            UIView.animate(withDuration: 0.22, delay: 0, options: [.curveEaseOut], animations: {
                self.modeIndicator.frame = targetFrame
            }, completion: nil)
        } else {
            modeIndicator.frame = targetFrame
        }
    }

    private func rebuildBottomControls(for mode: AppMode) {
        for view in bottomStack.arrangedSubviews {
            bottomStack.removeArrangedSubview(view)
            view.removeFromSuperview()
        }

        switch mode {
        case .clock:
            bottomStack.addArrangedSubview(formatButton)
            bottomStack.addArrangedSubview(secondsButton)
            bottomStack.addArrangedSubview(dimButton)
        case .timer:
            bottomStack.addArrangedSubview(timerSetButton)
            bottomStack.addArrangedSubview(timerPrimaryButton)
            bottomStack.addArrangedSubview(timerResetButton)
        case .chrono:
            bottomStack.addArrangedSubview(chronoLapButton)
            bottomStack.addArrangedSubview(chronoPrimaryButton)
            bottomStack.addArrangedSubview(chronoResetButton)
        }
    }

    // MARK: - Actions

    @objc private func modeButtonTapped(_ sender: UIButton) {
        guard let mode = AppMode(rawValue: sender.tag) else { return }
        delegate?.controlsDidSelectMode(mode)
    }

    @objc private func toggle24HourTapped() { delegate?.controlsDidToggle24Hour() }
    @objc private func toggleSecondsTapped() { delegate?.controlsDidToggleSeconds() }
    @objc private func toggleDimTapped() { delegate?.controlsDidToggleDim() }
    @objc private func timerSetTapped() { delegate?.controlsDidTapTimerSet() }
    @objc private func timerStartPauseTapped() { delegate?.controlsDidTapTimerStartPause() }
    @objc private func timerResetTapped() { delegate?.controlsDidTapTimerReset() }
    @objc private func chronoLapTapped() { delegate?.controlsDidTapChronoLap() }
    @objc private func chronoStartPauseTapped() { delegate?.controlsDidTapChronoStartPause() }
    @objc private func chronoResetTapped() { delegate?.controlsDidTapChronoReset() }
}
