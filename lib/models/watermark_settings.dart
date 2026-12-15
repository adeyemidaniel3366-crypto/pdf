
enum WatermarkPosition { center, topLeft, topRight, bottomLeft, bottomRight, diagonal }

class WatermarkSettings {
  final bool enabled;
  final String text;
  final WatermarkPosition position;
  final double opacity;
  final double fontSize;

  const WatermarkSettings({
    this.enabled = false,
    this.text = 'AeroConvert',
    this.position = WatermarkPosition.bottomRight,
    this.opacity = 0.3,
    this.fontSize = 24,
  });

  WatermarkSettings copyWith({
    bool? enabled,
    String? text,
    WatermarkPosition? position,
    double? opacity,
    double? fontSize,
  }) {
    return WatermarkSettings(
      enabled: enabled ?? this.enabled,
      text: text ?? this.text,
      position: position ?? this.position,
      opacity: opacity ?? this.opacity,
      fontSize: fontSize ?? this.fontSize,
    );
  }

  static const disabled = WatermarkSettings(enabled: false);
}
