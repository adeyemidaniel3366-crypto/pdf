# AeroConvert 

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

## Key Features

### 1. Multi-Format Converters (`HomeScreen`)
- **PDF & Office Converters:** PDF ↔ DOCX, PDF → Image (`PNG`, `JPG`, `WEBP`), Images → PDF.
- **E-Book Converters:** EPUB ↔ PDF.
- **Image Format Conversion:** HEIC → JPG, multi-image batch conversion.
- **Compression:** Multi-level compression (`Low`, `Medium`, `High`) with target file size estimation.
- **Storage Flexibility:** Custom output folder selection via Android Storage Access Framework (SAF) (`SafStorageService`) or desktop directory picker.

### 2. Dedicated PDF Tools (`PdfToolsScreen`)
- **Merge PDFs:** Combine multiple PDF documents into a single PDF.
- **Split PDFs:** Split by custom page ranges (e.g., `1-2, 3-5`).
- **Extract Pages:** Extract specific individual pages.
- **Rotate Pages:** 90°, 180°, and 270° page orientation updates.
- **Delete & Reorder Pages:** Strip unwanted pages or re-sequence page order.
- **Add Page Numbers & Watermarks:** Dynamic `{n} of {total}` numbering and configurable text watermarks.
- **Password Protection:** User/owner password encryption and print/copy permission flags.
- **Metadata & Annotations:** Edit Title, Author, Subject, Keywords, and add review header notes.

### 3. OCR & Document Scanner (`OcrScreen`, `CameraScreen`)
- **Hybrid Native OCR:** On-device Google ML Kit text recognition (`google_mlkit_text_recognition`) with OCR.space cloud fallback (`ocr_service_native.dart`).
- **Multi-Language Support:** English (`en`), French (`fr`), Yoruba (`yo`), Hausa (`ha`), Igbo (`ig`), Spanish (`es`), and German (`de`).
- **Multi-Format Export:** Export recognized text to `.txt`, `.docx`, or `.pdf`.
- **Camera & Edge-Detection Scanner:** Live camera capture (`camera`) and native document edge-detection (`cunning_document_scanner`).

### 4.  Privacy Center & Settings (`PrivacyCenterScreen`, `SettingsScreen`)
- **System / OLED Black / Light Themes:** Pure `#000000` OLED black dark mode, pure `#FFFFFF` light mode, and `ThemeMode.system` sync.
- **Local History & Settings Export:** Persistent local conversion history with JSON export to clipboard.
- **Localization:** English (`en`), Yoruba (`yo`), Hausa (`ha`), Igbo (`ig`), and French (`fr`).
- **Legal & Compliance:** Built-in Privacy Policy, Terms of Use, and first-launch consent dialog.

---

##  Architecture & Project Structure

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

## Platform Support Matrix

| Platform | Local Conversions | PDF Tools | OCR Text Extraction | Camera / Doc Scanner |
| :--- | :---: | :---: | :---: | :---: |
| **Android** | ✅ Full Local | ✅ Full Local | ✅ ML Kit + Cloud Fallback | ✅ Live Camera + Edge Scan |
| **iOS** | ✅ Full Local | ✅ Full Local | ✅ ML Kit + Cloud Fallback | ✅ Live Camera + Edge Scan |
| **Windows / macOS / Linux** | ✅ Full Local | ✅ Full Local | ⚠️ Cloud Fallback Only | ⚠️ File Picker Only |
| **Web** | ✅ Full Local | ✅ Full Local | ❌ Disabled in `ConvertTool.all` | ❌ Stubbed (`camera_screen_stub.dart`) |

---

##  Getting Started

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

## Legal Disclaimer
The legal policy templates provided in the Privacy Center contain placeholder tags marked with `TODO` and are intended for architectural readiness. Before commercial publication or enterprise deployment, have all legal texts reviewed by a qualified attorney and ensure compliance with Syncfusion's licensing terms.
