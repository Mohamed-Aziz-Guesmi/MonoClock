import UIKit
import AudioToolbox

final class MainViewController: UIViewController {
    private let displayView = TimeDisplayView()
    private let controlsOverlay = ControlsOverlayView()
    private let timerPickerView = TimerPickerView()

    private let preferences = ClockPreferences.shared
    private lazy var timerEngine = TimerEngine(initialDuration: preferences.lastTimerDuration)
    private let chronoEngine = ChronoEngine()

    private var currentMode: AppMode = .clock
    private var lastLayoutSize: CGSize = .zero
    private var tickTimer: Timer?
    private var chronoDisplayLink: CADisplayLink?
    private var autoHideWorkItem: DispatchWorkItem?
    private var alarmTimer: Timer?
    private var alarmChimeCount: Int = 0

    private let autoHideDelay: TimeInterval = 4.0

    // MARK: - Full-Screen System Configuration (iOS 12+)

    override var prefersStatusBarHidden: Bool {
        return true
    }

    override var preferredStatusBarUpdateAnimation: UIStatusBarAnimation {
        return .fade
    }

    @available(iOS 11.0, *)
    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge {
        return .all
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return .allButUpsideDown
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        currentMode = preferences.lastMode

        setupViews()
        setupGestures()
        setupEngines()
        setupNotifications()

        applyMode(currentMode, animated: false)
        displayView.setDimmed(preferences.dimDisplay, animated: false)
        refreshDisplay()

        // Briefly reveal the minimal mode bar on launch so controls are discoverable, then fade to pure numbers.
        controlsOverlay.setVisible(true, animated: false)
        scheduleAutoHide(after: 2.5)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        setNeedsStatusBarAppearanceUpdate()
        startAppropriateTicker()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        stopTickers()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if view.bounds.size != lastLayoutSize {
            lastLayoutSize = view.bounds.size
            refreshDisplay()
            displayView.layoutIfNeeded()
        }
    }

    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: { _ in
            self.refreshDisplay()
            self.displayView.setNeedsLayout()
            self.displayView.layoutIfNeeded()
        }, completion: nil)
    }

    deinit {
        stopTickers()
        stopAlarm()
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Setup

    private func setupViews() {
        displayView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(displayView)

        controlsOverlay.delegate = self
        controlsOverlay.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(controlsOverlay)

        timerPickerView.delegate = self
        timerPickerView.alpha = 0
        timerPickerView.isHidden = true
        timerPickerView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(timerPickerView)

        NSLayoutConstraint.activate([
            displayView.topAnchor.constraint(equalTo: view.topAnchor),
            displayView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            displayView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            displayView.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            controlsOverlay.topAnchor.constraint(equalTo: view.topAnchor),
            controlsOverlay.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            controlsOverlay.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            controlsOverlay.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            timerPickerView.topAnchor.constraint(equalTo: view.topAnchor),
            timerPickerView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            timerPickerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            timerPickerView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
    }

    private func setupGestures() {
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(backgroundTapped))
        tapGesture.cancelsTouchesInView = false
        displayView.addGestureRecognizer(tapGesture)
    }

    private func setupEngines() {
        timerEngine.onFinish = { [weak self] in
            self?.handleTimerFinished()
        }
    }

    private func setupNotifications() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appWillEnterForeground),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appDidEnterBackground),
            name: UIApplication.didEnterBackgroundNotification,
            object: nil
        )
    }

    // MARK: - Tickers

    private func startAppropriateTicker() {
        stopTickers()

        if currentMode == .chrono && chronoEngine.isRunning {
            let link = CADisplayLink(target: self, selector: #selector(handleChronoTick))
            link.add(to: .main, forMode: .common)
            chronoDisplayLink = link
        } else {
            let timer = Timer(timeInterval: 0.15, target: self, selector: #selector(handleStandardTick), userInfo: nil, repeats: true)
            RunLoop.main.add(timer, forMode: .common)
            tickTimer = timer
        }
    }

    private func stopTickers() {
        tickTimer?.invalidate()
        tickTimer = nil
        chronoDisplayLink?.invalidate()
        chronoDisplayLink = nil
    }

    @objc private func handleStandardTick() {
        timerEngine.update()
        refreshDisplay()
    }

    @objc private func handleChronoTick() {
        timerEngine.update()
        refreshDisplay()
    }

    // MARK: - Display Updates

    private func refreshDisplay() {
        switch currentMode {
        case .clock:
            displayView.setPulsing(false)
            displayView.displayClock(
                date: Date(),
                use24Hour: preferences.use24HourFormat,
                showSeconds: preferences.showSeconds
            )
            controlsOverlay.updateClockState(
                use24Hour: preferences.use24HourFormat,
                showSeconds: preferences.showSeconds,
                dimmed: preferences.dimDisplay
            )

        case .timer:
            let remaining = timerEngine.remainingTime
            let formatted = TimeFormatter.formattedTimer(remaining: remaining)
            let subtitle: String? = timerEngine.isFinished ? "TAP TO RESET" : nil
            displayView.displaySingleLine(formatted, subtitle: subtitle)
            displayView.setPulsing(timerEngine.isFinished)
            controlsOverlay.updateTimerState(state: timerEngine.state)

        case .chrono:
            displayView.setPulsing(false)
            let formatted = TimeFormatter.formattedChrono(elapsed: chronoEngine.elapsedTime)
            let subtitle: String?
            if let lastLap = chronoEngine.laps.last {
                subtitle = String(
                    format: "LAP %02d   %@",
                    lastLap.index,
                    TimeFormatter.formattedChrono(elapsed: lastLap.splitTime)
                )
            } else {
                subtitle = nil
            }
            displayView.displaySingleLine(formatted, subtitle: subtitle)
            controlsOverlay.updateChronoState(
                isRunning: chronoEngine.isRunning,
                hasStarted: chronoEngine.hasStarted
            )
        }
    }

    private func applyMode(_ mode: AppMode, animated: Bool) {
        currentMode = mode
        preferences.lastMode = mode
        controlsOverlay.setMode(mode, animated: animated)
        startAppropriateTicker()
        refreshDisplay()
    }

    // MARK: - Tap-to-Reveal & Auto-Hide

    @objc private func backgroundTapped() {
        guard timerPickerView.isHidden else { return }

        // If timer alarm is sounding, tapping anywhere acknowledges and resets it cleanly.
        if currentMode == .timer && timerEngine.isFinished {
            stopAlarm()
            timerEngine.acknowledgeFinish()
            refreshDisplay()
            controlsOverlay.setVisible(true, animated: true)
            scheduleAutoHide(after: autoHideDelay)
            return
        }

        if controlsOverlay.visible {
            cancelAutoHide()
            controlsOverlay.setVisible(false, animated: true)
        } else {
            controlsOverlay.setVisible(true, animated: true)
            scheduleAutoHide(after: autoHideDelay)
        }
    }

    private func scheduleAutoHide(after delay: TimeInterval) {
        cancelAutoHide()
        let workItem = DispatchWorkItem { [weak self] in
            guard let self = self, self.timerPickerView.isHidden else { return }
            self.controlsOverlay.setVisible(false, animated: true)
        }
        autoHideWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: workItem)
    }

    private func cancelAutoHide() {
        autoHideWorkItem?.cancel()
        autoHideWorkItem = nil
    }

    // MARK: - Timer Picker Presentation

    private func showTimerPicker() {
        cancelAutoHide()
        timerPickerView.setDuration(timerEngine.totalDuration, animated: false)
        timerPickerView.isHidden = false
        timerPickerView.alpha = 0
        UIView.animate(withDuration: 0.22) {
            self.timerPickerView.alpha = 1.0
        }
    }

    private func hideTimerPicker() {
        UIView.animate(withDuration: 0.2, animations: {
            self.timerPickerView.alpha = 0
        }, completion: { _ in
            self.timerPickerView.isHidden = true
            self.scheduleAutoHide(after: self.autoHideDelay)
        })
    }

    // MARK: - Timer Completion Alarm

    private func handleTimerFinished() {
        if currentMode != .timer {
            applyMode(.timer, animated: true)
        }
        refreshDisplay()
        startAlarm()
    }

    private func startAlarm() {
        stopAlarm()
        alarmChimeCount = 0
        playSingleChime()

        let timer = Timer(timeInterval: 2.0, target: self, selector: #selector(handleAlarmInterval), userInfo: nil, repeats: true)
        RunLoop.main.add(timer, forMode: .common)
        alarmTimer = timer
    }

    @objc private func handleAlarmInterval() {
        alarmChimeCount += 1
        if alarmChimeCount >= 5 {
            stopAlarm()
            return
        }
        playSingleChime()
    }

    private func playSingleChime() {
        // Subtle system alarm chime + vibration (iOS 2+ / iPhone 6 safe)
        AudioServicesPlaySystemSound(1005)
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
    }

    private func stopAlarm() {
        alarmTimer?.invalidate()
        alarmTimer = nil
        alarmChimeCount = 0
    }

    // MARK: - App Lifecycle Notifications

    @objc private func appWillEnterForeground() {
        UIApplication.shared.isIdleTimerDisabled = true
        timerEngine.update()
        startAppropriateTicker()
        refreshDisplay()
    }

    @objc private func appDidEnterBackground() {
        stopTickers()
        stopAlarm()
    }
}

// MARK: - ControlsOverlayDelegate

extension MainViewController: ControlsOverlayDelegate {
    func controlsDidSelectMode(_ mode: AppMode) {
        stopAlarm()
        applyMode(mode, animated: true)
        scheduleAutoHide(after: autoHideDelay)
    }

    func controlsDidToggle24Hour() {
        preferences.use24HourFormat.toggle()
        refreshDisplay()
        scheduleAutoHide(after: autoHideDelay)
    }

    func controlsDidToggleSeconds() {
        preferences.showSeconds.toggle()
        displayView.setNeedsLayout()
        refreshDisplay()
        scheduleAutoHide(after: autoHideDelay)
    }

    func controlsDidToggleDim() {
        preferences.dimDisplay.toggle()
        displayView.setDimmed(preferences.dimDisplay, animated: true)
        refreshDisplay()
        scheduleAutoHide(after: autoHideDelay)
    }

    func controlsDidTapTimerSet() {
        stopAlarm()
        if timerEngine.isRunning {
            timerEngine.pause()
        }
        showTimerPicker()
    }

    func controlsDidTapTimerStartPause() {
        stopAlarm()
        if timerEngine.isRunning {
            timerEngine.pause()
        } else {
            timerEngine.requestNotificationPermissionIfNeeded()
            timerEngine.start()
        }
        refreshDisplay()
        scheduleAutoHide(after: autoHideDelay)
    }

    func controlsDidTapTimerReset() {
        stopAlarm()
        timerEngine.reset()
        refreshDisplay()
        scheduleAutoHide(after: autoHideDelay)
    }

    func controlsDidTapChronoLap() {
        chronoEngine.recordLap()
        refreshDisplay()
        scheduleAutoHide(after: autoHideDelay)
    }

    func controlsDidTapChronoStartPause() {
        chronoEngine.toggle()
        startAppropriateTicker()
        refreshDisplay()
        scheduleAutoHide(after: autoHideDelay)
    }

    func controlsDidTapChronoReset() {
        chronoEngine.reset()
        startAppropriateTicker()
        refreshDisplay()
        scheduleAutoHide(after: autoHideDelay)
    }
}

// MARK: - TimerPickerViewDelegate

extension MainViewController: TimerPickerViewDelegate {
    func timerPicker(_ picker: TimerPickerView, didSelectDuration duration: TimeInterval) {
        preferences.lastTimerDuration = duration
        timerEngine.setDuration(duration)
        refreshDisplay()
        hideTimerPicker()
    }

    func timerPickerDidCancel(_ picker: TimerPickerView) {
        hideTimerPicker()
    }
}
