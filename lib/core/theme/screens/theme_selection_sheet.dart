import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:islamic_app/core/utils/navigator_guard.dart';
import '../app_theme.dart';
import '../theme_provider.dart';
import '../../localization/app_strings.dart';
import '../beyan_colors.dart';
import '../../../features/monetization/providers/premium_provider.dart';
import '../../../features/monetization/screens/premium_paywall_sheet.dart';

/// Kullanıcının tema modu ve 4 lüks renk paletini seçtiği modern alt sayfa.
class ThemeSelectionSheet extends ConsumerWidget {
  const ThemeSelectionSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      isDismissible: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (ctx) => const ThemeSelectionSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeState = ref.watch(themeProvider);
    final effectivePalette = ref.watch(effectivePaletteProvider);
    final themeNotifier = ref.read(themeProvider.notifier);
    final strings = ref.watch(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isPremium = ref.watch(premiumProvider).isPremium;

    final sheetBg = isDark
        ? effectivePalette.darkSurface
        : Colors.white;

    final titleColor = isDark ? Colors.white : AppColors.textPrimary;
    final subtitleColor = isDark ? Colors.white70 : AppColors.textSecondary;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.86,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(
            color: effectivePalette.accentGold.withValues(alpha: 0.25),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.45),
              blurRadius: 30,
              offset: const Offset(0, -10),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        child: NotificationListener<ScrollUpdateNotification>(
          onNotification: (notification) =>
              BeyanNavigatorGuard.handleOverscrollDismiss(notification, context),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Çekme Tutamağı (Aşağı kaydırarak veya dokunarak kapatma)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragUpdate: (details) {
                    if (details.primaryDelta != null && details.primaryDelta! > 6) {
                      BeyanNavigatorGuard.safePopOnDrag(context);
                    }
                  },
                  onTap: () => BeyanNavigatorGuard.safePop(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Center(
                      child: Container(
                        width: 48,
                        height: 5,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white38 : Colors.black26,
                          borderRadius: BorderRadius.circular(2.5),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),

              // Başlık
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: themeState.palette.accentGold.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.palette_outlined,
                      color: themeState.palette.accentGold,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.appearanceAndTheme,
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: titleColor,
                          ),
                        ),
                        Text(
                          strings.appearanceDesc,
                          style: TextStyle(
                            fontSize: 12,
                            color: subtitleColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
                    color: isDark ? Colors.white70 : Colors.black54,
                    tooltip: 'Kapat',
                    onPressed: () => BeyanNavigatorGuard.safePop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Görünüm Modu (Koyu / Açık Tema)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.06)
                      : const Color(0xFFEEEAE0),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: effectivePalette.accentGold.withValues(alpha: 0.22),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          themeNotifier.setThemeMode(ThemeMode.dark);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: themeState.mode == ThemeMode.dark
                                ? effectivePalette.accentGold
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.dark_mode_rounded,
                                size: 17,
                                color: themeState.mode == ThemeMode.dark
                                    ? const Color(0xFF0A1F1B)
                                    : subtitleColor,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                strings.language == AppLanguage.turkish
                                    ? 'Koyu Tema'
                                    : 'Dark Mode',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: themeState.mode == ThemeMode.dark
                                      ? const Color(0xFF0A1F1B)
                                      : subtitleColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          themeNotifier.setThemeMode(ThemeMode.light);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: themeState.mode == ThemeMode.light
                                ? effectivePalette.primaryColor
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.light_mode_rounded,
                                size: 17,
                                color: themeState.mode == ThemeMode.light
                                    ? Colors.white
                                    : subtitleColor,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                strings.language == AppLanguage.turkish
                                    ? 'Açık Tema'
                                    : 'Light Mode',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: themeState.mode == ThemeMode.light
                                      ? Colors.white
                                      : subtitleColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Lüks Renk Paletleri
              Text(
                strings.colorPaletteSection,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  color: themeState.palette.accentGold,
                ),
              ),
              const SizedBox(height: 12),

              ...AppThemePalette.values.map((palette) {
                final isSelected = !themeState.isDynamicPrayerTheme && themeState.palette == palette;
                final isProTheme = palette != AppThemePalette.emerald && palette != AppThemePalette.oledBlack;
                final isLocked = isProTheme && !isPremium;
                return _buildPaletteTile(
                  context: context,
                  palette: palette,
                  isSelected: isSelected,
                  isLocked: isLocked,
                  onTap: () {
                    if (isLocked) {
                      HapticFeedback.heavyImpact();
                      PremiumPaywallSheet.show(context);
                      return;
                    }
                    HapticFeedback.selectionClick();
                    themeNotifier.setPalette(palette);
                  },
                  isDark: isDark,
                  langCode: strings.language.code,
                );
              }),

              const SizedBox(height: 10),

              // Bölüm 3: Vakte Göre Canlı Tema (Tüm Ekran)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: themeState.isDynamicPrayerTheme
                        ? themeState.palette.accentGold.withValues(alpha: 0.6)
                        : (isDark ? Colors.white10 : Colors.black12),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: themeState.palette.accentGold.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        color: themeState.palette.accentGold,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            strings.language == AppLanguage.turkish
                                ? 'Vakte Göre Canlı Tema (Tüm Ekran)'
                                : 'Dynamic Prayer Theme (Full Screen)',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: titleColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            strings.language == AppLanguage.turkish
                                ? 'Namaz vaktine göre ana ekranın tümünü (arka plan ve kartları) tek bir bütün olarak uyarlar.'
                                : 'Dynamically adapts the entire home screen as a single unified atmosphere based on prayer time.',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: subtitleColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: themeState.isDynamicPrayerTheme,
                      activeThumbColor: themeState.palette.accentGold,
                      activeTrackColor: themeState.palette.accentGold.withValues(alpha: 0.35),
                      onChanged: (val) {
                        if (val && !isPremium) {
                          HapticFeedback.heavyImpact();
                          PremiumPaywallSheet.show(context);
                          return;
                        }
                        HapticFeedback.selectionClick();
                        themeNotifier.setDynamicPrayerTheme(val);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildPaletteTile({
    required BuildContext context,
    required AppThemePalette palette,
    required bool isSelected,
    required bool isLocked,
    required VoidCallback onTap,
    required bool isDark,
    required String langCode,
  }) {
    final borderColor = isSelected
        ? palette.accentGold
        : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.08));

    final bgColor = isDark
        ? (isSelected ? palette.darkCard : Colors.white.withValues(alpha: 0.03))
        : (isSelected ? palette.primaryColor.withValues(alpha: 0.06) : Colors.white);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: borderColor,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              // Önizleme Renk Halkası (Üçlü Lüks Degrade + Altın Mühür)
              Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: palette.previewGradient,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: palette.accentGold.withValues(alpha: 0.75),
                        width: 1.6,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: palette.primaryColor.withValues(alpha: 0.35),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: palette.accentGold,
                      shape: BoxShape.circle,
                      border: Border.all(color: palette.darkBackground, width: 2),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),

              // Bilgi
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      palette.localizedTitle(langCode),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      palette.localizedDescription(langCode),
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white60 : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              // Kilit / Seçili Durumu
              if (isLocked)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [BeyanColors.tone(0xFFFFDF7A), BeyanColors.tone(0xFFD4AF37)],
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.lock_rounded, size: 10, color: BeyanColors.tone(0xFF071F1B)),
                      const SizedBox(width: 3),
                      Text(
                        'PRO',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          color: BeyanColors.tone(0xFF071F1B),
                        ),
                      ),
                    ],
                  ),
                )
              else if (isSelected)
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: palette.accentGold,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    color: Colors.black,
                    size: 16,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
