import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/theme/beyan_colors.dart';
import '../../../core/utils/navigator_guard.dart';
import '../models/hadith_model.dart';

/// Günün Hadisi Tam Okuma & Şerh Ekranı.
/// IslamHouse / HadeethEnc.com izni gereği tamamen REKLAMSIZDIR ve metin değiştirilmeden
/// "Kaynak: HadeethEnc.com" ibaresiyle sunulur.
class HadithDetailScreen extends StatelessWidget {
  final HadithEntry hadith;

  const HadithDetailScreen({super.key, required this.hadith});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BeyanColors.tone(0xFF021B16),
      appBar: AppBar(
        backgroundColor: BeyanColors.tone(0xFF012720),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => BeyanNavigatorGuard.safePop(context),
        ),
        title: const Text(
          'Günün Hadisi',
          style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Hadisi Paylaş',
            icon: Icon(
              Icons.ios_share_rounded,
              color: BeyanColors.tone(0xFFFFDF7A),
              size: 20,
            ),
            onPressed: () {
              HapticFeedback.lightImpact();
              final shareText =
                  '${hadith.hadeeth}\n\n(${hadith.attribution} • ${hadith.grade})\nKaynak: ${hadith.source}';
              SharePlus.instance.share(ShareParams(text: shareText));
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Başlık & Derece Rozeti
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (hadith.grade.isNotEmpty)
                    _badge(hadith.grade, const Color(0xFF34D399)),
                  if (hadith.attribution.isNotEmpty)
                    _badge(hadith.attribution, BeyanColors.tone(0xFFFFDF7A)),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                hadith.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 18),

              // Orijinal Hadis Kartı (Arapça + Türkçe — Metne Dokunulmadan)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      BeyanColors.tone(0xFF04322B),
                      BeyanColors.tone(0xFF02201B),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: BeyanColors.tone(0xFFFFDF7A).withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (hadith.hadeethAr.isNotEmpty) ...[
                      Text(
                        hadith.hadeethAr,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 20,
                          height: 1.75,
                          color: Colors.white,
                        ),
                      ),
                      Divider(
                        color: BeyanColors.tone(0xFFFFDF7A).withValues(alpha: 0.2),
                        height: 28,
                      ),
                    ],
                    Text(
                      hadith.hadeeth,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.94),
                        fontSize: 15,
                        height: 1.65,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Icon(
                          Icons.verified_rounded,
                          size: 15,
                          color: BeyanColors.tone(0xFFFFDF7A),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Kaynak: ${hadith.source}',
                          style: TextStyle(
                            color: BeyanColors.tone(0xFFFFDF7A),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Açıklama (Şerh)
              if (hadith.explanation.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text(
                  'Açıklama',
                  style: TextStyle(
                    color: BeyanColors.tone(0xFFFFDF7A),
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                  ),
                  child: Text(
                    hadith.explanation,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.86),
                      fontSize: 14,
                      height: 1.6,
                    ),
                  ),
                ),
              ],

              // Hadisten Çıkarılan Faydalar
              if (hadith.hints.isNotEmpty) ...[
                const SizedBox(height: 22),
                Text(
                  'Hadisten Faydalar',
                  style: TextStyle(
                    color: BeyanColors.tone(0xFFFFDF7A),
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                ...hadith.hints.map(
                  (hint) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: BeyanColors.tone(0xFFFFDF7A),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            hint,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.84),
                              fontSize: 13.5,
                              height: 1.55,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 18),
              Center(
                child: Text(
                  'Kaynak: ${hadith.source} • IslamHouse',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.45),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
