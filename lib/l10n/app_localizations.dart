import 'package:flutter/material.dart';

/// AeroConvert Localization System
/// Supports English (en), Yorùbá (yo), Hausa (ha), Igbo (ig), and Français (fr).
class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations(const Locale('en'));
  }

  static const _supportedLocales = [
    Locale('en'),
    Locale('yo'),
    Locale('ha'),
    Locale('ig'),
    Locale('fr'),
  ];

  static List<Locale> get supportedLocales => _supportedLocales;

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static final Map<String, Map<String, String>> _localizedValues = {
    'en': {
      'app_title': 'AeroConvert',
      'tagline': 'Document Conversion Suite',
      'hero_title': 'Convert Any Document,\nInstantly.',
      'hero_subtitle':
          'Pick a conversion tool, upload your file,\nand get your output in seconds.',
      'tab_home': 'Home',
      'tab_pdf_tools': 'PDF Tools',
      'tab_ocr': 'OCR & Scan',
      'tab_history': 'History',
      'tab_favorites': 'Favorites',
      'tab_settings': 'Settings',
      'tab_help': 'Help & Support',
      'tab_privacy': 'Privacy Center',
      'select_tool': 'Select Conversion Tool',
      'upload_files': 'Upload Your File(s)',
      'drop_files': 'Drop Files Here',
      'tap_to_select': 'Tap to Select File(s)',
      'accepted_formats': 'Accepted',
      'convert_now': 'Convert Now',
      'converting': 'Converting...',
      'conversion_complete': 'Conversion Complete! 🎉',
      'download_files': 'Download File(s)',
      'convert_another': 'Convert Another',
      'repeat_conversion': 'Repeat Conversion',
      'clear_history': 'Clear History',
      'delete': 'Delete',
      'cancel': 'Cancel',
      'save': 'Save',
      'apply': 'Apply',
      'retry': 'Retry',
      'search': 'Search',
      'appearance': 'Appearance',
      'theme_mode': 'Theme Mode',
      'dark_mode': 'Dark Mode',
      'dark_mode_sub': 'Toggle between pitch black and crisp white themes',
      'language': 'Language',
      'language_sub': 'Choose your preferred interface language',
      'defaults': 'Defaults',
      'default_watermark': 'Default Watermark',
      'default_compression': 'Default Compression',
      'default_ocr_language': 'Default OCR Language',
      'privacy_controls': 'Privacy & Local Data',
      'clear_cache': 'Clear Temporary Cache',
      'export_privacy_data': 'Export Privacy Data (JSON)',
      'consent_title': 'Welcome to AeroConvert',
      'consent_body':
          'By continuing, you agree to the AeroConvert Terms of Use and acknowledge the Privacy Policy. You confirm that you have the right to process the files you select. All processing happens locally on your device.',
      'consent_agree': 'I Agree & Continue',
      'permission_camera_title': 'Camera Access Needed',
      'permission_camera_msg':
          'AeroConvert needs camera access to capture documents directly for scanning and PDF conversion. No images are uploaded to any remote server.',
      'grant_permission': 'Grant Permission',
    },
    'yo': {
      'app_title': 'AeroConvert',
      'tagline': 'Ibi Iyipada Iwe-ipamọ',
      'hero_title': 'Yi Iwe eyikeyi pada,\nLẹsẹkẹsẹ.',
      'hero_subtitle':
          'Yan irinṣẹ, gbe faili rẹ si, ki o gba abajade rẹ laarin iṣẹju-aaya diẹ.',
      'tab_home': 'Ile',
      'tab_pdf_tools': 'Irinṣẹ PDF',
      'tab_ocr': 'OCR & Ayẹwo',
      'tab_history': 'Itan Iyipada',
      'tab_favorites': 'Ayanfẹ',
      'tab_settings': 'Eto',
      'tab_help': 'Iranlọwọ & Atilẹyin',
      'tab_privacy': 'Ile-iṣẹ Aṣiri',
      'select_tool': 'Yan Irinṣẹ Iyipada',
      'upload_files': 'Gbe Faili Rẹ Si',
      'drop_files': 'Ju Faili Si Ihin',
      'tap_to_select': 'Tẹ lati Yan Faili',
      'accepted_formats': 'Awọn ọna kika ti a gba',
      'convert_now': 'Yi Pada Bayi',
      'converting': 'N yi pada lọwọ...',
      'conversion_complete': 'Iyipada Ti Pari! 🎉',
      'download_files': 'Gba Faili Wọle',
      'convert_another': 'Tun Yi Omiiran Pada',
      'repeat_conversion': 'Tun Iyipada Ṣe',
      'clear_history': 'Pa Itan Rẹ',
      'delete': 'Pa Rẹ',
      'cancel': 'Fagilee',
      'save': 'Fipamọ',
      'apply': 'Lo Eto',
      'retry': 'Gbiyanju lẹẹkansi',
      'search': 'Wa',
      'appearance': 'Irisi',
      'theme_mode': 'Ipo Irisi',
      'dark_mode': 'Ipo Dudu',
      'dark_mode_sub': 'Yipada laarin ipo dudu ati funfun',
      'language': 'Ede',
      'language_sub': 'Yan ede ti o fẹ lo',
      'defaults': 'Awọn Eto Aifọwọyi',
      'default_watermark': 'Ami-Omi Aifọwọyi',
      'default_compression': 'Ihamọ Aifọwọyi',
      'default_ocr_language': 'Ede Aifọwọyi OCR',
      'privacy_controls': 'Iṣakoso Aṣiri & Data',
      'clear_cache': 'Pa Awọn Faili Igba Die Rẹ',
      'export_privacy_data': 'Gbe Data Aṣiri Jade (JSON)',
      'consent_title': 'Kaabo si AeroConvert',
      'consent_body':
          'Nipa titesiwaju, o gba si Awọn Ofin Lilo AeroConvert ati Eto Aṣiri wa. O jẹrisi pe o ni ẹtọ lati ṣe ilana awọn faili ti o yan. Gbogbo ilana n ṣẹlẹ lori ẹrọ rẹ.',
      'consent_agree': 'Mo Gba & Tẹsiwaju',
      'permission_camera_title': 'Wiwo Kamẹra Nilo',
      'permission_camera_msg':
          'AeroConvert nilo kamẹra lati ya aworan iwe fun ayẹwo ati iyipada PDF. Ko si aworan ti a gbe lọ si olupin ita.',
      'grant_permission': 'Fun ni Aṣẹ',
    },
    'ha': {
      'app_title': 'AeroConvert',
      'tagline': 'Gidan Canza Takardu',
      'hero_title': 'Canza Kowane Takarda,\nCikin Gaggawa.',
      'hero_subtitle':
          'Zabi kayan aiki, loda fayil dinka, kuma sami sakamako a cikin daƙiƙa kaɗan.',
      'tab_home': 'Gida',
      'tab_pdf_tools': 'Kayan PDF',
      'tab_ocr': 'OCR & Bincike',
      'tab_history': 'Tarihin Ayyuka',
      'tab_favorites': 'Wadanda Aka Fi So',
      'tab_settings': 'Saituna',
      'tab_help': 'Taimako',
      'tab_privacy': 'Cibiyar Tsaro',
      'select_tool': 'Zabi Kayan Canji',
      'upload_files': 'Loda Fayiloli',
      'drop_files': 'Ajiye Fayiloli a Nan',
      'tap_to_select': 'Danna don Zabi Fayil',
      'accepted_formats': 'Nau\'in da aka amince',
      'convert_now': 'Canza Yanzu',
      'converting': 'Ana Canzawa...',
      'conversion_complete': 'An Kammala Canji! 🎉',
      'download_files': 'Sauke Fayiloli',
      'convert_another': 'Canza Wani',
      'repeat_conversion': 'Maimaita Canji',
      'clear_history': 'Goge Tarihi',
      'delete': 'Goge',
      'cancel': 'Soke',
      'save': 'Ajiye',
      'apply': 'Aiwatar',
      'retry': 'Sake gwadawa',
      'search': 'Nema',
      'appearance': 'Kayan Gani',
      'theme_mode': 'Yanayin Gani',
      'dark_mode': 'Yanayin Duhu',
      'dark_mode_sub': 'Canza tsakanin yanayin baki da fari',
      'language': 'Harshe',
      'language_sub': 'Zabi yaren da kake so',
      'defaults': 'Tsoffin Saituna',
      'default_watermark': 'Tsohuwar Alama',
      'default_compression': 'Tsohon Rage Girma',
      'default_ocr_language': 'Tsohon Harshen OCR',
      'privacy_controls': 'Sirri & Sarrafa Bayanai',
      'clear_cache': 'Goge Fayilolin Wucin Gadi',
      'export_privacy_data': 'Fitarda Bayanan Sirri (JSON)',
      'consent_title': 'Barka da zuwa AeroConvert',
      'consent_body':
          'Ta ci gaba, kun yarda da Sharuɗɗan Amfani na AeroConvert da Tsarin Sirri. Kun tabbatar kuna da damar canza fayilolin da kuka zaba. Dukkan aiki yana gudana ne a kan na\'urarku.',
      'consent_agree': 'Na Yarda & Ci gaba',
      'permission_camera_title': 'Ana Neman Izinin Kamara',
      'permission_camera_msg':
          'AeroConvert yana buƙatar kyamara don ɗaukar takardu don bincike da canza PDF. Ba a loda hotuna zuwa wani sabar ba.',
      'grant_permission': 'Ba da Izini',
    },
    'ig': {
      'app_title': 'AeroConvert',
      'tagline': 'Ụlọ Ọrụ Mgbanwe Akwụkwọ',
      'hero_title': 'Gbanwee Akwụkwọ Ọ Bụla,\nNgwa Ngwa.',
      'hero_subtitle':
          'Họrọ ngwá ọrụ, bulite faịlụ gị, nweta nsonaazụ gị n\'ime sekọnd ole na ole.',
      'tab_home': 'Ụlọ',
      'tab_pdf_tools': 'Ngwá Ọrụ PDF',
      'tab_ocr': 'OCR & Nyocha',
      'tab_history': 'Akụkọ Mgbanwe',
      'tab_favorites': 'Ndị Kacha Mmasị',
      'tab_settings': 'Ntọala',
      'tab_help': 'Enyemaka & Nkwado',
      'tab_privacy': 'Ebe Nzuzo',
      'select_tool': 'Họrọ Ngwá Ọrụ Mgbanwe',
      'upload_files': 'Bulite Faịlụ Gị',
      'drop_files': 'Tụba Faịlụ Ebe A',
      'tap_to_select': 'Pịa ka Ịhọrọ Faịlụ',
      'accepted_formats': 'Ụdị a Nabatara',
      'convert_now': 'Gbanwee Ugbu a',
      'converting': 'Na-agbanwe...',
      'conversion_complete': 'Mgbanwe Emechala! 🎉',
      'download_files': 'Budata Faịlụ',
      'convert_another': 'Gbanwee Ọzọ',
      'repeat_conversion': 'Megharia Mgbanwe',
      'clear_history': 'Hichapụ Akụkọ',
      'delete': 'Hichapụ',
      'cancel': 'Kagbuo',
      'save': 'Chekwaa',
      'apply': 'Tinye n\'Ọrụ',
      'retry': 'Nwaa Ọzọ',
      'search': 'Chọọ',
      'appearance': 'Ọdịdị',
      'theme_mode': 'Ụdị Ọdịdị',
      'dark_mode': 'Ụdị Ọchịchịrị',
      'dark_mode_sub': 'Gbanwee n\'etiti oji na ọcha',
      'language': 'Asụsụ',
      'language_sub': 'Họrọ asụsụ kachasị amasị gị',
      'defaults': 'Ntọala Ndabere',
      'default_watermark': 'Akara Ndabere',
      'default_compression': 'Mbelata Ndabere',
      'default_ocr_language': 'Asụsụ OCR Ndabere',
      'privacy_controls': 'Njikwa Nzuzo & Data',
      'clear_cache': 'Hichapụ Faịlụ Nwa Oge',
      'export_privacy_data': 'Wepụta Data Nzuzo (JSON)',
      'consent_title': 'Nnọọ na AeroConvert',
      'consent_body':
          'Site n\'ịga n\'ihu, ị kwenyere na Usoro Ojiji na Iwu Nzuzo AeroConvert. Ị na-akwado na ị nwere ikike ịhazi faịlụ ndị ị họọrọ. Nhazi niile na-ewere ọnọdụ na ngwaọrụ gị.',
      'consent_agree': 'Ekwetara M & Gaa n\'Ihu',
      'permission_camera_title': 'Achọrọ Ikike Igwefoto',
      'permission_camera_msg':
          'AeroConvert chọrọ igwefoto iji see foto akwụkwọ maka nyocha na mgbanwe PDF. Ọ dịghị foto a na-ebuga na sava ọ bụla.',
      'grant_permission': 'Nye Ikike',
    },
    'fr': {
      'app_title': 'AeroConvert',
      'tagline': 'Suite de Conversion de Documents',
      'hero_title': 'Convertissez Tout Document,\nInstantanément.',
      'hero_subtitle':
          'Choisissez un outil, importez votre fichier et obtenez votre résultat en quelques secondes.',
      'tab_home': 'Accueil',
      'tab_pdf_tools': 'Outils PDF',
      'tab_ocr': 'OCR & Numérisation',
      'tab_history': 'Historique',
      'tab_favorites': 'Favoris',
      'tab_settings': 'Paramètres',
      'tab_help': 'Aide & Support',
      'tab_privacy': 'Centre de Confidentialité',
      'select_tool': 'Sélectionnez un Outil',
      'upload_files': 'Importez Vos Fichiers',
      'drop_files': 'Déposez Vos Fichiers Ici',
      'tap_to_select': 'Touchez pour Sélectionner',
      'accepted_formats': 'Formats Acceptés',
      'convert_now': 'Convertir Maintenant',
      'converting': 'Conversion en cours...',
      'conversion_complete': 'Conversion Terminée ! 🎉',
      'download_files': 'Télécharger les Fichiers',
      'convert_another': 'Convertir un Autre',
      'repeat_conversion': 'Répéter la Conversion',
      'clear_history': 'Effacer l\'Historique',
      'delete': 'Supprimer',
      'cancel': 'Annuler',
      'save': 'Enregistrer',
      'apply': 'Appliquer',
      'retry': 'Réessayer',
      'search': 'Rechercher',
      'appearance': 'Apparence',
      'theme_mode': 'Mode Thème',
      'dark_mode': 'Mode Sombre',
      'dark_mode_sub': 'Basculer entre le noir profond et le blanc pur',
      'language': 'Langue',
      'language_sub': 'Choisissez votre langue d\'interface préférée',
      'defaults': 'Valeurs par Défaut',
      'default_watermark': 'Filigrane par Défaut',
      'default_compression': 'Compression par Défaut',
      'default_ocr_language': 'Langue OCR par Défaut',
      'privacy_controls': 'Confidentialité & Données Locales',
      'clear_cache': 'Vider le Cache Temporaire',
      'export_privacy_data': 'Exporter les Données (JSON)',
      'consent_title': 'Bienvenue sur AeroConvert',
      'consent_body':
          'En continuant, vous acceptez les Conditions d\'Utilisation d\'AeroConvert et reconnaissez la Politique de Confidentialité. Vous confirmez avoir le droit de traiter les fichiers sélectionnés. Tout traitement s\'effectue localement sur votre appareil.',
      'consent_agree': 'J\'Accepte & Continuer',
      'permission_camera_title': 'Accès à la Caméra Requis',
      'permission_camera_msg':
          'AeroConvert a besoin d\'accéder à votre caméra pour numériser des documents directement. Aucune image n\'est envoyée à des serveurs distants.',
      'grant_permission': 'Accorder l\'Autorisation',
    },
  };

  static const Map<String, String> supportedLanguages = {
    'en': 'English',
    'yo': 'Yorùbá',
    'ha': 'Hausa',
    'ig': 'Igbo',
    'fr': 'Français',
  };

  String translate(String key) {
    // Check aliases
    final aliasMap = {
      'nav_home': 'tab_home',
      'nav_pdf_tools': 'tab_pdf_tools',
      'nav_ocr_scan': 'tab_ocr',
      'nav_recent_conversions': 'tab_history',
      'nav_favorites': 'tab_favorites',
      'nav_settings': 'tab_settings',
      'nav_help_support': 'tab_help',
      'nav_privacy_center': 'tab_privacy',
      'first_use_consent_title': 'consent_title',
      'first_use_consent_message': 'consent_body',
      'agree_and_continue': 'consent_agree',
      'terms_of_use': 'terms_of_use',
      'privacy_policy': 'privacy_policy',
      'cookie_policy': 'cookie_policy',
      'acceptable_use': 'acceptable_use',
      'copyright_policy': 'copyright_policy',
      'data_deletion_instructions': 'data_deletion_instructions',
      'no_history_yet': 'no_history',
      'no_favorites_yet': 'no_favorites',
      'default_compression': 'default_compression',
      'download_file': 'download_files',
      'continue_btn': 'apply',
      'camera_permission_title': 'permission_camera_title',
      'camera_permission_desc': 'permission_camera_msg',
      'photos_permission_title': 'upload_files',
      'photos_permission_desc': 'tap_to_select',
      'storage_permission_title': 'upload_files',
      'storage_permission_desc': 'tap_to_select',
      'delete_record': 'delete',
    };

    final actualKey = aliasMap[key] ?? key;
    return get(actualKey);
  }

  String get(String key) {
    final lang = locale.languageCode;
    return _localizedValues[lang]?[key] ??
        _localizedValues['en']?[key] ??
        key;
  }

  // Common quick getters
  String get appTitle => get('app_title');
  String get tagline => get('tagline');
  String get heroTitle => get('hero_title');
  String get heroSubtitle => get('hero_subtitle');
  String get tabHome => get('tab_home');
  String get tabPdfTools => get('tab_pdf_tools');
  String get tabOcr => get('tab_ocr');
  String get tabHistory => get('tab_history');
  String get tabFavorites => get('tab_favorites');
  String get tabSettings => get('tab_settings');
  String get tabHelp => get('tab_help');
  String get tabPrivacy => get('tab_privacy');
  String get selectTool => get('select_tool');
  String get uploadFiles => get('upload_files');
  String get dropFiles => get('drop_files');
  String get tapToSelect => get('tap_to_select');
  String get acceptedFormats => get('accepted_formats');
  String get convertNow => get('convert_now');
  String get converting => get('converting');
  String get conversionComplete => get('conversion_complete');
  String get downloadFiles => get('download_files');
  String get convertAnother => get('convert_another');
  String get repeatConversion => get('repeat_conversion');
  String get clearHistory => get('clear_history');
  String get delete => get('delete');
  String get cancel => get('cancel');
  String get save => get('save');
  String get apply => get('apply');
  String get retry => get('retry');
  String get search => get('search');
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return ['en', 'yo', 'ha', 'ig', 'fr'].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => true;
}
