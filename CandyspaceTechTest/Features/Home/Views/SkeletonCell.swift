import UIKit

final class SkeletonCell: UICollectionViewCell {
    static let reuseID = "SkeletonCell"

    private let block = UIView()
    private let gradient = CAGradientLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        block.translatesAutoresizingMaskIntoConstraints = false
        block.backgroundColor = UIColor(white: 1, alpha: 0.06)
        block.layer.cornerRadius = 8
        block.layer.cornerCurve = .continuous
        block.clipsToBounds = true
        contentView.addSubview(block)
        NSLayoutConstraint.activate([
            block.topAnchor.constraint(equalTo: contentView.topAnchor),
            block.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            block.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            block.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
        ])

        gradient.colors = [
            UIColor(white: 1, alpha: 0.02).cgColor,
            UIColor(white: 1, alpha: 0.10).cgColor,
            UIColor(white: 1, alpha: 0.02).cgColor,
        ]
        gradient.startPoint = CGPoint(x: 0, y: 0.5)
        gradient.endPoint = CGPoint(x: 1, y: 0.5)
        gradient.locations = [0, 0.5, 1]
        block.layer.addSublayer(gradient)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not supported") }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradient.frame = block.bounds
        if block.layer.animation(forKey: "shimmer") == nil {
            let anim = CABasicAnimation(keyPath: "locations")
            anim.fromValue = [-1.0, -0.5, 0.0]
            anim.toValue = [1.0, 1.5, 2.0]
            anim.duration = 1.2
            anim.repeatCount = .infinity
            gradient.add(anim, forKey: "shimmer")
        }
    }
}
