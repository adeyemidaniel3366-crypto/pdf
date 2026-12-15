import Social
import MobileCoreServices

private struct SharedDocument {
  let name: String
  let path: String
  let fileExtension: String
}

final class ShareViewController: UIViewController {
  private let appGroup = "group.com.example.pdf"
  private var sharedDocuments: [SharedDocument] = []
  private var loadingLabel: UILabel!
  private var optionsStack: UIStackView!

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .systemBackground
    buildInterface()
    loadSharedFiles()
  }

  private func buildInterface() {
    let title = UILabel()
    title.text = "AeroConvert"
    title.font = .systemFont(ofSize: 24, weight: .bold)
    title.textAlignment = .center

    loadingLabel = UILabel()
    loadingLabel.text = "Preparing shared files…"
    loadingLabel.textAlignment = .center
    loadingLabel.numberOfLines = 0

    optionsStack = UIStackView()
    optionsStack.axis = .vertical
    optionsStack.spacing = 12

    let content = UIStackView(arrangedSubviews: [title, loadingLabel, optionsStack])
    content.axis = .vertical
    content.spacing = 20
    content.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(content)
    NSLayoutConstraint.activate([
      content.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
      content.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
      content.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor),
    ])
  }

  private func loadSharedFiles() {
    let providers = (extensionContext?.inputItems as? [NSExtensionItem] ?? [])
      .flatMap { $0.attachments ?? [] }
    guard !providers.isEmpty else {
      showError("No supported files were shared.")
      return
    }

    let group = DispatchGroup()
    let lock = NSLock()
    var documents: [SharedDocument] = []
    var loadError: Error?

    for provider in providers {
      guard let typeIdentifier = provider.registeredTypeIdentifiers.first(where: isSupportedType) else {
        continue
      }

      group.enter()
      provider.loadFileRepresentation(forTypeIdentifier: typeIdentifier) { [weak self] url, error in
        defer { group.leave() }
        guard let self else { return }
        guard let url else {
          lock.lock()
          loadError = error ?? NSError(
            domain: "AeroConvertShare",
            code: 1,
            userInfo: [NSLocalizedDescriptionKey: "Could not read a shared file."]
          )
          lock.unlock()
          return
        }

        do {
          let document = try self.copyToAppGroup(url)
          lock.lock()
          documents.append(document)
          lock.unlock()
        } catch {
          lock.lock()
          loadError = error
          lock.unlock()
        }
      }
    }

    group.notify(queue: .main) { [weak self] in
      guard let self else { return }
      self.sharedDocuments = documents
      guard !documents.isEmpty else {
        self.showError(loadError?.localizedDescription ?? "No supported files were shared.")
        return
      }
      self.showConversionOptions()
    }
  }

  private func isSupportedType(_ identifier: String) -> Bool {
    return UTTypeConformsTo(identifier as CFString, kUTTypeImage) ||
      UTTypeConformsTo(identifier as CFString, kUTTypePDF) ||
      identifier == "org.idpf.epub-container" ||
      identifier == "org.openxmlformats.wordprocessingml.document"
  }

  private func copyToAppGroup(_ source: URL) throws -> SharedDocument {
    guard let container = FileManager.default.containerURL(
      forSecurityApplicationGroupIdentifier: appGroup
    ) else {
      throw NSError(
        domain: "AeroConvertShare",
        code: 2,
        userInfo: [NSLocalizedDescriptionKey: "Shared app storage is unavailable."]
      )
    }

    let directory = container.appendingPathComponent("SharedInbox", isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

    let originalName = source.lastPathComponent.isEmpty ? "shared_file" : source.lastPathComponent
    let destination = directory.appendingPathComponent(
      "\(UUID().uuidString)_\(originalName)"
    )
    try FileManager.default.copyItem(at: source, to: destination)
    let fileExtension = destination.pathExtension.lowercased()
    return SharedDocument(
      name: originalName,
      path: destination.path,
      fileExtension: fileExtension
    )
  }

  private func showConversionOptions() {
    loadingLabel.text = sharedDocuments.map(\.name).joined(separator: "\n")
    let candidates = availableMethods()
    guard !candidates.isEmpty else {
      showError("No available conversion method supports these files.")
      return
    }

    for (toolID, title, formats) in candidates {
      let button = UIButton(type: .system)
      button.setTitle("\(title)  •  \(formats)", for: .normal)
      button.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
      button.titleLabel?.numberOfLines = 0
      button.backgroundColor = .secondarySystemBackground
      button.layer.cornerRadius = 12
      button.contentEdgeInsets = UIEdgeInsets(top: 14, left: 16, bottom: 14, right: 16)
      button.accessibilityIdentifier = toolID
      button.addTarget(self, action: #selector(selectConversion(_:)), for: .touchUpInside)
      optionsStack.addArrangedSubview(button)
    }

    let footer = UILabel()
    footer.text = "Choose a conversion to queue these files for AeroConvert."
    footer.font = .systemFont(ofSize: 13)
    footer.textColor = .secondaryLabel
    footer.textAlignment = .center
    footer.numberOfLines = 0
    optionsStack.addArrangedSubview(footer)
  }

  private func availableMethods() -> [(String, String, String)] {
    let extensions = sharedDocuments.map(\.fileExtension)
    guard !extensions.isEmpty else { return [] }
    let standardImages = ["jpg", "jpeg", "png", "webp"]
    let heicConvertibleImages = ["heic", "jpg", "jpeg"]
    let allStandardImages = extensions.allSatisfy(standardImages.contains)
    let allHeicConvertibleImages = extensions.allSatisfy(heicConvertibleImages.contains)
    let allPDFs = extensions.allSatisfy { $0 == "pdf" }
    let allWordFiles = extensions.allSatisfy { $0 == "docx" }
    let allEpubFiles = extensions.allSatisfy { $0 == "epub" }

    if allStandardImages || allHeicConvertibleImages {
      var methods: [(String, String, String)] = []
      if allStandardImages {
        methods.append((
          "image-to-pdf",
          sharedDocuments.count > 1 ? "Images → PDF" : "Image → PDF",
          "PDF"
        ))
      }
      if allStandardImages && sharedDocuments.count == 1 {
        methods.append(("ocr-extract", "Image → Text", "TXT"))
      }
      if allHeicConvertibleImages {
        methods.append(("heic-jpg", "HEIC → JPG", "JPG"))
      }
      return methods
    }
    if allPDFs {
      if sharedDocuments.count > 1 {
        return [("merge-pdf", "Merge PDFs", "PDF")]
      }
      return [
        ("pdf-to-image", "PDF → Image", "PNG, JPG, WEBP"),
        ("pdf-docx", "PDF → DOCX", "DOCX"),
        ("epub-pdf", "PDF → EPUB", "EPUB"),
      ]
    }
    if extensions.count == 1 && allWordFiles {
      return [("pdf-docx", "DOCX → PDF", "PDF")]
    }
    if extensions.count == 1 && allEpubFiles {
      return [("epub-pdf", "EPUB → PDF", "PDF")]
    }
    return []
  }

  @objc private func selectConversion(_ sender: UIButton) {
    guard let toolID = sender.accessibilityIdentifier,
          let defaults = UserDefaults(suiteName: appGroup) else {
      showError("Could not save the selected conversion.")
      return
    }

    let payload: [[String: String]] = sharedDocuments.map {
      ["name": $0.name, "path": $0.path, "extension": $0.fileExtension]
    }
    defaults.set(
      ["toolId": toolID, "files": payload],
      forKey: "pendingShareSelection"
    )
    defaults.synchronize()

    loadingLabel.text = "Ready to continue in AeroConvert. Open the app to finish converting."
    optionsStack.arrangedSubviews.forEach { $0.isHidden = true }
    let done = UIButton(type: .system)
    done.setTitle("Done", for: .normal)
    done.titleLabel?.font = .systemFont(ofSize: 17, weight: .bold)
    done.addTarget(self, action: #selector(finish), for: .touchUpInside)
    optionsStack.addArrangedSubview(done)
  }

  @objc private func finish() {
    extensionContext?.completeRequest(returningItems: nil)
  }

  private func showError(_ message: String) {
    DispatchQueue.main.async {
      self.loadingLabel.text = message
      let done = UIButton(type: .system)
      done.setTitle("Close", for: .normal)
      done.addTarget(self, action: #selector(self.finish), for: .touchUpInside)
      self.optionsStack.addArrangedSubview(done)
    }
  }
}
