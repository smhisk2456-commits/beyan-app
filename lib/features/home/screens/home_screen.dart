import 'package:islamic_app/core/theme/beyan_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../models/dynamic_prayer_atmosphere.dart';
import '../../../main.dart';
import '../../prayer_times/providers/prayer_time_providers.dart';
import '../../qibla/screens/qibla_compass_screen.dart';
import '../../dua/screens/dua_library_screen.dart';
import '../../dua/providers/dua_providers.dart';
import '../../calendar/screens/hijri_calendar_screen.dart';
import '../../calendar/services/hijri_calendar_service.dart';
import '../../quran/providers/quran_reading_providers.dart';
import '../../quran/providers/quran_providers.dart';
import '../../quran/screens/surah_detail_screen.dart';
import '../../quran/models/surah.dart';
import '../../notifications/models/short_verse_notification.dart';
import '../widgets/prayer_card_widget.dart';
import '../../settings/screens/settings_screen.dart';
import '../../spiritual_healing/models/mood_verse_model.dart';
import '../../spiritual_healing/screens/mood_verse_sheet.dart';
import '../../mosque_finder/screens/nearby_mosques_screen.dart';
import '../../elif_ba/screens/elif_ba_hub_screen.dart';
import '../../dua/screens/morning_evening_adhkar_screen.dart';
import '../../quran/screens/thematic_atlas_screen.dart';
import '../../../core/widgets/luxury_page_route.dart';
import 'package:share_plus/share_plus.dart';
import '../../prayer_times/screens/wudu_guide_sheet.dart';
import '../../zikr/screens/zikirmatik_screen.dart';
import '../../monetization/providers/premium_provider.dart';
import '../../hadith/models/hadith_model.dart';
import '../../hadith/services/hadith_service.dart';
import '../../hadith/screens/hadith_detail_screen.dart';
import '../../monetization/screens/premium_paywall_sheet.dart';
import '../../monetization/widgets/beyan_native_ad_card.dart';
import '../../prayer_guide/screens/interactive_prayer_guide_screen.dart';

/// Ana Ekran – Beyân lüks İslami kontrol merkezi.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    final themeState = ref.watch(themeProvider);
    final effectivePalette = ref.watch(effectivePaletteProvider);
    BeyanColors.setPalette(effectivePalette);
    final prayerAsync = ref.watch(prayerTimesNotifierProvider);
    final lastRead = ref.watch(lastReadProvider);
    final allSurahs = ref.watch(allSurahsProvider).valueOrNull ?? [];
    final nextReligiousDay = HijriCalendarService.instance.getNextReligiousDay();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final now = DateTime.now();
    // Cuma atmosferi: Perşembe akşamı (17:00'den itibaren cuma gecesi) ve Cuma gününün tamamında aktiftir
    final isFriday = (now.weekday == DateTime.thursday && now.hour >= 17) ||
                     (now.weekday == DateTime.friday);

    final nextPrayer = prayerAsync.valueOrNull?.nextPrayerEntry?.name;
    final atmosphere = (themeState.isDynamicPrayerTheme && isDark)
        ? DynamicPrayerAtmosphere.forPrayer(nextPrayer)
        : null;

    final scaffoldBg = isDark ? effectivePalette.darkBackground : effectivePalette.lightBackground;

    return Scaffold(
      backgroundColor: scaffoldBg,
      body: Container(
        decoration: atmosphere != null
            ? BoxDecoration(
                gradient: LinearGradient(
                  colors: atmosphere.backgroundGradient,
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              )
            : null,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── Lüks İslami AppBar ────────────────────────────────
            _IslamicAppBar(atmosphere: atmosphere),

            // ── Cuma Tebriği & Kehf Sûresi Sünneti Kartı ────────────
            if (isFriday)
              SliverToBoxAdapter(
                child: RepaintBoundary(
                  child: _FridayKahfBanner(
                    allSurahs: allSurahs,
                    atmosphere: atmosphere,
                  ),
                ),
              ),

            // ── Yaklaşan Dini Gün / Kandil Bildirimi ────────────────
            if (nextReligiousDay != null)
              SliverToBoxAdapter(
                child: RepaintBoundary(
                  child: _UpcomingReligiousDayBanner(
                    day: nextReligiousDay,
                    atmosphere: atmosphere,
                  ),
                ),
              ),

            // ── Namaz Vakti Kartı (Zümrüt & Altın) ─────────────────
            const SliverToBoxAdapter(
              child: RepaintBoundary(
                child: PrayerCardWidget(),
              ),
            ),

            // ── Son Okunan Kur'an'a Devam Etme Kartı ────────────────
            if (lastRead != null)
              SliverToBoxAdapter(
                child: RepaintBoundary(
                  child: _LastReadQuranCard(
                    lastRead: lastRead,
                    allSurahs: allSurahs,
                    atmosphere: atmosphere,
                  ),
                ),
              ),

            // ── Hızlı Erişim Butonları (Tek Sıra 4 Odaklı Araç: Kıble, Kur'an, Zikir, Hadis) ───
            SliverToBoxAdapter(
              child: RepaintBoundary(
                child: _QuickActionGrid(
                  atmosphere: atmosphere,
                  onOpenQibla: () {
                    Navigator.push(
                      context,
                      LuxuryPageRoute(page: const QiblaCompassScreen()),
                    );
                  },
                  onOpenQuran: () {
                    ref.read(selectedTabProvider.notifier).state = 2;
                  },
                  onOpenZikr: () {
                    Navigator.push(
                      context,
                      LuxuryPageRoute(page: const ZikirmatikScreen()),
                    );
                  },
                  onOpenHadith: () {
                    final hadith = ref.read(dailyHadithProvider).valueOrNull ?? HadithEntry.fallbackSahurHadith;
                    Navigator.push(
                      context,
                      LuxuryPageRoute(page: HadithDetailScreen(hadith: hadith)),
                    );
                  },
                ),
              ),
            ),

            // ── Keşfet & İslami Rehber Hub (2x3 Bento Grid) ────────
            SliverToBoxAdapter(
              child: RepaintBoundary(
                child: _SpiritualLifeHub(atmosphere: atmosphere),
              ),
            ),

            // ── Yerel Gelişmiş Reklam Kartı (Ana Sayfa) ─────────────
            const SliverToBoxAdapter(
              child: RepaintBoundary(
                child: BeyanNativeAdCard(
                  isSmall: false,
                  margin: EdgeInsets.fromLTRB(16, 12, 16, 6),
                ),
              ),
            ),

            // ── "Bugün Kalbin Nasıl Hissediyor?" (Ruh Haline Göre Âyet & Şifa) ───
            const SliverToBoxAdapter(
              child: RepaintBoundary(
                child: _SpiritualMoodsSection(),
              ),
            ),

            // ── Günün Manevi İlhamı (Âyet & Doğrulanmış Dua) ────────
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 6, 20, 10),
                child: RepaintBoundary(
                  child: _DailyInspirationCard(),
                ),
              ),
            ),

            // Alt boşluk (Yüzen lüks dock ve banner için ferah alan: 180px)
            const SliverToBoxAdapter(child: SizedBox(height: 180)),
          ],
        ),
      ),
  );
}
}

// ════════════════════════════════════════════════════════════════
// Yaklaşan Mübarek Gün / Kandil Şeridi
// ════════════════════════════════════════════════════════════════

class _UpcomingReligiousDayBanner extends ConsumerWidget {
  final dynamic day; // ReligiousDay
  final DynamicPrayerAtmosphere? atmosphere;

  const _UpcomingReligiousDayBanner({required this.day, this.atmosphere});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final days = day.daysRemaining as int;
    final isToday = day.isToday as bool;
    final statusText = isToday ? strings.today : strings.daysRemainingText(days);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticFeedback.lightImpact();
          Navigator.push(
            context,
            LuxuryPageRoute(page: const HijriCalendarScreen()),
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            gradient: isDark
                ? LinearGradient(
                    colors: atmosphere != null
                        ? atmosphere!.cardGradient
                        : [BeyanColors.tone(0xFF03312B), BeyanColors.tone(0xFF01241F)],
                  )
                : const LinearGradient(
                    colors: [Color(0xFFFFFFFF), Color(0xFFF6F2E8)],
                  ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark
                  ? (atmosphere?.cardBorder ?? BeyanColors.tone(0xFFD4AF37)).withValues(alpha: 0.4)
                  : const Color(0xFFD4AF37).withValues(alpha: 0.35),
              width: 1,
            ),
            boxShadow: isDark
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: BeyanColors.tone(0xFFD4AF37),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.star_rounded, color: Colors.black, size: 14),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${day.localizedTitle(strings.language.code)} • $statusText',
                  style: TextStyle(
                    color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF0A463B),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                strings.calendarArrow,
                style: TextStyle(
                  color: isDark ? Colors.white70 : const Color(0xFF8A6B1A),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// Cuma Tebriği & Kehf Sûresi Sünneti Kartı
// ════════════════════════════════════════════════════════════════

class _FridayKahfBanner extends ConsumerWidget {
  final List<Surah> allSurahs;
  final DynamicPrayerAtmosphere? atmosphere;

  const _FridayKahfBanner({required this.allSurahs, this.atmosphere});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final lang = strings.language;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final goldAccent = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A);
    final titleColor = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF0A463B);
    final mutedColor = isDark ? Colors.white70 : const Color(0xFF475B56);
    final outlineBorder = isDark ? Colors.white24 : const Color(0xFFD4AF37).withValues(alpha: 0.4);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: isDark
              ? LinearGradient(
                  colors: [
                    BeyanColors.tone(0xFF023F36),
                    BeyanColors.tone(0xFF01241E),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : const LinearGradient(
                  colors: [Color(0xFFFFFFFF), Color(0xFFF6F2E8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 0.6 : 0.4),
            width: 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.18)
                  : const Color(0xFF0A463B).withValues(alpha: 0.06),
              blurRadius: 18,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Üst Satır: Rozet + Başlık + Cuma İkonu
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 0.20 : 0.14),
                    shape: BoxShape.circle,
                    border: Border.all(color: goldAccent, width: 1.2),
                  ),
                  child: Icon(Icons.mosque_rounded, size: 20, color: goldAccent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            lang == AppLanguage.turkish
                                ? 'Hayırlı Cumalar'
                                : (lang == AppLanguage.arabic ? 'جمعة مباركة' : 'Jummah Mubarak'),
                            style: TextStyle(
                              color: titleColor,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.3,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 0.25 : 0.16),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              lang == AppLanguage.turkish ? 'MÜBAREK VAKİT' : 'SUNNAH',
                              style: TextStyle(
                                color: goldAccent,
                                fontSize: 9.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        lang == AppLanguage.turkish
                            ? 'Cuma, üzerine güneşin doğduğu en hayırlı gündür.'
                            : 'Friday is the best day upon which the sun has risen.',
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Fazilet & Tavsiye Kutusu
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isDark ? Colors.black.withValues(alpha: 0.2) : const Color(0xFFEEEAE0),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? Colors.white10 : const Color(0xFFD4AF37).withValues(alpha: 0.22),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, size: 16, color: goldAccent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      lang == AppLanguage.turkish
                          ? 'Cuma Sünnetleri: Kehf Sûresi tilaveti, bolca Salavât-ı Şerîfe ve Cuma guslü.'
                          : 'Sunnahs of Friday: Reciting Surah Al-Kahf, abundant Salawat, and Ghusl.',
                      style: TextStyle(
                        color: isDark ? Colors.white.withValues(alpha: 0.85) : const Color(0xFF233631),
                        fontSize: 11.5,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Aksiyon Butonları (Kehf Oku, Salavat, Tebrik Paylaş, Cuma Guslü)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                // 1. Kehf Suresi Oku
                ElevatedButton.icon(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    final kahfSurah = allSurahs.firstWhere(
                      (s) => s.id == 18,
                      orElse: () => const Surah(
                        id: 18,
                        nameArabic: 'الكهف',
                        nameTurkish: 'Kehf',
                        nameEnglish: 'The Cave',
                        verseCount: 110,
                        revelationType: 'meccan',
                      ),
                    );
                    Navigator.push(
                      context,
                      LuxuryPageRoute(
                        page: SurahDetailScreen(surah: kahfSurah),
                      ),
                    );
                  },
                  icon: const Icon(Icons.menu_book_rounded, size: 15),
                  label: Text(
                    lang == AppLanguage.turkish ? 'Kehf Sûresi (18)' : 'Surah Al-Kahf',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: BeyanColors.tone(0xFFD4AF37),
                    foregroundColor: BeyanColors.tone(0xFF01201D),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),

                // 2. Salavât Getir
                OutlinedButton.icon(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    Navigator.push(
                      context,
                      LuxuryPageRoute(
                        page: const ZikirmatikScreen(),
                      ),
                    );
                  },
                  icon: Icon(Icons.fingerprint_rounded, size: 15, color: goldAccent),
                  label: Text(
                    lang == AppLanguage.turkish ? 'Salavât Sayacı' : 'Salawat',
                    style: TextStyle(
                      color: goldAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: goldAccent.withValues(alpha: 0.6)),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),

                // 3. Cuma Tebriği Paylaş
                OutlinedButton.icon(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    SharePlus.instance.share(
                      ShareParams(
                        text: 'Hayırlı Cumalar! 🌙\n\n'
                            '"Üzerine güneşin doğduğu en hayırlı gün Cuma günüdür." (Müslim, Cum‘a 18)\n\n'
                            'Cumanız mübarek, dualarınız ve ibadetleriniz kabul olsun.\n\n'
                            '— Beyân: Namaz Vakitleri & Kur\'an ile paylaşıldı.',
                      ),
                    );
                  },
                  icon: Icon(Icons.share_rounded, size: 14, color: mutedColor),
                  label: Text(
                    lang == AppLanguage.turkish ? 'Tebrik Paylaş' : 'Share Greeting',
                    style: TextStyle(
                      color: mutedColor,
                      fontSize: 12,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: outlineBorder),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),

                // 4. Cuma Guslü ve Abdest
                OutlinedButton.icon(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    WuduGuideSheet.show(context, 1);
                  },
                  icon: const Text('💧', style: TextStyle(fontSize: 13)),
                  label: Text(
                    lang == AppLanguage.turkish ? 'Cuma Guslü' : 'Ghusl',
                    style: TextStyle(
                      color: mutedColor,
                      fontSize: 12,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: outlineBorder),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// Son Okunan Kur'an'a Devam Etme Kartı
// ════════════════════════════════════════════════════════════════

class _LastReadQuranCard extends ConsumerWidget {
  final LastReadPosition lastRead;
  final List<Surah> allSurahs;
  final DynamicPrayerAtmosphere? atmosphere;

  const _LastReadQuranCard({
    required this.lastRead,
    required this.allSurahs,
    this.atmosphere,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final goldAccent = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF9E7B20);
    final titleColor = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF0A463B);
    final subtitleColor = isDark ? Colors.white70 : const Color(0xFF475B56);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          HapticFeedback.lightImpact();
          final targetSurah = allSurahs.firstWhere(
            (s) => s.id == lastRead.surahId,
            orElse: () => allSurahs.isNotEmpty ? allSurahs.first : const Surah(
              id: 1,
              nameArabic: 'الفاتحة',
              nameTurkish: 'Fâtiha',
              nameEnglish: 'Al-Fatiha',
              revelationType: 'meccan',
              verseCount: 7,
            ),
          );
          Navigator.push(
            context,
            LuxuryPageRoute(
              page: SurahDetailScreen(
                surah: targetSurah,
                initialScrollToVerse: lastRead.verseNumber,
              ),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: isDark
                ? LinearGradient(
                    colors: atmosphere != null
                        ? atmosphere!.cardGradient
                        : [BeyanColors.tone(0xFF012E2B), BeyanColors.tone(0xFF02463B)],
                  )
                : const LinearGradient(
                    colors: [Color(0xFFFFFFFF), Color(0xFFF6F2E8)],
                  ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 0.5 : 0.35),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 0.2 : 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.menu_book_rounded, color: goldAccent, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.continueReadingQuran,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: titleColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      strings.surahVerseLabel(lastRead.surahName, lastRead.verseNumber),
                      style: TextStyle(fontSize: 12, color: subtitleColor),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, color: goldAccent, size: 14),
            ],
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// Keşfet & İslami Yaşam Hub (2x3 Bento Grid)
// ════════════════════════════════════════════════════════════════

class _SpiritualLifeHub extends ConsumerWidget {
  final DynamicPrayerAtmosphere? atmosphere;
  const _SpiritualLifeHub({this.atmosphere});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hour = DateTime.now().hour;
    final isMorning = hour >= 4 && hour < 15;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Bölüm Başlığı
          Row(
            children: [
              Container(
                width: 3.5,
                height: 16,
                decoration: BoxDecoration(
                  color: BeyanColors.tone(0xFFD4AF37),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Keşfet & İslami Yaşam',
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.2,
                      color: isDark ? Colors.white : BeyanColors.tone(0xFF012E2B),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '6 Rehber',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 3x2 Kompakt Bento Matrisi
          // 1. Sıra: Sesli Elif-Bâ + Abdest Rehberi
          Row(
            children: [
              Expanded(
                child: _HubCard(
                  title: 'Sesli Elif-Bâ',
                  subtitle: 'Çocuk & Başlangıç',
                  badge: 'SESLİ 🎯',
                  icon: Icons.menu_book_rounded,
                  isDark: isDark,
                  onTap: () {
                    Navigator.push(
                      context,
                      LuxuryPageRoute(page: const ElifBaHubScreen()),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HubCard(
                  title: 'Abdest Rehberi',
                  subtitle: 'Namaz, Gusül & Teyemmüm',
                  badge: 'GÖRSEL 💧',
                  icon: Icons.water_drop_rounded,
                  isDark: isDark,
                  onTap: () => WuduGuideSheet.show(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 2. Sıra: Tematik Kur'an + Sabah/Akşam Virdi
          Row(
            children: [
              Expanded(
                child: _HubCard(
                  title: 'Tematik Kur\'an',
                  subtitle: '12 Konu & Hayat Âyetleri',
                  badge: 'FİHRİST 📖',
                  icon: Icons.explore_rounded,
                  isDark: isDark,
                  onTap: () {
                    Navigator.push(
                      context,
                      LuxuryPageRoute(page: const ThematicAtlasScreen()),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HubCard(
                  title: isMorning ? 'Sabah Virdi' : 'Akşam Virdi',
                  subtitle: isMorning ? 'Koruyucu Dualar (3 Dk)' : 'Akşam Duaları (3 Dk)',
                  badge: isMorning ? 'SABAH' : 'AKŞAM',
                  icon: isMorning ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                  isDark: isDark,
                  onTap: () {
                    Navigator.push(
                      context,
                      LuxuryPageRoute(page: MorningEveningAdhkarScreen(initialIsMorning: isMorning)),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 3. Sıra: Yakındaki Camiler + Namaz & Dua Rehberi
          Row(
            children: [
              Expanded(
                child: _HubCard(
                  title: 'Yakındaki Camiler',
                  subtitle: 'En Yakın Mescidler & GPS',
                  badge: 'HARİTA',
                  icon: Icons.mosque_rounded,
                  isDark: isDark,
                  accentColor: const Color(0xFF34D399),
                  onTap: () {
                    Navigator.push(
                      context,
                      LuxuryPageRoute(page: const NearbyMosquesScreen()),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HubCard(
                  title: 'Namaz & Dua Rehberi',
                  subtitle: 'Kılınış, Dualar & Abdest',
                  badge: 'REHBER 📖',
                  icon: Icons.menu_book_rounded,
                  isDark: isDark,
                  accentColor: BeyanColors.tone(0xFFFFDF7A),
                  onTap: () {
                    Navigator.push(
                      context,
                      LuxuryPageRoute(page: const InteractivePrayerGuideScreen()),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HubCard extends StatefulWidget {
  final String title;
  final String subtitle;
  final String badge;
  final IconData icon;
  final VoidCallback onTap;
  final bool isDark;
  final Color? accentColor;

  const _HubCard({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.icon,
    required this.onTap,
    required this.isDark,
    this.accentColor,
  });

  @override
  State<_HubCard> createState() => _HubCardState();
}

class _HubCardState extends State<_HubCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final gold = BeyanColors.tone(0xFFFFDF7A);
    final primaryAccent = widget.accentColor ?? BeyanColors.tone(0xFFD4AF37);
    final lightIconColor = widget.accentColor == const Color(0xFF34D399)
        ? const Color(0xFF047857)
        : const Color(0xFF9E7B20);
    final displayAccent = widget.isDark ? primaryAccent : lightIconColor;

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              widget.onTap();
            },
            borderRadius: BorderRadius.circular(18),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: widget.isDark
                        ? [
                            BeyanColors.tone(0xFF072D26),
                            BeyanColors.tone(0xFF031A16),
                          ]
                        : [
                            const Color(0xFFF6FAF8),
                            Colors.white,
                          ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: displayAccent.withValues(alpha: widget.isDark ? 0.38 : 0.25),
                    width: 1.1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: widget.isDark ? 0.22 : 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Sağ alt Bento arka plan ikon filigranı (Watermark)
                    Positioned(
                      right: -10,
                      bottom: -10,
                      child: IgnorePointer(
                        child: Icon(
                          widget.icon,
                          size: 54,
                          color: displayAccent.withValues(alpha: widget.isDark ? 0.075 : 0.05),
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: displayAccent.withValues(alpha: widget.isDark ? 0.18 : 0.11),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: displayAccent.withValues(alpha: 0.42),
                                  width: 1,
                                ),
                              ),
                              child: Center(
                                child: Icon(widget.icon, color: displayAccent, size: 17),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: displayAccent.withValues(alpha: widget.isDark ? 0.15 : 0.10),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: displayAccent.withValues(alpha: 0.32),
                                    width: 0.8,
                                  ),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    widget.badge,
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.bold,
                                      color: widget.isDark ? gold : BeyanColors.tone(0xFF01362F),
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            widget.title,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: widget.isDark ? Colors.white : BeyanColors.tone(0xFF052B24),
                            ),
                            maxLines: 1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            widget.subtitle,
                            style: TextStyle(
                              fontSize: 10.5,
                              color: widget.isDark ? Colors.white60 : Colors.black54,
                            ),
                            maxLines: 1,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// Günün Manevi İlhamı (Âyet & Doğrulanmış Dua Birleşik Lüks Kart)
// ════════════════════════════════════════════════════════════════

class _DailyInspirationCard extends ConsumerStatefulWidget {
  const _DailyInspirationCard();

  @override
  ConsumerState<_DailyInspirationCard> createState() => _DailyInspirationCardState();
}

class _DailyInspirationCardState extends ConsumerState<_DailyInspirationCard> {
  int _tabIndex = 0; // 0: Âyet-i Kerîme, 1: Günün Hadisi, 2: Günün Duası

  void _selectTab(int index) {
    HapticFeedback.selectionClick();
    setState(() => _tabIndex = index);
    ref.read(suppressGlobalBannerAdProvider.notifier).state = (index == 1);
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final now = DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
    final todayVerseIndex = (now.year * 365 + dayOfYear) % ShortVerseNotification.pool.length;
    final verse = ShortVerseNotification.pool[todayVerseIndex];
    final hadith = ref.watch(dailyHadithProvider).valueOrNull ?? HadithEntry.fallbackSahurHadith;
    final dua = ref.watch(dailyFeaturedDuaProvider);

    final lightGold = const Color(0xFF8A6B1A);
    final accentGold = isDark ? BeyanColors.tone(0xFFFFDF7A) : lightGold;
    final bodyTextColor = isDark ? Colors.white.withValues(alpha: 0.92) : const Color(0xFF233631);
    final arabicTextColor = isDark ? Colors.white : const Color(0xFF0A463B);

    return Container(
      decoration: BoxDecoration(
        gradient: isDark
            ? LinearGradient(
                colors: [
                  BeyanColors.tone(0xFF012E2B),
                  BeyanColors.tone(0xFF023E36),
                  BeyanColors.tone(0xFF011C19),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : const LinearGradient(
                colors: [Color(0xFFFFFFFF), Color(0xFFF9F6EF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 0.35 : 0.28),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Segmented Tab Switcher (Âyet-i Kerîme / Günün Hadisi / Günün Duası)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.25)
                    : const Color(0xFFEEEAE0),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.25),
                  width: 0.8,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(9),
                      onTap: () => _selectTab(0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
                        decoration: BoxDecoration(
                          color: _tabIndex == 0 ? BeyanColors.tone(0xFFD4AF37) : Colors.transparent,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.menu_book_rounded,
                              size: 14,
                              color: _tabIndex == 0 ? Colors.black87 : accentGold,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  strings.language == AppLanguage.turkish ? 'Âyet-i Kerîme' : strings.dailyVerseTitle,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: _tabIndex == 0
                                        ? Colors.black87
                                        : (isDark ? Colors.white70 : const Color(0xFF475B56)),
                                  ),
                                  maxLines: 1,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(9),
                      onTap: () => _selectTab(1),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
                        decoration: BoxDecoration(
                          color: _tabIndex == 1 ? BeyanColors.tone(0xFFD4AF37) : Colors.transparent,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.auto_stories_rounded,
                              size: 14,
                              color: _tabIndex == 1 ? Colors.black87 : accentGold,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  strings.language == AppLanguage.turkish ? 'Günün Hadisi' : 'Daily Hadith',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: _tabIndex == 1
                                        ? Colors.black87
                                        : (isDark ? Colors.white70 : const Color(0xFF475B56)),
                                  ),
                                  maxLines: 1,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(9),
                      onTap: () => _selectTab(2),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
                        decoration: BoxDecoration(
                          color: _tabIndex == 2 ? BeyanColors.tone(0xFFD4AF37) : Colors.transparent,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.favorite_rounded,
                              size: 14,
                              color: _tabIndex == 2 ? Colors.black87 : accentGold,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  strings.language == AppLanguage.turkish ? 'Günün Duası' : strings.dailyDuaTitle,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: _tabIndex == 2
                                        ? Colors.black87
                                        : (isDark ? Colors.white70 : const Color(0xFF475B56)),
                                  ),
                                  maxLines: 1,
                                ),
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
          ),

          // İçerik: Tab 0 (Günün Ayeti), Tab 1 (Günün Hadisi - HadeethEnc.com) veya Tab 2 (Günün Duası)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: _tabIndex == 0
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        verse.arabicText,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 17,
                          height: 1.6,
                          color: arabicTextColor,
                        ),
                        textDirection: TextDirection.rtl,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        verse.localizedText(strings.language.code),
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.45,
                          color: bodyTextColor,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 0.18 : 0.12),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.35),
                                  width: 0.8,
                                ),
                              ),
                              child: Text(
                                verse.localizedReference(strings.language.code),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: accentGold,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              ref.read(selectedTabProvider.notifier).state = 2; // Kur'an Sekmesi
                            },
                            child: Row(
                              children: [
                                Text(
                                  strings.tabQuran,
                                  style: TextStyle(
                                    color: accentGold,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(Icons.arrow_forward_rounded, size: 13, color: accentGold),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                : _tabIndex == 1
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (hadith.hadeethAr.isNotEmpty) ...[
                            Text(
                              hadith.hadeethAr,
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 17,
                                height: 1.65,
                                color: arabicTextColor,
                              ),
                              textDirection: TextDirection.rtl,
                            ),
                            const SizedBox(height: 8),
                          ],
                          Text(
                            hadith.hadeeth,
                            style: TextStyle(
                              fontSize: 12.8,
                              height: 1.5,
                              color: bodyTextColor,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 0.18 : 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.35),
                                      width: 0.8,
                                    ),
                                  ),
                                  child: Text(
                                    'Kaynak: ${hadith.source}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: accentGold,
                                      fontSize: 10.8,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              InkWell(
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  Navigator.push(
                                    context,
                                    LuxuryPageRoute(
                                      page: HadithDetailScreen(hadith: hadith),
                                    ),
                                  );
                                },
                                child: Row(
                                  children: [
                                    Text(
                                      'Şerh & Detay',
                                      style: TextStyle(
                                        color: accentGold,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 13,
                                      color: accentGold,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dua.arabicText,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 17,
                          height: 1.6,
                          color: arabicTextColor,
                        ),
                        textDirection: TextDirection.rtl,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        dua.localizedMeaning(strings.language.code),
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.45,
                          color: bodyTextColor,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 0.18 : 0.12),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.35),
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              dua.localizedReference(strings.language.code),
                              style: TextStyle(
                                color: accentGold,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              Navigator.push(
                                context,
                                LuxuryPageRoute(page: const DuaLibraryScreen()),
                              );
                            },
                            child: Row(
                              children: [
                                Text(
                                  strings.allDuasLink,
                                  style: TextStyle(
                                    color: accentGold,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(Icons.arrow_forward_rounded, size: 13, color: accentGold),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// Hızlı Erişim Butonları (Kompakt Tek Sıra - 4 Odaklı Araç)
// ════════════════════════════════════════════════════════════════

class _QuickActionGrid extends ConsumerWidget {
  final VoidCallback onOpenQibla;
  final VoidCallback onOpenQuran;
  final VoidCallback onOpenZikr;
  final VoidCallback onOpenHadith;
  final DynamicPrayerAtmosphere? atmosphere;

  const _QuickActionGrid({
    required this.onOpenQibla,
    required this.onOpenQuran,
    required this.onOpenZikr,
    required this.onOpenHadith,
    this.atmosphere,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
      child: Row(
        children: [
          _ActionCard(
            icon: Icons.explore_rounded,
            title: strings.actionQibla,
            subtitle: strings.actionQiblaSub,
            onTap: onOpenQibla,
            isDark: isDark,
            atmosphere: atmosphere,
          ),
          const SizedBox(width: 8),
          _ActionCard(
            icon: Icons.menu_book_rounded,
            title: strings.language == AppLanguage.turkish ? 'Kur\'an' : 'Quran',
            subtitle: strings.language == AppLanguage.turkish ? 'Tilavet' : 'Recite',
            onTap: onOpenQuran,
            isDark: isDark,
            atmosphere: atmosphere,
          ),
          const SizedBox(width: 8),
          _ActionCard(
            icon: Icons.fingerprint_rounded,
            title: strings.language == AppLanguage.turkish ? 'Zikir' : 'Dhikr',
            subtitle: strings.language == AppLanguage.turkish ? 'Zikirmatik' : 'Counter',
            onTap: onOpenZikr,
            isDark: isDark,
            atmosphere: atmosphere,
          ),
          const SizedBox(width: 8),
          _ActionCard(
            icon: Icons.auto_stories_rounded,
            title: strings.language == AppLanguage.turkish ? 'Hadis' : 'Hadith',
            subtitle: strings.language == AppLanguage.turkish ? 'Günün Hadisi' : 'Daily Hadith',
            onTap: onOpenHadith,
            isDark: isDark,
            atmosphere: atmosphere,
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatefulWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isDark;
  final DynamicPrayerAtmosphere? atmosphere;

  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.isDark,
    this.atmosphere,
  });

  @override
  State<_ActionCard> createState() => _ActionCardState();
}

class _ActionCardState extends State<_ActionCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.atmosphere?.actionCardBg ??
        (widget.isDark ? BeyanColors.tone(0xFF0D2823) : Colors.white);
    final borderColor = widget.atmosphere != null
        ? widget.atmosphere!.actionCardBorder.withValues(alpha: 0.6)
        : (widget.isDark ? BeyanColors.tone(0xFF133B34) : BeyanColors.tone(0xFFE2EBE8));
    final iconColor = widget.isDark
        ? (widget.atmosphere?.accentGold ?? BeyanColors.tone(0xFFFFDF7A))
        : const Color(0xFF9E7B20);

    return Expanded(
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        child: AnimatedScale(
          scale: _isPressed ? 0.94 : 1.0,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOutCubic,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () {
                HapticFeedback.lightImpact();
                widget.onTap();
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: borderColor,
                      width: 1.1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: widget.isDark ? 0.25 : 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        right: -12,
                        bottom: -14,
                        child: IgnorePointer(
                          child: Icon(
                            widget.icon,
                            size: 44,
                            color: iconColor.withValues(alpha: widget.isDark ? 0.06 : 0.04),
                          ),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: iconColor.withValues(alpha: widget.isDark ? 0.16 : 0.08),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: iconColor.withValues(alpha: 0.35),
                                width: 1,
                              ),
                            ),
                            child: Icon(
                              widget.icon,
                              size: 19,
                              color: iconColor,
                            ),
                          ),
                          const SizedBox(height: 7),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              widget.title,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: widget.isDark ? Colors.white : AppColors.textPrimary,
                                letterSpacing: 0.2,
                              ),
                              maxLines: 1,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              widget.subtitle,
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w500,
                                color: widget.isDark
                                    ? BeyanColors.tone(0xFFFFDF7A).withValues(alpha: 0.75)
                                    : AppColors.textSecondary,
                              ),
                              maxLines: 1,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// Lüks İslami AppBar
// ════════════════════════════════════════════════════════════════

class _IslamicAppBar extends ConsumerWidget {
  final DynamicPrayerAtmosphere? atmosphere;
  const _IslamicAppBar({this.atmosphere});

  String _getSpiritualGreeting(AppStrings strings) {
    final now = DateTime.now();
    if (now.weekday == DateTime.friday) {
      return strings.language == AppLanguage.turkish ? 'Cumanız Mübarek Olsun' : 'Jummah Mubarak';
    }
    final hour = now.hour;
    if (hour >= 4 && hour < 11) {
      return strings.language == AppLanguage.turkish ? 'Hayırlı Sabahlar' : 'Good Morning';
    } else if (hour >= 11 && hour < 17) {
      return strings.language == AppLanguage.turkish ? 'Hayırlı Günler' : 'Blessed Day';
    } else if (hour >= 17 && hour < 21) {
      return strings.language == AppLanguage.turkish ? 'Hayırlı Akşamlar' : 'Good Evening';
    } else {
      return strings.language == AppLanguage.turkish ? 'Hayırlı Geceler' : 'Peaceful Night';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectivePalette = ref.watch(effectivePaletteProvider);
    final appBarBg = atmosphere?.appBarColor ??
        (isDark
            ? (Theme.of(context).appBarTheme.backgroundColor ?? BeyanColors.tone(0xFF01201D))
            : effectivePalette.lightBackground);

    return SliverAppBar(
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: appBarBg,
      centerTitle: false,
      toolbarHeight: 64,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: isDark
                    ? BeyanColors.tone(0xFFFFDF7A).withValues(alpha: 0.6)
                    : BeyanColors.tone(0xFF8A6B1A).withValues(alpha: 0.6),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.25),
                  blurRadius: 6,
                ),
              ],
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/images/app_logo.png',
                width: 32,
                height: 32,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Beyân',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? Colors.white : AppColors.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.4,
                    height: 1.1,
                  ),
                ),
                Text(
                  _getSpiritualGreeting(strings),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? BeyanColors.tone(0xFFFFDF7A) : BeyanColors.tone(0xFF8A6B1A),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        // Lüks Beyân Pro Butonu
        Center(
          child: GestureDetector(
            onTap: () => PremiumPaywallSheet.show(context),
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 14),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: ref.watch(premiumProvider).isPremium
                      ? [BeyanColors.tone(0xFF0D5E50), BeyanColors.tone(0xFF063A31)]
                      : [BeyanColors.tone(0xFFFFDF7A), BeyanColors.tone(0xFFD4AF37)],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: BeyanColors.tone(0xFFFFDF7A),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.35),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.workspace_premium_rounded,
                    color: ref.watch(premiumProvider).isPremium
                        ? BeyanColors.tone(0xFFFFDF7A)
                        : BeyanColors.tone(0xFF071F1B),
                    size: 16,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'PRO',
                    style: TextStyle(
                      color: ref.watch(premiumProvider).isPremium
                          ? Colors.white
                          : BeyanColors.tone(0xFF071F1B),
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        // Lüks Ayarlar Butonu (Tek & Ferah)
        IconButton(
          icon: Icon(
            Icons.settings_outlined,
            color: isDark ? Colors.white : AppColors.textPrimary,
          ),
          tooltip: strings.settings,
          onPressed: () => SettingsScreen.show(context),
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════
// "Bugün Kalbin Nasıl Hissediyor?" Ruh Haline Göre Âyet & Şifa
// ════════════════════════════════════════════════════════════════

class _SpiritualMoodsSection extends ConsumerWidget {
  const _SpiritualMoodsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final lang = strings.language.code;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final title = strings.howIsHeartToday;
    final subtitle = strings.howIsHeartSubtitle;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        decoration: BoxDecoration(
          color: isDark ? BeyanColors.tone(0xFF032620) : Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 0.3 : 0.2),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.favorite_rounded,
                    color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF9E7B20),
                    size: 16,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF0A463B),
                        ),
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: isDark ? Colors.white70 : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Duygu Çipleri (Pills)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: MoodVerseData.list.map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => MoodVerseSheet.show(context, item),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: isDark
                              ? item.accentColor.withValues(alpha: 0.12)
                              : item.accentColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: item.accentColor.withValues(alpha: 0.4),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.spa_rounded,
                              size: 13,
                              color: item.accentColor,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              item.localizedTitle(lang),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
