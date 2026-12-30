import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morphie/utils/desktop_platform.dart';

const String kThemeModeKey = 'theme_mode';
const String kUseDynamicColorKey = 'use_dynamic_color';
const String kSeedColorKey = 'seed_color';
const String kUseAmoledKey = 'use_amoled';
const String kSoftLightBackgroundKey = 'soft_light_background';
const String kThemeStyleKey = 'theme_style';
const String kmorphieAccentKey = 'morphie_accent';
const String kmorphieAccentMovedToBlueKey = 'morphie_accent_moved_to_blue';
const String kUseSystemFontKey = 'use_system_font';
const String kCustomFontIdKey = 'custom_font_id';
const String kCustomFontNameKey = 'custom_font_name';
const String kLyricsTextScaleKey = 'lyrics_text_scale';

double normalizeLyricsTextScale(num? value) =>
    value != null && value.isFinite ? value.toDouble().clamp(0.8, 1.4) : 1.0;
const String kLyricsBlurKey = 'lyrics_blur';

/// How strongly morphie blurs the lyric lines around the current one: 0 turns
/// it off, 1 is the default.
double normalizeLyricsBlur(num? value) =>
    value != null && value.isFinite ? value.toDouble().clamp(0.0, 1.5) : 1.0;
const String kLyricsOffsetKey = 'lyrics_offset_ms';
const int kMaxLyricsOffsetMs = 2000;

/// How much later synced lyrics follow playback, in milliseconds, so they
/// match audio that reaches the ears late (such as over Bluetooth). Negative
/// values show them earlier.
int normalizeLyricsOffsetMs(num? value) => value != null && value.isFinite
    ? value.round().clamp(-kMaxLyricsOffsetMs, kMaxLyricsOffsetMs)
    : 0;
const String kmorphieGlassClarityKey = 'morphie_glass_clarity';
const String kmorphieGlassOutlinesKey = 'morphie_glass_outlines';
const String kmorphieFullLiquidGlassKey = 'morphie_full_liquid_glass';
const double kDefaultmorphieGlassClarity = 0.75;

double normalizemorphieGlassClarity(num? value) =>
    value != null && value.isFinite
    ? value.toDouble().clamp(0.0, 1.0)
    : kDefaultmorphieGlassClarity;

enum AppThemeStyle { material, morphie }

enum morphieAccent { red, orange, green, teal, blue, purple, pink }

morphieAccent morphieAccentFromString(String? value) =>
    morphieAccent.values.firstWhere(
      (accent) => accent.name == value,
      orElse: () => morphieAccent.blue,
    );

/// Style used until the person picks one: morphie on macOS, Material on
/// Windows, Linux and mobile.
AppThemeStyle defaultAppThemeStyle() =>
    isDesktopPlatform && defaultTargetPlatform == TargetPlatform.macOS
    ? AppThemeStyle.morphie
    : AppThemeStyle.material;

AppThemeStyle themeStyleFromString(String? value) => AppThemeStyle.values
    .firstWhere((style) => style.name == value, orElse: defaultAppThemeStyle);

/// Fallback seed when dynamic color and a custom seed are unavailable.
const int kDefaultSeedColor = 0xFF1DB954;

class ThemeSettings {
  final ThemeMode themeMode;
  final bool useDynamicColor;
  final int seedColorValue;
  final bool useAmoled;
  final bool softLightBackground;
  final AppThemeStyle style;
  final morphieAccent morphieAccent;
  final bool useSystemFont;
  final String customFontId;
  final String customFontName;
  final double lyricsTextScale;
  final double lyricsBlur;
  final int lyricsOffsetMs;
  final double morphieGlassClarity;
  final bool morphieGlassOutlines;
  final bool morphieFullLiquidGlass;

  const ThemeSettings({
    this.themeMode = ThemeMode.system,
    this.useDynamicColor = true,
    this.seedColorValue = kDefaultSeedColor,
    this.useAmoled = false,
    this.softLightBackground = false,
    this.style = AppThemeStyle.material,
    this.morphieAccent = morphieAccent.blue,
    this.useSystemFont = false,
    this.customFontId = '',
    this.customFontName = '',
    this.lyricsTextScale = 1,
    this.lyricsBlur = 1,
    this.lyricsOffsetMs = 0,
    this.morphieGlassClarity = kDefaultmorphieGlassClarity,
    this.morphieGlassOutlines = true,
    this.morphieFullLiquidGlass = false,
  });

  Color get seedColor => Color(seedColorValue);

  ThemeSettings copyWith({
    ThemeMode? themeMode,
    bool? useDynamicColor,
    int? seedColorValue,
    bool? useAmoled,
    bool? softLightBackground,
    AppThemeStyle? style,
    morphieAccent? morphieAccent,
    bool? useSystemFont,
    String? customFontId,
    String? customFontName,
    double? lyricsTextScale,
    double? lyricsBlur,
    int? lyricsOffsetMs,
    double? morphieGlassClarity,
    bool? morphieGlassOutlines,
    bool? morphieFullLiquidGlass,
  }) {
    return ThemeSettings(
      themeMode: themeMode ?? this.themeMode,
      useDynamicColor: useDynamicColor ?? this.useDynamicColor,
      seedColorValue: seedColorValue ?? this.seedColorValue,
      useAmoled: useAmoled ?? this.useAmoled,
      softLightBackground: softLightBackground ?? this.softLightBackground,
      style: style ?? this.style,
      morphieAccent: morphieAccent ?? this.morphieAccent,
      useSystemFont: useSystemFont ?? this.useSystemFont,
      customFontId: customFontId ?? this.customFontId,
      customFontName: customFontName ?? this.customFontName,
      lyricsTextScale: normalizeLyricsTextScale(
        lyricsTextScale ?? this.lyricsTextScale,
      ),
      lyricsBlur: normalizeLyricsBlur(lyricsBlur ?? this.lyricsBlur),
      lyricsOffsetMs: normalizeLyricsOffsetMs(
        lyricsOffsetMs ?? this.lyricsOffsetMs,
      ),
      morphieGlassClarity: normalizemorphieGlassClarity(
        morphieGlassClarity ?? this.morphieGlassClarity,
      ),
      morphieGlassOutlines: morphieGlassOutlines ?? this.morphieGlassOutlines,
      morphieFullLiquidGlass:
          morphieFullLiquidGlass ?? this.morphieFullLiquidGlass,
    );
  }

  Map<String, dynamic> toJson() => {
    kThemeModeKey: themeMode.name,
    kUseDynamicColorKey: useDynamicColor,
    kSeedColorKey: seedColorValue,
    kUseAmoledKey: useAmoled,
    kSoftLightBackgroundKey: softLightBackground,
    kThemeStyleKey: style.name,
    kmorphieAccentKey: morphieAccent.name,
    kUseSystemFontKey: useSystemFont,
    kCustomFontIdKey: customFontId,
    kCustomFontNameKey: customFontName,
    kLyricsTextScaleKey: lyricsTextScale,
    kLyricsBlurKey: lyricsBlur,
    kLyricsOffsetKey: lyricsOffsetMs,
    kmorphieGlassClarityKey: morphieGlassClarity,
    kmorphieGlassOutlinesKey: morphieGlassOutlines,
    kmorphieFullLiquidGlassKey: morphieFullLiquidGlass,
  };

  factory ThemeSettings.fromJson(Map<String, dynamic> json) {
    return ThemeSettings(
      themeMode: themeModeFromString(json[kThemeModeKey] as String?),
      useDynamicColor: json[kUseDynamicColorKey] as bool? ?? true,
      seedColorValue: json[kSeedColorKey] as int? ?? kDefaultSeedColor,
      useAmoled: json[kUseAmoledKey] as bool? ?? false,
      softLightBackground: json[kSoftLightBackgroundKey] as bool? ?? false,
      style: themeStyleFromString(json[kThemeStyleKey] as String?),
      morphieAccent: morphieAccentFromString(json[kmorphieAccentKey] as String?),
      useSystemFont: json[kUseSystemFontKey] as bool? ?? false,
      customFontId: json[kCustomFontIdKey] as String? ?? '',
      customFontName: json[kCustomFontNameKey] as String? ?? '',
      lyricsTextScale: normalizeLyricsTextScale(
        json[kLyricsTextScaleKey] as num?,
      ),
      lyricsBlur: normalizeLyricsBlur(json[kLyricsBlurKey] as num?),
      lyricsOffsetMs: normalizeLyricsOffsetMs(json[kLyricsOffsetKey] as num?),
      morphieGlassClarity: normalizemorphieGlassClarity(
        json[kmorphieGlassClarityKey] as num?,
      ),
      morphieGlassOutlines: json[kmorphieGlassOutlinesKey] as bool? ?? true,
      morphieFullLiquidGlass: json[kmorphieFullLiquidGlassKey] as bool? ?? false,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ThemeSettings &&
        other.themeMode == themeMode &&
        other.useDynamicColor == useDynamicColor &&
        other.seedColorValue == seedColorValue &&
        other.useAmoled == useAmoled &&
        other.softLightBackground == softLightBackground &&
        other.style == style &&
        other.morphieAccent == morphieAccent &&
        other.useSystemFont == useSystemFont &&
        other.customFontId == customFontId &&
        other.customFontName == customFontName &&
        other.lyricsTextScale == lyricsTextScale &&
        other.lyricsBlur == lyricsBlur &&
        other.lyricsOffsetMs == lyricsOffsetMs &&
        other.morphieGlassClarity == morphieGlassClarity &&
        other.morphieGlassOutlines == morphieGlassOutlines &&
        other.morphieFullLiquidGlass == morphieFullLiquidGlass;
  }

  @override
  int get hashCode =>
      themeMode.hashCode ^
      useDynamicColor.hashCode ^
      seedColorValue.hashCode ^
      useAmoled.hashCode ^
      softLightBackground.hashCode ^
      style.hashCode ^
      morphieAccent.hashCode ^
      useSystemFont.hashCode ^
      customFontId.hashCode ^
      customFontName.hashCode ^
      lyricsTextScale.hashCode ^
      lyricsBlur.hashCode ^
      lyricsOffsetMs.hashCode ^
      morphieGlassClarity.hashCode ^
      morphieGlassOutlines.hashCode ^
      morphieFullLiquidGlass.hashCode;
}

ThemeMode themeModeFromString(String? value) {
  if (value == null) return ThemeMode.system;
  return ThemeMode.values.firstWhere(
    (e) => e.name == value,
    orElse: () => ThemeMode.system,
  );
}
