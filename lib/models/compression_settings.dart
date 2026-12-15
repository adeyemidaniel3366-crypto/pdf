class CompressionSettings {
  final bool enabled;
  final int targetKilobytes;

  const CompressionSettings({
    required this.enabled,
    required this.targetKilobytes,
  });

  int get targetBytes => targetKilobytes * 1024;

  double get targetMegabytes => targetKilobytes / 1024;

  CompressionSettings copyWith({
    bool? enabled,
    int? targetKilobytes,
  }) {
    return CompressionSettings(
      enabled: enabled ?? this.enabled,
      targetKilobytes: targetKilobytes ?? this.targetKilobytes,
    );
  }

  static const disabled = CompressionSettings(
    enabled: false,
    targetKilobytes: 2048,
  );
}
