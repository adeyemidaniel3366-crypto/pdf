# Changelog

All notable changes to the AeroConvert project are documented in this file.

## [1.2.0] - 2026-09-24

### Added
- **Phase 1 (Core UX Improvements):**
  - Adaptive 8-destination navigation structure (`MainShell`) supporting BottomNavigationBar on mobile and NavigationRail on desktop/web.
  - Conversion history tracking using `SharedPreferences` with metadata (source format, output format, date, status, output size) without storing raw document content.
  - History repeat conversion, single item deletion, and clear all history.
  - Batch conversion tracking with `BatchItem` modeling per-file status, progress, and error state.
  - Strict file-type validation, size validation (10MB limit), and safe filename sanitization.
- **Phase 2 (Dedicated PDF Tools):**
  - Added `PdfToolsScreen` with 12 real operations powered by `PdfManipulationService`:
    - Merge multi-page PDFs
    - Split PDFs by page ranges
    - Extract selected individual pages
    - Rotate pages (90°, 180°, 270°)
    - Delete unwanted pages
    - Reorder page sequences
    - Dynamic page numbering stamp
    - Custom opacity text watermarking
    - AES password encryption (User & Owner)
    - Document metadata editor (Title, Author, Subject, Keywords)
    - Annotation stamp headers
    - Direct export and download
- **Phase 3 (OCR & Scanning):**
  - Added `OcrScreen` with language selection for English, Yoruba, Hausa, Igbo, French, Spanish, and German.
  - Live editable text area for instant review and corrections before export.
  - Multi-format OCR export to `.txt`, `.docx` (Word formatted), standard `.pdf`, and searchable `.pdf`.
  - Camera permissions explanation dialog (`PermissionExplanationDialog`) with graceful degradation and lifecycle handling.
- **Phase 4 (Security & Privacy):**
  - Added `PrivacyCenterScreen` with full privacy guarantee (100% client-side local execution).
  - First-use consent dialog (`ConsentDialog`) with links to legal terms.
  - Local data controls: Clear Conversion History, Delete Temporary Sandboxed Files, Reset Application Data.
  - Privacy data bundle exporter to JSON.
  - Honest disclosure on cloud integrations (no fake buttons).
- **Phase 5 (Settings):**
  - Expanded `SettingsScreen` with OLED pitch-black dark mode, pure white light mode, and system default.
  - Language selector across 5 languages.
  - Default compression settings, default OCR language, and auto-delete temporary files toggle.
  - Self-healing recovery mechanism for corrupt or out-of-range saved settings.
- **Phase 6 (Help & Support):**
  - Added `HelpSupportScreen` featuring supported format dictionary, step-by-step guides for conversions, compression, OCR, camera troubleshooting, and common error resolutions.
  - Local problem reporting form and direct contact links.
- **Phase 7 (Legal Content):**
  - Added `LegalDocumentScreen` with comprehensive plain-language terms:
    - Terms of Use
    - Privacy Policy
    - Cookie Policy (Web)
    - Acceptable Use Policy
    - Copyright & DMCA Takedown Policy
    - Data Deletion Request Instructions
  - Prominent attorney review disclaimer banner and marked `TODO` tags for company legal review.
- **Phase 8 (Accessibility & Localization):**
  - Full localization support via `AppLocalizations` for English (`en`), Yoruba (`yo`), Hausa (`ha`), Igbo (`ig`), and French (`fr`).
  - Specular glassmorphism styling with high-contrast borders and readable typography.
- **Phase 9 (Tests & Quality):**
  - Added comprehensive test suite in `test/unit_and_features_test.dart` and `test/conversion_and_ui_test.dart` verifying all models, services, providers, validation, and localization.
