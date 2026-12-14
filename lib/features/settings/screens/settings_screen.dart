import 'package:islamic_app/core/theme/beyan_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/services/app_review_service.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/localization/language_selector_sheet.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/screens/theme_selection_sheet.dart';
import '../../../core/theme/theme_provider.dart';
import '../../live_makkah/screens/mecca_medina_live_screen.dart';
import '../../notifications/screens/notification_settings_sheet.dart';
import '../../notifications/screens/adhan_makam_selector_sheet.dart';
import '../../prayer_times/screens/calculation_method_sheet.dart';
import '../../prayer_times/screens/city_selector_sheet.dart';
import '../../widget_service/screens/widget_settings_dialog.dart';
import '../../widget_service/screens/live_activity_settings_sheet.dart';
import '../../mosque_finder/screens/nearby_mosques_screen.dart';
import '../../../core/widgets/luxury_page_route.dart';
import '../../monetization/providers/premium_provider.dart';
import '../../monetization/screens/premium_paywall_sheet.dart';
import '../../kaza/screens/kaza_tracker_screen.dart';
import '../../prayer_guide/screens/interactive_prayer_guide_screen.dart';
import '../../ai_assistant/services/ai_assistant_service.dart';

final _aiConsentProvider = FutureProvider<bool>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool('beyan_ai_consent_accepted') ?? false;
});

/// Lüks & Kapsamlı Ayarlar Ekranı (Settings Hub)
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static void show(BuildContext context) {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      LuxuryPageRoute(page: const SettingsScreen()),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final effectivePalette = ref.watch(effectivePaletteProvider);
    BeyanColors.setPalette(effectivePalette);
    final strings = ref.watch(appStringsProvider);
    final currentLang = ref.watch(appLanguageProvider);
    final isLiveActivityEnabled = ref.watch(liveActivityEnabledProvider);
    final isLiveActivitySupported = ref.watch(isLiveActivitySupportedProvider).valueOrNull ?? false;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? effectivePalette.darkBackground : effectivePalette.lightBackground,
      appBar: AppBar(
        backgroundColor: isDark ? effectivePalette.darkSurface : effectivePalette.lightBackground,
        foregroundColor: isDark ? Colors.white : AppColors.textPrimary,
        elevation: 0,
        title: Text(
          strings.settings,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : AppColors.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        physics: const BouncingScrollPhysics(),
        children: [
          // ── Beyân Pro Kartı ─────────────────────────────────────
          Consumer(
            builder: (context, ref, _) {
              final isPremium = ref.watch(premiumProvider).isPremium;
              return Container(
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isPremium
                        ? [effectivePalette.darkCard, effectivePalette.darkSurface]
                        : [BeyanColors.tone(0xFF2C2204), effectivePalette.darkBackground],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: BeyanColors.tone(0xFFFFDF7A).withValues(alpha: isPremium ? 0.45 : 0.75),
                    width: 1.4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isPremium
                          ? BeyanColors.tone(0xFF033E35).withValues(alpha: 0.35)
                          : BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.25),
                      blurRadius: 18,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(22),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => PremiumPaywallSheet.show(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                      child: Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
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
                                  color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.4),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.workspace_premium_rounded,
                              color: BeyanColors.tone(0xFF071F1B),
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(child: Text(isPremium ? 'Beyân Pro Aktif' : "Beyân Pro'ya Geçin", maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16))),
                                    if (!isPremium) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: BeyanColors.tone(0xFFFFDF7A),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          'PRO',
                                          style: TextStyle(
                                            color: BeyanColors.tone(0xFF071F1B),
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  isPremium
                                      ? 'Tüm lüks temalar, makamlar ve reklamsız deneyim aktif.'
                                      : "Reklamsız deneyim, özel makamlar, kilitli widget'lar ve lüks temalar.",
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: BeyanColors.tone(0xFFFFDF7A),
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),

          // ── 1. Görünüm & Dil Bölümü ─────────────────────────────
          _buildSectionHeader(strings.appearanceSection),
          _buildCard(
            context,
            isDark,
            children: [
              _buildTile(
                icon: Icons.language_rounded,
                iconColor: const Color(0xFF64B5F6),
                title: strings.languageSelect,
                subtitle: '${currentLang.flag} ${currentLang.displayName}',
                onTap: () => showLanguageSelectorSheet(context),
              ),
              _buildDivider(),
              _buildTile(
                icon: Icons.palette_outlined,
                iconColor: const Color(0xFFBA68C8),
                title: strings.appearanceAndTheme,
                subtitle: strings.themeSubtitle,
                onTap: () => ThemeSelectionSheet.show(context),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // ── 3. Ezan, Makamlar & Bildirimler ─────────────────────
          _buildSectionHeader(strings.adhanSection),
          _buildCard(
            context,
            isDark,
            children: [
              _buildTile(
                icon: Icons.music_note_rounded,
                iconColor: BeyanColors.tone(0xFFFFDF7A),
                title: strings.specialAdhanMakamsPro,
                subtitle: strings.specialAdhanSubtitle,
                onTap: () => AdhanMakamSelectorSheet.show(context),
              ),
              _buildDivider(),
              _buildTile(
                icon: Icons.notifications_active_outlined,
                iconColor: BeyanColors.tone(0xFF4DB6AC),
                title: strings.notificationSettings,
                subtitle: strings.notificationSettingsSubtitle,
                onTap: () => NotificationSettingsSheet.show(context),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // ── 4. Namaz Vakti & Konum Hesaplaması ───────────────────
          _buildSectionHeader(strings.prayerCalculationSection),
          _buildCard(
            context,
            isDark,
            children: [
              _buildTile(
                icon: Icons.location_city_rounded,
                iconColor: const Color(0xFFFF8A65),
                title: strings.changeCity,
                subtitle: strings.changeCitySubtitle,
                onTap: () => CitySelectorSheet.show(context, ref),
              ),
              _buildDivider(),
              _buildTile(
                icon: Icons.tune_rounded,
                iconColor: const Color(0xFF81C784),
                title: strings.calculationMethodTitle,
                subtitle: strings.calculationMethodSubtitle,
                onTap: () => CalculationMethodSheet.show(context, ref),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // ── 5. Lüks Özellikler & Stüdyo ─────────────────────────
          _buildSectionHeader(strings.specialFeaturesSection),
          _buildCard(
            context,
            isDark,
            children: [
              _buildTile(
                icon: Icons.calculate_rounded,
                iconColor: const Color(0xFF00E676),
                title: 'Kaza Namazı & Oruç Takibi',
                subtitle: 'Borç Hesaplama & Akıllı Tahmin Motoru',
                onTap: () {
                  Navigator.push(
                    context,
                    LuxuryPageRoute(page: const KazaTrackerScreen()),
                  );
                },
              ),
              _buildDivider(),
              _buildTile(
                icon: Icons.menu_book_rounded,
                iconColor: BeyanColors.tone(0xFFFFDF7A),
                title: 'Namaz & Dua Rehberi',
                subtitle: '5 Vakit Kılınışı, Dualar & Abdest',
                onTap: () {
                  Navigator.push(
                    context,
                    LuxuryPageRoute(page: const InteractivePrayerGuideScreen()),
                  );
                },
              ),
              _buildDivider(),
              _buildTile(
                icon: Icons.mosque_rounded,
                iconColor: BeyanColors.tone(0xFFD4AF37),
                title: strings.liveBroadcastTitle,
                subtitle: strings.liveBroadcastSubtitle,
                onTap: () {
                  Navigator.push(
                    context,
                    LuxuryPageRoute(page: const MeccaMedinaLiveScreen()),
                  );
                },
              ),
              _buildDivider(),
              _buildTile(
                icon: Icons.explore_rounded,
                iconColor: BeyanColors.tone(0xFF34D399),
                title: strings.nearbyMosquesTitle,
                subtitle: strings.nearbyMosquesSubtitle,
                onTap: () {
                  Navigator.push(
                    context,
                    LuxuryPageRoute(page: const NearbyMosquesScreen()),
                  );
                },
              ),
              _buildDivider(),
              _buildTile(
                icon: Icons.widgets_outlined,
                iconColor: BeyanColors.tone(0xFF2DD4BF),
                title: strings.lockscreenWidgetsTitle,
                subtitle: strings.lockscreenWidgetsSubtitle,
                onTap: () => showWidgetSettings(context),
              ),
              if (isLiveActivitySupported) ...[
                _buildDivider(),
                _buildTile(
                  icon: Icons.apple_rounded,
                  iconColor: BeyanColors.tone(0xFFFFDF7A),
                  title: strings.language == AppLanguage.turkish
                      ? 'Dynamic Island & Canlı Etkinlik'
                      : 'Dynamic Island & Live Activity',
                  subtitle: isLiveActivityEnabled
                      ? (strings.language == AppLanguage.turkish
                          ? 'Açık • Görünme zamanını ve ada ayarlarını özelleştir'
                          : 'Enabled • Customize trigger time & island behavior')
                      : (strings.language == AppLanguage.turkish
                          ? 'Kapalı • Canlı etkinlikler devre dışı'
                          : 'Disabled • Live activities turned off'),
                  onTap: () => LiveActivitySettingsSheet.show(context),
                ),
              ],
            ],
          ),
          const SizedBox(height: 18),

          // ── 6. Paylaş & Hakkında ────────────────────────────────
          _buildSectionHeader(strings.aboutAndShareSection),
          _buildCard(
            context,
            isDark,
            children: [
              _buildTile(
                icon: Icons.star_rounded,
                iconColor: const Color(0xFFFFD54F),
                title: strings.rateAppTitle,
                subtitle: strings.rateAppSubtitle,
                onTap: () async {
                  HapticFeedback.mediumImpact();
                  await AppReviewService.instance.requestReviewOrOpenStore();
                },
              ),
              _buildDivider(),
              _buildTile(
                icon: Icons.share_rounded,
                iconColor: const Color(0xFF64B5F6),
                title: strings.shareBeyanTitle,
                subtitle: strings.shareBeyanSubtitle,
                onTap: () {
                  SharePlus.instance.share(
                    ShareParams(
                      text: strings.shareAppMessage,
                    ),
                  );
                },
              ),
              _buildDivider(),
              _buildTile(
                icon: Icons.security_rounded,
                iconColor: const Color(0xFF4DB6AC),
                title: strings.language == AppLanguage.turkish
                    ? 'Beyân AI Veri Paylaşım İzni'
                    : 'Beyan AI Data Sharing Consent',
                subtitle: (ref.watch(_aiConsentProvider).valueOrNull ?? false)
                    ? (strings.language == AppLanguage.turkish
                        ? 'Onaylı • Google Gemini API iznini geri almak için dokunun'
                        : 'Granted • Tap to revoke Google Gemini API consent')
                    : (strings.language == AppLanguage.turkish
                        ? 'Kapalı • İlk soruda açık onay istenir'
                        : 'Off • Explicit consent requested before first question'),
                onTap: () async {
                  HapticFeedback.lightImpact();
                  final prefs = await SharedPreferences.getInstance();
                  final current = prefs.getBool('beyan_ai_consent_accepted') ?? false;
                  await prefs.setBool('beyan_ai_consent_accepted', !current);
                  if (current) {
                    ref.read(aiAssistantProvider.notifier).resetChat();
                  }
                  ref.invalidate(_aiConsentProvider);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          !current
                              ? (strings.language == AppLanguage.turkish
                                  ? 'Beyân AI (Google Gemini) veri paylaşım izni açıldı.'
                                  : 'Beyan AI (Google Gemini) consent enabled.')
                              : (strings.language == AppLanguage.turkish
                                  ? 'Beyân AI veri paylaşım izni geri alındı ve sohbet temizlendi.'
                                  : 'Beyan AI consent revoked and chat cleared.'),
                        ),
                        backgroundColor: BeyanColors.tone(0xFF033E35),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
              ),
              _buildDivider(),
              _buildTile(
                icon: Icons.privacy_tip_outlined,
                iconColor: BeyanColors.tone(0xFFFFDF7A),
                title: strings.language == AppLanguage.turkish
                    ? 'Gizlilik Politikası'
                    : 'Privacy Policy',
                subtitle: strings.language == AppLanguage.turkish
                    ? 'Konum, Beyân AI (Google Gemini) ve veri gizliliği'
                    : 'Location, Beyan AI (Google Gemini) & data privacy',
                onTap: () async {
                  HapticFeedback.lightImpact();
                  final uri = Uri.parse('https://smhisk2456-commits.github.io/beyan-app/privacy.html');
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                },
              ),
              _buildDivider(),
              _buildTile(
                customLeading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: BeyanColors.tone(0xFFFFDF7A).withValues(alpha: 0.5),
                      width: 1,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Image.asset(
                      'assets/images/app_logo.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                title: 'Beyân v1.2.15',
                subtitle: '© 2026 Solace Studio • iOS 18+ Apple Design',
                onTap: null,
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Padding(
          padding: const EdgeInsets.fromLTRB(6, 4, 6, 8),
          child: Text(
            title.toUpperCase(),
            style: TextStyle(
              color: isDark ? BeyanColors.tone(0xFFFFDF7A) : BeyanColors.tone(0xFF8A6B1A),
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
        );
      },
    );
  }

  Widget _buildCard(BuildContext context, bool isDark, {required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? BeyanColors.tone(0xFF032620) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.2),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildTile({
    IconData? icon,
    Color? iconColor,
    Widget? customLeading,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
  }) {
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final defaultIconColor = isDark ? BeyanColors.tone(0xFFFFDF7A) : BeyanColors.tone(0xFF8A6B1A);

        return ListTile(
          dense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          leading: customLeading ??
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: (iconColor ?? defaultIconColor).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Icon(icon, color: iconColor ?? defaultIconColor, size: 20),
                ),
              ),
          title: Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: isDark ? Colors.white : AppColors.textPrimary,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: TextStyle(
              fontSize: 11.5,
              color: isDark ? Colors.white60 : AppColors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: onTap != null
              ? Icon(Icons.arrow_forward_ios_rounded, size: 13, color: isDark ? Colors.white38 : AppColors.textHint)
              : null,
          onTap: onTap,
        );
      },
    );
  }

  Widget _buildDivider() {
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Divider(
          height: 1,
          thickness: 0.7,
          indent: 58,
          endIndent: 16,
          color: isDark ? Colors.white.withValues(alpha: 0.06) : AppColors.divider,
        );
      },
    );
  }
}
