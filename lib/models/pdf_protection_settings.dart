class PdfProtectionSettings {
  final bool enabled;
  final String ownerPassword;
  final String userPassword;
  final bool allowPrinting;
  final bool allowCopying;

  const PdfProtectionSettings({
    this.enabled = false,
    this.ownerPassword = '',
    this.userPassword = '',
    this.allowPrinting = true,
    this.allowCopying = true,
  });

  PdfProtectionSettings copyWith({
    bool? enabled,
    String? ownerPassword,
    String? userPassword,
    bool? allowPrinting,
    bool? allowCopying,
  }) {
    return PdfProtectionSettings(
      enabled: enabled ?? this.enabled,
      ownerPassword: ownerPassword ?? this.ownerPassword,
      userPassword: userPassword ?? this.userPassword,
      allowPrinting: allowPrinting ?? this.allowPrinting,
      allowCopying: allowCopying ?? this.allowCopying,
    );
  }

  static const disabled = PdfProtectionSettings(enabled: false);
}
