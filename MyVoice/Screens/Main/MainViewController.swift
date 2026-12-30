//
//  MainViewController.swift
//  MyVoice
//
//  Created by Tobiasz Dobrowolski on 17/01/2021.
//

import UIKit
import RxCocoa
import RxDataSources
import SwiftUI

final class MainViewController: BaseViewController<MainViewModel> {
    @IBOutlet weak var scrollView: CustomScrollView!
    
    @IBOutlet weak var mainTextView: MainTextView!
    @IBOutlet weak var placeholderTextView: UITextView!
    @IBOutlet weak var backgroundShadowView: MainTextViewBackgroundView!
    
    @IBOutlet weak var speakContainer: UIView!
    @IBOutlet weak var displayContainer: UIView!
    @IBOutlet weak var saveContainer: UIView!

    @IBOutlet weak var headerTitleLabel: UILabel!
    @IBOutlet weak var editButton: UIButton!
    
    @IBOutlet weak var quickAccessTableView: ContentSizedTableView!
    
    @IBOutlet weak var quickAccessPlaceholderView: UIView!
    @IBOutlet weak var quickAccessPlaceholderImageView: UIImageView!
    @IBOutlet weak var quickAccessPlaceholderMainLabel: UILabel!
    @IBOutlet weak var quickAccessPlaceholderSecondaryLabel: UILabel!

    private var speakHostingController: UIHostingController<ActionButton>?
    private var displayHostingController: UIHostingController<ActionButton>?
    private var saveHostingController: UIHostingController<ActionButton>?

    private var speakButtonViewState = SpeakButtonViewState()

    private var dataSource: RxTableViewSectionedAnimatedDataSource<QuickPhraseSection>!

    /// Before iOS 26, and with larger text, the system draws the title in white, which is unreadable on the soft tint.
    private var canUseSoftTint: Bool {
        System.supportsLiquidGlass && traitCollection.preferredContentSizeCategory <= .extraLarge
    }

    private var hasVerticalBar: Bool {
        guard #available(iOS 27.1, *) else { return false }

        return traitCollection.verticalBarEdge != .unspecified
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        setupTitle()
        view.backgroundColor = .background

        quickAccessTableView.delegate = self
        quickAccessTableView.layer.cornerRadius = System.cornerRadius
        quickAccessTableView.isScrollEnabled = false
        
        addNavigationBarButtons()
        if #available(iOS 26.0, *) {
            setupTransparentNavigationBar()
            setupBackgroundGradient()
        }
        setupSpeakButton()
        setupDisplayButton()
        setupSaveButton()
        setupPlaceholderLabel()
        setupQuickAccessPlaceholder()
        setupHeader()
        hideKeyboardWhenTappedAround()
        listenForActiveStateChange()
        listenForTypeAndSpeakRequest()
    }

    override func bindViewModel(_ viewModel: MainViewModel) {
        super.bindViewModel(viewModel)
        
        quickAccessTableView.register(
            UINib(nibName: Nib.quickPhraseTableViewCell.name, bundle: nil),
            forCellReuseIdentifier: Nib.quickPhraseTableViewCell.cellIdentifier
        )

        dataSource = getDataSourceForQuickPhrase()
        
        viewModel.sections
            .bind(to: quickAccessTableView.rx.items(dataSource: dataSource))
            .disposed(by: disposeBag)
        
        quickAccessTableView.rx
            .setDelegate(self)
            .disposed(by: disposeBag)
        
        viewModel.sections
            .subscribe { [weak self] sections in
                let quickPhraseItems = sections[0].items
                if quickPhraseItems.isEmpty {
                    UIView.animate(withDuration: 0.3, delay: 0.1, options: .curveLinear) { [weak self] in
                        self?.quickAccessPlaceholderView.isHidden = false
                        self?.quickAccessPlaceholderView.alpha = 1
                        self?.quickAccessTableView.alpha = 0
                    } completion: { [weak self] _ in
                        self?.quickAccessTableView.isHidden = true
                    }
                } else {
                    UIView.animate(withDuration: 0.3, delay: 0.0, options: .curveLinear) { [weak self] in
                        self?.quickAccessTableView.isHidden = false
                        self?.quickAccessTableView.alpha = 1
                        self?.quickAccessPlaceholderView.alpha = 0
                    } completion: { [weak self] _ in
                        self?.quickAccessPlaceholderView.isHidden = true
                    }
                }
            }
            .disposed(by: disposeBag)
        
        viewModel.isSpeaking
            .skip(1)
            .subscribe { [weak self] isSpeaking in
                self?.speakButtonViewState.isSpeaking = isSpeaking
            }
            .disposed(by: disposeBag)
        
        mainTextView.rx.text
            .subscribe { [weak self] text in
                self?.placeholderTextView.isHidden = text?.isEmpty == false
            }
            .disposed(by: disposeBag)

        viewModel.systemVolumeState
            .skip(1)
            .subscribe { [weak self] volumeState in
                self?.speakButtonViewState.systemVolumeState = volumeState
            }
            .disposed(by: disposeBag)
    }

    func getDataSourceForQuickPhrase() -> RxTableViewSectionedAnimatedDataSource<QuickPhraseSection> {
        RxTableViewSectionedAnimatedDataSource<QuickPhraseSection> (
            configureCell: { [weak self] (dataSource, tableView, indexPath, item) in
                guard let self else { return UITableViewCell() }
                
                if let cell = tableView.dequeueReusableCell(withIdentifier: Nib.quickPhraseTableViewCell.cellIdentifier) as? QuickPhraseTableViewCell {
                    let items = try? self.viewModel.sections.value().first?.items
                    let itemsCount = items?.count ?? 1
                    let itemsEndIndex = items?.endIndex ?? 1

                    cell.setupCell(
                        phrase: item.phrase,
                        isOnlyCell: itemsCount == 1,
                        isLastCell: indexPath.row == itemsEndIndex - 1
                    )

                    self.viewModel.isSpeaking
                        .subscribe(cell.isSpeaking)
                        .disposed(by: cell.disposeBag)

                    cell.tapHandlerButton.rx.tap
                        .subscribe { [weak self, weak cell] _ in
                            let isSpeaking = try? self?.viewModel.isSpeaking.value()
                            guard let cell, let text = cell.phraseLabel?.text, text.isEmpty == false, isSpeaking == false else { return }
                            
                            self?.viewModel.startSpeaking(text)
                            cell.setupIcon(isSpeaking: true)
                        }
                        .disposed(by: cell.disposeBag)

                    cell.accessibilityTraits.insert(.startsMediaSession)
                    cell.accessibilityHint = NSLocalizedString("Tap to say it loud", comment: "Tap to say it loud")

                    cell.tapHandlerButton.isAccessibilityElement = false
                    cell.tapHandlerButton.accessibilityElementsHidden = true

                    cell.tipLabel.isAccessibilityElement = false
                    cell.tipLabel.accessibilityElementsHidden = true

                    return cell
                } else {
                    return UITableViewCell()
                }
            },
            canEditRowAtIndexPath: { _, _ in true }
        )
    }
    
    // MARK: Setting up

    private func setupTitle() {
        updateTitle()

        if #available(iOS 27.1, *) {
            registerForTraitChanges(UITraitCollection.systemTraitsAffectingVerticalBarEdge) { (self: Self, _: UITraitCollection) in
                self.updateTitle()
            }
        }
    }

    /// With a vertical bar (iPhone Duo) the buttons sit beside the content, so the title would be alone at the top.
    private func updateTitle() {
        navigationItem.title = hasVerticalBar ? nil : NSLocalizedString("MyVoice", comment: "MyVoice")
    }

    @available(iOS 26.0, *)
    private func setupTransparentNavigationBar() {
        let appearance = navigationController?.navigationBar.standardAppearance.copy() ?? UINavigationBarAppearance()
        appearance.configureWithTransparentBackground()

        navigationItem.standardAppearance = appearance
        navigationItem.compactAppearance = appearance
        navigationItem.scrollEdgeAppearance = appearance
        navigationItem.compactScrollEdgeAppearance = appearance
    }

    @available(iOS 26.0, *)
    private func setupBackgroundGradient() {
        let backgroundView = UIHostingConfiguration { MainBackgroundView() }
            .margins(.all, 0.0)
            .makeContentView()
        view.insertSubview(backgroundView, belowSubview: scrollView)

        // UIKit looks for the content scroll view in the first subview, which is now the gradient.
        setContentScrollView(scrollView)

        let gradientOffset = view.safeAreaLayoutGuide.topAnchor.anchorWithOffset(to: backgroundView.bottomAnchor)
        let actionButtonsOffset = scrollView.contentLayoutGuide.topAnchor.anchorWithOffset(to: speakContainer.centerYAnchor)

        backgroundView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            backgroundView.topAnchor.constraint(equalTo: view.topAnchor),
            backgroundView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            backgroundView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            gradientOffset.constraint(equalTo: actionButtonsOffset)
        ])
    }

    private func setupPlaceholderLabel() {
        placeholderTextView.text = NSLocalizedString("What do you want to say?", comment: "What do you want to say?")
        placeholderTextView.textContainerInset = .init(top: 13.0, left: 14.0, bottom: 14.0, right: 13.0)
        placeholderTextView.textColor = .blueDark
        placeholderTextView.font = Fonts.Poppins.bold(20.0).font
        placeholderTextView.isAccessibilityElement = false
        placeholderTextView.accessibilityElementsHidden = true
    }
    
    private func setupHeader() {
        headerTitleLabel.text = NSLocalizedString("Quick access", comment: "Quick access")
        headerTitleLabel.font = Fonts.Poppins.bold(20.0).font
        editButton.setTitle(NSLocalizedString("Edit", comment: "Edit"), for: .normal)
    }

    private func setupSpeakButton() {
        let swiftUIView = ActionButton(
            type: .speak,
            onTap: speakButtonDidTouch,
            state: speakButtonViewState
        )

        speakHostingController = UIHostingController(rootView: swiftUIView)

        guard let speakHostingController else { return }

        addChild(speakHostingController)
        speakContainer.addSubview(speakHostingController.view)
        speakHostingController.view.backgroundColor = nil
        speakHostingController.didMove(toParent: self)

        speakHostingController.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            speakHostingController.view.topAnchor.constraint(equalTo: speakContainer.topAnchor),
            speakHostingController.view.leadingAnchor.constraint(equalTo: speakContainer.leadingAnchor),
            speakHostingController.view.trailingAnchor.constraint(equalTo: speakContainer.trailingAnchor),
            speakHostingController.view.bottomAnchor.constraint(equalTo: speakContainer.bottomAnchor)
        ])
    }

    private func setupDisplayButton() {
        let swiftUIView = ActionButton(
            type: .display,
            onTap: displayButtonDidTouch,
            state: speakButtonViewState
        )

        displayHostingController = UIHostingController(rootView: swiftUIView)

        guard let displayHostingController else { return }

        addChild(displayHostingController)
        displayContainer.addSubview(displayHostingController.view)
        displayHostingController.view.backgroundColor = nil
        displayHostingController.didMove(toParent: self)

        displayHostingController.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            displayHostingController.view.topAnchor.constraint(equalTo: displayContainer.topAnchor),
            displayHostingController.view.leadingAnchor.constraint(equalTo: displayContainer.leadingAnchor),
            displayHostingController.view.trailingAnchor.constraint(equalTo: displayContainer.trailingAnchor),
            displayHostingController.view.bottomAnchor.constraint(equalTo: displayContainer.bottomAnchor)
        ])
    }

    private func setupSaveButton() {
        let swiftUIView = ActionButton(
            type: .save,
            onTap: saveButtonDidTouch,
            state: speakButtonViewState
        )

        saveHostingController = UIHostingController(rootView: swiftUIView)

        guard let saveHostingController else { return }

        addChild(saveHostingController)
        saveContainer.addSubview(saveHostingController.view)
        saveHostingController.view.backgroundColor = nil
        saveHostingController.didMove(toParent: self)

        saveHostingController.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            saveHostingController.view.topAnchor.constraint(equalTo: saveContainer.topAnchor),
            saveHostingController.view.leadingAnchor.constraint(equalTo: saveContainer.leadingAnchor),
            saveHostingController.view.trailingAnchor.constraint(equalTo: saveContainer.trailingAnchor),
            saveHostingController.view.bottomAnchor.constraint(equalTo: saveContainer.bottomAnchor)
        ])
    }

    private func setupQuickAccessPlaceholder() {
        quickAccessPlaceholderMainLabel.text = NSLocalizedString("You have no phrases yet!", comment: "You have no hrases yet!")
        quickAccessPlaceholderMainLabel.font = Fonts.Poppins.bold(18.0).font
        quickAccessPlaceholderSecondaryLabel.text = NSLocalizedString("To add your first phrase tap on \n„Save” button.", comment: "Placeholder text with line break")
        quickAccessPlaceholderSecondaryLabel.font = Fonts.Poppins.semibold(14.0).font
    }
    
    private func listenForActiveStateChange() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appMovedToBackground),
            name: UIApplication.willResignActiveNotification,
            object: nil
        )
    }
    
    @objc
    func appMovedToBackground() { viewModel.stopSpeaking() }

    private func listenForTypeAndSpeakRequest() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleTypeAndSpeakRequest),
            name: .typeAndSpeakRequested,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleTypeAndSpeakRequest),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
    }

    /// A presented screen can be closed only when the app is active, otherwise the keyboard may open sideways.
    @objc
    private func handleTypeAndSpeakRequest() {
        guard TypeAndSpeakRequest.isPending else { return }

        if presentedViewController == nil {
            TypeAndSpeakRequest.isPending = false
            focusMainTextView()
        } else if UIApplication.shared.applicationState == .active {
            TypeAndSpeakRequest.isPending = false
            OrientationManager.shared.type = System.defaultOrientation
            dismiss(animated: true) { [weak self] in self?.focusMainTextView() }
        }
    }
    
    // MARK: Navigation Bar items methods
    
    private func addNavigationBarButtons() {
        if System.supportsLiquidGlass {
            addLiquidGlassNavigationBarButtons()
        } else {
            addLegacyNavigationBarButtons()
        }
    }

    private func addLegacyNavigationBarButtons() {
        let font = Fonts.Poppins.medium(17.0).font
        let color = UIColor.orangeMain ?? .orange

        let helpItem = UIBarButtonItem(title: NSLocalizedString("Help", comment: "Help"), style: .plain, target: self, action: #selector(helpDidTouch))
        helpItem.setTitleTextAttributes([NSAttributedString.Key.font: font,
                                         NSAttributedString.Key.foregroundColor: color], for: .normal)
        helpItem.setTitleTextAttributes([NSAttributedString.Key.font: font,
                                         NSAttributedString.Key.foregroundColor: color], for: .selected)
        helpItem.accessibilityLabel = NSLocalizedString("Open Help", comment: "Add button accessibility label.")
        navigationItem.leftBarButtonItem = helpItem

        let settingsItem = UIBarButtonItem(title: NSLocalizedString("Settings", comment: "Settings"), style: .plain, target: self, action: #selector(settingsDidTouch))
        settingsItem.setTitleTextAttributes([NSAttributedString.Key.font: font,
                                          NSAttributedString.Key.foregroundColor: color], for: .normal)
        settingsItem.setTitleTextAttributes([NSAttributedString.Key.font: font,
                                          NSAttributedString.Key.foregroundColor: color], for: .selected)
        settingsItem.accessibilityLabel = NSLocalizedString("Open Settings", comment: "Add button accessibility label.")
        navigationItem.rightBarButtonItem = settingsItem
    }

    private func addLiquidGlassNavigationBarButtons() {
        let color = UIColor.orangeMain ?? .orange

        let helpItem = UIBarButtonItem(
            image: .init(systemName: "questionmark", withConfiguration: UIImage.SymbolConfiguration(weight: .semibold)),
            primaryAction: .init(handler: { [weak self] _ in self?.helpDidTouch() })
        )
        helpItem.tintColor = color
        helpItem.accessibilityLabel = NSLocalizedString("Open Help", comment: "Add button accessibility label.")
        navigationItem.leftBarButtonItem = helpItem

        let settingsItem = UIBarButtonItem(
            image: .init(systemName: "gearshape", withConfiguration: UIImage.SymbolConfiguration(weight: .semibold)),
            primaryAction: .init(handler: { [weak self] _ in self?.settingsDidTouch() })
        )
        settingsItem.tintColor = color
        settingsItem.accessibilityLabel = NSLocalizedString("Open Settings", comment: "Add button accessibility label.")
        navigationItem.rightBarButtonItem = settingsItem
    }

    @objc
    private func helpDidTouch() {
        viewModel.stopSpeaking()
        let helpViewModel = HelpViewModel(
            supportsPersonalVoice: viewModel.personalVoiceService.isSupported,
            onDone: { [weak self] in self?.dismiss(animated: true) }
        )
        let helpViewController = HelpView(
            viewModel: helpViewModel
        ).asViewController
        let helpNavigationController = DefaultNavigationController(rootViewController: helpViewController)
        
        present(helpNavigationController, animated: true, completion: nil)
    }
    
    @objc
    private func settingsDidTouch() {
        viewModel.stopSpeaking()
        let settingsViewModel = SettingsViewModel(
            personalVoiceService: viewModel.personalVoiceService,
            userDefaultsService: viewModel.userDefaultsService,
            textToSpeechService: viewModel.textToSpeechService
        )
        let settingsViewController = SettingsViewController(
            viewModel: settingsViewModel,
            nibName: Nib.settingsViewController.name
        )
        let settingsNavigationController = DefaultNavigationController(rootViewController: settingsViewController)
        
        present(settingsNavigationController, animated: true, completion: nil)
    }

    private func getCurrentPhrase() -> String? {
        if let phrase = mainTextView.text?.trimmingCharacters(in: .whitespacesAndNewlines), phrase.isEmpty == false {
            return phrase
        } else {
            viewModel.warnUserWithFeedback()
            placeholderTextView.flashWithColor(.orangeMain ?? .orange)

            return nil
        }
    }

    private func didTapEdit(for phrase: String) {
        placeholderTextView.isHidden = true
        mainTextView.text = phrase
        focusMainTextView()
    }

    private func focusMainTextView() {
        scrollView.setContentOffset(
            CGPoint(x: .zero, y: -scrollView.adjustedContentInset.top),
            animated: true
        )
        mainTextView.becomeFirstResponder()
    }

    func speakButtonDidTouch() {
        do {
            if try viewModel.isSpeaking.value() == true {
                viewModel.stopSpeaking()
            } else {
                guard let phrase = getCurrentPhrase() else { return }

                viewModel.startSpeaking(phrase)
            }
        } catch {
            logError(with: error)
        }
    }

    func displayButtonDidTouch() {
        guard let phrase = getCurrentPhrase() else { return }

        viewModel.impactUserWithFeedback()
        viewModel.stopSpeaking()

        let displayViewController = DisplayViewController(text: phrase)
        let displayNavigationController = DefaultNavigationController(rootViewController: displayViewController)
        displayNavigationController.modalPresentationStyle = .fullScreen
        displayNavigationController.modalTransitionStyle = .crossDissolve

        present(displayNavigationController, animated: true, completion: nil)
    }
    
    func saveButtonDidTouch() {
        guard let phrase = getCurrentPhrase() else { return }

        if let currentFirstCell = quickAccessTableView.cellForRow(at: IndexPath(row: 0, section: 0)) as? QuickPhraseTableViewCell {
            currentFirstCell.tipLabel.isHidden = true
        }
        
        viewModel.impactUserWithFeedback()
        viewModel.addQuickPhraseItem(phrase: phrase)
        speakButtonViewState.confirmPhraseSaved()
    }
    
    @IBAction
    func editButtonDidTouch(_ sender: Any) { logSuccess(with: "Edit") }
}

extension MainViewController: UITableViewDelegate {
    func tableView(
        _ tableView: UITableView,
        trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {
        let delete = UIContextualAction(
            style: .destructive,
            title: NSLocalizedString("Delete", comment: "Delete")
        ) { [weak self] (_, _, completion) in
            self?.viewModel.removeQuickPhraseItem(at: indexPath.row)
            completion(true)
        }
        delete.backgroundColor = .redMain

        let edit = UIContextualAction(
            style: .normal,
            title: NSLocalizedString("Edit", comment: "Edit"),
        ) { [weak self] (_, _, completion) in
            if let phrase = try? self?.viewModel.sections.value()[0].items[indexPath.row].phrase {
                self?.didTapEdit(for: phrase)
            }
            completion(true)
        }
        edit.backgroundColor = .orangeMain

        if canUseSoftTint {
            applySoftTint(to: delete, symbolName: "trash.fill", tint: .redMain, background: .redLight)
            applySoftTint(to: edit, symbolName: "pencil", tint: .orangeMain, background: .orangeLight)
        }

        return UISwipeActionsConfiguration(actions: [delete, edit])
    }

    private func applySoftTint(
        to action: UIContextualAction,
        symbolName: String,
        tint: UIColor?,
        background: UIColor?
    ) {
        guard let tint, let background,
              let symbol = UIImage(systemName: symbolName, withConfiguration: UIImage.SymbolConfiguration(weight: .semibold))
        else { return }

        action.image = symbol.withTintColor(tint, renderingMode: .alwaysOriginal)
        action.backgroundColor = background
    }
}
