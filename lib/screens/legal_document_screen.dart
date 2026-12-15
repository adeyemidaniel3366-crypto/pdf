import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_localizations.dart';

enum LegalDocType {
  termsOfUse,
  privacyPolicy,
  cookiePolicy,
  acceptableUse,
  copyrightTakedown,
  dataDeletion,
}

class LegalDocumentScreen extends StatelessWidget {
  final LegalDocType docType;

  const LegalDocumentScreen({
    super.key,
    required this.docType,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final loc = AppLocalizations.of(context);

    String title;
    String content;

    switch (docType) {
      case LegalDocType.termsOfUse:
        title = loc.translate('terms_of_use');
        content = _getTermsOfUse();
        break;
      case LegalDocType.privacyPolicy:
        title = loc.translate('privacy_policy');
        content = _getPrivacyPolicy();
        break;
      case LegalDocType.cookiePolicy:
        title = loc.translate('cookie_policy');
        content = _getCookiePolicy();
        break;
      case LegalDocType.acceptableUse:
        title = loc.translate('acceptable_use');
        content = _getAcceptableUsePolicy();
        break;
      case LegalDocType.copyrightTakedown:
        title = loc.translate('copyright_policy');
        content = _getCopyrightPolicy();
        break;
      case LegalDocType.dataDeletion:
        title = loc.translate('data_deletion_instructions');
        content = _getDataDeletionInstructions();
        break;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Copy text',
            icon: const Icon(Icons.copy_rounded),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: content));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${loc.translate('app_title')}: Text copied to clipboard'),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Legal disclaimer warning banner
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: isDark ? 0.15 : 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.amber.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.gavel_rounded, color: Colors.amber, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'LEGAL NOTICE: This document contains template legal language with placeholders marked with TODO comments. It is provided for informational architecture and requires review by a qualified legal professional before commercial publication.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: isDark ? Colors.amber[200] : Colors.amber[900],
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                SelectableText(
                  content,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    height: 1.7,
                    color: isDark ? Colors.white.withValues(alpha: 0.88) : Colors.black87,
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _getTermsOfUse() {
    return '''AEROCONVERT TERMS OF USE
Effective Date: September 2026
Last Updated: September 2026

1. SERVICE DESCRIPTION
AeroConvert ("the Application", "we", "us", or "our") provides client-side document and media processing utilities, including PDF manipulation, format conversions, Optical Character Recognition (OCR), compression, and document viewing.

2. USER ELIGIBILITY AND MINIMUM AGE
By accessing or using AeroConvert, you represent and warrant that you are at least 13 years of age (or the minimum legal age in your jurisdiction) and possess the legal capacity to agree to these Terms.

3. USER RESPONSIBILITY FOR PROCESSED DOCUMENTS
You retain full ownership of all documents, images, and files you select for processing in AeroConvert. You are solely responsible for ensuring that you have the right, title, license, and authority to process, convert, modify, and store all submitted content.

4. COPYRIGHT AND AUTHORIZATION REQUIREMENTS
You agree not to use AeroConvert to infringe, misappropriate, or violate any third-party intellectual property rights, trademarks, trade secrets, or copyrights.

5. PROHIBITED USES
You agree not to use AeroConvert to:
- Process, generate, or distribute unlawful, harmful, defamatory, or abusive material.
- Attempt to decompile, reverse engineer, or disassemble the application software.
- Automate abusive batch operations intended to compromise application stability.
- Bypass any security, encryption, or access controls implemented within the application.

6. FILE SIZE AND FORMAT LIMITS
AeroConvert enforces client-side file format and size boundaries to maintain device performance:
- Maximum recommended individual file size: 100 MB.
- Supported input formats are detailed within the Help & Support section.

7. CONVERSION ACCURACY DISCLAIMER
While AeroConvert utilizes industry-standard libraries (including Syncfusion, PDF rendering engines, and Google ML Kit OCR), we do NOT guarantee 100% accuracy in layout preservation, text extraction, font rendering, or compression fidelity. Always review exported output before critical use.

8. BACKUP RESPONSIBILITY
AeroConvert operates as a client-side processing utility. It does not provide automated permanent cloud backup. You are exclusively responsible for maintaining independent backup copies of all original documents.

9. TEMPORARY FILE HANDLING
AeroConvert creates temporary cache files during conversion and PDF assembly in your device's application sandbox. Users may clear temporary files at any time via Settings > Clear Temporary Files.

10. INTELLECTUAL PROPERTY OWNERSHIP
The AeroConvert software, branding, icons, user interface design, logos, and code are the exclusive property of AeroConvert and its licensors.

11. THIRD-PARTY SERVICES AND LIBRARIES
AeroConvert utilizes open-source and commercial libraries. Third-party components are governed by their respective licenses.

12. WARRANTY DISCLAIMER
AEROCONVERT IS PROVIDED "AS IS" AND "AS AVAILABLE" WITHOUT WARRANTIES OF ANY KIND, EITHER EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE, AND NON-INFRINGEMENT.

13. LIMITATION OF LIABILITY
TO THE MAXIMUM EXTENT PERMITTED BY APPLICABLE LAW, AEROCONVERT SHALL NOT BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, CONSEQUENTIAL, OR PUNITIVE DAMAGES ARISING FROM YOUR USE OR INABILITY TO USE THE SERVICE.

14. CHANGES TO THE TERMS
We reserve the right to modify these Terms at any time. Continued use of the application constitutes acceptance of modified terms.

15. GOVERNING LAW
These Terms shall be governed by the laws of [TODO: Insert Governing State/Country Jurisdiction, e.g., State of California / Federal Republic of Nigeria], without regard to conflict of law principles.

16. CONTACT INFORMATION
For legal inquiries, contact:
TODO: Insert Official Legal Email (e.g., legal@aeroconvert.app)
TODO: Insert Registered Company Name and Address
''';
  }

  static String _getPrivacyPolicy() {
    return '''AEROCONVERT PRIVACY POLICY
Effective Date: September 2026

1. COMPANY IDENTITY AND CONTACT DETAILS
AeroConvert ("we", "us", or "our") is dedicated to protecting user privacy.
Data Protection Officer Contact: [TODO: Insert DPO Email, e.g., privacy@aeroconvert.app]
Company Entity: [TODO: Insert Legal Entity Name, e.g., AeroConvert Software LLC]

2. DATA WE PROCESS
AeroConvert is built with a client-first, privacy-by-design architecture:
- Locally Processed Documents: Files and images you select are processed locally on your device memory and local sandboxed storage.
- File Metadata: Conversion history (filename, format, output size, date, status) is stored locally on your device using SharedPreferences.
- Document Contents: Document contents are NEVER uploaded to any remote server by default.

3. CAMERA AND DEVICE PERMISSIONS
- Camera Access: Requested solely when you initiate live document scanning or capture photo for conversion/OCR.
- Storage/Photo Library Access: Requested to read selected input files and write exported output documents.
Permissions can be revoked at any time via system settings.

4. OCR AND TEXT EXTRACTION
On supported mobile devices (Android/iOS), Optical Character Recognition is executed on-device using ML Kit vision libraries. On desktop/web, text extraction uses local parsing engines without external transmission.

5. ANALYTICS AND CRASH REPORTING
AeroConvert does not transmit unanonymized personal tracking or document content. [TODO: Insert details if Crashlytics or Sentry telemetry is integrated].

6. DATA RETENTION AND DELETION
- Conversion History: Retained locally on your device until you choose to delete single items or select "Clear Conversion History".
- Temporary Cache: Exported files remain in local app storage until manually cleared or managed by your OS.

7. SECURITY SAFEGUARDS
All PDF password protection features apply standard 128-bit / 256-bit AES encryption locally before file generation.

8. USER PRIVACY RIGHTS
Depending on your jurisdiction (e.g., GDPR, CCPA, NDPR), you have the right to:
- Access your local data history (available via Privacy Center > Export Privacy Data).
- Request complete deletion of all application data (available via Privacy Center > Reset Application Data).
- Withdraw consent at any time.

9. INTERNATIONAL DATA TRANSFERS
Because document processing occurs locally on your device, your document files are not transferred across international borders.

10. COMPLAINT AND CONTACT PROCEDURE
For privacy questions or data inquiries, reach our team at:
[TODO: Insert Privacy Contact Email, e.g., privacy@aeroconvert.app]
''';
  }

  static String _getCookiePolicy() {
    return '''AEROCONVERT COOKIE AND LOCAL STORAGE POLICY (WEB)
Effective Date: September 2026

1. SCOPE
This policy applies to users accessing AeroConvert through web browsers.

2. LOCAL STORAGE AND SESSION STORAGE
AeroConvert Web utilizes browser LocalStorage and IndexedDB strictly for essential functional operations:
- Saving user interface preferences (Dark/Light mode, selected language).
- Preserving local conversion history metadata.
- Managing client-side PDF rendering worker caches.

3. TRACKING COOKIES
AeroConvert does not use third-party advertising cookies or cross-site tracking beacons.

4. CONTROLLING STORAGE
You can inspect, manage, and clear stored browser data at any time through your web browser developer tools or settings under "Clear Browsing Data".
''';
  }

  static String _getAcceptableUsePolicy() {
    return '''AEROCONVERT ACCEPTABLE USE POLICY
Effective Date: September 2026

Users of AeroConvert must adhere to ethical, lawful, and constructive use practices.

1. PROHIBITED CONTENT AND ACTIVITIES
You agree NOT to process or distribute documents containing:
- Malware, trojans, ransomware, or malicious embedded scripts.
- Unlawful copyright infringements or unauthorized trade secret leaks.
- Child sexual abuse material or violent extremist content.
- Fraudulent identity papers or forged financial instruments.

2. SYSTEM INTEGRITY
You agree not to attempt denial-of-service, automated flood requests, or tampering with client application binaries.

3. ENFORCEMENT
Violations of this policy may result in feature restriction or reporting to competent legal authorities where mandated by law.
''';
  }

  static String _getCopyrightPolicy() {
    return '''AEROCONVERT COPYRIGHT AND TAKEDOWN POLICY (DMCA NOTICE)
Effective Date: September 2026

AeroConvert respects intellectual property rights. Because AeroConvert operates on client devices and does not host public document repositories, documents processed by users are private and stored locally.

1. NOTIFYING COPYRIGHT CLAIMS
If you believe that any software asset, template, or documentation provided within AeroConvert infringes your copyright, submit a notification with:
- Identification of the copyrighted work claimed to have been infringed.
- Identification of the material within AeroConvert that is claimed to be infringing.
- Your contact information (name, address, telephone number, email).
- A statement that you have a good faith belief that use of the material is not authorized.

2. DESIGNATED COPYRIGHT AGENT
Send notices to:
[TODO: Insert DMCA Agent Name, e.g., Copyright Agent, AeroConvert LLC]
[TODO: Insert DMCA Agent Email, e.g., copyright@aeroconvert.app]
[TODO: Insert Physical Mailing Address]
''';
  }

  static String _getDataDeletionInstructions() {
    return '''AEROCONVERT DATA DELETION INSTRUCTIONS
Effective Date: September 2026

AeroConvert gives you complete control over your local data:

1. HOW TO DELETE CONVERSION HISTORY
- Navigate to the "Recent Conversions" tab or "Privacy Center".
- Tap "Clear All History" to immediately delete all conversion logs from device storage.
- Individual records can also be deleted by swiping or tapping the delete icon next to each record.

2. HOW TO DELETE TEMPORARY CACHE AND EXPORTED FILES
- Go to "Privacy Center" or "Settings".
- Tap "Clear Temporary Files" to purge sandboxed rendering caches.

3. COMPLETE APP RESET
- In "Privacy Center", tap "Reset All Data & Settings". This removes all preferences, cached history, and stored configurations.
- Uninstalling the application from your device completely purges all local data.

4. ACCOUNT DELETION (FUTURE CLOUD SERVICES)
- AeroConvert currently operates without mandatory user accounts. If cloud storage or account synchronization is introduced in future updates, account deletion requests can be initiated directly via the account settings panel or by emailing [TODO: Insert account-deletion email].
''';
  }
}
