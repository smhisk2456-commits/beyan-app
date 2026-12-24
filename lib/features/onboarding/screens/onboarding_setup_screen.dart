import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/theme/beyan_colors.dart';
import '../../../main.dart';
import '../../notifications/services/notification_service.dart';
import '../../prayer_times/models/prayer_time_model.dart';
import '../../prayer_times/providers/prayer_time_providers.dart';
import '../../prayer_times/screens/city_selector_sheet.dart';
import '../../prayer_times/services/prayer_time_service.dart';

/// İlk açılışta 3 adımda kurulum:
/// 1. İlçeni / Konumunu Seç → 2. Vakit & Erken Uyarılarını Seç → 3. Sıradaki Vakti Gör
class OnboardingSetupScreen extends ConsumerStatefulWidget {
  const OnboardingSetupScreen({super.key});

  static const String prefOnboardingDone = 'beyan_onboarding_v1_done';

  static Future<bool> shouldShow() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(prefOnboardingDone) == true) return false;
    // Daha önce şehir/konum kaydetmiş mevcut kullanıcıları tekrar onboarding'e sokma
    final hasSavedCity = prefs.getString('manual_city_name') != null ||
        prefs.getDouble('cached_lat') != null;
    if (hasSavedCity) {
      await prefs.setBool(prefOnboardingDone, true);
      return false;
    }
    return true;
  }

  @override
  ConsumerState<OnboardingSetupScreen> createState() =>
      _OnboardingSetupScreenState();
}

class _OnboardingSetupScreenState extends ConsumerState<OnboardingSetupScreen> {
  final PageController _pageController = PageController();
  int _step = 0;
  bool _locating = false;
  bool _savingNotifs = false;

  // Step 2: Varsayılan olarak 5 farz vakit açık, Güneş kapalı
  final Map<PrayerName, bool> _selectedPrayers = {
    PrayerName.fajr: true,
    PrayerName.sunrise: false,
    PrayerName.dhuhr: true,
    PrayerName.asr: true,
    PrayerName.maghrib: true,
    PrayerName.isha: true,
  };

  // 0 = Kapalı, 5 / 15 / 30 dakika önce
  int _earlyMinutes = 15;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToStep(int nextStep) {
    HapticFeedback.lightImpact();
    setState(() => _step = nextStep);
    _pageController.animateToPage(
      nextStep,
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _useGpsLocation() async {
    HapticFeedback.lightImpact();
    setState(() => _locating = true);
    try {
      await PrayerTimeService.instance.saveManualCity(null);
      await PrayerTimeService.instance.getCurrentLocation();
      ref.invalidate(locationProvider);
      await ref.read(prayerTimesNotifierProvider.notifier).refresh();
      if (mounted) {
        _goToStep(1);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Konum alınamadı. Aşağıdan il ve ilçenizi manuel olarak seçebilirsiniz.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _saveNotificationsAndContinue() async {
    HapticFeedback.mediumImpact();
    setState(() => _savingNotifs = true);
    try {
      final notif = NotificationService.instance;
      await notif.initialize();
      await notif.requestPermissions();
      await notif.setMasterEnabled(true);
      for (final entry in _selectedPrayers.entries) {
        await notif.setPrayerEnabled(entry.key, entry.value);
      }
      if (_earlyMinutes == 0) {
        await notif.setEarlyReminderEnabled(false);
      } else {
        await notif.setEarlyReminderEnabled(true);
        await notif.setEarlyReminderMinutes(_earlyMinutes);
      }
      await ref.read(prayerTimesNotifierProvider.notifier).refresh();
    } catch (_) {} finally {
      if (mounted) {
        setState(() => _savingNotifs = false);
        _goToStep(2);
      }
    }
  }

  Future<void> _completeOnboarding() async {
    HapticFeedback.mediumImpact();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(OnboardingSetupScreen.prefOnboardingDone, true);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const MainNavigation(),
        transitionsBuilder: (_, animation, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 450),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final prayerAsync = ref.watch(prayerTimesNotifierProvider);
    final locationAsync = ref.watch(locationProvider);
    final dailyTimes = prayerAsync.valueOrNull;
    final locationData = locationAsync.valueOrNull;
    final locationName = locationData?.cityName ?? 'İstanbul';
    final isDefaultLoc = locationData?.isDefaultFallback ?? true;

    return Scaffold(
      backgroundColor: isDark ? BeyanColors.tone(0xFF021A15) : const Color(0xFFF6F4EE),
      body: SafeArea(
        child: Column(
          children: [
            // Üst İlerleme Göstergesi + Atla
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: List.generate(3, (i) {
                        final active = i <= _step;
                        return Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 260),
                            height: 4,
                            margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(99),
                              color: active
                                  ? (isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A))
                                  : (isDark
                                      ? Colors.white.withValues(alpha: 0.14)
                                      : const Color(0xFF0A463B).withValues(alpha: 0.12)),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(width: 12),
                  TextButton(
                    onPressed: _completeOnboarding,
                    child: Text(
                      'Atla',
                      style: TextStyle(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.65)
                            : const Color(0xFF475B56),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 3 Adımlı Kurulum Akışı
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildStep1Location(locationName, isDefaultLoc, isDark),
                  _buildStep2Notifications(isDark),
                  _buildStep3Ready(dailyTimes, locationName, isDark),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep1Location(String locationName, bool isDefaultLoc, bool isDark) {
    final accentGold = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A);
    final titleColor = isDark ? Colors.white : const Color(0xFF102420);
    final mutedColor = isDark ? Colors.white.withValues(alpha: 0.72) : const Color(0xFF475B56);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _stepBadge('ADIM 1 / 3 • KONUM', isDark),
          const SizedBox(height: 14),
          Text(
            'İlçeni seç, vakitlerin\ndoğru hesaplansın.',
            style: TextStyle(
              color: titleColor,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              height: 1.18,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Konum verin yalnızca cihazında işlenir. İstersen GPS izni vermeden il ve ilçeni seçerek hemen devam edebilirsin.',
            style: TextStyle(
              color: mutedColor,
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 28),

          // Seçili Konum Kartı
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? BeyanColors.tone(0xFF052E26) : const Color(0xFFFFFFFF),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isDefaultLoc
                    ? (isDark
                        ? Colors.amber.withValues(alpha: 0.45)
                        : const Color(0xFFD4AF37).withValues(alpha: 0.45))
                    : (isDark
                        ? BeyanColors.tone(0xFFFFDF7A).withValues(alpha: 0.5)
                        : const Color(0xFF0A463B).withValues(alpha: 0.35)),
              ),
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: const Color(0xFF0A463B).withValues(alpha: 0.06),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            child: Row(
              children: [
                Icon(
                  isDefaultLoc ? Icons.location_searching_rounded : Icons.check_circle_rounded,
                  color: isDefaultLoc
                      ? (isDark ? Colors.amber : const Color(0xFF8A6B1A))
                      : (isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF0A463B)),
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isDefaultLoc ? 'Henüz ilçe seçilmedi' : 'Seçili Konum',
                        style: TextStyle(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.65)
                              : const Color(0xFF475B56),
                          fontSize: 11.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isDefaultLoc ? 'Lütfen aşağıdan ilçe veya GPS seçin' : locationName,
                        style: TextStyle(
                          color: titleColor,
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Manuel İl/İlçe Seç Butonu
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                HapticFeedback.lightImpact();
                CitySelectorSheet.show(context, ref);
              },
              icon: const Icon(Icons.location_city_rounded, size: 20),
              label: const Text(
                'İl ve İlçe Seç',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF0A463B),
                foregroundColor: isDark ? BeyanColors.tone(0xFF02201B) : Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // GPS Otomatik Bul Butonu
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _locating ? null : _useGpsLocation,
              icon: _locating
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: isDark ? Colors.white : const Color(0xFF0A463B),
                      ),
                    )
                  : const Icon(Icons.my_location_rounded, size: 19),
              label: Text(
                _locating ? 'Konum alınıyor...' : 'Konumumu Otomatik Bul (GPS)',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: isDark ? Colors.white : const Color(0xFF0A463B),
                side: BorderSide(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.25)
                      : const Color(0xFFD4AF37).withValues(alpha: 0.5),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),

          const Spacer(),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => _goToStep(1),
              style: ElevatedButton.styleFrom(
                backgroundColor: isDark ? BeyanColors.tone(0xFF0F5A47) : const Color(0xFFFFFFFF),
                foregroundColor: isDark ? Colors.white : const Color(0xFF0A463B),
                elevation: isDark ? null : 0,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: accentGold.withValues(alpha: isDark ? 0.35 : 0.45),
                  ),
                ),
              ),
              child: const Text(
                'Devam Et →',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2Notifications(bool isDark) {
    final labels = {
      PrayerName.fajr: 'İmsak',
      PrayerName.sunrise: 'Güneş',
      PrayerName.dhuhr: 'Öğle',
      PrayerName.asr: 'İkindi',
      PrayerName.maghrib: 'Akşam',
      PrayerName.isha: 'Yatsı',
    };
    final titleColor = isDark ? Colors.white : const Color(0xFF102420);
    final mutedColor = isDark ? Colors.white.withValues(alpha: 0.72) : const Color(0xFF475B56);
    final accentGold = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _stepBadge('ADIM 2 / 3 • BİLDİRİMLER', isDark),
          const SizedBox(height: 14),
          Text(
            'Hangi vakitlerde\nuyarı istersin?',
            style: TextStyle(
              color: titleColor,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              height: 1.18,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'İstediğin vakitleri ve vakit girmeden kaç dakika önce hatırlatma almak istediğini seç.',
            style: TextStyle(
              color: mutedColor,
              fontSize: 14,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 22),

          // 6 Vakit Seçim Grid'i
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: PrayerName.values.map((p) {
              final active = _selectedPrayers[p] ?? true;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedPrayers[p] = !active);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                  decoration: BoxDecoration(
                    color: active
                        ? (isDark
                            ? BeyanColors.tone(0xFFFFDF7A).withValues(alpha: 0.18)
                            : const Color(0xFF0A463B).withValues(alpha: 0.08))
                        : (isDark ? BeyanColors.tone(0xFF06251F) : const Color(0xFFFFFFFF)),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: active
                          ? (isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF0A463B))
                          : (isDark
                              ? Colors.white.withValues(alpha: 0.12)
                              : const Color(0xFFD4AF37).withValues(alpha: 0.30)),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        active ? Icons.notifications_active_rounded : Icons.notifications_off_outlined,
                        size: 16,
                        color: active
                            ? (isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A))
                            : (isDark ? Colors.white38 : const Color(0xFF475B56).withValues(alpha: 0.5)),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        labels[p] ?? p.name,
                        style: TextStyle(
                          color: active
                              ? (isDark ? Colors.white : const Color(0xFF0A463B))
                              : (isDark ? Colors.white54 : const Color(0xFF475B56)),
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 24),
          Text(
            'Vakit Öncesi Erken Hatırlatma',
            style: TextStyle(
              color: accentGold,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),

          Row(
            children: [0, 5, 15, 30].map((mins) {
              final selected = _earlyMinutes == mins;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: mins == 30 ? 0 : 8),
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _earlyMinutes = mins);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? (isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFFD4AF37))
                            : (isDark ? BeyanColors.tone(0xFF06251F) : const Color(0xFFFFFFFF)),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? (isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFFB5922E))
                              : (isDark
                                  ? Colors.white.withValues(alpha: 0.14)
                                  : const Color(0xFFD4AF37).withValues(alpha: 0.30)),
                        ),
                      ),
                      child: Text(
                        mins == 0 ? 'Kapalı' : '$mins dk',
                        style: TextStyle(
                          color: selected
                              ? BeyanColors.tone(0xFF02201B)
                              : (isDark ? Colors.white70 : const Color(0xFF102420)),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const Spacer(),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _savingNotifs ? null : _saveNotificationsAndContinue,
              style: ElevatedButton.styleFrom(
                backgroundColor: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF0A463B),
                foregroundColor: isDark ? BeyanColors.tone(0xFF02201B) : Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _savingNotifs
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: isDark ? const Color(0xFF02201B) : Colors.white,
                      ),
                    )
                  : const Text(
                      'Bildirimleri Kur ve Devam Et →',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep3Ready(DailyPrayerTimes? dailyTimes, String locationName, bool isDark) {
    final nextPrayer = dailyTimes?.nextPrayerEntry;
    final prayerService = PrayerTimeService();
    final nextTimeStr = nextPrayer != null ? prayerService.formatTime(nextPrayer.time) : '--:--';
    final nextName = nextPrayer?.name.localizedName('tr') ?? 'Sıradaki Vakit';
    final enabledCount = _selectedPrayers.values.where((v) => v).length;
    final titleColor = isDark ? Colors.white : const Color(0xFF102420);
    final accentGold = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _stepBadge('ADIM 3 / 3 • HAZIR', isDark),
          const SizedBox(height: 14),
          Text(
            'Her şey hazır,\nsıradaki vaktin burada.',
            style: TextStyle(
              color: titleColor,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              height: 1.18,
            ),
          ),
          const SizedBox(height: 24),

          // Özet Vakit Kartı
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [
                        BeyanColors.tone(0xFF0A473A),
                        BeyanColors.tone(0xFF04241E),
                      ]
                    : const [
                        Color(0xFFFFFFFF),
                        Color(0xFFF3EFE4),
                      ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isDark
                    ? BeyanColors.tone(0xFFFFDF7A).withValues(alpha: 0.45)
                    : const Color(0xFFD4AF37).withValues(alpha: 0.45),
              ),
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: const Color(0xFF0A463B).withValues(alpha: 0.08),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
            ),
            child: Column(
              children: [
                Text(
                  locationName.toUpperCase(),
                  style: TextStyle(
                    color: accentGold,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  nextName,
                  style: TextStyle(
                    color: isDark ? Colors.white70 : const Color(0xFF475B56),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  nextTimeStr,
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xFF0A463B),
                    fontSize: 44,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.black.withValues(alpha: 0.25)
                        : const Color(0xFF0A463B).withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    _earlyMinutes == 0
                        ? '$enabledCount vakit için ezan bildirimi aktif'
                        : '$enabledCount vakit • $_earlyMinutes dk önce erken uyarı aktif',
                    style: TextStyle(
                      color: isDark ? Colors.white70 : const Color(0xFF0A463B),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _completeOnboarding,
              style: ElevatedButton.styleFrom(
                backgroundColor: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF0A463B),
                foregroundColor: isDark ? BeyanColors.tone(0xFF02201B) : Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'Beyân\'a Başla',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepBadge(String text, bool isDark) {
    final accentGold = isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isDark
            ? BeyanColors.tone(0xFFFFDF7A).withValues(alpha: 0.14)
            : const Color(0xFFD4AF37).withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: isDark
              ? BeyanColors.tone(0xFFFFDF7A).withValues(alpha: 0.35)
              : const Color(0xFFD4AF37).withValues(alpha: 0.45),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: accentGold,
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}
