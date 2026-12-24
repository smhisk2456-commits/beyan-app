import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/beyan_colors.dart';
import '../../../core/utils/navigator_guard.dart';
import '../models/prayer_guide_data.dart';

/// Lüks Görsel & Sesli Namaz Kılınış Rehberi, Duaları ve Abdest Ekranı
class InteractivePrayerGuideScreen extends StatefulWidget {
  final int initialTab; // 0: Kılınış, 1: Dualar, 2: Abdest

  const InteractivePrayerGuideScreen({
    super.key,
    this.initialTab = 0,
  });

  @override
  State<InteractivePrayerGuideScreen> createState() =>
      _InteractivePrayerGuideScreenState();
}

class _InteractivePrayerGuideScreenState
    extends State<InteractivePrayerGuideScreen> {
  late int _activeTab;
  int _selectedVakitIndex = 0;
  String _duaSearchQuery = '';

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gold = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A);
    final goldPrimary = BeyanColors.tone(0xFFD4AF37);
    final bgColor = isDark ? BeyanColors.tone(0xFF041915) : const Color(0xFFF6F4EE);
    final appBarBg = isDark ? BeyanColors.tone(0xFF041915) : const Color(0xFFFFFFFF);
    final titleColor = isDark ? Colors.white : const Color(0xFF102420);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: appBarBg,
        foregroundColor: titleColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: titleColor, size: 20),
          onPressed: () => BeyanNavigatorGuard.safePop(context),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: goldPrimary.withValues(alpha: isDark ? 0.16 : 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.menu_book_rounded,
                color: isDark ? gold : const Color(0xFF0A463B),
                size: 18,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Namaz & Dua Rehberi',
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: titleColor,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // ── ÜST SEGMENT SEÇİCİ (3 SEKME) ────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: isDark ? Colors.black.withValues(alpha: 0.35) : const Color(0xFFEBE7DC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: goldPrimary.withValues(alpha: isDark ? 0.18 : 0.35)),
            ),
            child: Row(
              children: [
                _segmentTab(0, 'Namaz Kılınışı', Icons.accessibility_new_rounded, isDark),
                _segmentTab(1, 'Namaz Duaları', Icons.auto_stories_rounded, isDark),
                _segmentTab(2, 'Abdest Rehberi', Icons.water_drop_rounded, isDark),
              ],
            ),
          ),

          // ── SEKME İÇERİĞİ ───────────────────────────────────────
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: _buildTabContent(isDark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _segmentTab(int index, String label, IconData icon, bool isDark) {
    final isSelected = _activeTab == index;
    final gold = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A);
    final goldPrimary = BeyanColors.tone(0xFFD4AF37);

    return Expanded(
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _activeTab = index);
        },
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark ? goldPrimary.withValues(alpha: 0.22) : Colors.white)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? (isDark ? goldPrimary : goldPrimary.withValues(alpha: 0.55))
                  : Colors.transparent,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected ? gold : (isDark ? Colors.white60 : const Color(0xFF475B56)),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected
                      ? (isDark ? gold : const Color(0xFF0A463B))
                      : (isDark ? Colors.white70 : const Color(0xFF475B56)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabContent(bool isDark) {
    switch (_activeTab) {
      case 0:
        return _buildPrayerFlowTab(isDark);
      case 1:
        return _buildDuasLibraryTab(isDark);
      case 2:
        return _buildWuduGuideTab(isDark);
      default:
        return const SizedBox.shrink();
    }
  }

  // ════════════════════════════════════════════════════════════════
  // 1. SEKME: 5 VAKİT NAMAZ REHBERİ (ADIM ADIM REKAT AKIŞI)
  // ════════════════════════════════════════════════════════════════
  Widget _buildPrayerFlowTab(bool isDark) {
    final gold = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A);
    final goldPrimary = BeyanColors.tone(0xFFD4AF37);
    final cardBg = isDark ? BeyanColors.tone(0xFF072620) : Colors.white;
    final vakit = PrayerGuideVakit.allPrayers[_selectedVakitIndex];

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 30),
      children: [
        // Vakit Seçici Yatay Liste
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: List.generate(PrayerGuideVakit.allPrayers.length, (index) {
              final v = PrayerGuideVakit.allPrayers[index];
              final isSelected = _selectedVakitIndex == index;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(v.name),
                  selected: isSelected,
                  selectedColor: isDark
                      ? goldPrimary.withValues(alpha: 0.25)
                      : goldPrimary.withValues(alpha: 0.18),
                  backgroundColor: cardBg,
                  labelStyle: TextStyle(
                    color: isSelected
                        ? (isDark ? gold : const Color(0xFF0A463B))
                        : (isDark ? Colors.white70 : const Color(0xFF102420)),
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 13,
                  ),
                  side: BorderSide(
                    color: isSelected
                        ? goldPrimary
                        : (isDark ? Colors.white10 : goldPrimary.withValues(alpha: 0.30)),
                  ),
                  onSelected: (val) {
                    if (val) {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedVakitIndex = index);
                    }
                  },
                ),
              );
            }),
          ),
        ),

        const SizedBox(height: 14),

        // Vakit Bilgi Kartı
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [
                      cardBg,
                      BeyanColors.tone(0xFF041E19),
                    ]
                  : const [
                      Color(0xFFFFFFFF),
                      Color(0xFFF4F1E8),
                    ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: goldPrimary.withValues(alpha: isDark ? 0.25 : 0.40)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    vakit.name,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: isDark ? gold : const Color(0xFF0A463B),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: goldPrimary.withValues(alpha: isDark ? 0.2 : 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: goldPrimary.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      vakit.totalRakats,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: gold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Rekat Dağılımı: ${vakit.rakatsBreakdown}',
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? Colors.white : const Color(0xFF102420),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Vakti: ${vakit.timeWindow}',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.white.withValues(alpha: 0.6) : const Color(0xFF475B56),
                ),
              ),
              Divider(
                color: isDark ? Colors.white12 : const Color(0xFF0A463B).withValues(alpha: 0.10),
                height: 20,
              ),
              // Niyet
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.format_quote_rounded, color: gold, size: 20),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      vakit.intentionSample,
                      style: TextStyle(
                        fontStyle: FontStyle.italic,
                        fontSize: 12.5,
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.85)
                            : const Color(0xFF475B56),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Rekat Adımları
        ...vakit.rakats.map((rakat) {
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : goldPrimary.withValues(alpha: 0.30),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: goldPrimary.withValues(alpha: isDark ? 0.15 : 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check_circle_outline_rounded,
                        color: isDark ? gold : const Color(0xFF0A463B),
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      rakat.rakatTitle,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: isDark ? gold : const Color(0xFF0A463B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...rakat.steps.asMap().entries.map((entry) {
                  final idx = entry.key + 1;
                  final stepText = entry.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 20,
                          height: 20,
                          margin: const EdgeInsets.only(top: 2, right: 10),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.07)
                                : goldPrimary.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '$idx',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: gold,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            stepText,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.9)
                                  : const Color(0xFF102420),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          );
        }),
      ],
    );
  }

  // ════════════════════════════════════════════════════════════════
  // 2. SEKME: NAMAZ DUALARI & SÛRELERİ (SESLİ DİNLEME & ANLAMI)
  // ════════════════════════════════════════════════════════════════
  Widget _buildDuasLibraryTab(bool isDark) {
    final gold = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A);
    final goldPrimary = BeyanColors.tone(0xFFD4AF37);
    final cardBg = isDark ? BeyanColors.tone(0xFF072620) : Colors.white;

    final filteredDuas = _duaSearchQuery.isEmpty
        ? NamazDuaItem.allDuas
        : NamazDuaItem.allDuas.where((d) {
            final q = _duaSearchQuery;
            return d.title.toLowerCase().contains(q) ||
                   d.subtitle.toLowerCase().contains(q) ||
                   d.transliteration.toLowerCase().contains(q) ||
                   d.meaning.toLowerCase().contains(q);
          }).toList();

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
      children: [
        // Arama Kutusu
        TextField(
          onChanged: (val) => setState(() => _duaSearchQuery = val.trim().toLowerCase()),
          style: TextStyle(
            color: isDark ? Colors.white : const Color(0xFF102420),
            fontSize: 13.5,
          ),
          decoration: InputDecoration(
            hintText: 'Dua veya sûre ara (örn: Kunut, Sübhaneke)...',
            hintStyle: TextStyle(
              color: isDark ? Colors.white.withValues(alpha: 0.4) : const Color(0xFF475B56),
              fontSize: 12.5,
            ),
            prefixIcon: Icon(Icons.search_rounded, color: gold, size: 20),
            filled: true,
            fillColor: isDark ? cardBg.withValues(alpha: 0.7) : Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : goldPrimary.withValues(alpha: 0.30),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : goldPrimary.withValues(alpha: 0.30),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: goldPrimary),
            ),
          ),
        ),

        const SizedBox(height: 12),

        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? cardBg.withValues(alpha: 0.6) : const Color(0xFFF4F1E8),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : goldPrimary.withValues(alpha: 0.30),
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline_rounded, color: gold, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Namazda okunan tüm temel dualar, sûreler ve zikirler. Arapça hattı, okunuşu ve Diyanet meali ile ezberleyebilirsiniz.',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.75)
                        : const Color(0xFF475B56),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        if (filteredDuas.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                'Aradığınız dua veya sûre bulunamadı.',
                style: TextStyle(
                  color: isDark ? Colors.white.withValues(alpha: 0.5) : const Color(0xFF475B56),
                  fontSize: 13,
                ),
              ),
            ),
          )
        else
          ...filteredDuas.map((item) => _buildDuaCard(item, isDark)),
      ],
    );
  }

  Widget _buildDuaCard(NamazDuaItem item, bool isDark) {
    final gold = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A);
    final goldPrimary = BeyanColors.tone(0xFFD4AF37);
    final cardBg = isDark ? BeyanColors.tone(0xFF072620) : Colors.white;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: goldPrimary.withValues(alpha: isDark ? 0.18 : 0.35)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: item.id == 'subhaneke' || item.id == 'ettehiyyatu',
          iconColor: gold,
          collapsedIconColor: gold.withValues(alpha: 0.75),
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          title: Text(
            item.title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF102420),
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 2),
              Text(
                item.subtitle,
                style: TextStyle(fontSize: 12, color: gold),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.06)
                      : const Color(0xFFF4F1E8),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  item.whereRead,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.6)
                        : const Color(0xFF475B56),
                  ),
                ),
              ),
            ],
          ),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            Divider(color: isDark ? Colors.white12 : const Color(0xFF0A463B).withValues(alpha: 0.10)),

            // Arapça Metin
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? Colors.black.withValues(alpha: 0.3) : const Color(0xFFF4F1E8),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                item.arabic,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 21,
                  height: 1.8,
                  fontWeight: FontWeight.bold,
                  color: isDark ? const Color(0xFFFAFBF9) : const Color(0xFF0A463B),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Türkçe Okunuşu
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.record_voice_over_rounded, color: gold, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      'TÜRKÇE OKUNUŞU',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.1,
                        color: gold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  item.transliteration,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontStyle: FontStyle.italic,
                    height: 1.4,
                    color: isDark ? Colors.white : const Color(0xFF102420),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Türkçe Meali
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.translate_rounded, color: gold, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      'ANLAMI / MEALİ',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.1,
                        color: gold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  item.meaning,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.85)
                        : const Color(0xFF475B56),
                  ),
                ),
              ],
            ),

            if (item.virtue != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: goldPrimary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(Icons.stars_rounded, color: gold, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.virtue!,
                        style: TextStyle(fontSize: 11.5, color: gold),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Kopyalama Butonu
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                icon: Icon(
                  Icons.copy_rounded,
                  size: 15,
                  color: isDark ? Colors.white70 : const Color(0xFF0A463B),
                ),
                label: Text(
                  'Metni Kopyala',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white70 : const Color(0xFF0A463B),
                  ),
                ),
                onPressed: () {
                  Clipboard.setData(ClipboardData(
                    text: '${item.title}\n\n${item.arabic}\n\nOkunuşu: ${item.transliteration}\n\nMeali: ${item.meaning}',
                  ));
                  HapticFeedback.lightImpact();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Dua panoya kopyalandı.'),
                      duration: Duration(seconds: 2),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════
  // 3. SEKME: ABDEST, GUSÜL VE TEYEMMÜM REHBERİ
  // ════════════════════════════════════════════════════════════════
  Widget _buildWuduGuideTab(bool isDark) {
    final gold = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A);
    final goldPrimary = BeyanColors.tone(0xFFD4AF37);
    final cardBg = isDark ? BeyanColors.tone(0xFF072620) : Colors.white;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
      children: [
        // Abdestin 4 Farzı Kartı
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [
                      cardBg,
                      BeyanColors.tone(0xFF041E19),
                    ]
                  : const [
                      Color(0xFFFFFFFF),
                      Color(0xFFF4F1E8),
                    ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: goldPrimary.withValues(alpha: isDark ? 0.3 : 0.40)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.verified_rounded, color: isDark ? gold : const Color(0xFF0A463B), size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Abdestin 4 Farzı',
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? gold : const Color(0xFF0A463B),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _farzItem('1. Yüzü yıkamak (Alından çene altına, kulak memelerine kadar).', isDark),
              _farzItem('2. Kolları dirseklerle birlikte yıkamak.', isDark),
              _farzItem('3. Başın en az dörtte birini ıslak elle mesh etmek.', isDark),
              _farzItem('4. Ayakları topuklarla birlikte yıkamak.', isDark),
            ],
          ),
        ),

        const SizedBox(height: 16),

        Text(
          'SÜNNETE UYGUN ABDEST ALINIŞI',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.1,
            color: gold,
          ),
        ),
        const SizedBox(height: 10),

        _stepCard(1, 'Niyet & Eûzü Besmele', 'Niyet ettim Allah rızası için abdest almaya denir ve Eûzü Besmele çekilir. Eller bileklere kadar 3 defa yıkanır.', isDark),
        _stepCard(2, 'Ağza Su Verme (Mazmaza)', 'Sağ avuçla ağza 3 defa su alınır ve her defasında ağız çalkalanır (Misvak veya fırça kullanmak sünnettir).', isDark),
        _stepCard(3, 'Buruna Su Verme (İstinşak)', 'Sağ elle buruna 3 defa su çekilir ve sol elle sümkürülerek temizlenir.', isDark),
        _stepCard(4, 'Yüzü Yıkamak', 'Alın saç bitiminden çene altına, sağ kulaktan sol kulağa kadar tüm yüz 3 defa yıkanır.', isDark),
        _stepCard(5, 'Kolları Yıkamak', 'Önce sağ kol, sonra sol kol dirseklerle beraber 3\'er defa yıkanır.', isDark),
        _stepCard(6, 'Başı Mesh Etmek', 'Eller ıslatılır ve başın üst kısmı (en az dörtte biri) mesh edilir.', isDark),
        _stepCard(7, 'Kulak ve Boynu Mesh Etmek', 'Islak işaret parmaklarıyla kulağın içi, baş parmaklarla kulağın arkası ve elin tersiyle boyun mesh edilir.', isDark),
        _stepCard(8, 'Ayakları Yıkamak', 'Önce sağ ayak, sonra sol ayak parmak aralarından başlanarak topuk kemikleriyle birlikte 3 defa yıkanır.', isDark),

        const SizedBox(height: 16),

        // Gusül Abdesti Kartı
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.1)
                  : goldPrimary.withValues(alpha: 0.30),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.water_rounded, color: isDark ? gold : const Color(0xFF0A463B), size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Gusül (Boy) Abdestinin 3 Farzı',
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: isDark ? gold : const Color(0xFF0A463B),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _farzItem('1. Ağza bolca su verip boğaza kadar çalkalamak (Mazmaza).', isDark),
              _farzItem('2. Buruna bolca su çekip temizlemek (İstinşak).', isDark),
              _farzItem('3. Bütün vücudu iğne ucu kadar kuru yer kalmayacak şekilde yıkamak.', isDark),
            ],
          ),
        ),
      ],
    );
  }

  Widget _farzItem(String text, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.check_circle_rounded,
            color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A),
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                height: 1.35,
                color: isDark
                    ? Colors.white.withValues(alpha: 0.9)
                    : const Color(0xFF102420),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepCard(int number, String title, String desc, bool isDark) {
    final gold = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A);
    final cardBg = isDark ? BeyanColors.tone(0xFF072620) : Colors.white;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.30),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 0.18 : 0.14),
              shape: BoxShape.circle,
              border: Border.all(color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.4)),
            ),
            child: Center(
              child: Text(
                '$number',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: gold),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF102420),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  desc,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.8)
                        : const Color(0xFF475B56),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
