import UIKit

final class HomeViewController: UIViewController {
    private enum SectionID: Hashable {
        case skeleton(Int)
        case content(String)
    }

    private enum ItemID: Hashable {
        case skeleton(section: Int, index: Int)
        case content(sectionID: String, itemID: String, index: Int)
    }

    private let viewModel: HomeViewModel
    private var collectionView: UICollectionView!
    private var dataSource: UICollectionViewDiffableDataSource<SectionID, ItemID>!
    private var loadedSections: [HomeSection] = []
    private let errorView = ErrorView()
    private let refreshControl = UIRefreshControl()
    private let titleLabel = UILabel()

    init(viewModel: HomeViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not supported") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .appBackground

        configureNavigationTitle()
        configureCollectionView()
        configureErrorView()
        configureRefreshControl()
        configureDataSource()
        bindViewModel()

        viewModel.load()
    }

    private func configureNavigationTitle() {
        titleLabel.text = "Home"
        titleLabel.font = .systemFont(ofSize: 26, weight: .heavy)
        titleLabel.textColor = .white
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(titleLabel)
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            titleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
        ])
    }

    private func configureCollectionView() {
        let layout = UICollectionViewCompositionalLayout { [weak self] sectionIndex, env in
            self?.layoutSection(for: sectionIndex, environment: env)
        }
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.backgroundColor = .clear
        collectionView.alwaysBounceVertical = true
        collectionView.showsVerticalScrollIndicator = false
        collectionView.contentInset = UIEdgeInsets(top: 8, left: 0, bottom: 24, right: 0)
        collectionView.register(ContentItemCell.self, forCellWithReuseIdentifier: ContentItemCell.reuseID)
        collectionView.register(SkeletonCell.self, forCellWithReuseIdentifier: SkeletonCell.reuseID)
        collectionView.register(SectionHeaderView.self,
                                forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader,
                                withReuseIdentifier: SectionHeaderView.reuseID)
        view.addSubview(collectionView)

        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }

    private func configureErrorView() {
        errorView.translatesAutoresizingMaskIntoConstraints = false
        errorView.isHidden = true
        errorView.onRetry = { [weak self] in self?.viewModel.load() }
        view.addSubview(errorView)
        NSLayoutConstraint.activate([
            errorView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor),
            errorView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            errorView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            errorView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }

    private func configureRefreshControl() {
        refreshControl.tintColor = .white
        refreshControl.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)
        collectionView.refreshControl = refreshControl
    }

    @objc private func handleRefresh() {
        Task { [weak self] in
            guard let self else { return }
            await self.viewModel.refresh()
            self.refreshControl.endRefreshing()
        }
    }

    private func configureDataSource() {
        dataSource = UICollectionViewDiffableDataSource(collectionView: collectionView) { [weak self] cv, indexPath, itemID in
            switch itemID {
            case .skeleton:
                return cv.dequeueReusableCell(withReuseIdentifier: SkeletonCell.reuseID, for: indexPath)
            case let .content(_, _, index):
                let cell = cv.dequeueReusableCell(withReuseIdentifier: ContentItemCell.reuseID, for: indexPath) as! ContentItemCell
                guard let self,
                      indexPath.section < self.loadedSections.count else {
                    return cell
                }
                let section = self.loadedSections[indexPath.section]
                guard index < section.items.count else { return cell }
                cell.configure(with: section.items[index], aspect: section.aspectRatio)
                return cell
            }
        }

        dataSource.supplementaryViewProvider = { [weak self] cv, kind, indexPath in
            guard kind == UICollectionView.elementKindSectionHeader else { return nil }
            let header = cv.dequeueReusableSupplementaryView(ofKind: kind,
                                                             withReuseIdentifier: SectionHeaderView.reuseID,
                                                             for: indexPath) as! SectionHeaderView
            guard let self else { return header }

            if case .loaded = self.viewModel.state, indexPath.section < self.loadedSections.count {
                let section = self.loadedSections[indexPath.section]
                header.configure(title: section.displayTitle, actionTitle: section.viewAll?.label)
            } else {
                header.configure(title: " ", actionTitle: nil)
            }
            return header
        }
    }

    private func bindViewModel() {
        viewModel.onStateChange = { [weak self] state in
            guard let self else { return }
            self.render(state: state)
        }
        render(state: viewModel.state)
    }

    private func render(state: HomeViewModel.State) {
        switch state {
        case .idle:
            errorView.isHidden = true
        case .loading:
            errorView.isHidden = true
            applySkeletonSnapshot()
        case .loaded(let sections):
            errorView.isHidden = true
            loadedSections = sections
            applyContentSnapshot(sections)
        case .failed(let message):
            loadedSections = []
            applyEmptySnapshot()
            errorView.configure(message: message)
            errorView.isHidden = false
        }
    }

    private func applySkeletonSnapshot() {
        guard loadedSections.isEmpty else { return }
        var snap = NSDiffableDataSourceSnapshot<SectionID, ItemID>()
        for s in 0..<3 {
            snap.appendSections([.skeleton(s)])
            snap.appendItems((0..<5).map { ItemID.skeleton(section: s, index: $0) }, toSection: .skeleton(s))
        }
        dataSource.apply(snap, animatingDifferences: false)
    }

    private func applyContentSnapshot(_ sections: [HomeSection]) {
        var snap = NSDiffableDataSourceSnapshot<SectionID, ItemID>()
        for section in sections {
            snap.appendSections([.content(section.id)])
            let ids = section.items.enumerated().map { idx, item in
                ItemID.content(sectionID: section.id, itemID: item.id, index: idx)
            }
            snap.appendItems(ids, toSection: .content(section.id))
        }
        dataSource.apply(snap, animatingDifferences: true)
    }

    private func applyEmptySnapshot() {
        dataSource.apply(NSDiffableDataSourceSnapshot<SectionID, ItemID>(), animatingDifferences: false)
    }

    private func layoutSection(for sectionIndex: Int, environment: NSCollectionLayoutEnvironment) -> NSCollectionLayoutSection {
        let aspect = aspectRatio(for: sectionIndex)
        let containerWidth = environment.container.effectiveContentSize.width
        let horizontalInset: CGFloat = 16
        let availableWidth = max(containerWidth - horizontalInset * 2, 1)

        let posterWidth: CGFloat
        let posterHeight: CGFloat
        let titleAreaHeight: CGFloat = 38

        switch aspect {
        case .portrait:
            let visible: CGFloat = environment.traitCollection.horizontalSizeClass == .regular ? 5.5 : 3.2
            posterWidth = floor(availableWidth / visible)
            posterHeight = posterWidth * 1.5
        case .landscape:
            let visible: CGFloat = environment.traitCollection.horizontalSizeClass == .regular ? 3.4 : 2.05
            posterWidth = floor(availableWidth / visible)
            posterHeight = posterWidth * (9.0 / 16.0)
        }

        let itemSize = NSCollectionLayoutSize(widthDimension: .absolute(posterWidth),
                                              heightDimension: .absolute(posterHeight + titleAreaHeight))
        let item = NSCollectionLayoutItem(layoutSize: itemSize)

        let groupSize = NSCollectionLayoutSize(widthDimension: .absolute(posterWidth),
                                               heightDimension: .absolute(posterHeight + titleAreaHeight))
        let group = NSCollectionLayoutGroup.horizontal(layoutSize: groupSize, subitems: [item])

        let layoutSection = NSCollectionLayoutSection(group: group)
        layoutSection.orthogonalScrollingBehavior = .continuous
        layoutSection.interGroupSpacing = 10
        layoutSection.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: horizontalInset, bottom: 20, trailing: horizontalInset)

        let headerSize = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1.0),
                                                heightDimension: .absolute(36))
        let header = NSCollectionLayoutBoundarySupplementaryItem(
            layoutSize: headerSize,
            elementKind: UICollectionView.elementKindSectionHeader,
            alignment: .top
        )
        header.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: -horizontalInset, bottom: 0, trailing: -horizontalInset)
        layoutSection.boundarySupplementaryItems = [header]

        return layoutSection
    }

    private func aspectRatio(for sectionIndex: Int) -> AspectRatio {
        if loadedSections.indices.contains(sectionIndex) {
            return loadedSections[sectionIndex].aspectRatio
        }
        return .portrait
    }
}
