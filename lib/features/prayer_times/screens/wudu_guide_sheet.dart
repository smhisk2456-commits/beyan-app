import 'package:islamic_app/core/utils/navigator_guard.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/beyan_colors.dart';
import '../models/wudu_guide_model.dart';

/// Abdest Rehberi Bottom Sheet (Namaz Abdesti, Gusül, Teyemmüm ve Hükümler)
class WuduGuideSheet extends ConsumerStatefulWidget {
  final int initialTabIndex;

  const WuduGuideSheet({
    super.key,
    this.initialTabIndex = 0,
  });

  static void show(BuildContext context, [int initialTab = 0]) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      isDismissible: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (_) => WuduGuideSheet(initialTabIndex: initialTab),
    );
  }

  @override
  ConsumerState<WuduGuideSheet> createState() => _WuduGuideSheetState();
}

class _WuduGuideSheetState extends ConsumerState<WuduGuideSheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTabIndex,
    );
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        HapticFeedback.selectionClick();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final lang = strings.language;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final namazSteps = WuduGuideData.getNamazWuduSteps(lang);
    final ghuslSteps = WuduGuideData.getGhuslSteps(lang);
    final tayammumSteps = WuduGuideData.getTayammumSteps(lang);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      decoration: BoxDecoration(
        color: isDark ? BeyanColors.tone(0xFF01241E) : const Color(0xFFF6F4EE),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: BeyanColors.tone(0xFFD4AF37), width: 1.8),
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black54 : const Color(0xFF0A463B).withValues(alpha: 0.14),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            // Üst Tutma Çubuğu (Aşağı kaydırarak veya dokunarak kapatma)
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
                      color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(2.5),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),

            // Başlık Barı
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: isDark
                          ? LinearGradient(
                              colors: [
                                BeyanColors.tone(0xFF005A4C),
                                BeyanColors.tone(0xFF002923),
                              ],
                            )
                          : const LinearGradient(
                              colors: [
                                Color(0xFFFFFFFF),
                                Color(0xFFF4F1E8),
                              ],
                            ),
                      border: Border.all(
                        color: isDark
                            ? BeyanColors.tone(0xFFFFDF7A).withValues(alpha: 0.7)
                            : const Color(0xFFD4AF37).withValues(alpha: 0.45),
                        width: 1.2,
                      ),
                    ),
                    child: const Center(
                      child: Text('💧', style: TextStyle(fontSize: 20)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Abdest Rehberi',
                          style: TextStyle(
                            color: isDark ? Colors.white : const Color(0xFF102420),
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Hükmî ve Manevi Temizlik Ölçüleri',
                          style: TextStyle(
                            color: isDark
                                ? BeyanColors.tone(0xFFFFDF7A).withValues(alpha: 0.85)
                                : const Color(0xFF8A6B1A),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => BeyanNavigatorGuard.safePop(context),
                    icon: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.white,
                        border: isDark
                            ? null
                            : Border.all(color: const Color(0xFFD4AF37).withValues(alpha: 0.35)),
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        color: isDark ? Colors.white70 : const Color(0xFF102420),
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            // ── Sekme Çubuğu (Tabs) ──────────────────────────────────
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark
                      ? Colors.white10
                      : const Color(0xFFD4AF37).withValues(alpha: 0.35),
                ),
              ),
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  color: BeyanColors.tone(0xFFD4AF37),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.35),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                labelColor: isDark ? BeyanColors.tone(0xFF01201B) : const Color(0xFF0A1F1B),
                unselectedLabelColor: isDark ? Colors.white70 : const Color(0xFF475B56),
                labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal, fontSize: 13),
                tabs: const [
                  Tab(text: 'Namaz Abdesti'),
                  Tab(text: 'Gusül (Boy)'),
                  Tab(text: 'Teyemmüm'),
                  Tab(text: 'Bozan Haller'),
                ],
              ),
            ),

            const SizedBox(height: 10),
            Divider(
              color: isDark ? Colors.white12 : const Color(0xFFD4AF37).withValues(alpha: 0.25),
              height: 1,
            ),

            // ── Sekme İçerikleri ─────────────────────────────────────
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // 1. Namaz Abdesti
                  _buildStepListView(namazSteps, isDark),

                  // 2. Gusül (Boy Abdesti)
                  _buildStepListView(ghuslSteps, isDark),

                  // 3. Teyemmüm
                  _buildStepListView(tayammumSteps, isDark),

                  // 4. Abdesti Bozan & Bozmayan Durumlar
                  _buildNullifiersView(isDark),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepListView(List<WuduStep> steps, bool isDark) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      itemCount: steps.length,
      itemBuilder: (context, index) {
        final step = steps[index];
        return _buildStepCard(step, isDark);
      },
    );
  }

  Widget _buildStepCard(WuduStep step, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: step.isFard
              ? (isDark
                  ? BeyanColors.tone(0xFFFFDF7A).withValues(alpha: 0.5)
                  : const Color(0xFFD4AF37).withValues(alpha: 0.6))
              : (isDark
                  ? Colors.white12
                  : const Color(0xFFD4AF37).withValues(alpha: 0.25)),
          width: step.isFard ? 1.4 : 1.0,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Üst Satır: Numara + Başlık + Farz/Sünnet Rozeti
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: step.isFard
                        ? RadialGradient(
                            colors: [
                              BeyanColors.tone(0xFFFFDF7A),
                              BeyanColors.tone(0xFFD4AF37),
                            ],
                          )
                        : RadialGradient(
                            colors: isDark
                                ? [
                                    BeyanColors.tone(0xFF056E5D),
                                    BeyanColors.tone(0xFF02362E),
                                  ]
                                : const [
                                    Color(0xFF0A463B),
                                    Color(0xFF0A463B),
                                  ],
                          ),
                    border: Border.all(
                      color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFFD4AF37),
                      width: 1,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '${step.stepNumber}',
                      style: TextStyle(
                        color: step.isFard
                            ? (isDark ? BeyanColors.tone(0xFF01201B) : const Color(0xFF0A1F1B))
                            : Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    step.title,
                    style: TextStyle(
                      color: isDark ? Colors.white : const Color(0xFF102420),
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: step.isFard
                        ? BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 0.2 : 0.16)
                        : (isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : const Color(0xFFF4F1E8)),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: step.isFard
                          ? (isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A).withValues(alpha: 0.6))
                          : (isDark
                              ? Colors.white24
                              : const Color(0xFFD4AF37).withValues(alpha: 0.3)),
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    step.isFard ? 'FARZ' : 'SÜNNET',
                    style: TextStyle(
                      color: step.isFard
                          ? (isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A))
                          : (isDark ? Colors.white70 : const Color(0xFF475B56)),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Açıklama
            Text(
              step.description,
              style: TextStyle(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.88)
                    : const Color(0xFF475B56),
                fontSize: 13,
                height: 1.45,
              ),
            ),

            // Varsa Arapça Dua & Meal
            if (step.arabicDua != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDark ? BeyanColors.tone(0xFF011A16) : const Color(0xFFF4F1E8),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      step.arabicDua!,
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 18,
                        color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF0A463B),
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                    ),
                    if (step.transliteration != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        step.transliteration!,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontStyle: FontStyle.italic,
                          color: isDark ? Colors.white70 : const Color(0xFF475B56),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    if (step.duaMeaning != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        step.duaMeaning!,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: isDark
                              ? BeyanColors.tone(0xFFFFDF7A).withValues(alpha: 0.85)
                              : const Color(0xFF8A6B1A),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            ],

            // Varsa Önemli İpucu (Tip)
            if (step.tip != null) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 15,
                    color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      step.tip!,
                      style: TextStyle(
                        color: isDark
                            ? BeyanColors.tone(0xFFFFDF7A).withValues(alpha: 0.8)
                            : const Color(0xFF8A6B1A),
                        fontSize: 11.5,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildNullifiersView(bool isDark) {
    final redInk = isDark ? Colors.redAccent.shade100 : Colors.red.shade800;
    final greenInk = isDark ? Colors.greenAccent.shade100 : const Color(0xFF0A463B);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      children: [
        // Bozan Haller Kartı
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? Colors.red.withValues(alpha: 0.08) : const Color(0xFFFFF5F5),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark
                  ? Colors.redAccent.withValues(alpha: 0.35)
                  : Colors.red.shade300.withValues(alpha: 0.65),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.cancel_rounded, color: redInk, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Abdesti Bozan Başlıca Durumlar',
                    style: TextStyle(
                      color: redInk,
                      fontWeight: FontWeight.bold,
                      fontSize: 14.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...WuduGuideData.nullifiers.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('• ', style: TextStyle(color: redInk, fontSize: 16)),
                      Expanded(
                        child: Text(
                          item,
                          style: TextStyle(
                            color: isDark ? Colors.white : const Color(0xFF102420),
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Bozmayan Yanılgılar Kartı
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? Colors.green.withValues(alpha: 0.08) : const Color(0xFFF3FAF7),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark
                  ? Colors.greenAccent.withValues(alpha: 0.35)
                  : const Color(0xFF0A463B).withValues(alpha: 0.3),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: greenInk, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Abdesti Bozmayan Yaygın Yanılgılar',
                    style: TextStyle(
                      color: greenInk,
                      fontWeight: FontWeight.bold,
                      fontSize: 14.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...WuduGuideData.nonNullifiers.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('✓ ', style: TextStyle(color: greenInk, fontSize: 15)),
                      Expanded(
                        child: Text(
                          item,
                          style: TextStyle(
                            color: isDark ? Colors.white : const Color(0xFF102420),
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
