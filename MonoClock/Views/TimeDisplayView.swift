import UIKit

final class TimeDisplayView: UIView {
    enum LayoutStyle {
        case singleLine
        case stackedClock
    }

    // MARK: - Single-line views (Landscape all modes, Portrait Timer & Chrono)
    private let singleLineContainer = UIView()
    private let mainLabel = UILabel()
    private let suffixLabel = UILabel()

    // MARK: - Stacked clock views (Portrait Clock mode)
    private let stackedContainer = UIView()
    private let hoursLabel = UILabel()
    private let minutesLabel = UILabel()
    private let stackedSecondsLabel = UILabel()
    private let stackedPeriodLabel = UILabel()

    // MARK: - Subtle contextual footnote (e.g. latest lap or timer finished hint)
    private let subtitleLabel = UILabel()

    private var currentStyle: LayoutStyle = .singleLine
    private var currentSingleLineCharCount: Int = 5
    private var isDimmed: Bool = false
    private var isPulsing: Bool = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupViews()
    }

    private func setupViews() {
        backgroundColor = .black

        // Single-line display
        singleLineContainer.backgroundColor = .clear
        singleLineContainer.isUserInteractionEnabled = false
        addSubview(singleLineContainer)

        mainLabel.textColor = .white
        mainLabel.textAlignment = .center
        mainLabel.numberOfLines = 1
        mainLabel.adjustsFontSizeToFitWidth = true
        mainLabel.minimumScaleFactor = 0.1
        mainLabel.baselineAdjustment = .alignCenters
        singleLineContainer.addSubview(mainLabel)

        suffixLabel.textColor = UIColor(white: 1.0, alpha: 0.45)
        suffixLabel.textAlignment = .center
        suffixLabel.numberOfLines = 1
        suffixLabel.isHidden = true
        singleLineContainer.addSubview(suffixLabel)

        // Stacked portrait clock display
        stackedContainer.backgroundColor = .clear
        stackedContainer.isUserInteractionEnabled = false
        stackedContainer.isHidden = true
        addSubview(stackedContainer)

        hoursLabel.textColor = .white
        hoursLabel.textAlignment = .center
        hoursLabel.numberOfLines = 1
        hoursLabel.adjustsFontSizeToFitWidth = true
        hoursLabel.minimumScaleFactor = 0.2
        stackedContainer.addSubview(hoursLabel)

        minutesLabel.textColor = .white
        minutesLabel.textAlignment = .center
        minutesLabel.numberOfLines = 1
        minutesLabel.adjustsFontSizeToFitWidth = true
        minutesLabel.minimumScaleFactor = 0.2
        stackedContainer.addSubview(minutesLabel)

        stackedSecondsLabel.textColor = UIColor(white: 1.0, alpha: 0.55)
        stackedSecondsLabel.textAlignment = .center
        stackedSecondsLabel.numberOfLines = 1
        stackedSecondsLabel.isHidden = true
        stackedContainer.addSubview(stackedSecondsLabel)

        stackedPeriodLabel.textColor = UIColor(white: 1.0, alpha: 0.42)
        stackedPeriodLabel.textAlignment = .center
        stackedPeriodLabel.numberOfLines = 1
        stackedPeriodLabel.isHidden = true
        stackedContainer.addSubview(stackedPeriodLabel)

        // Subtitle (lap / alarm hint)
        subtitleLabel.textColor = UIColor(white: 1.0, alpha: 0.45)
        subtitleLabel.textAlignment = .center
        subtitleLabel.numberOfLines = 1
        subtitleLabel.isHidden = true
        subtitleLabel.isUserInteractionEnabled = false
        addSubview(subtitleLabel)
    }

    // MARK: - Public Update API

    func displayClock(date: Date, use24Hour: Bool, showSeconds: Bool) {
        let isPortrait = bounds.height > bounds.width
        subtitleLabel.isHidden = true

        if isPortrait {
            let parts = TimeFormatter.clockParts(from: date, use24Hour: use24Hour)
            setStyle(.stackedClock)
            hoursLabel.text = parts.hours
            minutesLabel.text = parts.minutes

            if showSeconds {
                stackedSecondsLabel.text = parts.seconds
                stackedSecondsLabel.isHidden = false
            } else {
                stackedSecondsLabel.isHidden = true
            }

            if let period = parts.period {
                stackedPeriodLabel.text = period
                stackedPeriodLabel.isHidden = false
            } else {
                stackedPeriodLabel.isHidden = true
            }
        } else {
            let formatted = TimeFormatter.formattedClockLine(
                from: date,
                use24Hour: use24Hour,
                showSeconds: showSeconds
            )
            setStyle(.singleLine)
            updateSingleLineText(formatted.main, suffix: formatted.suffix)
        }
    }

    func displaySingleLine(_ text: String, subtitle: String? = nil) {
        setStyle(.singleLine)
        updateSingleLineText(text, suffix: nil)

        if let subtitle = subtitle, !subtitle.isEmpty {
            subtitleLabel.text = subtitle
            subtitleLabel.isHidden = false
        } else {
            subtitleLabel.isHidden = true
        }
    }

    func setDimmed(_ dimmed: Bool, animated: Bool) {
        isDimmed = dimmed
        let targetAlpha: CGFloat = dimmed ? 0.38 : 1.0
        guard !isPulsing else { return }

        if animated {
            UIView.animate(withDuration: 0.25) {
                self.singleLineContainer.alpha = targetAlpha
                self.stackedContainer.alpha = targetAlpha
                self.subtitleLabel.alpha = targetAlpha
            }
        } else {
            singleLineContainer.alpha = targetAlpha
            stackedContainer.alpha = targetAlpha
            subtitleLabel.alpha = targetAlpha
        }
    }

    func setPulsing(_ pulsing: Bool) {
        guard isPulsing != pulsing else { return }
        isPulsing = pulsing

        let targetView = currentStyle == .stackedClock ? stackedContainer : singleLineContainer
        singleLineContainer.layer.removeAllAnimations()
        stackedContainer.layer.removeAllAnimations()

        if pulsing {
            targetView.alpha = 1.0
            UIView.animate(
                withDuration: 0.55,
                delay: 0,
                options: [.autoreverse, .repeat, .allowUserInteraction, .curveEaseInOut],
                animations: {
                    targetView.alpha = 0.22
                },
                completion: nil
            )
        } else {
            setDimmed(isDimmed, animated: true)
        }
    }

    // MARK: - Internal Layout

    private func setStyle(_ style: LayoutStyle) {
        guard currentStyle != style else { return }
        currentStyle = style
        singleLineContainer.isHidden = (style != .singleLine)
        stackedContainer.isHidden = (style != .stackedClock)
        setNeedsLayout()
    }

    private func updateSingleLineText(_ text: String, suffix: String?) {
        let newCount = text.count
        let needsFontResize = (newCount != currentSingleLineCharCount)
        currentSingleLineCharCount = newCount
        mainLabel.text = text

        if let suffix = suffix, !suffix.isEmpty {
            suffixLabel.text = suffix
            suffixLabel.isHidden = false
        } else {
            suffixLabel.isHidden = true
        }

        if needsFontResize {
            updateTypographyForCurrentBounds()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 0, bounds.height > 0 else { return }

        singleLineContainer.frame = bounds
        stackedContainer.frame = bounds

        updateTypographyForCurrentBounds()

        let isPortrait = bounds.height > bounds.width
        let horizontalInset: CGFloat = isPortrait ? 18 : 26

        // Layout single-line label
        let mainWidth = max(1, bounds.width - horizontalInset * 2)
        let mainHeight = bounds.height * 0.64
        mainLabel.frame = CGRect(
            x: horizontalInset,
            y: (bounds.height - mainHeight) * 0.5,
            width: mainWidth,
            height: mainHeight
        )

        // Suffix (AM/PM in landscape 12h mode)
        let suffixHeight: CGFloat = 24
        let suffixY = mainLabel.frame.midY + (mainLabel.font.capHeight * 0.5) + 14
        suffixLabel.frame = CGRect(
            x: horizontalInset,
            y: min(bounds.height - suffixHeight - 16, suffixY),
            width: mainWidth,
            height: suffixHeight
        )

        // Layout stacked portrait clock
        let digitFont = hoursLabel.font ?? UIFont.monospacedDigitSystemFont(ofSize: 180, weight: .thin)
        let lineHeight = ceil(digitFont.lineHeight * 0.86)
        let stackSpacing: CGFloat = -6
        let totalPairHeight = lineHeight * 2 + stackSpacing
        let topY = (bounds.height - totalPairHeight) * 0.5 - (stackedSecondsLabel.isHidden ? 0 : 16)

        hoursLabel.frame = CGRect(
            x: horizontalInset,
            y: topY,
            width: mainWidth,
            height: lineHeight
        )
        minutesLabel.frame = CGRect(
            x: horizontalInset,
            y: topY + lineHeight + stackSpacing,
            width: mainWidth,
            height: lineHeight
        )

        let secondsY = minutesLabel.frame.maxY + 12
        stackedSecondsLabel.frame = CGRect(
            x: horizontalInset,
            y: secondsY,
            width: mainWidth,
            height: 40
        )

        let periodY = hoursLabel.frame.minY - 30
        stackedPeriodLabel.frame = CGRect(
            x: horizontalInset,
            y: max(20, periodY),
            width: mainWidth,
            height: 24
        )

        // Subtitle (lap info or timer finished hint)
        let subtitleY = mainLabel.frame.midY + (mainLabel.font.capHeight * 0.5) + (isPortrait ? 28 : 18)
        subtitleLabel.frame = CGRect(
            x: horizontalInset,
            y: min(bounds.height - 64, subtitleY),
            width: mainWidth,
            height: 24
        )
    }

    private func updateTypographyForCurrentBounds() {
        let isPortrait = bounds.height > bounds.width
        let horizontalInset: CGFloat = isPortrait ? 18 : 26
        let usableWidth = max(1, bounds.width - horizontalInset * 2)
        let usableHeight = max(1, bounds.height - 40)

        // Single-line font calculation tuned for iPhone 6 (375x667 / 667x375) and larger screens
        let charCount = max(4, currentSingleLineCharCount)
        let widthFactor: CGFloat
        switch charCount {
        case ...4:
            widthFactor = 2.45
        case 5: // e.g. 18:04 or 05:00
            widthFactor = 2.85
        case 6: // e.g. 1:05:00 (actually 7) or 9:04:12
            widthFactor = 3.45
        case 7: // e.g. 1:05:00
            widthFactor = 3.95
        case 8: // e.g. 18:04:22 or 00:12.45
            widthFactor = 4.45
        default: // e.g. 1:02:15.40
            widthFactor = 5.40
        }

        let singleFontByWidth = usableWidth / widthFactor
        let singleFontByHeight = usableHeight * (isPortrait ? 0.34 : 0.72)
        let singleFontSize = floor(min(singleFontByWidth, singleFontByHeight))
        mainLabel.font = UIFont.monospacedDigitSystemFont(ofSize: max(36, singleFontSize), weight: .thin)

        suffixLabel.font = UIFont.systemFont(ofSize: isPortrait ? 16 : 18, weight: .light)

        // Stacked portrait clock font calculation
        let stackedFontByWidth = usableWidth / 1.32
        let stackedFontByHeight = usableHeight * 0.36
        let stackedFontSize = floor(min(stackedFontByWidth, stackedFontByHeight))
        let stackedFont = UIFont.monospacedDigitSystemFont(ofSize: max(80, stackedFontSize), weight: .thin)
        hoursLabel.font = stackedFont
        minutesLabel.font = stackedFont

        stackedSecondsLabel.font = UIFont.monospacedDigitSystemFont(ofSize: max(22, floor(stackedFontSize * 0.17)), weight: .light)
        stackedPeriodLabel.font = UIFont.systemFont(ofSize: 15, weight: .light)

        subtitleLabel.font = UIFont.monospacedDigitSystemFont(ofSize: isPortrait ? 16 : 15, weight: .light)
    }
}
