import UIKit

protocol TimerPickerViewDelegate: AnyObject {
    func timerPicker(_ picker: TimerPickerView, didSelectDuration duration: TimeInterval)
    func timerPickerDidCancel(_ picker: TimerPickerView)
}

final class TimerPickerView: UIView {
    weak var delegate: TimerPickerViewDelegate?

    private let containerView = UIView()
    private let titleLabel = UILabel()
    private let presetsStack = UIStackView()
    private let pickerView = UIPickerView()
    private let actionsStack = UIStackView()
    private let cancelButton = UIButton(type: .system)
    private let doneButton = UIButton(type: .system)

    private var pickerHeightConstraint: NSLayoutConstraint?

    private let presets: [(label: String, seconds: TimeInterval)] = [
        ("1M", 60),
        ("5M", 300),
        ("10M", 600),
        ("15M", 900),
        ("30M", 1800),
        ("1H", 3600)
    ]

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupViews()
    }

    private func setupViews() {
        backgroundColor = UIColor(white: 0.0, alpha: 0.94)

        containerView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(containerView)

        titleLabel.attributedText = NSAttributedString(
            string: "SET TIMER",
            attributes: [
                .font: UIFont.systemFont(ofSize: 13, weight: .medium),
                .foregroundColor: UIColor(white: 1.0, alpha: 0.55),
                .kern: 2.2
            ]
        )
        titleLabel.textAlignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(titleLabel)

        presetsStack.axis = .horizontal
        presetsStack.distribution = .equalSpacing
        presetsStack.alignment = .center
        presetsStack.spacing = 8
        presetsStack.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(presetsStack)

        for (index, preset) in presets.enumerated() {
            let button = UIButton(type: .system)
            button.tag = index
            button.layer.cornerRadius = 14
            button.layer.borderWidth = 1.0
            button.layer.borderColor = UIColor(white: 1.0, alpha: 0.25).cgColor
            button.contentEdgeInsets = UIEdgeInsets(top: 6, left: 10, bottom: 6, right: 10)
            button.setAttributedTitle(
                NSAttributedString(
                    string: preset.label,
                    attributes: [
                        .font: UIFont.monospacedDigitSystemFont(ofSize: 12, weight: .regular),
                        .foregroundColor: UIColor(white: 1.0, alpha: 0.85),
                        .kern: 1.0
                    ]
                ),
                for: .normal
            )
            button.addTarget(self, action: #selector(presetTapped(_:)), for: .touchUpInside)
            presetsStack.addArrangedSubview(button)
        }

        pickerView.dataSource = self
        pickerView.delegate = self
        pickerView.backgroundColor = .clear
        pickerView.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(pickerView)

        actionsStack.axis = .horizontal
        actionsStack.distribution = .equalSpacing
        actionsStack.alignment = .center
        actionsStack.spacing = 36
        actionsStack.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(actionsStack)

        cancelButton.contentEdgeInsets = UIEdgeInsets(top: 10, left: 18, bottom: 10, right: 18)
        cancelButton.setAttributedTitle(
            NSAttributedString(
                string: "CANCEL",
                attributes: [
                    .font: UIFont.systemFont(ofSize: 13, weight: .regular),
                    .foregroundColor: UIColor(white: 1.0, alpha: 0.50),
                    .kern: 1.8
                ]
            ),
            for: .normal
        )
        cancelButton.addTarget(self, action: #selector(cancelTapped), for: .touchUpInside)

        doneButton.contentEdgeInsets = UIEdgeInsets(top: 10, left: 26, bottom: 10, right: 26)
        doneButton.layer.cornerRadius = 18
        doneButton.layer.borderWidth = 1.0
        doneButton.layer.borderColor = UIColor(white: 1.0, alpha: 0.55).cgColor
        doneButton.backgroundColor = UIColor(white: 1.0, alpha: 0.08)
        doneButton.setAttributedTitle(
            NSAttributedString(
                string: "DONE",
                attributes: [
                    .font: UIFont.systemFont(ofSize: 13, weight: .medium),
                    .foregroundColor: UIColor.white,
                    .kern: 1.8
                ]
            ),
            for: .normal
        )
        doneButton.addTarget(self, action: #selector(doneTapped), for: .touchUpInside)

        actionsStack.addArrangedSubview(cancelButton)
        actionsStack.addArrangedSubview(doneButton)

        let heightConstraint = pickerView.heightAnchor.constraint(equalToConstant: 180)
        pickerHeightConstraint = heightConstraint

        NSLayoutConstraint.activate([
            containerView.centerXAnchor.constraint(equalTo: centerXAnchor),
            containerView.centerYAnchor.constraint(equalTo: centerYAnchor),
            containerView.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 16),
            containerView.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -16),

            titleLabel.topAnchor.constraint(equalTo: containerView.topAnchor),
            titleLabel.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),

            presetsStack.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 14),
            presetsStack.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),
            presetsStack.leadingAnchor.constraint(greaterThanOrEqualTo: containerView.leadingAnchor),
            presetsStack.trailingAnchor.constraint(lessThanOrEqualTo: containerView.trailingAnchor),

            pickerView.topAnchor.constraint(equalTo: presetsStack.bottomAnchor, constant: 8),
            pickerView.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),
            pickerView.widthAnchor.constraint(equalToConstant: 290),
            heightConstraint,

            actionsStack.topAnchor.constraint(equalTo: pickerView.bottomAnchor, constant: 12),
            actionsStack.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),
            actionsStack.bottomAnchor.constraint(equalTo: containerView.bottomAnchor)
        ])
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let isCompactHeight = bounds.height < 420
        pickerHeightConstraint?.constant = isCompactHeight ? 132 : 184
    }

    func setDuration(_ duration: TimeInterval, animated: Bool = false) {
        let totalSeconds = max(1, Int(round(duration)))
        let hours = min(23, totalSeconds / 3600)
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60

        pickerView.selectRow(hours, inComponent: 0, animated: animated)
        pickerView.selectRow(minutes, inComponent: 1, animated: animated)
        pickerView.selectRow(seconds, inComponent: 2, animated: animated)
    }

    private func selectedDuration() -> TimeInterval {
        let hours = pickerView.selectedRow(inComponent: 0)
        let minutes = pickerView.selectedRow(inComponent: 1)
        let seconds = pickerView.selectedRow(inComponent: 2)
        let total = hours * 3600 + minutes * 60 + seconds
        return TimeInterval(max(1, total))
    }

    // MARK: - Actions

    @objc private func presetTapped(_ sender: UIButton) {
        guard sender.tag >= 0, sender.tag < presets.count else { return }
        setDuration(presets[sender.tag].seconds, animated: true)
    }

    @objc private func cancelTapped() {
        delegate?.timerPickerDidCancel(self)
    }

    @objc private func doneTapped() {
        delegate?.timerPicker(self, didSelectDuration: selectedDuration())
    }
}

extension TimerPickerView: UIPickerViewDataSource, UIPickerViewDelegate {
    func numberOfComponents(in pickerView: UIPickerView) -> Int {
        return 3
    }

    func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
        return component == 0 ? 24 : 60
    }

    func pickerView(_ pickerView: UIPickerView, widthForComponent component: Int) -> CGFloat {
        return 92
    }

    func pickerView(_ pickerView: UIPickerView, rowHeightForComponent component: Int) -> CGFloat {
        return 38
    }

    func pickerView(_ pickerView: UIPickerView, attributedTitleForRow row: Int, forComponent component: Int) -> NSAttributedString? {
        let unit: String
        switch component {
        case 0: unit = "h"
        case 1: unit = "m"
        default: unit = "s"
        }

        let text = String(format: "%02d %@", row, unit)
        return NSAttributedString(
            string: text,
            attributes: [
                .font: UIFont.monospacedDigitSystemFont(ofSize: 22, weight: .light),
                .foregroundColor: UIColor.white
            ]
        )
    }
}
