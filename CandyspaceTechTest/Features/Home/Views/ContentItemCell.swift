import UIKit

final class ContentItemCell: UICollectionViewCell {
    static let reuseID = "ContentItemCell"

    private let posterView = RemoteImageView()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let badgeLabel = PaddedLabel()
    private let posterContainer = UIView()
    private var posterRatio: NSLayoutConstraint?

    override init(frame: CGRect) {
        super.init(frame: frame)
        configureSubviews()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not supported") }

    private func configureSubviews() {
        contentView.backgroundColor = .clear

        posterContainer.translatesAutoresizingMaskIntoConstraints = false
        posterContainer.layer.cornerRadius = 8
        posterContainer.layer.cornerCurve = .continuous
        posterContainer.clipsToBounds = true
        posterContainer.backgroundColor = UIColor(white: 1, alpha: 0.06)

        posterView.translatesAutoresizingMaskIntoConstraints = false
        posterContainer.addSubview(posterView)

        badgeLabel.translatesAutoresizingMaskIntoConstraints = false
        badgeLabel.font = .systemFont(ofSize: 10, weight: .heavy)
        badgeLabel.textColor = .black
        badgeLabel.backgroundColor = UIColor(red: 0.84, green: 0.95, blue: 0.31, alpha: 1)
        badgeLabel.layer.cornerRadius = 3
        badgeLabel.layer.cornerCurve = .continuous
        badgeLabel.clipsToBounds = true
        badgeLabel.contentInsets = UIEdgeInsets(top: 2, left: 5, bottom: 2, right: 5)
        badgeLabel.isHidden = true
        posterContainer.addSubview(badgeLabel)

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        titleLabel.textColor = .white
        titleLabel.numberOfLines = 1
        titleLabel.lineBreakMode = .byTruncatingTail

        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.font = .systemFont(ofSize: 11, weight: .regular)
        subtitleLabel.textColor = UIColor(white: 1, alpha: 0.6)
        subtitleLabel.numberOfLines = 1

        contentView.addSubview(posterContainer)
        contentView.addSubview(titleLabel)
        contentView.addSubview(subtitleLabel)

        let ratio = posterContainer.heightAnchor.constraint(equalTo: posterContainer.widthAnchor, multiplier: 1.5)
        ratio.priority = .required
        posterRatio = ratio

        NSLayoutConstraint.activate([
            posterContainer.topAnchor.constraint(equalTo: contentView.topAnchor),
            posterContainer.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            posterContainer.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            ratio,

            posterView.topAnchor.constraint(equalTo: posterContainer.topAnchor),
            posterView.leadingAnchor.constraint(equalTo: posterContainer.leadingAnchor),
            posterView.trailingAnchor.constraint(equalTo: posterContainer.trailingAnchor),
            posterView.bottomAnchor.constraint(equalTo: posterContainer.bottomAnchor),

            badgeLabel.leadingAnchor.constraint(equalTo: posterContainer.leadingAnchor, constant: 6),
            badgeLabel.bottomAnchor.constraint(equalTo: posterContainer.bottomAnchor, constant: -6),

            titleLabel.topAnchor.constraint(equalTo: posterContainer.bottomAnchor, constant: 6),
            titleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            titleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),

            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2),
            subtitleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            subtitleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            subtitleLabel.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor),
        ])
    }

    func configure(with item: ContentItem, aspect: AspectRatio) {
        posterView.setImage(url: item.posterURL)
        titleLabel.text = item.primaryTitle
        subtitleLabel.text = item.episodeLabel ?? item.subtitle

        if let badge = item.badges.first {
            badgeLabel.text = badge.uppercased()
            badgeLabel.isHidden = false
        } else {
            badgeLabel.text = nil
            badgeLabel.isHidden = true
        }

        let multiplier: CGFloat = aspect == .landscape ? 9.0 / 16.0 : 3.0 / 2.0
        if let posterRatio, abs(posterRatio.multiplier - multiplier) > .ulpOfOne {
            posterContainer.removeConstraint(posterRatio)
            let replacement = posterContainer.heightAnchor.constraint(equalTo: posterContainer.widthAnchor, multiplier: multiplier)
            replacement.priority = .required
            replacement.isActive = true
            self.posterRatio = replacement
        }
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        posterView.cancel()
        posterView.image = nil
        titleLabel.text = nil
        subtitleLabel.text = nil
        badgeLabel.text = nil
        badgeLabel.isHidden = true
    }
}

private final class PaddedLabel: UILabel {
    var contentInsets: UIEdgeInsets = .zero { didSet { invalidateIntrinsicContentSize() } }

    override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: contentInsets))
    }

    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(width: size.width + contentInsets.left + contentInsets.right,
                      height: size.height + contentInsets.top + contentInsets.bottom)
    }
}
