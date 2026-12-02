import 'package:core/utils/platform_info.dart';

class ConstantsUI {
  /// Fannana's type (packages/linagora_design_flutter/FANNANA.md): Readex Pro
  /// for Latin and digits, Noto Naskh Arabic for Arabic.
  static const String fontApp = 'FannanaSans';
  static const String fontAppArabic = 'FannanaArabic';
  static const String fontFileRegular = 'ReadexPro-400';
  static const String fontFileMedium = 'ReadexPro-500';
  static const String fontFileSemiBold = 'ReadexPro-500';
  static const String fontFileBold = 'ReadexPro-700';
  static const String fontFileArabicRegular = 'NotoNaskhArabic-400';
  static const String fontFileArabicMedium = 'NotoNaskhArabic-500';
  static const String fontFileArabicBold = 'NotoNaskhArabic-700';

  /// Arabic first: styles rebuilt by ThemeUtils lose the design system's own
  /// fallback, so name Fannana's Arabic face by its package path here.
  static const String fannanaArabicFallback = 'packages/linagora_design_flutter/$fontAppArabic';

  static final List<String> fontFamilyFallback = PlatformInfo.isMobile
      ? const [fannanaArabicFallback]
      : const [fannanaArabicFallback, ...webFontFamilyFallback];

  static const List<String> webFontFamilyFallback = [
    'Roboto', // Default Flutter font – Latin, Cyrillic, Diacritics
    'NotoSans', // Latin, Cyrillic – supports European languages
    'NotoSansArabic', // Arabic script
    'NotoSansTamil', // Tamil script
    'NotoSansThai', // Thai script
    'NotoSansKR', // Korean
    'NotoSansSC', // Simplified Chinese (zh_Hans)
    'NotoSansMath', // Math symbols (∑, ∫, √, etc.)
    'NotoSansEgyptianHieroglyphs', // Egyptian Hieroglyphs (𓀀)
    'NotoEmoji', // Monochrome emoji
    'NotoSansSymbols', // Miscellaneous symbols and arrows
    'NotoSansSymbols2', // Extended symbol support
    'sans-serif', // Generic fallback for any platform
  ];

  static const double htmlContentMaxHeight = 22000.0;
  static const double composerHtmlContentMaxHeight = 20000.0;
  static const double htmlContentMinWidth = 300;
  static const double htmlContentMinHeight = 150;
  static const double htmlContentOffsetHeight = 30.0;
}