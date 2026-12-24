import 'package:islamic_app/core/theme/beyan_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/app_constants.dart';
import '../models/prayer_time_model.dart';
import '../providers/prayer_time_providers.dart';
import '../../../core/widgets/common_widgets.dart' as app_widgets;
import 'city_selector_sheet.dart';
import '../../settings/screens/settings_screen.dart';
import '../../monetization/widgets/banner_ad_widget.dart';
import '../../monetization/widgets/beyan_native_ad_card.dart';
import 'prayer_guide_sheet.dart';

/// Tüm günlük namaz vakitlerini listeleyen tam ekran.
/// Ana ekranın alt kısmında veya ayrı bir sekme olarak kullanılır.
class PrayerTimesScreen extends ConsumerWidget {
  const PrayerTimesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final effectivePalette = ref.watch(effectivePaletteProvider);
    BeyanColors.setPalette(effectivePalette);
    final prayerAsync = ref.watch(prayerTimesNotifierProvider);
    final strings = ref.watch(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? effectivePalette.darkBackground : effectivePalette.lightBackground,
      appBar: AppBar(
        backgroundColor: isDark ? effectivePalette.darkSurface : effectivePalette.lightBackground,
        foregroundColor: isDark ? Colors.white : AppColors.textPrimary,
        elevation: 0,
        title: Text(
          strings.tabPrayers,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : AppColors.textPrimary,
          ),
        ),
        actions: [
          // Şehir / Konum Seçici Buton
          IconButton(
            icon: Icon(
              Icons.location_on_rounded,
              color: isDark ? BeyanColors.tone(0xFFFFDF7A) : BeyanColors.tone(0xFF8A6B1A),
            ),
            tooltip: strings.changeCity,
            onPressed: () => CitySelectorSheet.show(context, ref),
          ),
          // Lüks Ayarlar Butonu (Hesaplama Metodu, Ezan Makamları, Bildirimler, Dil vb.)
          IconButton(
            icon: Icon(
              Icons.settings_outlined,
              color: isDark ? Colors.white : AppColors.textPrimary,
            ),
            tooltip: strings.settings,
            onPressed: () => SettingsScreen.show(context),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: prayerAsync.when(
        loading: () => const app_widgets.LoadingWidget(
          message: '...',
        ),
        error: (error, _) => app_widgets.AppErrorWidget(
          message: '$error',
          onRetry: () {
            ref.read(prayerTimesNotifierProvider.notifier).refresh();
          },
        ),
        data: (daily) => _PrayerTimesContent(
          daily: daily,
        ),
      ),
    );
  }
}

/// Namaz vakitleri içerik widget'ı.
class _PrayerTimesContent extends ConsumerWidget {
  final DailyPrayerTimes daily;

  const _PrayerTimesContent({
    required this.daily,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Üst Bilgi Kartı (Konum + Tarih) ──────────────────
          _LocationDateCard(daily: daily, strings: strings),
          const SizedBox(height: 16),

          // ── Sıradaki Vakit Banner ─────────────────────────────
          _NextPrayerBanner(
            daily: daily,
            strings: strings,
          ),
          const SizedBox(height: 20),

          // ── Günlük Vakit Listesi ──────────────────────────────
          app_widgets.SectionHeader(title: strings.dailyPrayers),
          ...daily.prayers.map(
            (entry) => _PrayerTimeCard(
              entry: entry,
              isNext: daily.nextPrayerEntry?.name == entry.name,
              isCurrent: PrayerName.fromAdhan(daily.currentPrayer) == entry.name,
            ),
          ),
          const SizedBox(height: 12),
          const BeyanNativeAdCard(
            isSmall: false,
            margin: EdgeInsets.symmetric(vertical: 4),
          ),
          const SizedBox(height: 12),
          const BannerAdWidget(),
          const SizedBox(height: 110),
        ],
      ),
    );
  }
}

/// Konum ve tarih bilgisi kartı.
class _LocationDateCard extends ConsumerWidget {
  final DailyPrayerTimes daily;
  final AppStrings strings;
  const _LocationDateCard({required this.daily, required this.strings});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final effectivePalette = ref.watch(effectivePaletteProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final now = DateTime.now();
    final dateStr = '${now.day} ${_monthName(now.month, strings.language)} ${now.year}';

    return Card(
      color: isDark ? effectivePalette.darkCard : effectivePalette.lightCard,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          CitySelectorSheet.show(context, ref);
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(
                Icons.location_on_rounded,
                color: isDark ? BeyanColors.tone(0xFFFFDF7A) : AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      daily.locationName == 'Mevcut Konum'
                          ? strings.currentLocation
                          : daily.locationName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      dateStr,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              // GPS veya varsayılan konum ikonu
              Icon(
                daily.latitude == AppConstants.defaultLatitude
                    ? Icons.location_city_rounded
                    : Icons.gps_fixed_rounded,
                color: isDark ? Colors.white54 : AppColors.textHint,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _monthName(int month, AppLanguage lang) {
    if (lang == AppLanguage.turkish) {
      const months = ['', 'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
      return months[month];
    }
    if (lang == AppLanguage.arabic) {
      const months = ['', 'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
      return months[month];
    }
    if (lang == AppLanguage.indonesian) {
      const months = ['', 'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
      return months[month];
    }
    const months = ['', 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    return months[month];
  }
}

/// Sıradaki namaz vakti banner'ı – büyük countdown ile.
class _NextPrayerBanner extends ConsumerWidget {
  final DailyPrayerTimes daily;
  final AppStrings strings;

  const _NextPrayerBanner({
    required this.daily,
    required this.strings,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final effectivePalette = ref.watch(effectivePaletteProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final next = daily.nextPrayerEntry;
    final service = _PrayerTimeServiceHelper();

    final primaryText = isDark ? Colors.white : const Color(0xFF0A463B);
    final secondaryText = isDark ? Colors.white70 : const Color(0xFF475B56);
    final arabicTextColor = isDark ? Colors.white60 : const Color(0xFF475B56);
    final goldText = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? effectivePalette.prayerCardGradient
              : const [Color(0xFFFFFFFF), Color(0xFFF4F1E8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (isDark ? effectivePalette.accentGold : const Color(0xFFD4AF37))
              .withValues(alpha: isDark ? 0.4 : 0.45),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? effectivePalette.prayerCardGlow.withValues(alpha: 0.22)
                : const Color(0xFF0A463B).withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Üst Satır: Sıradaki Namaz Başlığı
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: goldText,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        strings.nextPrayer,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: secondaryText,
                          letterSpacing: 0.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (next != null && next.name.rakatTotal > 0)
                Flexible(
                  flex: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 0.25 : 0.14),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: goldText.withValues(alpha: 0.4),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      strings.rakatsCount(next.name.rakatTotal),
                      style: TextStyle(
                        color: goldText,
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      next?.name.localizedName(strings.language.code) ?? '--',
                      style: TextStyle(
                        color: primaryText,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    // Arapça isim
                    Text(
                      next?.name.arabic ?? '',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        color: arabicTextColor,
                        fontSize: 16,
                        height: 1.4,
                      ),
                      textDirection: TextDirection.rtl,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Vakit saati
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        next != null ? service.fmt(next.time) : '--:--',
                        style: TextStyle(
                          color: primaryText,
                          fontSize: 28,
                          fontWeight: FontWeight.w300,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Gerçek zamanlı countdown (İzole edilmiş Consumer ve RepaintBoundary)
                    RepaintBoundary(
                      child: Consumer(
                        builder: (context, ref, _) {
                          final countdownAsync = ref.watch(countdownStringProvider);
                          final s = ref.watch(appStringsProvider);
                          return countdownAsync.when(
                            data: (str) => FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.black.withValues(alpha: 0.25)
                                      : const Color(0xFF0A463B).withValues(alpha: 0.06),
                                  borderRadius: BorderRadius.circular(8),
                                  border: isDark
                                      ? null
                                      : Border.all(
                                          color: const Color(0xFFD4AF37).withValues(alpha: 0.35),
                                          width: 0.8,
                                        ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.timer_outlined, size: 12, color: goldText),
                                    const SizedBox(width: 4),
                                    Text(
                                      '$str ${s.remainingTime}',
                                      style: TextStyle(
                                        color: goldText,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        fontFeatures: const [FontFeature.tabularFigures()],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            loading: () => const SizedBox.shrink(),
                            error: (_, __) => const SizedBox.shrink(),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Rekat Ayrıntı Rozeti (Dokunulduğunda namaz rehberini açar)
          if (next != null && next.name.rakatTotal > 0) ...[
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => PrayerGuideSheet.show(context, ref, next.name, next.time),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 0.18 : 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: goldText.withValues(alpha: isDark ? 0.4 : 0.35),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.mosque_rounded,
                      size: 13,
                      color: goldText,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        next.name.localizedRakat(strings.language.code),
                        style: TextStyle(
                          color: goldText,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Icon(
                      Icons.info_outline_rounded,
                      size: 12,
                      color: goldText,
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          // Canlı ve Aktif İlerleme Çizelgesi (İzole edilmiş Consumer)
          RepaintBoundary(
            child: Consumer(
              builder: (context, ref, _) {
                final progressAsync = ref.watch(prayerProgressProvider);
                final progress = (progressAsync.valueOrNull ?? 0.0).clamp(0.0, 1.0);
                final percent = (progress * 100).toInt();

                return GestureDetector(
                  onTap: () {
                    if (next != null) {
                      PrayerGuideSheet.show(context, ref, next.name, next.time);
                    }
                  },
                  child: Column(
                    children: [
                      Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          Container(
                            height: 7,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.14)
                                  : const Color(0xFF0A463B).withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          TweenAnimationBuilder<double>(
                            tween: Tween<double>(begin: 0, end: progress),
                            duration: const Duration(milliseconds: 500),
                            curve: Curves.easeOutCubic,
                            builder: (context, val, _) {
                              return FractionallySizedBox(
                                widthFactor: val.clamp(0.01, 1.0),
                                child: Container(
                                  height: 7,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: isDark
                                          ? [BeyanColors.tone(0xFFD4AF37), BeyanColors.tone(0xFFFFDF7A), const Color(0xFFFFF3B0)]
                                          : const [Color(0xFF8A6B1A), Color(0xFF9E7B20), Color(0xFFD4AF37)],
                                    ),
                                    borderRadius: BorderRadius.circular(4),
                                    boxShadow: [
                                      BoxShadow(
                                        color: isDark
                                            ? BeyanColors.tone(0xFFFFDF7A).withValues(alpha: 0.45)
                                            : const Color(0xFF8A6B1A).withValues(alpha: 0.25),
                                        blurRadius: 6,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isDark ? BeyanColors.tone(0xFFD4AF37) : const Color(0xFF8A6B1A),
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    daily.localizedCurrentPrayerName(strings.language.code),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: secondaryText, fontSize: 11.5, fontWeight: FontWeight.w500),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 0.2 : 0.14),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: goldText.withValues(alpha: isDark ? 0.35 : 0.4),
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              '%$percent',
                              style: TextStyle(
                                color: goldText,
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Flexible(
                                  child: Text(
                                    next?.name.localizedName(strings.language.code) ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: goldText, fontSize: 11.5, fontWeight: FontWeight.w600),
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: goldText.withValues(alpha: isDark ? 0.5 : 0.65),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Tek bir namaz vakti satırı kartı.
class _PrayerTimeCard extends ConsumerWidget {
  final PrayerEntry entry;
  final bool isNext;
  final bool isCurrent;

  const _PrayerTimeCard({
    required this.entry,
    required this.isNext,
    required this.isCurrent,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final effectivePalette = ref.watch(effectivePaletteProvider);
    final strings = ref.watch(appStringsProvider);
    final helper = _PrayerTimeServiceHelper();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final nextAccentColor = isDark ? BeyanColors.tone(0xFFFFDF7A) : AppColors.primary;

    // Aktif/sıradaki vakit için yüksek kontrastlı ve palet uyumlu stil
    Color cardColor;
    if (isNext) {
      cardColor = isDark
          ? BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.16)
          : AppColors.primary.withValues(alpha: 0.10);
    } else if (isCurrent) {
      cardColor = AppColors.gold.withValues(alpha: isDark ? 0.12 : 0.08);
    } else {
      cardColor = isDark ? effectivePalette.darkCard : effectivePalette.lightCard;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
        border: isNext
            ? Border.all(color: nextAccentColor.withValues(alpha: 0.7), width: 1.5)
            : isCurrent
                ? Border.all(color: AppColors.gold.withValues(alpha: 0.45), width: 1)
                : Border.all(
                    color: isDark
                        ? effectivePalette.accentGold.withValues(alpha: 0.18)
                        : Colors.black.withValues(alpha: 0.06),
                    width: 1,
                  ),
        boxShadow: isNext
            ? [
                BoxShadow(
                  color: nextAccentColor.withValues(alpha: 0.15),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => PrayerGuideSheet.show(context, ref, entry.name, entry.time),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                // İkon
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _iconBgColor(isDark),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isNext
                          ? nextAccentColor
                          : (isCurrent ? AppColors.gold : (isDark ? Colors.white24 : Colors.grey.withValues(alpha: 0.3))),
                      width: 1,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      entry.name.arabic,
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 14,
                        fontWeight: isNext || isCurrent ? FontWeight.bold : FontWeight.normal,
                        color: _iconTextColor(isDark, nextAccentColor),
                        height: 1.6,
                      ),
                      textDirection: TextDirection.rtl,
                    ),
                  ),
                ),
                const SizedBox(width: 14),

                // Namaz adı ve Rekat Bilgisi
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              entry.name.localizedName(strings.language.code),
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: isNext ? FontWeight.bold : FontWeight.w600,
                                color: isNext
                                    ? nextAccentColor
                                    : (isDark ? Colors.white : AppColors.textPrimary),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isCurrent) ...[
                            const SizedBox(width: 6),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.gold.withValues(alpha: 0.22),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    strings.currentPrayer,
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: isDark ? BeyanColors.tone(0xFFFFDF7A) : AppColors.goldDark,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ] else if (isNext) ...[
                            const SizedBox(width: 6),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? BeyanColors.tone(0xFFD4AF37)
                                        : AppColors.primary.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    strings.nextPrayer,
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: isDark ? Colors.black : AppColors.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      // Rekat Bilgisi & Rehber İpucu
                      Row(
                        children: [
                          Icon(
                            Icons.mosque_rounded,
                            size: 12,
                            color: isDark ? BeyanColors.tone(0xFFD4AF37) : BeyanColors.tone(0xFF8A6B1A),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              entry.name.localizedRakat(strings.language.code),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: isDark ? BeyanColors.tone(0xFFFFDF7A) : BeyanColors.tone(0xFF8C6D08),
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.auto_stories_outlined,
                            size: 13,
                            color: isDark
                                ? BeyanColors.tone(0xFFFFDF7A).withValues(alpha: 0.7)
                                : BeyanColors.tone(0xFF8A6B1A),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Saat
                Text(
                  helper.fmt(entry.time),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: isNext ? FontWeight.bold : FontWeight.w400,
                    color: isNext
                        ? nextAccentColor
                        : (isDark ? Colors.white : AppColors.textPrimary),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _iconBgColor(bool isDark) {
    if (isNext) {
      return isDark
          ? BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.24)
          : AppColors.primary.withValues(alpha: 0.15);
    }
    if (isCurrent) return AppColors.gold.withValues(alpha: 0.2);
    return isDark ? Colors.white10 : Colors.grey.shade100;
  }

  Color _iconTextColor(bool isDark, Color nextAccentColor) {
    if (isNext) return nextAccentColor;
    if (isCurrent) return isDark ? BeyanColors.tone(0xFFFFDF7A) : AppColors.goldDark;
    return isDark ? Colors.white70 : AppColors.textSecondary;
  }
}

// Küçük yardımcı – servis import'u olmadan saat formatlamak için
class _PrayerTimeServiceHelper {
  String fmt(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}




