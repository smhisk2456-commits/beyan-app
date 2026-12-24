import 'package:islamic_app/core/utils/navigator_guard.dart';
import 'package:islamic_app/core/theme/beyan_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/localization/app_strings.dart';
import '../../../main.dart';
import '../../quran/repositories/quran_repository.dart';
import '../../quran/screens/surah_detail_screen.dart';
import '../../../core/widgets/luxury_page_route.dart';
import '../models/mood_verse_model.dart';

/// Ruh Haline Göre Âyet & Şifa Modal Bottom Sheet
class MoodVerseSheet extends ConsumerWidget {
  final MoodVerseData data;

  const MoodVerseSheet({
    super.key,
    required this.data,
  });

  static void show(BuildContext context, MoodVerseData data) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      isDismissible: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (_) => MoodVerseSheet(data: data),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final lang = strings.language.code;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? BeyanColors.tone(0xFF02211C) : const Color(0xFFF6F4EE);
    final titleInk = isDark ? Colors.white : const Color(0xFF102420);
    final mutedInk = isDark ? Colors.white.withValues(alpha: 0.85) : const Color(0xFF475B56);
    final goldAccent = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A);
    final duaAccent = isDark ? BeyanColors.tone(0xFF2DD4BF) : const Color(0xFF0A463B);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: BeyanColors.tone(0xFFD4AF37), width: 1.8),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.87 : 0.16),
            blurRadius: 25,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag Handle (Aşağı kaydırarak veya dokunarak kapatma)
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
                      color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 0.45 : 0.55),
                      borderRadius: BorderRadius.circular(2.5),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),

            // Header (Mood Emoji + Title + Close)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: data.accentColor.withValues(alpha: 0.2),
                      border: Border.all(
                        color: data.accentColor.withValues(alpha: 0.6),
                        width: 1.2,
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.spa_rounded,
                        color: data.accentColor,
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data.localizedTitle(lang),
                          style: TextStyle(
                            color: titleInk,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          data.surahRef,
                          style: TextStyle(
                            color: goldAccent,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: isDark ? Colors.white70 : const Color(0xFF475B56)),
                    onPressed: () => BeyanNavigatorGuard.safePop(context),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),
            Divider(color: isDark ? Colors.white10 : const Color(0xFFD4AF37).withValues(alpha: 0.2), height: 1),

            // Content Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ── Âyet-i Kerîme Arapça Kartı ────────────────────────
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: isDark
                            ? LinearGradient(
                                colors: [BeyanColors.tone(0xFF03332B), BeyanColors.tone(0xFF01201A)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              )
                            : const LinearGradient(
                                colors: [Color(0xFFFFFFFF), Color(0xFFF9F6EF)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 0.4 : 0.35),
                          width: 1.2,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            data.arabicText,
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 20,
                              height: 1.8,
                              color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF0A463B),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            height: 1,
                            width: 100,
                            color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.35),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            data.localizedTranslation(lang),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: titleInk,
                              fontSize: 14.5,
                              height: 1.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // ── Peygamber Efendimiz'in (s.a.v.) Duası ───────────────
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? BeyanColors.tone(0xFF082721) : const Color(0xFFFFFFFF),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: duaAccent.withValues(alpha: isDark ? 0.3 : 0.25),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.auto_awesome, color: duaAccent, size: 16),
                              const SizedBox(width: 8),
                              Text(
                                strings.healingDuaHadithBadge,
                                style: TextStyle(
                                  color: duaAccent,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            data.localizedPropheticDua(lang),
                            style: TextStyle(
                              color: titleInk,
                              fontSize: 13.5,
                              height: 1.45,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // ── Kalbe Ferahlık (Tefekkür) ───────────────────────────
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFFFFFFF),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFD4AF37).withValues(alpha: 0.28),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.favorite_rounded, color: goldAccent, size: 16),
                              const SizedBox(width: 8),
                              Text(
                                strings.heartComfortTitle,
                                style: TextStyle(
                                  color: goldAccent,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            data.localizedReflection(lang),
                            style: TextStyle(
                              color: mutedInk,
                              fontSize: 13,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // ── Eylem Butonları ────────────────────────────────────
                    Row(
                      children: [
                        // 1. Kur'an'da Oku Butonu
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final repo = QuranRepository();
                              final surah = await repo.getSurahById(data.surahId);
                              if (context.mounted && surah != null) {
                                final nav = Navigator.of(context);
                                ref.read(selectedTabProvider.notifier).state = 2;
                                nav.popUntil((route) => route.isFirst);
                                nav.push(
                                  LuxuryPageRoute(
                                    page: SurahDetailScreen(
                                      surah: surah,
                                      initialScrollToVerse: data.verseNumber,
                                    ),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.menu_book_rounded, size: 20),
                            label: Text(
                              strings.readInQuranTooltip,
                              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: BeyanColors.tone(0xFFD4AF37),
                              foregroundColor: BeyanColors.tone(0xFF01201D),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),

                        // 2. Paylaş Butonu
                        IconButton.filled(
                          onPressed: () {
                            SharePlus.instance.share(
                              ShareParams(
                                text: '${data.arabicText}\n\n"${data.localizedTranslation(lang)}"\n\n— ${data.surahRef}\n\nBeyân',
                              ),
                            );
                          },
                          icon: Icon(Icons.share_rounded, color: isDark ? Colors.white : const Color(0xFF0A463B)),
                          style: IconButton.styleFrom(
                            backgroundColor: isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFEEEAE0),
                            padding: const EdgeInsets.all(12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          tooltip: strings.shareTooltip,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
