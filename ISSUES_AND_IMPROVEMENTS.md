# AeroConvert - Issues & Improvements Tracker

This document catalogs known issues, bugs, and potential improvements for the AeroConvert Flutter application.

---

## 🐛 Critical Bugs

### 1. **OCR Service - Hardcoded API Key**
**File:** `lib/services/ocr_service_native.dart`, `lib/services/ocr_service_web.dart`
- Uses hardcoded API key `'helloworld'` for OCR.space API
- This is a demo key with severe rate limits (500 requests/day)
- **Fix:** Move to environment variable or secure config; implement proper API key management

### 2. **Camera Service - Missing Error Handling**
**File:** `lib/services/camera_service.dart`
- `scanDocument()` catches exceptions but returns `null` silently
- No user-facing error message when document scanner fails
- **Fix:** Propagate errors to UI with meaningful messages

### 3. **Conversion Service - Memory Leaks**
**File:** `lib/services/conversion_service.dart`
- Large PDF operations load entire files into memory as `Uint8List`
- No streaming/chunked processing for large files
- **Fix:** Implement streaming for large PDF operations; add memory pressure handling

### 4. **SettingsProvider - Race Condition on Init**
**File:** `lib/providers/settings_provider.dart`
- `_initialization` future not awaited before first access in some code paths
- `requestInitialSafAccess()` called before `_initialization` completes
- **Fix:** Ensure all public getters await `_initialization` or use `FutureBuilder` in UI

### 5. **HistoryProvider - Data Loss Risk**
**File:** `lib/providers/history_provider.dart`
- `_save()` called after every `addRecordItem()` - excessive I/O
- No transaction/batch support for bulk operations
- **Fix:** Debounce saves; implement batch operations

---

## ⚠️ High Priority Issues

### 6. **Web Platform - OCR Completely Unavailable**
**File:** `lib/models/convert_tool.dart` (line 70-80)
- OCR tool marked `isAvailable: false` on web with note
- No fallback to client-side OCR (Tesseract.js) or server-side
- **Fix:** Implement Tesseract.js WASM for web OCR

### 7. **Web Platform - Camera/Scanner Unavailable**
**File:** `lib/screens/camera_screen_stub.dart`, `lib/services/camera_service_stub.dart`
- Camera screen shows "Not available on this platform"
- No web fallback using `navigator.mediaDevices.getUserMedia()`
- **Fix:** Implement web camera capture using HTML5 MediaDevices API

### 8. **PDF Manipulation - Sync Operations Block UI**
**File:** `lib/services/pdf_manipulation.dart`
- All Syncfusion operations use `saveSync()` on main isolate
- Large PDFs freeze UI for seconds
- **Fix:** Move to compute isolate using `compute()` or `Isolate.run()`

### 9. **No Input Validation on PDF Tools**
**File:** `lib/screens/pdf_tools_screen.dart`
- Page ranges, rotation angles, passwords accepted without validation
- Invalid ranges cause cryptic Syncfusion errors
- **Fix:** Add client-side validation with user-friendly messages

### 10. **Share Intent Provider - No Persistence**
**File:** `lib/providers/share_intent_provider.dart`
- Shared files lost on app restart
- No handling of multiple pending share intents
- **Fix:** Persist to SharedPreferences; implement queue

---

## 🔧 Medium Priority Improvements

### 11. **Missing Unit Tests**
**File:** `test/conversion_and_ui_test.dart`
- Only 4 test groups covering basic models
- No integration tests for conversion flows
- No widget tests for screens
- **Fix:** Add comprehensive test coverage (target >80%)

### 12. **No Error Boundary / Crash Reporting**
- Uncaught exceptions crash app silently
- No Sentry, Firebase Crashlytics, or similar integration
- **Fix:** Add error boundary widget; integrate crash reporting

### 13. **Localization Incomplete**
**File:** `lib/l10n/app_localizations.dart`
- Legal document content hardcoded in English only
- Many UI strings missing from translation maps
- **Fix:** Extract all strings to localization; add missing translations

### 14. **Accessibility Gaps**
- Missing semantic labels on icon buttons
- No screen reader announcements for conversion progress
- Color contrast issues in dark mode (some text on colored backgrounds)
- **Fix:** Add `Semantics` widgets; test with TalkBack/VoiceOver

### 15. **Performance - Large File Handling**
- No progress indication for file picking large files
- `withData: true` loads entire file into memory
- **Fix:** Use streaming file access; add progress indicators

### 16. **Settings - No Import/Export UI**
- `exportSettingsJson()` and `exportHistoryJson()` exist but no UI
- Users cannot backup/restore preferences
- **Fix:** Add import/export buttons in Settings screen

### 17. **PDF Tools - Missing Operations**
- No "Compress PDF" in PDF Tools screen (only in Home)
- No "Convert to PDF/A" for archival
- No digital signature support
- **Fix:** Add missing PDF operations

### 18. **Image to PDF - No Reordering**
**File:** `lib/screens/home_screen.dart`
- Multi-image selection doesn't allow reordering before conversion
- **Fix:** Add drag-to-reorder in file preview

---

## 🎨 UI/UX Improvements

### 19. **Inconsistent Design Language**
- Mix of Material 3 and custom glassmorphism cards
- Some screens use `GlassCard`, others use standard `Card`
- **Fix:** Standardize on single design system

### 20. **No Onboarding Flow**
- First launch shows consent dialog but no feature tour
- Users unaware of PDF Tools, OCR, Favorites tabs
- **Fix:** Add onboarding carousel/coach marks

### 21. **Conversion Progress - Poor UX**
- Indeterminate progress for most operations
- No cancellation support mid-conversion
- **Fix:** Add determinate progress; implement cancellation tokens

### 22. **Empty States Need Polish**
- History, Favorites, Recent screens show basic text
- No illustrations or actionable CTAs
- **Fix:** Design engaging empty states with primary actions

### 23. **No Dark Mode System Sync**
- App has manual dark mode toggle only
- Doesn't respect system theme on Android/iOS
- **Fix:** Add "System" theme option; listen to `MediaQuery.platformBrightness`

---

## 🏗️ Architecture & Code Quality

### 24. **Tight Coupling - Services in UI**
- `ConversionService` instantiated directly in screens
- `PdfManipulationService` created in `PdfToolsScreen`
- **Fix:** Use dependency injection (get_it, provider, or riverpod)

### 25. **Business Logic in Widgets**
- `HomeScreen` has 500+ lines with conversion logic
- `PdfToolsScreen` has 800+ lines with form handling
- **Fix:** Extract to ViewModels/BLoCs; use `ChangeNotifier` or `Riverpod`

### 26. **No Repository Pattern**
- `SharedPreferences` accessed directly in providers
- File system access scattered across services
- **Fix:** Implement Repository layer for data persistence

### 27. **Platform Channels - Inconsistent**
- Camera uses `camera` plugin + custom service
- Document scanner uses `cunning_document_scanner`
- File picker uses `file_picker`
- **Fix:** Standardize platform interface abstractions

### 28. **Code Generation Missing**
- `ConversionRecord.fromJson` uses manual parsing
- No `json_serializable` / `freezed` for models
- **Fix:** Add code generation for serialization

### 29. **Linting - Incomplete**
**File:** `analysis_options.yaml`
- Only basic `flutter_lints` enabled
- No `prefer_const_constructors`, `avoid_print`, etc.
- **Fix:** Enable stricter lint rules; fix existing violations

---

## 🔒 Security & Privacy

### 30. **No Certificate Pinning**
- HTTP requests to OCR.space use standard TLS only
- Vulnerable to MITM on compromised networks
- **Fix:** Implement certificate pinning for API calls

### 31. **Temporary Files Not Securely Deleted**
**File:** `lib/services/conversion_service.dart`
- `clearTempCache()` uses standard `delete()`
- Files recoverable with forensic tools
- **Fix:** Use secure deletion (overwrite) on sensitive platforms

### 32. **Passwords in Memory**
- PDF protection passwords held in `TextEditingController`
- No secure memory handling
- **Fix:** Clear controllers immediately after use; consider `SecureStorage`

### 33. **No Biometric Lock for Sensitive Operations**
- Password-protected PDFs accessible without auth
- **Fix:** Add biometric prompt for opening protected PDFs

---

## 📱 Platform-Specific

### 34. **Android - No Adaptive Icon Properly Configured**
- `flutter_launcher_icons.yaml` has adaptive config but foreground not centered
- **Fix:** Verify adaptive icon safe zone (66% center); test on Android 13+

### 35. **iOS - Missing Privacy Manifest**
- No `PrivacyInfo.xcprivacy` for iOS 17+ App Store requirements
- Camera, Photo Library usage descriptions in `Info.plist` only
- **Fix:** Add Privacy Manifest; declare required reasons API

### 36. **Windows/macOS/Linux - No Native Menus**
- Desktop builds use Material menus only
- No native menu bar integration
- **Fix:** Add `bitsdojo_window` or native menu support

### 37. **Web - No PWA Support**
- No `manifest.json`, service worker, or offline support
- **Fix:** Add PWA configuration; enable installability

---

## 📦 Dependencies & Maintenance

### 38. **Outdated Dependencies**
**File:** `pubspec.yaml`
- `syncfusion_flutter_pdf: ^33.1.45` (current: 33.x)
- `google_mlkit_text_recognition: ^0.14.0` (current: 0.15+)
- `camera: ^0.12.0+1` (current: 0.13+)
- **Fix:** Regular dependency updates; automate with Dependabot

### 39. **Unused Dependencies**
- `xml: ^6.6.1` - not imported anywhere
- `archive: ^4.0.9` - used only in conversion_service
- **Fix:** Audit and remove unused deps

### 40. **No Dependency License Audit**
- Syncfusion requires commercial license for production
- ML Kit, camera plugins have separate licenses
- **Fix:** Document all licenses; verify compliance

---

## 🧪 Testing & CI/CD

### 41. **No CI Pipeline**
- No GitHub Actions / GitLab CI / Bitrise config
- **Fix:** Add CI for analyze, test, build (Android, iOS, Web)

### 42. **No Golden Tests**
- Visual regression testing absent
- **Fix:** Add golden file tests for key screens

### 43. **No Integration Tests**
- `integration_test/` directory missing
- **Fix:** Add integration tests for critical user flows

---

## 📚 Documentation

### 44. **No API Documentation**
- Public classes/methods lack dartdoc comments
- **Fix:** Add `///` documentation; generate with `dart doc`

### 45. **No Architecture Decision Records (ADRs)**
- Key decisions (Syncfusion, ML Kit, Provider) undocumented
- **Fix:** Create `docs/adr/` with decision records

### 46. **README.md Outdated**
- Current README is generic Flutter template
- **Fix:** Write project-specific README with setup, architecture, contributing

---

## 🎯 Quick Wins (Low Effort, High Impact)

| # | Task | Est. Effort |
|---|------|-------------|
| 1 | Add "System" theme option | 30 min |
| 2 | Fix OCR API key to env var | 15 min |
| 3 | Add input validation to PDF Tools | 1 hr |
| 4 | Enable stricter lints | 30 min |
| 5 | Add import/export settings UI | 2 hr |
| 6 | Fix adaptive icon safe zone | 30 min |
| 7 | Add semantic labels to icon buttons | 1 hr |
| 8 | Add PWA manifest for web | 30 min |
| 9 | Document Syncfusion license requirement | 15 min |
| 10 | Add `json_serializable` to models | 1 hr |

---

## 📋 Suggested Priority Order

### Sprint 1 (Stability)
1. Fix OCR API key security issue (#1)
2. Move PDF operations to background isolate (#8)
3. Add input validation (#9)
4. Fix SettingsProvider race condition (#4)

### Sprint 2 (Platform Parity)
5. Implement web camera fallback (#7)
6. Implement web OCR with Tesseract.js (#6)
7. Add iOS Privacy Manifest (#35)
8. Fix Android adaptive icon (#34)

### Sprint 3 (Architecture)
9. Extract ViewModels from screens (#25)
10. Add Repository pattern (#26)
11. Add code generation for models (#28)
12. Enable strict linting (#29)

### Sprint 4 (Quality)
13. Add comprehensive unit/widget tests (#11)
14. Add integration tests (#43)
15. Add crash reporting (#12)
16. Add CI pipeline (#41)

### Sprint 5 (Polish)
17. Complete localization (#13)
18. Accessibility audit (#14)
19. Onboarding flow (#20)
20. Engaging empty states (#22)

---

## 📝 Notes

- This list is based on code review as of December 2026
- Priorities may shift based on user feedback and business needs
- Some items may be invalidated by Flutter/framework updates
- Consider creating GitHub Issues for each item for tracking

---

*Generated by code analysis. Last updated: 2026-12-05*