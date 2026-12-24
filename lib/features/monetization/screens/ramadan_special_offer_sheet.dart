import 'package:islamic_app/core/utils/navigator_guard.dart';
import 'package:islamic_app/core/theme/beyan_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_strings.dart';
import '../models/premium_product.dart';
import '../providers/premium_provider.dart';
import '../services/premium_service.dart';

/// Ramazan-ı Şerif ve Kadir Gecesi %50 Özel Teklif Pop-up Ekranı
class RamadanSpecialOfferSheet extends ConsumerStatefulWidget {
  const RamadanSpecialOfferSheet({super.key});

  static Future<void> show(BuildContext context) async {
    // Free v1.0 release: Tüm özellikler ücretsiz ve açık olduğu için gösterilmez.
    return;
  }

  @override
  ConsumerState<RamadanSpecialOfferSheet> createState() =>
      _RamadanSpecialOfferSheetState();
}

class _RamadanSpecialOfferSheetState
    extends ConsumerState<RamadanSpecialOfferSheet> {
  bool _isLoading = false;

  Future<void> _purchaseLifetime() async {
    HapticFeedback.mediumImpact();
    setState(() => _isLoading = true);
    try {
      final success =
          await PremiumService.instance.buyTier(PremiumTier.lifetime);
      if (!success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Satın alma başlatılamadı. Lütfen App Store / Play Store bağlantınızı kontrol edin.'),
            backgroundColor: BeyanColors.tone(0xFF033E35),
          ),
        );
      } else if (mounted) {
        BeyanNavigatorGuard.safePop(context);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _restore() async {
    HapticFeedback.lightImpact();
    setState(() => _isLoading = true);
    try {
      final success = await PremiumService.instance.restorePurchases();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(success ? 'Satın alımlar başarıyla geri yüklendi.' : 'Önceki bir satın alım bulunamadı.'),
            backgroundColor: BeyanColors.tone(0xFF033E35),
          ),
        );
        if (success) BeyanNavigatorGuard.safePop(context);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final strings = ref.watch(appStringsProvider);
    final isPremium = ref.watch(premiumProvider).isPremium;
    final titleColor = isDark ? Colors.white : const Color(0xFF102420);
    final mutedColor = isDark ? Colors.white.withValues(alpha: 0.75) : const Color(0xFF475B56);
    final accentGold = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A);

    // Fiyat: Standart Ömür Boyu ₺499,99 -> %50 Ramazan İndirimi ile ₺249,99
    const originalPriceStr = '₺499,99';
    const discountedPriceStr = '₺249,99';

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      decoration: BoxDecoration(
        color: isDark ? BeyanColors.tone(0xFF021713) : const Color(0xFFF6F4EE),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border(
          top: BorderSide(
            color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFFD4AF37),
            width: 1.8,
          ),
          left: BorderSide(
            color: isDark
                ? BeyanColors.tone(0xFFD4AF37)
                : const Color(0xFFD4AF37).withValues(alpha: 0.45),
            width: 0.8,
          ),
          right: BorderSide(
            color: isDark
                ? BeyanColors.tone(0xFFD4AF37)
                : const Color(0xFFD4AF37).withValues(alpha: 0.45),
            width: 0.8,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black : const Color(0xFF0A463B).withValues(alpha: 0.14),
            blurRadius: isDark ? 40 : 28,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Tutamaç
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white24
                        : const Color(0xFF0A463B).withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // ── Hilal ve Yıldız Lüks Başlık Rozeti ───────────────────────
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? const [Color(0xFF2A1C04), Color(0xFF140D02)]
                          : const [Color(0xFFFFFDF7), Color(0xFFF3EBDA)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark
                          ? BeyanColors.tone(0xFFFFDF7A)
                          : const Color(0xFFD4AF37).withValues(alpha: 0.55),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFFD4AF37))
                            .withValues(alpha: isDark ? 0.25 : 0.18),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('🌙', style: TextStyle(fontSize: 16)),
                      const SizedBox(width: 8),
                      Text(
                        'RAMAZAN-I ŞERİF & KADİR GECESİ ÖZEL',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: accentGold,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              Text(
                'Ömür Boyu Sahip Ol\n%50 Ramazan İndirimi',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: titleColor,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 8),

              Text(
                'Bir kez ödeyin, bir daha asla abonelik ücreti ödemeyin. Tüm Ramazan widget\'ları, 30 cüz hatim takibi ve Kâbe ezan makamları ömür boyu sizin olsun.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: mutedColor,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 22),

              // ── Ramazan Özel Avantajları ──────────────────────────────────
              _buildFeatureItem(
                isDark: isDark,
                icon: Icons.hourglass_top_rounded,
                title: 'İftar & Sahur Kilit Ekranı Canlı Takip',
                subtitle: 'İftara ve sahura ne kadar kaldığını telefon kilidini açmadan anlık görün.',
              ),
              _buildFeatureItem(
                isDark: isDark,
                icon: Icons.auto_stories_rounded,
                title: '30 Günde Hatim Takipçisi',
                subtitle: 'Tüm cüzlerinizi eksiksiz takip edin, sayfa numaraları ve hatim duasıyla tamamlayın.',
              ),
              _buildFeatureItem(
                isDark: isDark,
                icon: Icons.volume_up_rounded,
                title: 'Mekke & Medine Kâbe Ezan Makamları',
                subtitle: 'Harem-i Şerif ve Ravza-i Mutahhara müezzinlerinin sesleriyle vaktin huzurunu yaşayın.',
              ),
              _buildFeatureItem(
                isDark: isDark,
                icon: Icons.block_rounded,
                title: '%100 Reklamsız Huşû Deneyimi',
                subtitle: 'Sıfır reklam, sıfır dikkat dağıtıcı unsur ile saf ibadet ortamı.',
              ),
              const SizedBox(height: 14),

              // ── Fiyatlandırma Kutusu ──────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [
                            BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.15),
                            BeyanColors.tone(0xFFFFDF7A).withValues(alpha: 0.05),
                          ]
                        : const [
                            Color(0xFFFFFFFF),
                            Color(0xFFF3EBDA),
                          ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFFD4AF37),
                    width: 1.4,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ÖMÜR BOYU ERİŞİM',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: accentGold,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Tek Seferlik Ödeme',
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? Colors.white70 : const Color(0xFF475B56),
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              originalPriceStr,
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark ? Colors.white54 : const Color(0xFF475B56),
                                decoration: TextDecoration.lineThrough,
                                decorationColor: const Color(0xFFFF6B6B),
                                decorationThickness: 2,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              discountedPriceStr,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF0A463B),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '%50 Ramazan İndirimi',
                          style: TextStyle(
                            fontSize: 11,
                            color: accentGold,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // ── Satın Alma Butonu ────────────────────────────────────────
              if (isPremium)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: isDark ? BeyanColors.tone(0xFF0F5A47) : const Color(0xFF0A463B),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Center(
                    child: Text(
                      '👑 Zaten Beyân Premium Üyesisiniz',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                )
              else
                InkWell(
                  onTap: _isLoading ? null : _purchaseLifetime,
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    height: 54,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          BeyanColors.tone(0xFFFFDF7A),
                          BeyanColors.tone(0xFFD4AF37),
                          BeyanColors.tone(0xFF997A15),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 0.4 : 0.28),
                          blurRadius: 18,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: _isLoading
                          ? SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                color: BeyanColors.tone(0xFF071F1B),
                                strokeWidth: 2.5,
                              ),
                            )
                          : Text(
                              'Hemen ₺249,99\'a Sahip Ol ➔',
                              style: TextStyle(
                                color: BeyanColors.tone(0xFF071F1B),
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.3,
                              ),
                            ),
                    ),
                  ),
                ),
              const SizedBox(height: 12),

              // ── Geri Yükle & Belki Daha Sonra ────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: _restore,
                    child: Text(
                      strings.restorePurchases,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.6)
                            : const Color(0xFF475B56),
                      ),
                    ),
                  ),
                  Text(
                    '•',
                    style: TextStyle(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.4)
                          : const Color(0xFF475B56).withValues(alpha: 0.5),
                    ),
                  ),
                  TextButton(
                    onPressed: () => BeyanNavigatorGuard.safePop(context),
                    child: Text(
                      'Belki Daha Sonra',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.6)
                            : const Color(0xFF475B56),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureItem({
    required bool isDark,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isDark
                  ? BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.15)
                  : const Color(0xFFFFFFFF),
              shape: BoxShape.circle,
              border: Border.all(
                color: isDark
                    ? BeyanColors.tone(0xFFFFDF7A).withValues(alpha: 0.4)
                    : const Color(0xFFD4AF37).withValues(alpha: 0.45),
                width: 1,
              ),
            ),
            child: Icon(
              icon,
              color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A),
              size: 18,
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
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF102420),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.7)
                        : const Color(0xFF475B56),
                    height: 1.3,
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
