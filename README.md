# AeroConvert 🚀

**AeroConvert** is a privacy-focused, multi-platform document and media conversion suite built with Flutter. It provides client-side local document conversions, Syncfusion-powered PDF manipulation utilities, and Optical Character Recognition (OCR) across mobile, desktop, and web targets.

---

## Table of Contents

- [Key Features](#-key-features)
- [Architecture & Project Structure](#-architecture--project-structure)
- [Platform Support Matrix](#-platform-support-matrix)
- [Getting Started](#-getting-started)
- [Known Issues, Root Causes & How to Fix Them](#-known-issues-root-causes--how-to-fix-them)
  - [1. Critical & High-Priority Runtime / Platform Issues](#1-critical--high-priority-runtime--platform-issues)
  - [2. PDF Tools & Feature Gaps](#2-pdf-tools--feature-gaps)
  - [3. Security, Privacy & Compliance Issues](#3-security-privacy--compliance-issues)
  - [4. Architecture, Localization, Testing & CI/CD Debt](#4-architecture-localization-testing--cicd-debt)
  - [5. Build & Local Environment Blockers](#5-build--local-environment-blockers)
- [Recently Resolved Issues](#-recently-resolved-issues)
- [Legal Disclaimer](#-legal-disclaimer)

---

## 🌟 Key Features

### 1. 🔄 Multi-Format Converters (`HomeScreen`)
- **PDF & Office Converters:** PDF ↔ DOCX, PDF → Image (`PNG`, `JPG`, `WEBP`), Images → PDF.
- **E-Book Converters:** EPUB ↔ PDF.
- **Image Format Conversion:** HEIC → JPG, multi-image batch conversion.
- **Compression:** Multi-level compression (`Low`, `Medium`, `High`) with target file size estimation.
- **Storage Flexibility:** Custom output folder selection via Android Storage Access Framework (SAF) (`SafStorageService`) or desktop directory picker.

### 2. 📑 Dedicated PDF Tools (`PdfToolsScreen`)
- **Merge PDFs:** Combine multiple PDF documents into a single PDF.
- **Split PDFs:** Split by custom page ranges (e.g., `1-2, 3-5`).
- **Extract Pages:** Extract specific individual pages.
- **Rotate Pages:** 90°, 180°, and 270° page orientation updates.
- **Delete & Reorder Pages:** Strip unwanted pages or re-sequence page order.
- **Add Page Numbers & Watermarks:** Dynamic `{n} of {total}` numbering and configurable text watermarks.
- **Password Protection:** User/owner password encryption and print/copy permission flags.
- **Metadata & Annotations:** Edit Title, Author, Subject, Keywords, and add review header notes.

### 3. 🔍 OCR & Document Scanner (`OcrScreen`, `CameraScreen`)
- **Hybrid Native OCR:** On-device Google ML Kit text recognition (`google_mlkit_text_recognition`) with OCR.space cloud fallback (`ocr_service_native.dart`).
- **Multi-Language Support:** English (`en`), French (`fr`), Yoruba (`yo`), Hausa (`ha`), Igbo (`ig`), Spanish (`es`), and German (`de`).
- **Multi-Format Export:** Export recognized text to `.txt`, `.docx`, or `.pdf`.
- **Camera & Edge-Detection Scanner:** Live camera capture (`camera`) and native document edge-detection (`cunning_document_scanner`).

### 4. 🛡️ Privacy Center & Settings (`PrivacyCenterScreen`, `SettingsScreen`)
- **System / OLED Black / Light Themes:** Pure `#000000` OLED black dark mode, pure `#FFFFFF` light mode, and `ThemeMode.system` sync.
- **Local History & Settings Export:** Persistent local conversion history with JSON export to clipboard.
- **Localization:** English (`en`), Yoruba (`yo`), Hausa (`ha`), Igbo (`ig`), and French (`fr`).
- **Legal & Compliance:** Built-in Privacy Policy, Terms of Use, and first-launch consent dialog.

---

## 🛠️ Architecture & Project Structure

```text
lib/
├── l10n/
│   └── app_localizations.dart          # Multi-language localization dictionary
├── models/
│   ├── batch_item.dart                 # Batch processing item tracker
│   ├── compression_settings.dart       # Compression level & target calculations
│   ├── conversion_record.dart          # Local history record model
│   ├── convert_tool.dart               # Tool registry & platform availability
│   ├── ocr_settings.dart               # OCR language & export options
│   ├── pdf_operation_settings.dart     # PDF manipulation parameters
│   ├── pdf_protection_settings.dart    # Encryption & security settings
│   └── watermark_settings.dart         # Watermark text & positioning
├── providers/
│   ├── history_provider.dart           # Debounced local history persistence
│   ├── settings_provider.dart          # Theme, language, favorites & SAF path state
│   └── share_intent_provider.dart      # In-memory pending share intake state
├── screens/
│   ├── camera_screen.dart              # Native live camera & document scanner UI
│   ├── camera_screen_stub.dart         # Web stub ("not supported" placeholder)
│   ├── favorites_screen.dart           # Pinned quick-tools grid
│   ├── help_support_screen.dart        # Knowledge base, FAQ & problem reporting
│   ├── home_screen.dart                # Main conversion dashboard
│   ├── legal_document_screen.dart      # Terms of Use & Privacy Policy reader
│   ├── main_shell.dart                 # Adaptive NavigationRail / Glass BottomNav
│   ├── ocr_screen.dart                 # OCR extraction & multi-format export
│   ├── pdf_tools_screen.dart           # Dedicated PDF manipulation suite
│   ├── privacy_center_screen.dart      # Local data controls & privacy bundle
│   ├── recent_conversions_screen.dart  # Conversion history list & repeat action
│   └── settings_screen.dart            # Theme, language, storage & JSON export
├── services/
│   ├── camera_service.dart             # Native camera & CunningDocumentScanner
│   ├── camera_service_stub.dart        # Web stub throwing UnsupportedError
│   ├── conversion_service.dart         # Format conversion engine & file saving
│   ├── ocr_service.dart                # OCR service facade
│   ├── ocr_service_native.dart         # ML Kit + OCR.space fallback
│   ├── ocr_service_web.dart            # Web OCR.space client
│   ├── pdf_manipulation_service.dart   # Isolate-offloaded Syncfusion PDF engine
│   ├── saf_storage_service.dart        # Android SAF folder picker & writer
│   └── share_intake_service.dart       # OS share intent intake handler
└── widgets/
    ├── consent_dialog.dart             # First-use legal consent dialog
    ├── convert_button.dart             # Primary animated CTA button
    ├── glass_card.dart                 # High-contrast OLED glass card
    ├── loading_view.dart               # Conversion progress overlay
    ├── permission_dialog.dart          # Pre-permission explanation dialog
    ├── storage_location_sheet.dart     # Output directory management sheet
    ├── success_view.dart               # Post-conversion open/share/save summary
    ├── tool_card.dart                  # Home dashboard tool card
    ├── upload_zone.dart                # Drag-and-drop / file & camera picker
    └── vibrant_icon_button.dart        # Styled header action button
```

---

## 📱 Platform Support Matrix

| Platform | Local Conversions | PDF Tools | OCR Text Extraction | Camera / Doc Scanner |
| :--- | :---: | :---: | :---: | :---: |
| **Android** | ✅ Full Local | ✅ Full Local | ✅ ML Kit + Cloud Fallback | ✅ Live Camera + Edge Scan |
| **iOS** | ✅ Full Local | ✅ Full Local | ✅ ML Kit + Cloud Fallback | ✅ Live Camera + Edge Scan |
| **Windows / macOS / Linux** | ✅ Full Local | ✅ Full Local | ⚠️ Cloud Fallback Only | ⚠️ File Picker Only |
| **Web** | ✅ Full Local | ✅ Full Local | ❌ Disabled in `ConvertTool.all` | ❌ Stubbed (`camera_screen_stub.dart`) |

---

## 🚀 Getting Started

### Prerequisites
- **Flutter SDK:** `3.47.4` (Dart `3.13.3`+, `sdk: '>=3.0.0 <4.0.0'`)
- **Android Studio / Xcode** (for native mobile builds)

### Installation & Execution

```bash
# 1. Fetch dependencies
flutter pub get

# 2. Run static analysis
flutter analyze

# 3. Run unit & feature tests
flutter test

# 4. Build Android APK (optionally supply your own OCR.space API key)
flutter build apk --release --dart-define=OCR_SPACE_API_KEY=your_api_key_here

# 5. Run web development server
flutter run -d web-server
```

---

## 🐛 Known Issues, Root Causes & How to Fix Them

Below is a detailed breakdown of all currently open technical, architectural, security, and platform issues in the codebase, along with concrete remediation steps.

---

### 1. Critical & High-Priority Runtime / Platform Issues

#### Issue 1.1: Large-File Memory Pressure & Lack of Streaming
- **Severity:** Critical
- **Affected Files:** `lib/services/conversion_service.dart`, `lib/widgets/upload_zone.dart`, `lib/screens/pdf_tools_screen.dart`
- **Root Cause & Impact:**
  - File picking uses `withData: true`, loading the entire file into memory as a `Uint8List` immediately upon selection.
  - All conversions in `ConversionService` operate on in-memory `Uint8List` buffers. Processing large PDFs (100+ MB) or high-resolution multi-page scans can trigger `OutOfMemoryError` crashes on mid-range mobile devices or browser tab crashes on Web.
- **How to Fix:**
  1. Switch `FilePicker.platform.pickFiles(withData: kIsWeb)` so native platforms read via `file.path` instead of pre-loading bytes into RAM.
  2. Stream large files in chunks using `File(path).openRead()` or process PDFs page-by-page, writing intermediate pages to temporary files and flushing between pages.
  3. Add a pre-flight file size guard/warning (e.g., warn users above 50 MB on mobile/web).

```dart
// Example: Avoid loading full file into RAM on native platforms
final result = await FilePicker.platform.pickFiles(
  type: FileType.custom,
  allowedExtensions: allowed,
  allowMultiple: multi,
  withData: kIsWeb, // Only eager-load bytes on Web where dart:io File is unavailable
);
```

---

#### Issue 1.2: Web Platform — OCR Tool Disabled Despite Web Implementation
- **Severity:** High
- **Affected Files:** `lib/models/convert_tool.dart` (lines 110–128), `lib/services/ocr_service_web.dart`
- **Root Cause & Impact:**
  - `ConvertTool.all` explicitly overrides the `ocr-extract` tool on Web with `isAvailable: false` and `availabilityNote: 'OCR requires the mobile app (ML Kit is not available on web).'`.
  - Meanwhile, `lib/services/ocr_service_web.dart` already exists and implements `runOcr()` via OCR.space HTTP API, creating a disconnect between the tool registry and the service layer.
  - Additionally, pure client-side Web OCR (without sending images to a third-party API) is not yet implemented.
- **How to Fix:**
  - **Option A (100% Client-Side):** Integrate Tesseract.js WASM via JS interop (`package:web` / `dart:js_interop`) inside `ocr_service_web.dart` so Web OCR works offline and preserves the 100% local privacy guarantee.
  - **Option B (Explicit Cloud Fallback):** Enable `ocr-extract` on Web (`isAvailable: true`) and prompt the user with a clear consent notice before sending image bytes to OCR.space.

---

#### Issue 1.3: Web Platform — Camera & Document Scanner Stubbed
- **Severity:** High
- **Affected Files:** `lib/screens/camera_screen_stub.dart`, `lib/services/camera_service_stub.dart`
- **Root Cause & Impact:**
  - On Web, `CameraScreen` renders a static `'Camera is not supported on this platform.'` screen, and `CameraService` throws `UnsupportedError` for `initController`, `capturePhoto`, and `saveToTemp`.
  - `UploadZone` falls back to `ImagePicker().pickImage(source: ImageSource.camera)`, which only supports single-shot file upload on most desktop browsers and lacks live preview.
- **How to Fix:**
  - Implement a Web camera view in `camera_screen_stub.dart` using HTML5 `navigator.mediaDevices.getUserMedia({ video: true })` rendered in an `HtmlElementView` (`<video>` + `<canvas>` frame capture), returning `PlatformFile` bytes directly to the caller.

---

#### Issue 1.4: Share Intent Provider Lacks Persistence & Multi-Intent Queue
- **Severity:** High
- **Affected Files:** `lib/providers/share_intent_provider.dart`, `lib/services/share_intake_service.dart`
- **Root Cause & Impact:**
  - `ShareIntentProvider` holds only a single `_pendingFiles` and `_pendingTool` in memory.
  - If the OS kills the app while backgrounded or if multiple share intents arrive back-to-back, previously queued share payloads are overwritten or lost.
- **How to Fix:**
  1. Replace the single nullable fields with a FIFO `Queue<PendingShareIntent>`.
  2. Persist pending file paths and `toolId` to `SharedPreferences` (or a local JSON file) on `selectConversion()` and remove them only after `takeSelection()` completes.

---

#### Issue 1.5: Cloud OCR Fallback Relies on Rate-Limited Demo Key
- **Severity:** High
- **Affected Files:** `lib/services/ocr_service_native.dart`, `lib/services/ocr_service_web.dart`
- **Root Cause & Impact:**
  - Both files read `OCR_SPACE_API_KEY` via `String.fromEnvironment`, but default to `'helloworld'` (OCR.space's public demo key, capped at ~500 requests/day globally).
  - Production builds built without `--dart-define=OCR_SPACE_API_KEY=...` will hit HTTP 429 rate limits when ML Kit returns empty text or on non-mobile platforms.
- **How to Fix:**
  - Supply a dedicated key via CI/CD build secrets (`--dart-define=OCR_SPACE_API_KEY=$SECRET`), or route cloud OCR requests through a lightweight authenticated proxy so API keys are never embedded in client binaries.
  - Optionally allow advanced users to enter their own OCR.space API key in `SettingsScreen`.

---

### 2. PDF Tools & Feature Gaps

#### Issue 2.1: Missing PDF Operations in `PdfToolsScreen`
- **Severity:** Medium
- **Affected Files:** `lib/screens/pdf_tools_screen.dart`, `lib/services/pdf_manipulation_service.dart`
- **Root Cause & Impact:**
  - **Compress PDF** is available inside `HomeScreen` conversion workflows, but missing as a standalone operation in `PdfToolsScreen`.
  - **Convert to PDF/A** (archival compliance) and **Digital Signatures** are not implemented.
- **How to Fix:**
  - Expose a `compress` case in `PdfOperationType` delegating to `ConversionService` compression routines.
  - Use Syncfusion's `PdfConformanceLevel.a1b` / `PdfSignature` APIs in `PdfManipulationService` to add PDF/A export and certificate-based signing.

---

#### Issue 2.2: No Drag-to-Reorder for Multi-Image → PDF Selection
- **Severity:** Medium
- **Affected Files:** `lib/screens/home_screen.dart`
- **Root Cause & Impact:**
  - When selecting multiple images for `Images -> PDF`, users can remove or rotate individual images, but cannot reorder pages before generating the PDF.
- **How to Fix:**
  - Replace the horizontal/wrap preview list with a `ReorderableListView.builder` (or `ReorderableWrap`) that updates the `List<PlatformFile>` indices on `onReorder(oldIndex, newIndex)`.

---

#### Issue 2.3: Indeterminate Progress & No Mid-Conversion Cancellation
- **Severity:** Medium
- **Affected Files:** `lib/services/conversion_service.dart`, `lib/widgets/loading_view.dart`, `lib/screens/home_screen.dart`
- **Root Cause & Impact:**
  - Most single-file and Syncfusion operations display an indeterminate spinner without page-level progress or a **Cancel** button.
  - Users cannot abort a slow multi-page PDF render or large batch job without force-closing the app.
- **How to Fix:**
  - Introduce a `CancellationToken` class (`bool isCancelled`, `void cancel()`) passed into `ConversionService` and checked between pages/files in loops, paired with a Cancel button in `LoadingView`.

---

### 3. Security, Privacy & Compliance Issues

#### Issue 3.1: No TLS Certificate Pinning for Cloud OCR Requests
- **Severity:** Medium
- **Affected Files:** `lib/services/ocr_service_native.dart`
- **Root Cause & Impact:**
  - `_runCloudOcrFallback()` uses standard `http.post()` without pinning `api.ocr.space`'s certificate or SPKI hash, leaving fallback requests vulnerable to MITM proxies on untrusted networks.
- **How to Fix:**
  - Create a custom `HttpClient` using `SecurityContext(withTrustedRoots: false)` with the trusted CA/leaf PEM bundled in assets, wrapped in `IOClient` from `package:http/io_client.dart`.

---

#### Issue 3.2: Standard File Deletion for Temporary Cache
- **Severity:** Low–Medium
- **Affected Files:** `lib/services/conversion_service.dart`
- **Root Cause & Impact:**
  - `clearTempCache()` uses standard `file.delete()`, leaving unlinked file blocks recoverable on flash storage until overwritten by the OS.
- **How to Fix:**
  - For sensitive temporary files, overwrite file bytes with zeros before calling `delete()` (noting flash wear-leveling caveats on SSDs/eMMC).

---

#### Issue 3.3: No Biometric Lock for Password-Protected PDFs
- **Severity:** Low–Medium
- **Affected Files:** `lib/screens/pdf_tools_screen.dart`, `lib/screens/recent_conversions_screen.dart`
- **Root Cause & Impact:**
  - Protected PDFs created or listed in recent history can be opened/shared without device authentication.
- **How to Fix:**
  - Integrate `local_auth` to optionally gate opening/sharing protected documents behind biometrics or device PIN.

---

#### Issue 3.4: Missing iOS Privacy Manifest (`PrivacyInfo.xcprivacy`)
- **Severity:** High (App Store Release Blocker)
- **Affected Files:** `ios/Runner/`
- **Root Cause & Impact:**
  - Apple requires `PrivacyInfo.xcprivacy` declaring Required Reason APIs (such as `NSPrivacyAccessedAPICategoryUserDefaults` used by `shared_preferences` and `NSPrivacyAccessedAPICategoryFileTimestamp` used by `path_provider`/`file_picker`) for App Store Connect submissions.
- **How to Fix:**
  - Create `ios/Runner/PrivacyInfo.xcprivacy` declaring all required reason codes and add it to the Xcode `Runner` target's Copy Bundle Resources phase.

---

#### Issue 3.5: Syncfusion Commercial License Compliance
- **Severity:** High (Legal / Distribution)
- **Affected Files:** `pubspec.yaml` (`syncfusion_flutter_pdf: ^33.1.45`)
- **Root Cause & Impact:**
  - `syncfusion_flutter_pdf` is licensed under Syncfusion's commercial license (free only for qualifying small businesses/individuals under their Community License terms). Distributing commercially without a valid license violates their EULA.
- **How to Fix:**
  - Obtain and register a valid Syncfusion license key (or verify Community License eligibility), or migrate PDF manipulation to an Apache/MIT-licensed alternative if open-source licensing is required.

---

### 4. Architecture, Localization, Testing & CI/CD Debt

#### Issue 4.1: Fat UI Screens & Tight Service Coupling
- **Severity:** Medium
- **Affected Files:** `lib/screens/home_screen.dart` (~1,800 lines), `lib/screens/pdf_tools_screen.dart` (~870 lines)
- **Root Cause & Impact:**
  - Screens directly instantiate `ConversionService()` and `PdfManipulationService()`, mix state management with business logic, and are difficult to unit-test in isolation.
- **How to Fix:**
  - Extract conversion and PDF tool workflows into dedicated `ChangeNotifier` ViewModels (e.g., `HomeViewModel`, `PdfToolsViewModel`) and inject services via `Provider` or `get_it` so services can be mocked in widget tests.

---

#### Issue 4.2: Incomplete Localization
- **Severity:** Medium
- **Affected Files:** `lib/l10n/app_localizations.dart`, `lib/screens/legal_document_screen.dart`, `lib/screens/pdf_tools_screen.dart`, `lib/screens/settings_screen.dart`
- **Root Cause & Impact:**
  - While `AppLocalizations` supports `en`, `yo`, `ha`, `ig`, and `fr`, many strings in `PdfToolsScreen`, `SettingsScreen`, `HomeScreen`, and all legal documents in `LegalDocumentScreen` are hardcoded in English.
  - `LegalDocumentScreen` also contains `TODO` template placeholders that must be finalized before release.
- **How to Fix:**
  - Audit all UI `Text(...)` widgets for hardcoded strings, move them into `AppLocalizations`, and add localized legal text assets per supported locale.

---

#### Issue 4.3: Permissive Linting Rules
- **Severity:** Low–Medium
- **Affected Files:** `analysis_options.yaml`
- **Root Cause & Impact:**
  - Only the baseline `package:flutter_lints/flutter.yaml` is enabled; `avoid_print`, `prefer_const_constructors`, `unawaited_futures`, and `prefer_single_quotes` are commented out or absent.
- **How to Fix:**
  - Enable stricter lint rules in `analysis_options.yaml` and run `dart fix --apply` to clean up existing warnings incrementally:

```yaml
linter:
  rules:
    prefer_const_constructors: true
    prefer_single_quotes: true
    avoid_print: true
    unawaited_futures: true
```

---

#### Issue 4.4: Limited Test Coverage & Missing CI/CD Pipeline
- **Severity:** Medium
- **Affected Files:** `test/unit_and_features_test.dart`, missing `.github/workflows/`, `integration_test/`
- **Root Cause & Impact:**
  - Only `test/unit_and_features_test.dart` exists; there are no widget tests for key screens (`HomeScreen`, `PdfToolsScreen`, `SettingsScreen`), no golden visual regression tests, no `integration_test/` end-to-end flows, and no automated CI pipeline to catch regressions on PRs.
- **How to Fix:**
  - Add widget tests for all primary screens, add `integration_test/app_test.dart` for end-to-end conversion flows, and add a `.github/workflows/ci.yml` running `flutter analyze`, `flutter test`, and `flutter build apk --debug`.

---

### 5. Build & Local Environment Blockers

#### Issue 5.1: Windows Defender Blocking `git.exe` / `dart.exe`
- **Severity:** Environment Blocker (Local Windows Machine)
- **Symptoms:**
  - Running `flutter analyze`, `flutter test`, or `flutter run -d web-server` fails in `update_engine_version.ps1` with:
    `Program 'git.exe' failed to run: Operation did not complete successfully because the file contains a virus or potentially unwanted software`
  - `dart.exe` inside `flutter\bin\cache\dart-sdk\bin\` may also be quarantined by Windows Defender.
- **How to Fix:**
  1. Open **Windows Security → Virus & threat protection → Protection history**.
  2. Restore/allow `C:\Program Files\Git\cmd\git.exe` and `C:\Users\Administrator\Desktop\flutter\bin\cache\dart-sdk\bin\dart.exe`.
  3. Run `flutter doctor` to verify the Dart SDK and Git integration are healthy before building APKs or running tests.

---

## ✅ Recently Resolved Issues

The following issues from [ISSUES_AND_IMPROVEMENTS.md](ISSUES_AND_IMPROVEMENTS.md) and UI audits have already been fixed in the codebase:

| Issue | Resolution Summary | Files Updated |
| :--- | :--- | :--- |
| **App Icon Sizing & Background** | Removed white outer margin/box border; generated full-bleed `#000000` launcher icons and centered 66% safe-zone transparent adaptive foregrounds across all Android mipmaps. | `assets/icons/*`, `android/app/src/main/res/mipmap-*/*`, `ic_launcher_background.xml` |
| **OLED Black Background Consistency** | Replaced residual non-black dark surfaces (`#0C0C14`, `#181028`, `#0F172A`, `#14141E`) with pure `#000000` (`Colors.black`). | `main_shell.dart`, `home_screen.dart`, `storage_location_sheet.dart`, `consent_dialog.dart` |
| **UI Overflow Fixes** | Fixed `NavigationRail.leading` `Row` overflow, bottom nav `FittedBox` scaling, `Rotation Angle` & `Selected Files` `Row` overflows, `SettingsScreen` directory `Row` overflow, and `FavoritesScreen` grid heights. | `main_shell.dart`, `pdf_tools_screen.dart`, `settings_screen.dart`, `favorites_screen.dart`, `home_screen.dart`, `recent_conversions_screen.dart` |
| **PDF Isolate Offloading** | Moved all Syncfusion `saveSync()` operations (`merge`, `split`, `extract`, `rotate`, `delete`, `reorder`, `pageNumbers`, `watermark`, `protect`, `metadata`, `annotations`) to background isolates via `compute()`. | `lib/services/pdf_manipulation_service.dart` |
| **PDF Input Validation & Bug Fixes** | Added `validatePageRangeExpression()`, fixed `deletePages` / `reorderPages` when `selectedPages` is empty, guarded multi-hyphen ranges, and cleared password controllers after use. | `lib/services/pdf_manipulation_service.dart`, `lib/screens/pdf_tools_screen.dart` |
| **Provider Race Conditions & Debouncing** | Added `ensureInitialized()` and `_initialization` awaits to `SettingsProvider` and `HistoryProvider`; added 300ms debounced saves and `addRecordsBatch()` to `HistoryProvider`. | `lib/providers/settings_provider.dart`, `lib/providers/history_provider.dart` |
| **System Theme Sync** | Wired `ThemeMode.system` / `dark` / `light` persistence in `SettingsProvider` and `AeroConvertApp.themeMode`. | `lib/providers/settings_provider.dart`, `lib/main.dart` |
| **OCR Error Propagation & Env Key** | Added `String.fromEnvironment('OCR_SPACE_API_KEY')` and descriptive HTTP 429 / error propagation. | `lib/services/ocr_service_native.dart`, `lib/services/ocr_service_web.dart` |
| **Camera Scanner Error Propagation** | Rethrows scanner failures in `CameraService.scanDocument()` instead of returning `null` silently. | `lib/services/camera_service.dart` |
| **Settings & History JSON Export UI** | Added **Export Settings & History** JSON clipboard action in `SettingsScreen`. | `lib/screens/settings_screen.dart` |

---

## ⚖️ Legal Disclaimer
The legal policy templates provided in the Privacy Center contain placeholder tags marked with `TODO` and are intended for architectural readiness. Before commercial publication or enterprise deployment, have all legal texts reviewed by a qualified attorney and ensure compliance with Syncfusion's licensing terms.
