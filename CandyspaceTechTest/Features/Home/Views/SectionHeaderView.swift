import UIKit

final class SectionHeaderView: UICollectionReusableView {
    static let reuseID = "SectionHeaderView"

    private let titleLabel = UILabel()
    private let actionLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        configureSubviews()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not supported") }

    private func configureSubviews() {
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = .systemFont(ofSize: 19, weight: .heavy)
        titleLabel.textColor = .white

        actionLabel.translatesAutoresizingMaskIntoConstraints = false
        actionLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        actionLabel.textColor = UIColor(red: 0.84, green: 0.95, blue: 0.31, alpha: 1)
        actionLabel.setContentHuggingPriority(.required, for: .horizontal)

        addSubview(titleLabel)
        addSubview(actionLabel)

        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            titleLabel.centerYAnchor.constraint(equalTo: centerYAnchor),
            titleLabel.topAnchor.constraint(greaterThanOrEqualTo: topAnchor),
            titleLabel.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor),

            actionLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            actionLabel.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor),
            actionLabel.leadingAnchor.constraint(greaterThanOrEqualTo: titleLabel.trailingAnchor, constant: 12),
        ])
    }

    func configure(title: String?, actionTitle: String?) {
        titleLabel.text = title
        actionLabel.text = actionTitle
        actionLabel.isHidden = (actionTitle ?? "").isEmpty
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        titleLabel.text = nil
        actionLabel.text = nil
        actionLabel.isHidden = true
    }
}
