import 'package:islamic_app/core/utils/navigator_guard.dart';
import 'package:islamic_app/core/theme/beyan_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/widgets/beyan_soft_permission_dialog.dart';
import '../models/city_model.dart';
import '../providers/prayer_time_providers.dart';
import '../services/prayer_time_service.dart';

/// Şehir ve Konum Seçici Bottom Sheet
class CitySelectorSheet extends StatefulWidget {
  final WidgetRef ref;

  const CitySelectorSheet({super.key, required this.ref});

  static void show(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      isDismissible: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (_) => CitySelectorSheet(ref: ref),
    );
  }

  @override
  State<CitySelectorSheet> createState() => _CitySelectorSheetState();
}

class _CitySelectorSheetState extends State<CitySelectorSheet> {
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.ref.watch(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filtered = predefinedCitiesList.where((c) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return c.name.toLowerCase().contains(q) || c.country.toLowerCase().contains(q);
    }).toList();

    final goldAccent = isDark ? BeyanColors.tone(0xFFD4AF37) : const Color(0xFF8A6B1A);

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: BoxDecoration(
        color: isDark ? BeyanColors.tone(0xFF02211C) : const Color(0xFFF6F4EE),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(
            color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 1.0 : 0.60),
            width: 1.5,
          ),
        ),
      ),
      child: Column(
        children: [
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
                    color: isDark ? Colors.white38 : Colors.black26,
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    strings.cityLocationTitle,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF0A463B),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 28),
                  color: isDark ? Colors.white70 : const Color(0xFF102420),
                  tooltip: 'Kapat',
                  onPressed: () => BeyanNavigatorGuard.safePop(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Otomatik GPS seçeneği
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: BeyanColors.tone(0xFFD4AF37),
                ),
                child: const Icon(Icons.my_location_rounded, color: Colors.black87, size: 20),
              ),
              title: Text(
                strings.autoGpsTitle,
                style: TextStyle(
                  color: isDark ? Colors.white : const Color(0xFF102420),
                  fontWeight: FontWeight.bold,
                  fontSize: 14.5,
                ),
              ),
              subtitle: Text(
                strings.autoGpsDesc,
                style: TextStyle(
                  color: isDark ? Colors.white60 : const Color(0xFF475B56),
                  fontSize: 11.5,
                ),
              ),
              tileColor: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: isDark ? 1.0 : 0.45),
                  width: 0.8,
                ),
              ),
              onTap: () async {
                HapticFeedback.lightImpact();
                final perm = await Geolocator.checkPermission();
                if (perm == LocationPermission.denied) {
                  if (context.mounted) {
                    final proceed = await BeyanSoftPermissionDialog.show(
                      context,
                      type: BeyanSoftPermissionType.location,
                    );
                    if (!proceed) return;
                  }
                }
                await PrayerTimeService.instance.saveManualCity(null);
                await widget.ref.read(prayerTimesNotifierProvider.notifier).refresh();
                if (context.mounted) BeyanNavigatorGuard.safePop(context);
              },
            ),
          ),
          const SizedBox(height: 12),

          // Arama Kutusu
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchCtrl,
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF102420),
                fontSize: 14,
              ),
              decoration: InputDecoration(
                hintText: strings.searchCityHint,
                hintStyle: TextStyle(
                  color: isDark ? Colors.white38 : const Color(0xFF475B56),
                  fontSize: 13,
                ),
                prefixIcon: Icon(Icons.search_rounded, color: goldAccent, size: 20),
                filled: true,
                fillColor: isDark ? BeyanColors.tone(0xFF03312A) : Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: isDark
                      ? BorderSide.none
                      : BorderSide(color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.30)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: isDark
                      ? BorderSide.none
                      : BorderSide(color: BeyanColors.tone(0xFFD4AF37).withValues(alpha: 0.30)),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
          ),
          const SizedBox(height: 10),

          // Şehir Listesi
          Expanded(
            child: NotificationListener<ScrollUpdateNotification>(
              onNotification: (notification) => BeyanNavigatorGuard.handleOverscrollDismiss(notification, context),
              child: ListView.separated(
                physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: filtered.length,
              separatorBuilder: (_, __) => Divider(
                color: isDark ? Colors.white10 : const Color(0xFF0A463B).withValues(alpha: 0.08),
                height: 1,
              ),
              itemBuilder: (context, index) {
                final city = filtered[index];
                return ListTile(
                  leading: Icon(Icons.location_on_outlined, color: goldAccent, size: 20),
                  title: Text(
                    city.name,
                    style: TextStyle(
                      color: isDark ? Colors.white : const Color(0xFF102420),
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    city.country,
                    style: TextStyle(
                      color: isDark ? Colors.white60 : const Color(0xFF475B56),
                      fontSize: 12,
                    ),
                  ),
                  onTap: () async {
                    HapticFeedback.lightImpact();
                    await PrayerTimeService.instance.saveManualCity(city.name);
                    await widget.ref.read(prayerTimesNotifierProvider.notifier).refresh();
                    if (context.mounted) BeyanNavigatorGuard.safePop(context);
                  },
                );
              },
            ),
            ),
          ),
        ],
      ),
    );
  }
}
