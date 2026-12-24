import 'package:islamic_app/core/utils/navigator_guard.dart';
import 'package:islamic_app/core/theme/beyan_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/app_strings.dart';
import '../models/premium_product.dart';
import '../providers/premium_provider.dart';
import '../services/premium_service.dart';

/// Lüks Beyân Premium Satın Alma & Ücretsiz Deneme Ekranı
///
/// Ana Premium Kozları:
/// 1. Kilit Ekranı & Ana Ekran Canlı Widget'ları
/// 2. Tüm Ezan Makamları & Meşhur Müezzinler
/// 3. %100 Reklamsız Huşû Dolu Deneyim
/// 4. Lüks Gece & OLED Temaları
///
/// Öne Çıkan Paketler:
/// - Yıllık Plan (3 Gün Ücretsiz Deneme ile - En Popüler)
/// - Ömür Boyu Sahip Ol (Tek Seferlik Ödeme - En Avantajlı)
class OnboardingTrialPaywallScreen extends ConsumerStatefulWidget {
  final bool isDismissible;
  final VoidCallback? onDismiss;

  const OnboardingTrialPaywallScreen({
    super.key,
    this.isDismissible = true,
    this.onDismiss,
  });

  static Future<void> show(
    BuildContext context, {
    bool isDismissible = true,
    VoidCallback? onDismiss,
  }) async {
    // v1.0 sürümünde tüm özellikler ücretsiz sunulur; satın alma paywall'u açılmaz.
    if (onDismiss != null) onDismiss();
    return;
  }

  @override
  ConsumerState<OnboardingTrialPaywallScreen> createState() =>
      _OnboardingTrialPaywallScreenState();
}

class _OnboardingTrialPaywallScreenState
    extends ConsumerState<OnboardingTrialPaywallScreen> {
  // Varsayılan olarak Yıllık (3 gün denemeli) seçili
  PremiumTier _selectedTier = PremiumTier.yearly;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Ekran açıldığı an ilk açılış durumunu hemen kaydet.
    // Böylece uygulama her yeniden açıldığında tekrar zorla ekrana gelmez!
    PremiumService.instance.markLaunchPaywallSeen();
  }

  void _close() {
    PremiumService.instance.markLaunchPaywallSeen();
    if (widget.onDismiss != null) {
      widget.onDismiss!();
    } else if (mounted && Navigator.of(context).canPop()) {
      BeyanNavigatorGuard.safePop(context);
    }
  }

  String _t(AppLanguage lang, {required String tr, required String en, required String ar, String? id}) {
    switch (lang) {
      case AppLanguage.turkish:
        return tr;
      case AppLanguage.arabic:
      case AppLanguage.urdu:
        return ar;
      case AppLanguage.indonesian:
        return id ?? en;
      default:
        return en;
    }
  }

  Future<void> _startPurchase() async {
    HapticFeedback.mediumImpact();
    setState(() => _isLoading = true);

    try {
      // 1. Eğer yıllık paket seçildiyse 3 günlük ücretsiz denemeyi yerel olarak aktifleştir
      if (_selectedTier == PremiumTier.yearly) {
        await ref.read(premiumProvider.notifier).activateFreeTrial();
      } else {
        await PremiumService.instance.markLaunchPaywallSeen();
      }

      // 2. Uygulama içi satın alma akışını mağazaya gönder
      await ref.read(premiumProvider.notifier).buyTier(_selectedTier);

      if (mounted) {
        final strings = ref.read(appStringsProvider);
        final lang = strings.language;
        final successMsg = _selectedTier == PremiumTier.yearly
            ? _t(lang,
                tr: '3 Günlük Ücretsiz Denemeniz Başlatıldı!',
                en: 'Your 3-day free trial has started!',
                ar: 'بدأت تجربتك المجانية لـ ٣ أيام!',
                id: 'Uji coba gratis 3 hari Anda telah dimulai!')
            : (_selectedTier == PremiumTier.lifetime
                ? _t(lang,
                    tr: 'Ömür Boyu Üyeliğiniz Başlatılıyor!',
                    en: 'Activating your lifetime membership!',
                    ar: 'جاري تفعيل عضويتك مدى الحياة!',
                    id: 'Mengaktifkan keanggotaan seumur hidup Anda!')
                : _t(lang,
                    tr: 'Aboneliğiniz Başlatılıyor!',
                    en: 'Starting your subscription!',
                    ar: 'جاري بدء اشتراكك!',
                    id: 'Memulai langganan Anda!'));

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: BeyanColors.tone(0xFFFFDF7A)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(successMsg),
                ),
              ],
            ),
            backgroundColor: BeyanColors.tone(0xFF033E35),
            behavior: SnackBarBehavior.floating,
          ),
        );
        _close();
      }
    } catch (e) {
      debugPrint('Satın alma başlatma hatası: $e');
      if (mounted) {
        _close();
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _restore() async {
    HapticFeedback.lightImpact();
    setState(() => _isLoading = true);
    final success = await ref.read(premiumProvider.notifier).restorePurchases();
    if (mounted) {
      setState(() => _isLoading = false);
      final strings = ref.read(appStringsProvider);
      final lang = strings.language;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? _t(lang,
                    tr: 'Satın alımlarınız başarıyla geri yüklendi!',
                    en: 'Purchases restored successfully!',
                    ar: 'تم استعادة مشترياتك بنجاح!',
                    id: 'Pembelian Anda berhasil dipulihkan!')
                : _t(lang,
                    tr: 'Aktif bir abonelik bulunamadı.',
                    en: 'No active subscription found.',
                    ar: 'لم يتم العثور على اشتراك نشط.',
                    id: 'Tidak ada langganan aktif yang ditemukan.'),
          ),
          backgroundColor: BeyanColors.tone(0xFF033E35),
          behavior: SnackBarBehavior.floating,
        ),
      );
      if (success) _close();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final strings = ref.watch(appStringsProvider);
    final now = DateTime.now();
    final billingStartDate = now.add(const Duration(days: 3));
    final billingDateFormatted =
        DateFormat('d MMM yyyy', strings.language.code).format(billingStartDate);
    final titleColor = isDark ? Colors.white : const Color(0xFF102420);
    final mutedColor = isDark ? Colors.white.withValues(alpha: 0.72) : const Color(0xFF475B56);
    final accentGold = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A);

    return Scaffold(
      backgroundColor: isDark ? BeyanColors.tone(0xFF021612) : const Color(0xFFF6F4EE),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? [
                    BeyanColors.tone(0xFF011410),
                    BeyanColors.tone(0xFF04261F),
                    BeyanColors.tone(0xFF011511),
                  ]
                : const [
                    Color(0xFFFFFFFE),
                    Color(0xFFF6F4EE),
                    Color(0xFFF2EEE4),
                  ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // ── Üst Çubuk (Geri Yükle & Kapat Butonu) ────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(
                  children: [
                    // Geri Yükle Butonu (Apple Kuralı)
                    TextButton(
                      onPressed: _restore,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        strings.restorePurchases,
                        style: TextStyle(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.65)
                              : const Color(0xFF475B56),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Spacer(),
                    // Kapat (✕) Butonu
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: _close,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.1)
                              : const Color(0xFF0A463B).withValues(alpha: 0.08),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          color: isDark ? Colors.white70 : const Color(0xFF102420),
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Kaydırılabilir Gövde ─────────────────────────────────────────
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 6, 22, 20),
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ── Lüks İkon & Başlık ───────────────────────────────────
                      Center(
                        child: Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                BeyanColors.tone(0xFFFFDF7A),
                                BeyanColors.tone(0xFFD4AF37),
                                BeyanColors.tone(0xFF997A15),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.35),
                                blurRadius: 20,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.workspace_premium_rounded,
                            color: BeyanColors.tone(0xFF071F1B),
                            size: 32,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      Text(
                        strings.paywallTitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: titleColor,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        strings.paywallSubtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: mutedColor,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 22),

                      // ── Ana Premium Kozları (AI Rehber & Makam Öncelikli) ────────
                      _buildFeatureRow(
                        isDark: isDark,
                        icon: Icons.auto_awesome_rounded,
                        tag: _t(strings.language,
                            tr: 'ÖNE ÇIKAN',
                            en: 'FEATURED',
                            ar: 'مميز',
                            id: 'UNGGULAN'),
                        title: strings.paywallFeatWidgets,
                        subtitle: strings.paywallFeatWidgetsDesc,
                      ),
                      const SizedBox(height: 12),
                      _buildFeatureRow(
                        isDark: isDark,
                        icon: Icons.volume_up_rounded,
                        tag: _t(strings.language,
                            tr: 'LÜKS SES',
                            en: 'PREMIUM AUDIO',
                            ar: 'صوت فاخر',
                            id: 'AUDIO PREMIUM'),
                        title: strings.paywallFeatMakams,
                        subtitle: strings.paywallFeatMakamsDesc,
                      ),
                      const SizedBox(height: 12),
                      _buildFeatureRow(
                        isDark: isDark,
                        icon: Icons.block_rounded,
                        tag: null,
                        title: strings.paywallFeatAdFree,
                        subtitle: strings.paywallFeatAdFreeDesc,
                      ),
                      const SizedBox(height: 12),
                      _buildFeatureRow(
                        isDark: isDark,
                        icon: Icons.dark_mode_rounded,
                        tag: null,
                        title: strings.paywallFeatThemes,
                        subtitle: strings.paywallFeatThemesDesc,
                      ),
                      const SizedBox(height: 24),

                      // ── Dinamik Süreç / Güvence Çizelgesi ────────────────────
                      if (_selectedTier == PremiumTier.yearly) ...[
                        _buildTimelineStep(
                          isDark: isDark,
                          icon: Icons.lock_open_rounded,
                          title: _t(strings.language,
                              tr: 'Bugün: Tüm Kilitler Açılır',
                              en: 'Today: All Features Unlocked',
                              ar: 'اليوم: فتح جميع الميزات',
                              id: 'Hari Ini: Semua Fitur Terbuka'),
                          subtitle: _t(strings.language,
                              tr: 'Sınırsız AI İslami Rehber, tüm ezan makamları ve lüks temalar anında aktif.',
                              en: 'Unlimited AI Islamic Guide, adhan makams, and luxury themes active.',
                              ar: 'المساعد الإسلامي الذكي، مقامات الأذان، والمظاهر الفاخرة فعالة.',
                              id: 'Asisten AI Islami tanpa batas, makam adzan, dan tema mewah langsung aktif.'),
                          isLast: false,
                        ),
                        _buildTimelineStep(
                          isDark: isDark,
                          icon: Icons.notifications_active_outlined,
                          title: _t(strings.language,
                              tr: '2 Gün İçinde: Hatırlatma',
                              en: 'In 2 Days: Gentle Reminder',
                              ar: 'خلال يومين: تذكير لطيف',
                              id: 'Dalam 2 Hari: Pengingat'),
                          subtitle: _t(strings.language,
                              tr: 'Deneme sürenizin bitmek üzere olduğunu size bildireceğiz.',
                              en: 'We will notify you that your free trial is ending.',
                              ar: 'سننبهك بأن فترتك التجريبية أوشكت على الانتهاء.',
                              id: 'Kami akan mengingatkan bahwa masa uji coba gratis Anda akan berakhir.'),
                          isLast: false,
                        ),
                        _buildTimelineStep(
                          isDark: isDark,
                          icon: Icons.check_circle_outline_rounded,
                          title: _t(strings.language,
                              tr: '3. Gün: Faturalandırma Başlar',
                              en: 'Day 3: Billing Begins',
                              ar: 'اليوم الثالث: بدء الفوترة',
                              id: 'Hari ke-3: Penagihan Dimulai'),
                          subtitle: _t(strings.language,
                              tr: '$billingDateFormatted tarihine kadar dilediğiniz an tek tıkla iptal edebilirsiniz.',
                              en: 'Cancel anytime before $billingDateFormatted in App Store settings.',
                              ar: 'يمكنك الإلغاء في أي وقت قبل $billingDateFormatted من إعدادات المتجر.',
                              id: 'Batalkan kapan saja sebelum $billingDateFormatted di pengaturan App Store.'),
                          isLast: true,
                        ),
                      ] else if (_selectedTier == PremiumTier.lifetime) ...[
                        _buildTimelineStep(
                          isDark: isDark,
                          icon: Icons.all_inclusive_rounded,
                          title: _t(strings.language,
                              tr: 'Ömür Boyu Tek Seferlik Ödeme',
                              en: 'Lifetime One-Time Purchase',
                              ar: 'شراء لمرة واحدة مدى الحياة',
                              id: 'Pembelian Sekali Seumur Hidup'),
                          subtitle: _t(strings.language,
                              tr: 'Asla yinelenen abonelik ücreti yok. Bir kez ödeyin, sonsuza dek kullanın.',
                              en: 'No recurring subscriptions ever. Pay once, enjoy forever.',
                              ar: 'لا توجد اشتراكات متكررة أبداً. ادفع مرة واستمتع للأبد.',
                              id: 'Tanpa biaya langganan berulang. Bayar sekali, nikmati selamanya.'),
                          isLast: false,
                        ),
                        _buildTimelineStep(
                          isDark: isDark,
                          icon: Icons.verified_rounded,
                          title: _t(strings.language,
                              tr: 'Gelecek Tüm Güncellemeler Dahil',
                              en: 'All Future Updates Included',
                              ar: 'جميع التحديثات المستقبلية مشمولة',
                              id: 'Termasuk Semua Pembaruan Mendatang'),
                          subtitle: _t(strings.language,
                              tr: 'Gelecekte eklenecek yeni ezan makamları ve widget\'lar ücretsiz.',
                              en: 'Upcoming adhan makams and widget designs are free.',
                              ar: 'المقامات والأدوات الجديدة مستقبلاً مجاناً بالكامل.',
                              id: 'Makam adzan dan desain widget baru di masa mendatang gratis.'),
                          isLast: true,
                        ),
                      ] else ...[
                        _buildTimelineStep(
                          isDark: isDark,
                          icon: Icons.calendar_month_rounded,
                          title: _t(strings.language,
                              tr: 'Aylık Esnek Kullanım',
                              en: 'Flexible Monthly Access',
                              ar: 'استخدام شهري مرن',
                              id: 'Akses Bulanan Fleksibel'),
                          subtitle: _t(strings.language,
                              tr: 'Ayda ₺49,99. İstediğiniz ay durdurup devam ettirebilirsiniz.',
                              en: '₺49.99 / month. Pause or cancel whenever you wish.',
                              ar: 'مرونة كاملة في الإلغاء أو التجديد شهرياً.',
                              id: '₺49,99 / bulan. Jeda atau batalkan kapan saja Anda inginkan.'),
                          isLast: true,
                        ),
                      ],

                      const SizedBox(height: 24),

                      // ── Paket Seçim Kartları (Aylık • Yıllık • Ömür Boyu) ────
                      // 1. Aylık Kart
                      _buildPricingCard(
                        isDark: isDark,
                        subBadge: _t(strings.language,
                            tr: 'İstediğin zaman iptal',
                            en: 'Cancel anytime',
                            ar: 'إلغاء في أي وقت',
                            id: 'Batalkan kapan saja'),
                        title: strings.planMonthly,
                        price: '₺49,99',
                        totalPrice: _t(strings.language,
                            tr: '/ay', en: '/month', ar: '/شهر', id: '/bulan'),
                        isSelected: _selectedTier == PremiumTier.monthly,
                        onTap: () => setState(() => _selectedTier = PremiumTier.monthly),
                      ),
                      const SizedBox(height: 16),

                      // 2. Yıllık Kart (3 Gün Deneme - En Popüler)
                      _buildPricingCard(
                        isDark: isDark,
                        topBadge: '${strings.badgeMostPopular} • %60',
                        subBadge: strings.badgeFreeTrial,
                        title: strings.planYearly,
                        price: _t(strings.language,
                            tr: '₺19,99 /ay',
                            en: '₺19.99 /mo',
                            ar: '١٩.٩٩ ₺ /شهر',
                            id: '₺19,99 /bln'),
                        oldPrice: '₺599,88',
                        totalPrice: _t(strings.language,
                            tr: '₺299,99 /yıl',
                            en: '₺299.99 /year',
                            ar: '٢٩٩.٩٩ ₺ /سنة',
                            id: '₺299,99 /tahun'),
                        isSelected: _selectedTier == PremiumTier.yearly,
                        onTap: () => setState(() => _selectedTier = PremiumTier.yearly),
                      ),
                      const SizedBox(height: 16),

                      // 3. Ömür Boyu Kart (Sonsuz Erişim - En Avantajlı)
                      _buildPricingCard(
                        isDark: isDark,
                        topBadge: strings.badgeBestValue,
                        subBadge: strings.badgeNoSubscription,
                        title: strings.planLifetime,
                        price: '₺499,99',
                        totalPrice: _t(strings.language,
                            tr: 'Tek Seferlik',
                            en: 'One-Time',
                            ar: 'دفعة واحدة',
                            id: 'Sekali Bayar'),
                        isSelected: _selectedTier == PremiumTier.lifetime,
                        onTap: () => setState(() => _selectedTier = PremiumTier.lifetime),
                      ),

                      const SizedBox(height: 14),

                      // Güvence Bildirimi
                      Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _selectedTier == PremiumTier.lifetime
                                  ? Icons.all_inclusive_rounded
                                  : Icons.check_circle_outline_rounded,
                              color: accentGold,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _selectedTier == PremiumTier.yearly
                                  ? strings.noPaymentNow
                                  : (_selectedTier == PremiumTier.lifetime
                                      ? strings.oneTimePaymentDesc
                                      : _t(strings.language,
                                          tr: 'İstediğiniz zaman tek tıkla iptal',
                                          en: 'Cancel anytime in App Store',
                                          ar: 'إلغاء في أي وقت من المتجر',
                                          id: 'Batalkan kapan saja di App Store')),
                              style: TextStyle(
                                color: isDark ? Colors.white70 : const Color(0xFF475B56),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // ── Ana Çağrı Butonu (CTA) ────────────────────────────────
                      SizedBox(
                        height: 54,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _startPurchase,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isDark
                                ? (_selectedTier == PremiumTier.lifetime
                                    ? BeyanColors.tone(0xFFFFDF7A)
                                    : BeyanColors.tone(0xFFD6EDE0))
                                : const Color(0xFF0A463B),
                            foregroundColor: isDark
                                ? BeyanColors.tone(0xFF022720)
                                : Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: _isLoading
                              ? SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: isDark
                                        ? BeyanColors.tone(0xFF022720)
                                        : Colors.white,
                                  ),
                                )
                              : Text(
                                  _selectedTier == PremiumTier.yearly
                                      ? strings.btnStartTrial
                                      : (_selectedTier == PremiumTier.lifetime
                                          ? strings.btnBuyLifetime
                                          : strings.btnStartMonthly),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.1,
                                  ),
                                ),
                        ),
                      ),

                      const SizedBox(height: 10),

                      // Alt Fiyat Açıklama Metni
                      Center(
                        child: Text(
                          _selectedTier == PremiumTier.yearly
                              ? _t(strings.language,
                                  tr: '3 gün ücretsiz, sonra yılda ₺299,99 • İstediğin zaman iptal',
                                  en: '3 days free, then ₺299.99 / year • Cancel anytime',
                                  ar: '٣ أيام مجاناً ثم ٢٩٩.٩٩ ₺ سنوياً • إلغاء بأي وقت',
                                  id: '3 hari gratis, lalu ₺299,99 / tahun • Batalkan kapan saja')
                              : (_selectedTier == PremiumTier.lifetime
                                  ? _t(strings.language,
                                      tr: '₺499,99 tek seferlik ödeme • Asla tekrar ücretlendirilmez',
                                      en: '₺499.99 one-time payment • Never billed again',
                                      ar: '٤٩٩.٩٩ ₺ دفعة واحدة لمرة واحدة',
                                      id: '₺499,99 sekali bayar • Tidak pernah ditagih lagi')
                                  : _t(strings.language,
                                      tr: 'Ayda ₺49,99 • İstediğin zaman iptal',
                                      en: '₺49.99 / month • Cancel anytime',
                                      ar: '٤٩.٩٩ ₺ شهرياً • إلغاء بأي وقت',
                                      id: '₺49,99 / bulan • Batalkan kapan saja')),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.65)
                                : const Color(0xFF475B56),
                            fontSize: 12,
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      // ── Yasal Linkler & Geri Yükle (App Store Kuralı) ─────────
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildFooterLink(strings.restorePurchases, _restore, isDark),
                          Text(
                            '  •  ',
                            style: TextStyle(
                              color: isDark
                                  ? Colors.white30
                                  : const Color(0xFF475B56).withValues(alpha: 0.4),
                            ),
                          ),
                          _buildFooterLink(strings.privacyPolicy, () {}, isDark),
                          Text(
                            '  •  ',
                            style: TextStyle(
                              color: isDark
                                  ? Colors.white30
                                  : const Color(0xFF475B56).withValues(alpha: 0.4),
                            ),
                          ),
                          _buildFooterLink(strings.termsOfUse, () {}, isDark),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureRow({
    required bool isDark,
    required IconData icon,
    required String? tag,
    required String title,
    required String subtitle,
  }) {
    final accentGold = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFD4AF37).withValues(alpha: 0.30),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: isDark
                  ? BeyanColors.tone(0xFFFFDF7A).withValues(alpha: 0.15)
                  : const Color(0xFFD4AF37).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: accentGold,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          color: isDark ? Colors.white : const Color(0xFF102420),
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (tag != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFFD4AF37),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          tag,
                          style: TextStyle(
                            color: BeyanColors.tone(0xFF032620),
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.65)
                        : const Color(0xFF475B56),
                    fontSize: 12,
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

  Widget _buildTimelineStep({
    required bool isDark,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isLast,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isDark
                      ? BeyanColors.tone(0xFFBCE3CE)
                      : const Color(0xFF0A463B).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: isDark ? BeyanColors.tone(0xFF052B24) : const Color(0xFF0A463B),
                  size: 19,
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: isDark
                        ? BeyanColors.tone(0xFFBCE3CE).withValues(alpha: 0.6)
                        : const Color(0xFF0A463B).withValues(alpha: 0.25),
                    margin: const EdgeInsets.symmetric(vertical: 4),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: isDark ? Colors.white : const Color(0xFF102420),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.72)
                          : const Color(0xFF475B56),
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPricingCard({
    required bool isDark,
    String? topBadge,
    String? subBadge,
    required String title,
    required String price,
    String? oldPrice,
    String? totalPrice,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final accentGold = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A);
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            decoration: BoxDecoration(
              color: isDark
                  ? (isSelected ? BeyanColors.tone(0xFF06332B) : BeyanColors.tone(0xFF08221D))
                  : (isSelected ? const Color(0xFFFFFDF7) : const Color(0xFFFFFFFF)),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isSelected
                    ? (isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFFD4AF37))
                    : (isDark
                        ? Colors.white.withValues(alpha: 0.15)
                        : const Color(0xFFD4AF37).withValues(alpha: 0.30)),
                width: isSelected ? 1.8 : 1,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: (isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFFD4AF37))
                            .withValues(alpha: isDark ? 0.18 : 0.15),
                        blurRadius: 16,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected
                        ? (isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFFD4AF37))
                        : Colors.transparent,
                    border: Border.all(
                      color: isSelected
                          ? (isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFFB5922E))
                          : (isDark
                              ? Colors.white38
                              : const Color(0xFF475B56).withValues(alpha: 0.4)),
                      width: 1.5,
                    ),
                  ),
                  child: isSelected
                      ? Icon(
                          Icons.check_rounded,
                          size: 15,
                          color: BeyanColors.tone(0xFF032620),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isDark ? Colors.white : const Color(0xFF102420),
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      if (subBadge != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          subBadge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isSelected
                                ? accentGold
                                : (isDark ? Colors.white60 : const Color(0xFF475B56)),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      price,
                      style: TextStyle(
                        color: isDark ? Colors.white : const Color(0xFF0A463B),
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    if (totalPrice != null) ...[
                      const SizedBox(height: 3),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (oldPrice != null) ...[
                            Text(
                              oldPrice,
                              style: TextStyle(
                                color: isDark
                                    ? Colors.white38
                                    : const Color(0xFF475B56).withValues(alpha: 0.65),
                                fontSize: 10.5,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                            const SizedBox(width: 4),
                          ],
                          Text(
                            totalPrice,
                            style: TextStyle(
                              color: isSelected
                                  ? accentGold
                                  : (isDark ? Colors.white70 : const Color(0xFF475B56)),
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          // Üst İndirim / Vurgu Rozeti
          if (topBadge != null)
            Positioned(
              top: -10,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [BeyanColors.tone(0xFFFFDF7A), BeyanColors.tone(0xFFD4AF37)],
                  ),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.14),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  topBadge,
                  style: TextStyle(
                    color: BeyanColors.tone(0xFF032B24),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFooterLink(String label, VoidCallback onTap, bool isDark) {
    return InkWell(
      onTap: onTap,
      child: Text(
        label,
        style: TextStyle(
          color: isDark ? Colors.white.withValues(alpha: 0.5) : const Color(0xFF475B56),
          fontSize: 11,
        ),
      ),
    );
  }
}
