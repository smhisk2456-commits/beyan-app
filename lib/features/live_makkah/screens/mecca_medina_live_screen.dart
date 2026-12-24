import 'dart:convert';
import 'dart:io';
import 'package:islamic_app/core/theme/beyan_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import '../../../core/localization/app_strings.dart';

/// 24/7 Mekke & Medine Uygulama İçi Canlı Yayın Ekranı (In-App Live Stream Player)
class MeccaMedinaLiveScreen extends ConsumerStatefulWidget {
  const MeccaMedinaLiveScreen({super.key});

  @override
  ConsumerState<MeccaMedinaLiveScreen> createState() => _MeccaMedinaLiveScreenState();
}

class _MeccaMedinaLiveScreenState extends ConsumerState<MeccaMedinaLiveScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // Saudi Quran TV (Makkah): @SaudiQuranTv -> kalıcı kanal ID: UCos52azQNBgW63_9uDJoPDA
  // Saudi Sunnah TV (Madinah): @SaudiSunnahTv -> kalıcı kanal ID: UCROKYPep-UuODNwyipe6JMw
  static const String _makkahChannelId = 'UCos52azQNBgW63_9uDJoPDA';
  static const String _madinahChannelId = 'UCROKYPep-UuODNwyipe6JMw';
  static const String _makkahDefaultVideoId = 'IsJTAdC3-Jw';
  static const String _madinahDefaultVideoId = '27cln-IxOGo';
  static const String _makkahHandle = '@SaudiQuranTv';
  static const String _madinahHandle = '@SaudiSunnahTv';

  String _makkahVideoId = _makkahDefaultVideoId;
  String _madinahVideoId = _madinahDefaultVideoId;

  late final WebViewController _makkahController;
  late final WebViewController _madinahController;

  bool _isMakkahLoading = true;
  bool _isMadinahLoading = true;
  bool _isFullScreen = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!mounted) return;
      if (_tabController.indexIsChanging) return;
      // İki yayının aynı anda ses çalmasını önlemek için aktif olmayan sekmedeki videoyu durdur
      if (_tabController.index == 0) {
        _madinahController
            .runJavaScript(
                'try { if(window.player && player.pauseVideo){player.pauseVideo();} var v=document.querySelector("video"); if(v){v.pause();} } catch(e){}')
            .catchError((_) {});
      } else {
        _makkahController
            .runJavaScript(
                'try { if(window.player && player.pauseVideo){player.pauseVideo();} var v=document.querySelector("video"); if(v){v.pause();} } catch(e){}')
            .catchError((_) {});
      }
      setState(() {});
    });

    _initControllers();
  }

  /// Gömülü oynatıcı için uygulamaya ait gerçek ve geçerli HTTPS origin.
  static const String _embedOrigin = 'https://smhisk2456-commits.github.io';

  /// Resmi YouTube kanalının (/live) güncel canlı yayın video ID'sini dinamik olarak çözer.
  /// Böylece yayın yeniden başlatılsa bile eski ID yüzünden asla hata vermez.
  Future<String?> _resolveLiveVideoId(String handle) async {
    HttpClient? client;
    try {
      client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
      final req = await client.getUrl(Uri.parse('https://www.youtube.com/$handle/live'));
      req.headers.set(
        HttpHeaders.userAgentHeader,
        'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1',
      );
      req.headers.set(HttpHeaders.cookieHeader, 'CONSENT=YES+1');
      final res = await req.close().timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final body = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 6));
        final match = RegExp(r'"videoId":"([a-zA-Z0-9_-]{11})"').firstMatch(body);
        if (match != null) {
          return match.group(1);
        }
      }
    } catch (e) {
      debugPrint('Live videoId çözümleme uyarısı ($handle): $e');
    } finally {
      client?.close(force: true);
    }
    return null;
  }

  // Gömülü oynatıcı hata verirse otomatik olarak kalıcı kanal canlı yayınına geçildi mi?
  bool _makkahFallbackUsed = false;
  bool _madinahFallbackUsed = false;

  WebViewController _createController(
    String name,
    VoidCallback onFinished,
    VoidCallback onPlayerError,
  ) {
    late final PlatformWebViewControllerCreationParams params;
    if (WebViewPlatform.instance is WebKitWebViewPlatform) {
      params = WebKitWebViewControllerCreationParams(
        allowsInlineMediaPlayback: true,
        mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
      );
    } else {
      params = const PlatformWebViewControllerCreationParams();
    }

    late final WebViewController controller;
    controller = WebViewController.fromPlatformCreationParams(params)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..addJavaScriptChannel(
        'BeyanPlayer',
        onMessageReceived: (message) {
          debugPrint('$name player event: ${message.message}');
          if (message.message.startsWith('error')) {
            onPlayerError();
          } else if (message.message == 'ready' || message.message == 'playing') {
            onFinished();
          }
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (url) {
            onFinished();
          },
          onWebResourceError: (error) {
            debugPrint('$name stream error: ${error.description}');
            onFinished();
          },
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri == null) return NavigationDecision.prevent;
            if (uri.scheme == 'https' || uri.scheme == 'about') {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
        ),
      );
    return controller;
  }

  void _initControllers() {
    _makkahController = _createController(
      'Makkah',
      () {
        if (mounted && _isMakkahLoading) setState(() => _isMakkahLoading = false);
      },
      () {
        if (!_makkahFallbackUsed && mounted) {
          _makkahFallbackUsed = true;
          _loadChannelLiveEmbed(_makkahController, _makkahChannelId);
        }
      },
    );

    _madinahController = _createController(
      'Madinah',
      () {
        if (mounted && _isMadinahLoading) setState(() => _isMadinahLoading = false);
      },
      () {
        if (!_madinahFallbackUsed && mounted) {
          _madinahFallbackUsed = true;
          _loadChannelLiveEmbed(_madinahController, _madinahChannelId);
        }
      },
    );

    _resolveAndLoadBoth();
  }

  Future<void> _resolveAndLoadBoth() async {
    final results = await Future.wait([
      _resolveLiveVideoId(_makkahHandle),
      _resolveLiveVideoId(_madinahHandle),
    ]);
    if (!mounted) return;
    if (results[0] != null && results[0]!.isNotEmpty) {
      _makkahVideoId = results[0]!;
    }
    if (results[1] != null && results[1]!.isNotEmpty) {
      _madinahVideoId = results[1]!;
    }
    _loadStream(_makkahController, _makkahVideoId);
    _loadStream(_madinahController, _madinahVideoId);
  }

  /// YouTube IFrame Player API ile gömülü oynatıcıyı yükler.
  /// Oynatıcı hata verirse (gömme kısıtlaması vb.) Flutter'a bildirir.
  void _loadStream(WebViewController controller, String videoId) {
    final html = '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
  <meta name="referrer" content="strict-origin-when-cross-origin">
  <style>
    * { margin: 0; padding: 0; box-sizing: border-box; background-color: #000; }
    html, body { width: 100%; height: 100%; overflow: hidden; background: #000; }
    #player { position: absolute; top: 0; left: 0; width: 100%; height: 100%; border: 0; }
  </style>
</head>
<body>
  <div id="player"></div>
  <script>
    function post(m) { try { BeyanPlayer.postMessage(m); } catch (e) {} }
    var player;
    function onYouTubeIframeAPIReady() {
      player = new YT.Player('player', {
        width: '100%',
        height: '100%',
        videoId: '$videoId',
        playerVars: {
          autoplay: 1, playsinline: 1, rel: 0, modestbranding: 1, fs: 1,
          origin: '$_embedOrigin',
          widget_referrer: '$_embedOrigin'
        },
        events: {
          onReady: function(e) { post('ready'); try { e.target.playVideo(); } catch (x) {} },
          onStateChange: function(e) { if (e.data === 1) { started = true; post('playing'); } },
          onError: function(e) { post('error:' + e.data); }
        }
      });
    }
    var started = false;
    // Oynatıcı hata ekranında kalıp hiç oynatmazsa (ör. Hata 152) yedek moda geç
    setTimeout(function() { if (!started) post('error:noplay'); }, 15000);
    var tag = document.createElement('script');
    tag.src = 'https://www.youtube.com/iframe_api';
    tag.onerror = function() { post('error:api'); };
    document.head.appendChild(tag);
    // API 12 sn içinde hazır olmazsa yedek moda geç
    setTimeout(function() { if (!player) post('error:timeout'); }, 12000);
  </script>
</body>
</html>
''';
    controller.loadHtmlString(html, baseUrl: _embedOrigin);
  }

  /// Yedek mod 1: YouTube kalıcı kanal canlı yayın embed adresi (video ID değişse bile çalışır).
  void _loadChannelLiveEmbed(WebViewController controller, String channelId) {
    controller.loadRequest(
      Uri.parse('https://www.youtube.com/embed/live_stream?channel=$channelId&autoplay=1&playsinline=1&rel=0'),
      headers: const {'Referer': _embedOrigin},
    );
  }

  /// Yedek mod 2: Doğrudan YouTube mobil canlı yayın sayfası.
  void _loadMobileLivePage(WebViewController controller, String handle) {
    controller.loadRequest(
      Uri.parse('https://m.youtube.com/$handle/live'),
    );
  }

  void _reloadCurrentStream() {
    HapticFeedback.lightImpact();
    if (_tabController.index == 0) {
      setState(() => _isMakkahLoading = true);
      _makkahFallbackUsed = false;
      _resolveLiveVideoId(_makkahHandle).then((vid) {
        if (!mounted) return;
        if (vid != null && vid.isNotEmpty) _makkahVideoId = vid;
        _loadStream(_makkahController, _makkahVideoId);
      });
    } else {
      setState(() => _isMadinahLoading = true);
      _madinahFallbackUsed = false;
      _resolveLiveVideoId(_madinahHandle).then((vid) {
        if (!mounted) return;
        if (vid != null && vid.isNotEmpty) _madinahVideoId = vid;
        _loadStream(_madinahController, _madinahVideoId);
      });
    }
  }

  /// "Doğrudan" modu: gömülü oynatıcıyı atlayıp canlı yayını uygulama içinde
  /// YouTube mobil canlı yayın sayfasından oynatır.
  void _loadDirectStream() {
    HapticFeedback.lightImpact();
    if (_tabController.index == 0) {
      setState(() => _isMakkahLoading = true);
      _makkahFallbackUsed = true;
      _loadMobileLivePage(_makkahController, _makkahHandle);
    } else {
      setState(() => _isMadinahLoading = true);
      _madinahFallbackUsed = true;
      _loadMobileLivePage(_madinahController, _madinahHandle);
    }
  }

  Future<void> _openOfficialLiveChannel(String channelHandle) async {
    HapticFeedback.lightImpact();
    final appUri = Uri.parse('youtube://www.youtube.com/$channelHandle/live');
    final webUri = Uri.parse('https://www.youtube.com/$channelHandle/live');
    try {
      if (await canLaunchUrl(appUri)) {
        await launchUrl(appUri, mode: LaunchMode.externalApplication);
        return;
      }
    } catch (_) {}
    if (await canLaunchUrl(webUri)) {
      await launchUrl(webUri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  void dispose() {
    try {
      _makkahController.loadRequest(Uri.parse('about:blank'));
      _madinahController.loadRequest(Uri.parse('about:blank'));
    } catch (_) {}
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);

    if (_isFullScreen) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: WebViewWidget(
                  controller: _tabController.index == 0 ? _makkahController : _madinahController,
                ),
              ),
              Positioned(
                top: 16,
                right: 16,
                child: IconButton.filled(
                  icon: const Icon(Icons.fullscreen_exit_rounded, color: Colors.white),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black.withValues(alpha: 0.6),
                  ),
                  onPressed: () => setState(() => _isFullScreen = false),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? BeyanColors.tone(0xFF011815) : const Color(0xFFF6F4EE),
      appBar: AppBar(
        backgroundColor: isDark ? null : const Color(0xFFFFFFFF),
        foregroundColor: isDark ? Colors.white : const Color(0xFF102420),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: isDark ? 0 : 1,
        title: Text(
          strings.liveBroadcastTitle,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF102420),
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(
              Icons.refresh_rounded,
              color: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A),
            ),
            tooltip: strings.refreshStream,
            onPressed: _reloadCurrentStream,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A),
          indicatorWeight: 3,
          labelColor: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF0A463B),
          unselectedLabelColor: isDark ? Colors.white60 : const Color(0xFF475B56),
          tabs: [
            Tab(
              icon: const Icon(Icons.mosque_rounded),
              text: strings.makkahLiveTitle,
            ),
            Tab(
              icon: const Icon(Icons.nightlight_round),
              text: strings.madinahLiveTitle,
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildLiveTab(
            controller: _makkahController,
            isLoading: _isMakkahLoading,
            title: strings.makkahLiveTitle,
            subtitle: strings.makkahLiveSubtitle,
            badge: strings.liveBadgeMakkah,
            accentColor: isDark ? BeyanColors.tone(0xFFD4AF37) : const Color(0xFF8A6B1A),
            handle: _makkahHandle,
            description: strings.makkahLiveDesc,
            hadith: strings.makkahLiveHadith,
            strings: strings,
            isDark: isDark,
          ),
          _buildLiveTab(
            controller: _madinahController,
            isLoading: _isMadinahLoading,
            title: strings.madinahLiveTitle,
            subtitle: strings.madinahLiveSubtitle,
            badge: strings.liveBadgeMadinah,
            accentColor: isDark ? BeyanColors.tone(0xFF2DD4BF) : const Color(0xFF0A463B),
            handle: _madinahHandle,
            description: strings.madinahLiveDesc,
            hadith: strings.madinahLiveHadith,
            strings: strings,
            isDark: isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildLiveTab({
    required WebViewController controller,
    required bool isLoading,
    required String title,
    required String subtitle,
    required String badge,
    required Color accentColor,
    required String handle,
    required String description,
    required String hadith,
    required AppStrings strings,
    required bool isDark,
  }) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── 1. Uygulama İçi Video Oynatıcı Kartı ──────────────────────
          Container(
            height: 230,
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: accentColor.withValues(alpha: isDark ? 0.6 : 0.45),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.6 : 0.14),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: WebViewWidget(controller: controller),
                  ),

                  // Yükleniyor İndikatörü
                  if (isLoading)
                    Positioned.fill(
                      child: Container(
                        color: isDark ? BeyanColors.tone(0xFF032620) : const Color(0xFFF6F4EE),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(color: accentColor),
                              const SizedBox(height: 12),
                              Text(
                                '$badge ${strings.connectingLive}',
                                style: TextStyle(
                                  color: accentColor,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  // Tam Ekran Butonu (Sağ Üst)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: IconButton.filled(
                      icon: const Icon(Icons.fullscreen_rounded, color: Colors.white, size: 20),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black.withValues(alpha: 0.6),
                      ),
                      tooltip: strings.fullscreenTooltip,
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        setState(() => _isFullScreen = true);
                      },
                    ),
                  ),

                  // Canlı Rozeti (Sol Üst)
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.red.withValues(alpha: 0.4),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            badge,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ── 2. Kontrol ve Aksiyon Butonları ─────────────────────────
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _reloadCurrentStream,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(strings.refreshStream),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A),
                    side: BorderSide(
                      color: (isDark ? BeyanColors.tone(0xFFFFDF7A) : const Color(0xFF8A6B1A))
                          .withValues(alpha: 0.5),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: _loadDirectStream,
                icon: const Icon(Icons.bolt_rounded, size: 18),
                label: Text(strings.directStream),
                style: OutlinedButton.styleFrom(
                  foregroundColor: isDark ? BeyanColors.tone(0xFF2DD4BF) : const Color(0xFF0A463B),
                  side: BorderSide(
                    color: (isDark ? BeyanColors.tone(0xFF2DD4BF) : const Color(0xFF0A463B))
                        .withValues(alpha: 0.5),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _openOfficialLiveChannel(handle),
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: Text(strings.openInYouTube),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: isDark ? Colors.black : Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── 3. Canlı Yayın Bilgi Kartı ───────────────────────────────
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: isDark ? BeyanColors.tone(0xFF032620) : const Color(0xFFFFFFFF),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: accentColor.withValues(alpha: isDark ? 0.3 : 0.35),
                width: 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.live_tv_rounded, color: accentColor, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          color: isDark ? Colors.white : const Color(0xFF102420),
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: isDark ? Colors.white.withValues(alpha: 0.7) : const Color(0xFF475B56),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  description,
                  style: TextStyle(
                    color: isDark ? Colors.white.withValues(alpha: 0.85) : const Color(0xFF102420),
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.black.withValues(alpha: 0.25) : const Color(0xFFF4F1E8),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: accentColor.withValues(alpha: isDark ? 0.2 : 0.3),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    hadith,
                    style: TextStyle(
                      color: isDark
                          ? BeyanColors.tone(0xFFFFDF7A).withValues(alpha: 0.95)
                          : const Color(0xFF0A463B),
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      height: 1.4,
                    ),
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
