import 'dart:math' as math;
import 'package:islamic_app/core/theme/beyan_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../prayer_times/models/prayer_time_model.dart';
import '../../prayer_times/providers/prayer_time_providers.dart';
import '../../calendar/services/hijri_calendar_service.dart';
import '../../prayer_times/screens/prayer_guide_sheet.dart';
import '../../prayer_times/screens/city_selector_sheet.dart';
import '../../mosque_finder/screens/nearby_mosques_screen.dart';
import '../../../core/widgets/luxury_page_route.dart';

/// Ana ekranın üst kısmında yer alan lüks zümrüt & altın namaz vakti kartı.
class PrayerCardWidget extends ConsumerWidget {
  const PrayerCardWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prayerAsync = ref.watch(prayerTimesNotifierProvider);

    return RepaintBoundary(
      child: prayerAsync.when(
        loading: () => _LoadingCard(),
        error: (e, _) => _ErrorCard(message: e.toString()),
        data: (daily) => _PrayerCard(daily: daily),
      ),
    );
  }
}

/// Yüklenme sırasında iskelet kart.
class _LoadingCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.all(16),
      height: 220,
      decoration: BoxDecoration(
        color: isDark ? BeyanColors.tone(0xFF012E2B) : const Color(0xFFF9F6EE),
        borderRadius: BorderRadius.circular(24),
        border: isDark
            ? null
            : Border.all(color: const Color(0xFFD4AF37).withValues(alpha: 0.25)),
      ),
      child: Center(
        child: CircularProgressIndicator(
          color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF9E7B20),
          strokeWidth: 2,
        ),
      ),
    );
  }
}

/// Hata durumunda gösterilen kart.
class _ErrorCard extends StatelessWidget {
  final String message;
  const _ErrorCard({required this.message});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? BeyanColors.tone(0xFF012E2B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline, color: Colors.redAccent),
          const SizedBox(height: 8),
          Text(
            'Namaz vakitleri yüklenemedi: $message',
            style: TextStyle(
              color: isDark ? Colors.white70 : const Color(0xFF233631),
              fontSize: 13,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// Ana namaz vakti kartı – zümrüt degrade, 24K altın detaylar, rekat bilgisi.
class _PrayerCard extends ConsumerWidget {
  final DailyPrayerTimes daily;

  const _PrayerCard({
    required this.daily,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final effectivePalette = ref.watch(effectivePaletteProvider);
    BeyanColors.setPalette(effectivePalette);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final strings = ref.watch(appStringsProvider);
    final langCode = strings.language.code;
    final next = daily.nextPrayerEntry;
    final now = DateTime.now();
    final timeRemaining = next != null ? next.time.difference(now) : Duration.zero;
    final isApproaching = timeRemaining.inMinutes < 15 && !timeRemaining.isNegative;

    // Tüm ekran ve alt bar ile %100 aynı birleşik palet gradyanı
    final List<Color> gradientColors = isDark
        ? effectivePalette.prayerCardGradient
        : const [Color(0xFFFFFFFF), Color(0xFFF9F6EE), Color(0xFFF3EFE3)];
    final Color glowColor = effectivePalette.prayerCardGlow;
    final Color borderColor = isApproaching
        ? (isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFFB8922E))
        : (isDark
            ? effectivePalette.accentGold.withValues(alpha: 0.42)
            : const Color(0xFFD4AF37).withValues(alpha: 0.35));
    final Color accentGold = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF9E7B20);
    final Color titleInk = isDark ? Colors.white : const Color(0xFF0A463B);
    final Color mutedInk = isDark ? Colors.white60 : const Color(0xFF475B56);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0.0, 0.5, 1.0],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: borderColor,
          width: isApproaching ? 1.6 : 1.2,
        ),
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: (isApproaching ? BeyanColors.tone(0xFFFFDF7A) : glowColor).withValues(alpha: isApproaching ? 0.35 : 0.22),
                  blurRadius: isApproaching ? 28 : 20,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ]
            : [
                BoxShadow(
                  color: const Color(0xFF0A463B).withValues(alpha: 0.06),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // Sağ üst köşede zarif Selçuklu/Osmanlı Geometrik Yıldız & Mihrap Saray İşlemesi Filigranı
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _IslamicPalaceWatermarkPainter(
                    color: accentGold,
                  ),
                ),
              ),
            ),
            Column(
              children: [
                // ── Ana İçerik ────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Konum + Tarih satırı
                _LocationRow(daily: daily, language: strings.language),
                const SizedBox(height: 16),

                // Namaz adı + Saat
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Sol: Namaz adları & Rekat bilgisi
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            strings.nextPrayer,
                            style: TextStyle(
                              color: accentGold,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            next?.name.localizedName(langCode) ?? '--',
                            style: TextStyle(
                              color: titleInk,
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              height: 1.1,
                            ),
                          ),
                          // İkincil isim (Arapça veya Türkçe)
                          Text(
                            strings.language == AppLanguage.arabic
                                ? (next?.name.turkish ?? '')
                                : (next?.name.arabic ?? ''),
                            style: TextStyle(
                              fontFamily: strings.language == AppLanguage.arabic ? null : 'Amiri',
                              color: mutedInk,
                              fontSize: 17,
                              height: 1.5,
                            ),
                          ),
                          // ── Rekat Bilgisi Rozeti ─────────────────
                          if (next != null && next.name.rakatTotal > 0) ...[
                            const SizedBox(height: 8),
                            GestureDetector(
                              onTap: () => PrayerGuideSheet.show(context, ref, next.name, next.time),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
                                  decoration: BoxDecoration(
                                    color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 0.18 : 0.12),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: accentGold.withValues(alpha: 0.45),
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.mosque_outlined,
                                        size: 13,
                                        color: accentGold,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        next.name.localizedRakat(langCode),
                                        style: TextStyle(
                                          color: accentGold,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.2,
                                        ),
                                        maxLines: 1,
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(
                                        Icons.info_outline_rounded,
                                        size: 11,
                                        color: accentGold,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(width: 8),

                    // Sağ: Saat + Countdown
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              next != null ? _fmt(next.time) : '--:--',
                              style: TextStyle(
                                color: titleInk,
                                fontSize: 36,
                                fontWeight: FontWeight.w400,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Consumer(
                            builder: (context, ref, _) {
                              final countdownAsync = ref.watch(countdownStringProvider);
                              final strings = ref.watch(appStringsProvider);
                              return countdownAsync.when(
                                data: (s) => RepaintBoundary(
                                  child: _CountdownBadge(
                                    text: '$s ${strings.remainingTime}',
                                    isApproaching: isApproaching,
                                  ),
                                ),
                                loading: () => const SizedBox.shrink(),
                                error: (_, __) => const SizedBox.shrink(),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // İlerleme Çubuğu
                Consumer(
                  builder: (context, ref, _) {
                    final progressAsync = ref.watch(prayerProgressProvider);
                    final progress = progressAsync.valueOrNull ?? 0.0;
                    return RepaintBoundary(
                      child: _ProgressBar(
                        progress: progress,
                        fromLabel: daily.localizedCurrentPrayerName(langCode),
                        toLabel: next?.name.localizedName(langCode) ?? '',
                        onTap: () {
                          if (next != null) {
                            PrayerGuideSheet.show(context, ref, next.name, next.time);
                          }
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // ── Alt: Tüm Vakitler Mini Listesi ────────────────────
          _MiniPrayerRow(daily: daily, langCode: langCode),
        ],
      ),
          ],
        ),
      ),
    );
  }

  String _fmt(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

/// Namaz Vakti Kartı için zarif Selçuklu/Osmanlı 12 Köşeli Yıldız Rozeti & Mihrap Kemeri Filigranı
class _IslamicPalaceWatermarkPainter extends CustomPainter {
  final Color color;
  const _IslamicPalaceWatermarkPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width - 42, 46);
    final strokePaint = Paint()
      ..color = color.withValues(alpha: 0.065)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    final innerPaint = Paint()
      ..color = color.withValues(alpha: 0.045)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;

    // Dış ve iç saray halkaları
    canvas.drawCircle(center, 92, innerPaint);
    canvas.drawCircle(center, 72, strokePaint);
    canvas.drawCircle(center, 46, innerPaint);

    // 12 köşeli Selçuklu yıldızı (3 adet 30° döndürülmüş kare)
    const double r = 68.0;
    for (int k = 0; k < 3; k++) {
      final offsetAngle = k * (math.pi / 6);
      final path = Path();
      for (int i = 0; i < 4; i++) {
        final a = offsetAngle + i * (math.pi / 2);
        final pt = Offset(center.dx + r * math.cos(a), center.dy + r * math.sin(a));
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(path, strokePaint);
    }

    // Merkez sekizgen rozet
    const double innerR = 32.0;
    for (int k = 0; k < 2; k++) {
      final offsetAngle = k * (math.pi / 4);
      final path = Path();
      for (int i = 0; i < 4; i++) {
        final a = offsetAngle + i * (math.pi / 2);
        final pt = Offset(center.dx + innerR * math.cos(a), center.dy + innerR * math.sin(a));
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(path, innerPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _IslamicPalaceWatermarkPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Konum ve tarih satırı.
class _LocationRow extends ConsumerWidget {
  final DailyPrayerTimes daily;
  final AppLanguage language;
  const _LocationRow({required this.daily, required this.language});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentGold = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF9E7B20);
    final now = DateTime.now();
    final hijri = HijriCalendarService.instance.getHijriDate(now);
    String dateStr;
    try {
      String localeTag;
      switch (language) {
        case AppLanguage.indonesian:
          localeTag = 'id_ID';
          break;
        case AppLanguage.english:
          localeTag = 'en_US';
          break;
        case AppLanguage.arabic:
          localeTag = 'ar_SA';
          break;
        case AppLanguage.french:
          localeTag = 'fr_FR';
          break;
        case AppLanguage.urdu:
          localeTag = 'ur_PK';
          break;
        case AppLanguage.german:
          localeTag = 'de_DE';
          break;
        case AppLanguage.russian:
          localeTag = 'ru_RU';
          break;
        case AppLanguage.turkish:
          localeTag = 'tr_TR';
          break;
      }
      dateStr = DateFormat('d MMM', localeTag).format(now);
    } catch (_) {
      dateStr = '${now.day}.${now.month}';
    }

    final hijriStr = '${hijri.day} ${hijri.localizedMonthName(language.code)}';

    final strings = AppStrings(language);
    final rawLocationName = daily.locationName == 'Mevcut Konum'
        ? strings.currentLocation
        : daily.locationName;
    final displayLocation = daily.isDefaultFallback
        ? (language == AppLanguage.turkish
            ? '$rawLocationName (Varsayılan)'
            : '$rawLocationName (Default)')
        : rawLocationName;

    return Row(
      children: [
        Expanded(
          flex: 6,
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    CitySelectorSheet.show(context, ref);
                  },
                  child: Row(
                    children: [
                      Icon(
                        daily.isDefaultFallback
                            ? Icons.location_off_outlined
                            : Icons.location_on_rounded,
                        color: daily.isDefaultFallback
                            ? (isDark ? const Color(0xFFFFB74D) : const Color(0xFFD97706))
                            : accentGold,
                        size: 13.5,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          displayLocation,
                          style: TextStyle(
                            color: daily.isDefaultFallback
                                ? accentGold
                                : (isDark ? Colors.white : const Color(0xFF0A463B)),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: accentGold.withValues(alpha: 0.8),
                        size: 14,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                flex: 0,
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    if (daily.isDefaultFallback) {
                      CitySelectorSheet.show(context, ref);
                    } else {
                      Navigator.push(
                        context,
                        LuxuryPageRoute(page: const NearbyMosquesScreen()),
                      );
                    }
                  },
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: (daily.isDefaultFallback
                                ? const Color(0xFFFFB74D)
                                : BeyanColors.tone(0xFFD4AF37))
                            .withValues(alpha: isDark ? 0.22 : 0.14),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: (daily.isDefaultFallback
                                  ? const Color(0xFFFFB74D)
                                  : accentGold)
                              .withValues(alpha: 0.45),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            daily.isDefaultFallback
                                ? Icons.edit_location_alt_rounded
                                : Icons.mosque_rounded,
                            size: 9.5,
                            color: accentGold,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            daily.isDefaultFallback
                                ? (language == AppLanguage.turkish ? 'İlçe Seç' : 'Select')
                                : strings.mosquesPill,
                            maxLines: 1,
                            style: TextStyle(
                              color: accentGold,
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        Flexible(
          flex: 4,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: isDark ? Colors.black.withValues(alpha: 0.25) : const Color(0xFFEEEAE0),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.3), width: 0.8),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                '$hijriStr • $dateStr',
                style: TextStyle(
                  color: accentGold,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Gerçek zamanlı geri sayım rozeti.
class _CountdownBadge extends StatelessWidget {
  final String text;
  final bool isApproaching;
  const _CountdownBadge({
    required this.text,
    this.isApproaching = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentGold = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF9E7B20);

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isApproaching ? 0.28 : (isDark ? 0.18 : 0.12)),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: accentGold.withValues(alpha: isApproaching ? 0.85 : 0.42),
            width: isApproaching ? 1.3 : 1,
          ),
          boxShadow: isApproaching
              ? [
                  BoxShadow(
                    color: accentGold.withValues(alpha: 0.28),
                    blurRadius: 10,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isApproaching ? Icons.notifications_active_outlined : Icons.timer_outlined,
              size: 13,
              color: accentGold,
            ),
            const SizedBox(width: 5),
            Text(
              text,
              style: TextStyle(
                color: accentGold,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mevcut → Sıradaki vakit ilerleme çubuğu.
/// Mevcut → Sıradaki vakit canlı ve aktif ilerleme çubuğu.
class _ProgressBar extends StatelessWidget {
  final double progress;
  final String fromLabel;
  final String toLabel;
  final VoidCallback? onTap;

  const _ProgressBar({
    required this.progress,
    required this.fromLabel,
    required this.toLabel,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentGold = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF9E7B20);
    final clamped = progress.clamp(0.0, 1.0);
    final percent = (clamped * 100).toInt();

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: 7,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.15) : const Color(0xFFE6E0D2),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: clamped),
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
                              : const [Color(0xFF9E7B20), Color(0xFFC49E35), Color(0xFFD4AF37)],
                        ),
                        borderRadius: BorderRadius.circular(4),
                        boxShadow: [
                          BoxShadow(
                            color: BeyanColors.tone(0xFFFFDF7A).withValues(alpha: isDark ? 0.45 : 0.25),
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
                        color: BeyanColors.tone(0xFFD4AF37),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        fromLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isDark ? Colors.white70 : const Color(0xFF475B56),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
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
                    color: accentGold.withValues(alpha: 0.35),
                    width: 0.8,
                  ),
                ),
                child: Text(
                  '%$percent',
                  style: TextStyle(
                    color: accentGold,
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
                        toLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: accentGold,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accentGold.withValues(alpha: 0.55),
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
  }
}

/// Kartın alt şeridinde tüm vakitlerin mini satırı.
class _MiniPrayerRow extends StatelessWidget {
  final DailyPrayerTimes daily;
  final String langCode;
  const _MiniPrayerRow({required this.daily, required this.langCode});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final nextName = daily.nextPrayerEntry?.name;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? Colors.black.withValues(alpha: 0.22) : const Color(0xFFEEEAE0),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: daily.prayers
            .where((p) => p.name != PrayerName.sunrise)
            .map((p) => Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _MiniPrayerItem(
                        entry: p,
                        isActive: p.name == nextName,
                        langCode: langCode,
                      ),
                    ),
                  ),
                ))
            .toList(),
      ),
    );
  }
}

/// Mini vakit satırındaki tek vakit hücresi (Dokunulduğunda namaz rehberini açar).
class _MiniPrayerItem extends ConsumerWidget {
  final PrayerEntry entry;
  final bool isActive;
  final String langCode;

  const _MiniPrayerItem({
    required this.entry,
    required this.isActive,
    required this.langCode,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentGold = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF9E7B20);
    final h = entry.time.hour.toString().padLeft(2, '0');
    final m = entry.time.minute.toString().padLeft(2, '0');

    return GestureDetector(
      onTap: () => PrayerGuideSheet.show(context, ref, entry.name, entry.time),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: isActive
              ? (isDark
                  ? BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.24)
                  : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: isActive
              ? Border.all(color: accentGold.withValues(alpha: 0.65), width: 1)
              : null,
        ),
        child: Column(
          children: [
            Text(
              entry.name.localizedName(langCode),
              style: TextStyle(
                color: isActive ? accentGold : (isDark ? Colors.white60 : const Color(0xFF475B56)),
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '$h:$m',
              style: TextStyle(
                color: isActive
                    ? (isDark ? Colors.white : const Color(0xFF0A463B))
                    : (isDark ? Colors.white70 : const Color(0xFF233631)),
                fontSize: 13,
                fontWeight: isActive ? FontWeight.bold : FontWeight.w400,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            // Küçük rekat göstergesi (ör: 4R, 10R, 8R)
            if (entry.name.rakatTotal > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${entry.name.rakatTotal}R',
                  style: TextStyle(
                    fontSize: 9,
                    color: isActive ? accentGold : (isDark ? Colors.white38 : const Color(0xFF6B7C77)),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
