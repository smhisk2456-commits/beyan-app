import 'package:islamic_app/core/utils/navigator_guard.dart';
import 'package:islamic_app/core/theme/beyan_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/beyan_soft_permission_dialog.dart';
import '../../prayer_times/models/prayer_time_model.dart';
import '../models/adhan_makam.dart';
import '../services/notification_service.dart';
import '../services/adhan_audio_player_service.dart';
import 'adhan_makam_selector_sheet.dart';

/// Ezan ve Namaz Bildirimleri Lüks Ayarlar Menüsü
class NotificationSettingsSheet extends ConsumerStatefulWidget {
  final int initialTab;
  const NotificationSettingsSheet({super.key, this.initialTab = 0});

  static Future<void> show(BuildContext context, {int initialTab = 0}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      isDismissible: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (ctx) => NotificationSettingsSheet(initialTab: initialTab),
    );
  }

  @override
  ConsumerState<NotificationSettingsSheet> createState() =>
      _NotificationSettingsSheetState();
}

class _NotificationSettingsSheetState extends ConsumerState<NotificationSettingsSheet>
    with WidgetsBindingObserver {
  final _service = NotificationService.instance;

  bool _loading = true;
  bool _hasPermission = true;
  bool _masterEnabled = true;
  bool _earlyReminder = true;
  int _earlyMinutes = 15;
  AdhanMakam _currentMakam = AdhanMakam.istanbul;
  final Map<PrayerName, bool> _prayerStates = {};

  // Sekme Durumu (0: Ezan & Vakitler, 1: Günün Âyeti & Sure)
  late int _selectedNotificationTab;

  // Günün Âyeti & Sure Bildirimleri Durumu
  bool _verseEnabled = true;
  int _verseHour = 9;
  int _verseMinute = 0;
  String _verseFrequency = 'daily'; // 'daily' veya 'morning_evening'

  @override
  void initState() {
    super.initState();
    _selectedNotificationTab = widget.initialTab;
    WidgetsBinding.instance.addObserver(this);
    _loadSettings();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermission().then((_) {
        if (_hasPermission) {
          _service.scheduleUpcomingPrayers();
        }
      });
    }
  }

  Future<void> _checkPermission() async {
    final hasPerm = await _service.hasPermission();
    if (mounted) {
      setState(() => _hasPermission = hasPerm);
    }
  }

  Future<void> _loadSettings() async {
    final master = await _service.isMasterEnabled();
    final early = await _service.isEarlyReminderEnabled();
    final earlyMins = await _service.getEarlyReminderMinutes();
    final makam = await _service.getSelectedMakam();
    final hasPerm = await _service.hasPermission();
    final verseEnabled = await _service.isVerseNotifEnabled();
    final verseHour = await _service.getVerseNotifHour();
    final verseMinute = await _service.getVerseNotifMinute();
    final verseFreq = await _service.getVerseNotifFrequency();

    for (final p in PrayerName.values) {
      _prayerStates[p] = await _service.isPrayerEnabled(p);
    }

    if (mounted) {
      setState(() {
        _hasPermission = hasPerm;
        _masterEnabled = master;
        _earlyReminder = early;
        _earlyMinutes = earlyMins;
        _currentMakam = makam;
        _verseEnabled = verseEnabled;
        _verseHour = verseHour;
        _verseMinute = verseMinute;
        _verseFrequency = verseFreq;
        _loading = false;
      });
    }
  }

  Future<void> _requestOrOpenSettings() async {
    if (!_hasPermission && mounted) {
      final proceed = await BeyanSoftPermissionDialog.show(
        context,
        type: BeyanSoftPermissionType.notification,
      );
      if (!proceed) return;
    }
    final granted = await _service.requestPermissions();
    if (!granted) {
      await openAppSettings();
    }
    await _checkPermission();
    if (_hasPermission) {
      await _service.scheduleUpcomingPrayers();
    }
  }

  Future<void> _toggleVerse(bool val) async {
    HapticFeedback.lightImpact();
    if (val && !_hasPermission) {
      await _requestOrOpenSettings();
    }
    if (!mounted) return;
    setState(() => _verseEnabled = val);
    await _service.setVerseNotifEnabled(val);
  }

  Future<void> _pickVerseTime() async {
    HapticFeedback.lightImpact();
    if (_verseFrequency == 'hourly_2' || _verseFrequency == 'hourly_1') {
      if (mounted) {
        final strings = ref.read(appStringsProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              strings.language == AppLanguage.turkish
                  ? 'Bu modda bildirimler gün boyu (09:00 - 22:00) otomatik aralıklarla iletilir.'
                  : (strings.language == AppLanguage.indonesian
                      ? 'Dalam mode ini, notifikasi dikirim otomatis sepanjang hari (09:00 - 22:00).'
                      : (strings.language == AppLanguage.arabic
                          ? 'في هذا الوضع، يتم إرسال الإشعارات تلقائيًا طوال اليوم (09:00 - 22:00).'
                          : 'In this mode, notifications are delivered automatically throughout the day (09:00 - 22:00).')),
            ),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
      return;
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _verseHour, minute: _verseMinute),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isDark
                ? ColorScheme.dark(
                    primary: BeyanColors.tone(0xFFD4AF37),
                    onPrimary: Colors.black,
                    surface: BeyanColors.tone(0xFF032B25),
                    onSurface: Colors.white,
                  )
                : const ColorScheme.light(
                    primary: Color(0xFF8A6B1A),
                    onPrimary: Colors.white,
                    surface: Color(0xFFFFFEFB),
                    onSurface: Color(0xFF102420),
                  ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _verseHour = picked.hour;
        _verseMinute = picked.minute;
      });
      await _service.setVerseNotifTime(picked.hour, picked.minute);
    }
  }

  Future<void> _changeVerseFreq(String freq) async {
    HapticFeedback.selectionClick();
    setState(() => _verseFrequency = freq);
    await _service.setVerseNotifFrequency(freq);
  }

  Future<void> _sendTestVerse() async {
    HapticFeedback.mediumImpact();
    final strings = ref.read(appStringsProvider);
    await _service.sendTestVerseNotification(langCode: strings.language.code);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle_rounded, color: BeyanColors.tone(0xFFFFDF7A), size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(strings.testVerseSuccessMsg),
              ),
            ],
          ),
          backgroundColor: BeyanColors.tone(0xFF033E35),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _toggleMaster(bool val) async {
    HapticFeedback.lightImpact();
    if (val && !_hasPermission) {
      await _requestOrOpenSettings();
    }
    if (!mounted) return;
    setState(() => _masterEnabled = val);
    await _service.setMasterEnabled(val);
  }

  Future<void> _toggleEarly(bool val) async {
    HapticFeedback.lightImpact();
    setState(() => _earlyReminder = val);
    await _service.setEarlyReminderEnabled(val);
  }

  Future<void> _togglePrayer(PrayerName prayer, bool val) async {
    HapticFeedback.lightImpact();
    setState(() => _prayerStates[prayer] = val);
    await _service.setPrayerEnabled(prayer, val);
  }

  Future<void> _sendTest() async {
    HapticFeedback.mediumImpact();
    final strings = ref.read(appStringsProvider);
    final granted = await _service.requestPermissions();
    await _checkPermission();

    if (!granted && !_hasPermission) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.orangeAccent, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(strings.permWarningMsg),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF3E1203),
            action: SnackBarAction(
              label: strings.grantPermissionBtn,
              textColor: BeyanColors.tone(0xFFFFDF7A),
              onPressed: openAppSettings,
            ),
            behavior: SnackBarBehavior.floating,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
            duration: const Duration(seconds: 4),
          ),
        );
      }
      return;
    }

    try {
      await _service.sendTestNotification(langCode: strings.language.code);
      if (_currentMakam != AdhanMakam.silent) {
        await AdhanAudioPlayerService.instance.togglePlayPreview(_currentMakam);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: BeyanColors.tone(0xFFFFDF7A), size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(strings.testAdhanSuccessMsg),
                ),
              ],
            ),
            backgroundColor: BeyanColors.tone(0xFF033E35),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Bildirim gönderilemedi: $e'),
            backgroundColor: Colors.red.shade900,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final strings = ref.watch(appStringsProvider);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: isDark ? BeyanColors.tone(0xFF071F1B) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(
          color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: _loading
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: CircularProgressIndicator(color: BeyanColors.tone(0xFFD4AF37)),
              ),
            )
          : NotificationListener<ScrollUpdateNotification>(
              onNotification: (notification) => BeyanNavigatorGuard.handleOverscrollDismiss(notification, context),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Sürükleme Tutamağı (Aşağı kaydırarak veya dokunarak kapatma)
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
                              color: isDark ? Colors.white38 : Colors.grey.shade400,
                              borderRadius: BorderRadius.circular(2.5),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),

                  // Başlık & İkon
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.35),
                          ),
                        ),
                        child: Icon(
                          Icons.notifications_active_rounded,
                          color: BeyanColors.tone(0xFFD4AF37),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              strings.adhanSettingsTitle,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              strings.adhanSettingsDesc,
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? Colors.white60 : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
                        color: isDark ? Colors.white70 : Colors.black54,
                        tooltip: 'Kapat',
                        onPressed: () => BeyanNavigatorGuard.safePop(context),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // ── İzin Uyarısı Banner (Eğer kapalıysa) ────────────
                  if (!_hasPermission) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade900.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.amber.shade600.withValues(alpha: 0.8),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: isDark ? Colors.amber : const Color(0xFF8A6B1A),
                            size: 28,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.permRequiredTitle,
                                  style: TextStyle(
                                    color: isDark ? Colors.amber : const Color(0xFF8A6B1A),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  strings.permRequiredDesc,
                                  style: TextStyle(
                                    color: isDark ? Colors.white70 : Colors.black87,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: _requestOrOpenSettings,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: BeyanColors.tone(0xFFD4AF37),
                              foregroundColor: BeyanColors.tone(0xFF033E35),
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: Text(
                              strings.grantPermissionBtn,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // ── Bildirim Sekmeleri (Ezan & Vakitler | Günün Âyeti) ─────
                  Container(
                    margin: const EdgeInsets.only(bottom: 18),
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: isDark ? BeyanColors.tone(0xFF0D2823) : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.35),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedNotificationTab = 0);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: _selectedNotificationTab == 0
                                    ? BeyanColors.tone(0xFFD4AF37)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: _selectedNotificationTab == 0
                                    ? [
                                        BoxShadow(
                                          color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.3),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.mosque_rounded,
                                    size: 16,
                                    color: _selectedNotificationTab == 0
                                        ? BeyanColors.tone(0xFF01201B)
                                        : (isDark ? Colors.white70 : Colors.black87),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    strings.sectionPrayerAlerts,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                      color: _selectedNotificationTab == 0
                                          ? BeyanColors.tone(0xFF01201B)
                                          : (isDark ? Colors.white70 : Colors.black87),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedNotificationTab = 1);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: _selectedNotificationTab == 1
                                    ? BeyanColors.tone(0xFFD4AF37)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: _selectedNotificationTab == 1
                                    ? [
                                        BoxShadow(
                                          color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.3),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.menu_book_rounded,
                                    size: 16,
                                    color: _selectedNotificationTab == 1
                                        ? BeyanColors.tone(0xFF01201B)
                                        : (isDark ? Colors.white70 : Colors.black87),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    strings.language == AppLanguage.turkish
                                        ? 'Günün Âyeti'
                                        : (strings.language == AppLanguage.arabic
                                            ? 'آية اليوم'
                                            : (strings.language == AppLanguage.indonesian
                                                ? 'Ayat Harian'
                                                : 'Daily Verse')),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                      color: _selectedNotificationTab == 1
                                          ? BeyanColors.tone(0xFF01201B)
                                          : (isDark ? Colors.white70 : Colors.black87),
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

                  // ════════════════════════════════════════════════════════════
                  // 1. SEKME: EZAN & VAKİT BİLDİRİMLERİ
                  // ════════════════════════════════════════════════════════════
                  if (_selectedNotificationTab == 0) ...[
                  // ── Ana Açma / Kapama Kartı ──────────────────────
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: isDark
                          ? LinearGradient(
                              colors: [
                                BeyanColors.tone(0xFF033E35),
                                BeyanColors.tone(0xFF01241F),
                              ],
                            )
                          : const LinearGradient(
                              colors: [
                                Color(0xFFFFFFFF),
                                Color(0xFFFBF9F3),
                              ],
                            ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 0.4 : 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.power_settings_new_rounded,
                          color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF0A463B),
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.allNotifications,
                                style: TextStyle(
                                  color: isDark ? Colors.white : const Color(0xFF0A463B),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              Text(
                                strings.enableAllNotificationsDesc,
                                style: TextStyle(
                                  color: isDark ? Colors.white70 : const Color(0xFF475B56),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch.adaptive(
                          value: _masterEnabled,
                          activeThumbColor: isDark ? BeyanColors.tone(0xFFFFDF7A) : Colors.white,
                          activeTrackColor: BeyanColors.tone(0xFFD4AF37),
                          onChanged: _toggleMaster,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // ── Vakit Öncesi Erken Hatırlatma Kartı (5 / 15 / 30 / 45 / 60 dk) ──
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: _masterEnabled ? 1.0 : 0.4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: isDark ? BeyanColors.tone(0xFF0D2823) : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark ? BeyanColors.tone(0xFF133B34) : Colors.grey.shade200,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.timer_outlined,
                                color: isDark ? BeyanColors.tone(0xFFD4AF37) : const Color(0xFF8A6B1A),
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      strings.language == AppLanguage.turkish
                                          ? 'Vakit Öncesi Erken Uyarı ($_earlyMinutes dk)'
                                          : 'Pre-Prayer Reminder (${_earlyMinutes}m)',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                        color: isDark ? Colors.white : Colors.black87,
                                      ),
                                    ),
                                    Text(
                                      strings.language == AppLanguage.turkish
                                          ? 'Vakit girmeden kaç dakika önce hatırlatılacağını seçin'
                                          : 'Choose how many minutes before prayer to be notified',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isDark ? Colors.white54 : AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch.adaptive(
                                value: _earlyReminder && _masterEnabled,
                                activeThumbColor: isDark ? BeyanColors.tone(0xFFFFDF7A) : Colors.white,
                                activeTrackColor: BeyanColors.tone(0xFFD4AF37),
                                onChanged: _masterEnabled ? _toggleEarly : null,
                              ),
                            ],
                          ),
                          if (_earlyReminder && _masterEnabled) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: const [5, 15, 30, 45, 60].map((mins) {
                                final selected = _earlyMinutes == mins;
                                return GestureDetector(
                                  onTap: () async {
                                    HapticFeedback.selectionClick();
                                    setState(() => _earlyMinutes = mins);
                                    await _service.setEarlyReminderMinutes(mins);
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? BeyanColors.tone(0xFFD4AF37)
                                          : (isDark
                                              ? BeyanColors.tone(0xFF061E19)
                                              : const Color(0xFFF4F1E8)),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: selected
                                            ? (isDark
                                                ? BeyanColors.tone(0xFFFFDF7A)
                                                : const Color(0xFFB5922E))
                                            : BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 0.3 : 0.35),
                                      ),
                                    ),
                                    child: Text(
                                      strings.language == AppLanguage.turkish
                                          ? '$mins dk'
                                          : '${mins}m',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: selected
                                            ? (isDark
                                                ? BeyanColors.tone(0xFF02201B)
                                                : const Color(0xFF0A1F1B))
                                            : (isDark
                                                ? Colors.white70
                                                : const Color(0xFF102420)),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ── Ezan Makamı & Ses Tonu Kartı ────────────────
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: _masterEnabled ? 1.0 : 0.4,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: _masterEnabled
                          ? () async {
                              await AdhanMakamSelectorSheet.show(context);
                              final updated = await _service.getSelectedMakam();
                              if (mounted) setState(() => _currentMakam = updated);
                            }
                          : null,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: isDark ? BeyanColors.tone(0xFF0D2823) : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDark
                                ? BeyanColors.tone(0xFF133B34)
                                : BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _currentMakam.icon,
                                color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF0A463B),
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        strings.adhanMakamToneTitle,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: isDark ? Colors.white : Colors.black87,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '${_currentMakam.localizedTitle(strings.language.code)} • ${strings.specialAdhanMakamsProDesc}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 0.15 : 0.16),
                                borderRadius: BorderRadius.circular(10),
                                border: isDark
                                    ? null
                                    : Border.all(
                                        color: const Color(0xFFD4AF37).withValues(alpha: 0.45),
                                      ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    strings.changeBtn,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    size: 10,
                                    color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── Vakit Bazlı Ayarlar ──────────────────────────
                  Text(
                    strings.sectionPrayerAlerts,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.1,
                      color: isDark ? BeyanColors.tone(0xFFD4AF37) : const Color(0xFF8A6B1A),
                    ),
                  ),
                  const SizedBox(height: 10),

                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: _masterEnabled ? 1.0 : 0.4,
                    child: Container(
                      decoration: BoxDecoration(
                        color: isDark ? BeyanColors.tone(0xFF0D2823) : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isDark ? BeyanColors.tone(0xFF133B34) : Colors.grey.shade200,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Column(
                          children: PrayerName.values.map((p) {
                            final enabled = (_prayerStates[p] ?? true) && _masterEnabled;
                            return Container(
                              decoration: BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(
                                    color: isDark ? Colors.white10 : Colors.grey.shade100,
                                    width: 0.8,
                                  ),
                                ),
                              ),
                              child: ListTile(
                                dense: true,
                                leading: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: enabled
                                        ? BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.15)
                                        : (isDark ? Colors.white10 : Colors.grey.shade100),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    _getPrayerIcon(p),
                                    color: enabled
                                        ? (isDark ? BeyanColors.tone(0xFFD4AF37) : const Color(0xFF8A6B1A))
                                        : (isDark ? Colors.white38 : Colors.grey),
                                    size: 18,
                                  ),
                                ),
                                title: Text(
                                  p.localizedName(strings.language.code),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? Colors.white : Colors.black87,
                                  ),
                                ),
                                subtitle: Text(
                                  _getPrayerDesc(p, strings),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isDark ? Colors.white54 : AppColors.textSecondary,
                                  ),
                                ),
                                trailing: Switch.adaptive(
                                  value: enabled,
                                  activeThumbColor: isDark ? BeyanColors.tone(0xFFFFDF7A) : Colors.white,
                                  activeTrackColor: BeyanColors.tone(0xFFD4AF37),
                                  onChanged: _masterEnabled
                                      ? (v) => _togglePrayer(p, v)
                                      : null,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── Ezan Test Bildirimi Butonu ───────────────────────
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: _sendTest,
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: isDark ? BeyanColors.tone(0xFFD4AF37) : const Color(0xFF8A6B1A),
                          width: 1.2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: Icon(
                        Icons.notifications_active,
                        color: isDark ? BeyanColors.tone(0xFFD4AF37) : const Color(0xFF8A6B1A),
                        size: 18,
                      ),
                      label: Text(
                        strings.testAdhanBtn,
                        style: TextStyle(
                          color: isDark ? BeyanColors.tone(0xFFD4AF37) : const Color(0xFF8A6B1A),
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ],

                // ════════════════════════════════════════════════════════════
                // 2. SEKME: GÜNÜN ÂYETİ VE SURE BİLDİRİMLERİ
                // ════════════════════════════════════════════════════════════
                if (_selectedNotificationTab == 1) ...[
                  // ── Günün Âyeti ve Sure Bildirimleri ───────────
                  Text(
                    strings.sectionVerseAlerts,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.1,
                      color: isDark ? BeyanColors.tone(0xFFD4AF37) : const Color(0xFF8A6B1A),
                    ),
                  ),
                  const SizedBox(height: 10),

                  Container(
                    decoration: BoxDecoration(
                      color: isDark ? BeyanColors.tone(0xFF0D2823) : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isDark
                            ? BeyanColors.tone(0xFF133B34)
                            : BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.35),
                      ),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Ana Başlık & Açma-Kapama Switch'i
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.menu_book_rounded,
                                color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF0A463B),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    strings.verseReminderTitle,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: isDark ? Colors.white : Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    strings.verseReminderDesc,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isDark ? Colors.white54 : AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch.adaptive(
                              value: _verseEnabled,
                              activeThumbColor: isDark ? BeyanColors.tone(0xFFFFDF7A) : Colors.white,
                              activeTrackColor: BeyanColors.tone(0xFFD4AF37),
                              onChanged: _toggleVerse,
                            ),
                          ],
                        ),

                        if (_verseEnabled) ...[
                          const SizedBox(height: 14),
                          Divider(
                            color: isDark ? Colors.white10 : Colors.grey.shade200,
                            height: 1,
                          ),
                          const SizedBox(height: 14),

                          // Bildirim Saati Seçimi
                          InkWell(
                            onTap: _pickVerseTime,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: isDark ? BeyanColors.tone(0xFF071F1B) : Colors.grey.shade50,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.access_time_rounded,
                                    color: isDark ? BeyanColors.tone(0xFFD4AF37) : const Color(0xFF8A6B1A),
                                    size: 18,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          strings.notificationScheduleTitle,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: isDark ? Colors.white70 : Colors.black87,
                                          ),
                                        ),
                                        Text(
                                          _verseFrequency == 'hourly_2'
                                              ? (strings.language == AppLanguage.turkish
                                                  ? '09:00 - 22:00 arasında her 30 dakikada bir iletilir'
                                                  : (strings.language == AppLanguage.indonesian
                                                      ? 'Dikirim setiap 30 menit antara 09:00 - 22:00'
                                                      : (strings.language == AppLanguage.arabic
                                                          ? 'يصل كل ٣٠ دقيقة بين ٠٩:٠٠ - ٢٢:٠٠'
                                                          : 'Delivered every 30 mins between 09:00 - 22:00')))
                                              : (_verseFrequency == 'hourly_1'
                                                  ? (strings.language == AppLanguage.turkish
                                                      ? '09:00 - 22:00 arasında her saat başında iletilir'
                                                      : (strings.language == AppLanguage.indonesian
                                                          ? 'Dikirim setiap jam antara 09:00 - 22:00'
                                                          : (strings.language == AppLanguage.arabic
                                                              ? 'يصل كل ساعة بين ٠٩:٠٠ - ٢٢:٠٠'
                                                              : 'Delivered hourly between 09:00 - 22:00')))
                                                  : (strings.language == AppLanguage.turkish
                                                      ? 'Günün ayeti bu saatte iletilir (dokunup değiştir)'
                                                      : (strings.language == AppLanguage.indonesian
                                                          ? 'Ayat harian dikirim pada jam ini (ketuk untuk mengubah)'
                                                          : (strings.language == AppLanguage.arabic
                                                              ? 'تصل آية اليوم في هذا الوقت (المس للتعديل)'
                                                              : 'Daily verse arrives at this time (tap to change)')))),
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            color: isDark ? Colors.white38 : AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 0.2 : 0.16),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: isDark
                                            ? BeyanColors.tone(0xFFD4AF37)
                                            : const Color(0xFF8A6B1A).withValues(alpha: 0.6),
                                      ),
                                    ),
                                    child: Text(
                                      _verseFrequency == 'hourly_2'
                                          ? (strings.language == AppLanguage.turkish
                                              ? '30 dk'
                                              : (strings.language == AppLanguage.arabic
                                                  ? '٣٠ د'
                                                  : (strings.language == AppLanguage.indonesian
                                                      ? '30 mnt'
                                                      : '30 min')))
                                          : (_verseFrequency == 'hourly_1'
                                              ? (strings.language == AppLanguage.turkish
                                                  ? '1 saat'
                                                  : (strings.language == AppLanguage.arabic
                                                      ? 'ساعة'
                                                      : (strings.language == AppLanguage.indonesian
                                                          ? '1 jam'
                                                          : '1 hour')))
                                              : '${_verseHour.toString().padLeft(2, '0')}:${_verseMinute.toString().padLeft(2, '0')}'),
                                      style: TextStyle(
                                        color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A),
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 12),

                          // Gönderim Sıklığı (Saatte 2 kez, Her saat başı, Günde 1, Sabah & Akşam)
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ChoiceChip(
                                label: Text(
                                  strings.verseFreq2PerHour,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: _verseFrequency == 'hourly_2' ? FontWeight.bold : FontWeight.w500,
                                    color: _verseFrequency == 'hourly_2'
                                        ? Colors.black
                                        : (isDark ? Colors.white70 : Colors.black87),
                                  ),
                                ),
                                selected: _verseFrequency == 'hourly_2',
                                onSelected: (_) => _changeVerseFreq('hourly_2'),
                                selectedColor: BeyanColors.tone(0xFFD4AF37),
                                backgroundColor: isDark ? BeyanColors.tone(0xFF071F1B) : Colors.grey.shade100,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  side: BorderSide(
                                    color: _verseFrequency == 'hourly_2'
                                        ? BeyanColors.tone(0xFFD4AF37)
                                        : Colors.transparent,
                                  ),
                                ),
                              ),
                              ChoiceChip(
                                label: Text(
                                  strings.verseFreqHourly,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: _verseFrequency == 'hourly_1' ? FontWeight.bold : FontWeight.w500,
                                    color: _verseFrequency == 'hourly_1'
                                        ? Colors.black
                                        : (isDark ? Colors.white70 : Colors.black87),
                                  ),
                                ),
                                selected: _verseFrequency == 'hourly_1',
                                onSelected: (_) => _changeVerseFreq('hourly_1'),
                                selectedColor: BeyanColors.tone(0xFFD4AF37),
                                backgroundColor: isDark ? BeyanColors.tone(0xFF071F1B) : Colors.grey.shade100,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  side: BorderSide(
                                    color: _verseFrequency == 'hourly_1'
                                        ? BeyanColors.tone(0xFFD4AF37)
                                        : Colors.transparent,
                                  ),
                                ),
                              ),
                              ChoiceChip(
                                label: Text(
                                  strings.verseFreqDaily,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: _verseFrequency == 'daily' ? FontWeight.bold : FontWeight.w500,
                                    color: _verseFrequency == 'daily'
                                        ? Colors.black
                                        : (isDark ? Colors.white70 : Colors.black87),
                                  ),
                                ),
                                selected: _verseFrequency == 'daily',
                                onSelected: (_) => _changeVerseFreq('daily'),
                                selectedColor: BeyanColors.tone(0xFFD4AF37),
                                backgroundColor: isDark ? BeyanColors.tone(0xFF071F1B) : Colors.grey.shade100,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  side: BorderSide(
                                    color: _verseFrequency == 'daily'
                                        ? BeyanColors.tone(0xFFD4AF37)
                                        : Colors.transparent,
                                  ),
                                ),
                              ),
                              ChoiceChip(
                                label: Text(
                                  strings.verseFreqMorningEvening,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: _verseFrequency == 'morning_evening' ? FontWeight.bold : FontWeight.w500,
                                    color: _verseFrequency == 'morning_evening'
                                        ? Colors.black
                                        : (isDark ? Colors.white70 : Colors.black87),
                                  ),
                                ),
                                selected: _verseFrequency == 'morning_evening',
                                onSelected: (_) => _changeVerseFreq('morning_evening'),
                                selectedColor: BeyanColors.tone(0xFFD4AF37),
                                backgroundColor: isDark ? BeyanColors.tone(0xFF071F1B) : Colors.grey.shade100,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  side: BorderSide(
                                    color: _verseFrequency == 'morning_evening'
                                        ? BeyanColors.tone(0xFFD4AF37)
                                        : Colors.transparent,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          // Âyet Bildirimini Anında Test Et Butonu
                          SizedBox(
                            width: double.infinity,
                            child: TextButton.icon(
                              onPressed: _sendTestVerse,
                              style: TextButton.styleFrom(
                                foregroundColor: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A),
                                padding: const EdgeInsets.symmetric(vertical: 8),
                              ),
                              icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                              label: Text(
                                strings.testVerseBtn,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark ? BeyanColors.tone(0xFF0C2923) : Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: BeyanColors.tone(0xFF10B981).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.lightbulb_outline_rounded,
                          color: isDark ? BeyanColors.tone(0xFF2DD4BF) : const Color(0xFF0A463B),
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            strings.language == AppLanguage.turkish
                                ? 'Günün ayeti bildirimleri; telefonunuzun kilit ekranında ve bildirim merkezinde zarif bir tefekkür fırsatı sunar. Sıklığı yukarıdan dilediğiniz gibi ayarlayabilirsiniz.'
                                : 'Daily verse notifications offer inspiring moments of contemplation on your lock screen and notification center.',
                            style: TextStyle(
                              color: isDark ? Colors.white70 : Colors.black87,
                              fontSize: 11.5,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          ),
    );
  }

  IconData _getPrayerIcon(PrayerName p) {
    switch (p) {
      case PrayerName.fajr:
        return Icons.nights_stay_rounded;
      case PrayerName.sunrise:
        return Icons.wb_twilight_rounded;
      case PrayerName.dhuhr:
        return Icons.wb_sunny_rounded;
      case PrayerName.asr:
        return Icons.wb_sunny_outlined;
      case PrayerName.maghrib:
        return Icons.brightness_6_rounded;
      case PrayerName.isha:
        return Icons.dark_mode_rounded;
    }
  }

  String _getPrayerDesc(PrayerName p, AppStrings strings) {
    switch (p) {
      case PrayerName.fajr:
        return strings.fajrDesc;
      case PrayerName.sunrise:
        return strings.sunriseDesc;
      case PrayerName.dhuhr:
        return strings.dhuhrDesc;
      case PrayerName.asr:
        return strings.asrDesc;
      case PrayerName.maghrib:
        return strings.maghribDesc;
      case PrayerName.isha:
        return strings.ishaDesc;
    }
  }
}
