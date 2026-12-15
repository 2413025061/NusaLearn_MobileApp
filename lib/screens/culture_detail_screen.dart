import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../constants/app_colors.dart';
import '../data/culture_media_links.dart';
import '../models/culture_model.dart';
import '../services/database_service.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../services/tts_service.dart';
import '../widgets/study_notes_section.dart';

class CultureDetailScreen extends StatefulWidget {
  final CultureItem item;

  const CultureDetailScreen({super.key, required this.item});

  @override
  State<CultureDetailScreen> createState() => _CultureDetailScreenState();
}

class _CultureDetailScreenState extends State<CultureDetailScreen> {
  static const int _requiredReadSeconds = 8;

  final ScrollController _scrollController = ScrollController();
  final Set<String> _viewedDetailTitles = {};
  Timer? _readTimer;
  int _elapsedSeconds = 0;
  bool _hasScrolledEnough = false;
  bool _isLearned = false;
  bool _isBookmarked = false;

  bool get _allDetailsViewed =>
      widget.item.details.every((d) => _viewedDetailTitles.contains(d.title));

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _initReadingState();
  }

  @override
  void dispose() {
    TtsService.stop();
    _readTimer?.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initReadingState() async {
    final learned = await StorageService.isCultureLearned(widget.item.id);
    final bookmarked = await DatabaseService.isBookmarked('culture', widget.item.id);
    if (!mounted) return;
    setState(() {
      _isLearned = learned;
      _isBookmarked = bookmarked;
      if (learned) {
        for (final d in widget.item.details) {
          _viewedDetailTitles.add(d.title);
        }
      }
    });

    if (!learned) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkScrollExtent());
      _readTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        setState(() {
          _elapsedSeconds++;
        });
        _checkScrollExtent();
        _tryCompleteReading();
      });
    }
  }

  void _onScroll() {
    _checkScrollExtent();
    _tryCompleteReading();
  }

  void _checkScrollExtent() {
    if (_hasScrolledEnough || !_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.maxScrollExtent <= 24 || pos.pixels >= pos.maxScrollExtent * 0.70) {
      setState(() {
        _hasScrolledEnough = true;
      });
    }
  }

  Future<void> _tryCompleteReading() async {
    if (_isLearned) return;
    if (_elapsedSeconds >= _requiredReadSeconds &&
        _hasScrolledEnough &&
        _allDetailsViewed) {
      _readTimer?.cancel();
      await StorageService.markCultureAsLearned(widget.item.id);
      SoundService.playClick();
      if (!mounted) return;
      setState(() {
        _isLearned = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Semua materi & adat telah dibaca! Ditandai selesai dipelajari.'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  Future<void> _toggleBookmark() async {
    SoundService.playClick();
    final newState = await DatabaseService.toggleBookmark('culture', widget.item.id);
    if (!mounted) return;
    setState(() {
      _isBookmarked = newState;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          newState ? 'Ditambahkan ke Favorit.' : 'Dihapus dari Favorit.',
        ),
        duration: const Duration(milliseconds: 1400),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _handleLearnedBadgeTap() async {
    if (!_isLearned) {
      final remaining = (_requiredReadSeconds - _elapsedSeconds).clamp(0, _requiredReadSeconds);
      final viewed = _viewedDetailTitles.length;
      final total = widget.item.details.length;

      String msg;
      if (!_allDetailsViewed) {
        msg = 'Buka & lihat semua Kekayaan Budaya ($viewed/$total), baca $remaining detik lagi, lalu gulir ke bawah.';
      } else if (remaining > 0) {
        msg = 'Baca materi minimal $remaining detik lagi & gulir ke bawah untuk menandai selesai.';
      } else {
        msg = 'Gulir layar ke bawah sampai selesai membaca untuk menandai selesai.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    await StorageService.toggleCultureLearned(widget.item.id);
    final status = await StorageService.isCultureLearned(widget.item.id);
    if (!mounted) return;
    setState(() {
      _isLearned = status;
      if (!status) {
        _elapsedSeconds = 0;
        _hasScrolledEnough = false;
        _viewedDetailTitles.clear();
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Ditandai belum dipelajari.'),
        duration: const Duration(milliseconds: 1500),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        controller: _scrollController,
        slivers: [
          SliverAppBar(
            expandedHeight: 260.0,
            pinned: true,
            backgroundColor: isDark ? AppColors.backgroundDark : AppColors.primary,
            leading: Padding(
              padding: const EdgeInsets.all(8.0),
              child: CircleAvatar(
                backgroundColor: Colors.black.withOpacity(0.4),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
                  onPressed: () => Navigator.pop(context, true),
                ),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: CircleAvatar(
                  backgroundColor: Colors.black.withOpacity(0.4),
                  child: IconButton(
                    tooltip: _isBookmarked ? 'Hapus dari Favorit' : 'Simpan ke Favorit',
                    icon: Icon(
                      _isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                      color: _isBookmarked ? AppColors.accent : Colors.white,
                      size: 22,
                    ),
                    onPressed: _toggleBookmark,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: CircleAvatar(
                  backgroundColor: Colors.black.withOpacity(0.4),
                  child: IconButton(
                    tooltip: _isLearned ? 'Selesai dipelajari' : 'Sedang membaca',
                    icon: Icon(
                      _isLearned ? Icons.check_circle_rounded : Icons.menu_book_rounded,
                      color: _isLearned ? AppColors.accent : Colors.white,
                      size: 22,
                    ),
                    onPressed: _handleLearnedBadgeTap,
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                item.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  shadows: [
                    Shadow(color: Colors.black54, blurRadius: 6),
                  ],
                ),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'culture-img-${item.id}',
                    child: Image.asset(
                      item.img,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: AppColors.primary.withOpacity(0.2),
                        child: const Icon(Icons.image, size: 80, color: Colors.white),
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withOpacity(0.3),
                          Colors.transparent,
                          Colors.black.withOpacity(0.7),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withOpacity(isDark ? 0.25 : 0.2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.accent),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.place_rounded,
                              size: 16,
                              color: isDark ? AppColors.accent : AppColors.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Wilayah: ${item.region}',
                              style: TextStyle(
                                color: isDark ? AppColors.accentLight : AppColors.primaryDark,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _buildReadingStatusPill(isDark),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Mengenal Daerah',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.accent : AppColors.primary,
                        ),
                      ),
                      ValueListenableBuilder<bool>(
                        valueListenable: TtsService.isSpeakingNotifier,
                        builder: (context, isSpeaking, _) {
                          final isThisSpeaking = isSpeaking &&
                              TtsService.activeItemIdNotifier.value == 'culture_${item.id}';
                          return InkWell(
                            onTap: () {
                              SoundService.playClick();
                              final detailsText = item.details
                                  .map((d) => '${d.title}: ${d.content}')
                                  .join('. ');
                              TtsService.toggleSpeak(
                                itemId: 'culture_${item.id}',
                                text: 'Provinsi ${item.title}, wilayah ${item.region}. ${item.desc}. $detailsText',
                              );
                            },
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: isThisSpeaking
                                    ? AppColors.accent
                                    : (isDark ? AppColors.surfaceDark : Colors.white),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isDark ? AppColors.accent : AppColors.primary,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isThisSpeaking
                                        ? Icons.stop_circle_rounded
                                        : Icons.volume_up_rounded,
                                    size: 16,
                                    color: isThisSpeaking
                                        ? Colors.black87
                                        : (isDark ? AppColors.accent : AppColors.primary),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    isThisSpeaking ? 'Hentikan' : 'Dengarkan',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: isThisSpeaking
                                          ? Colors.black87
                                          : (isDark ? AppColors.accent : AppColors.primary),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.desc,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.7,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Kekayaan Budaya & Adat',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.accent : AppColors.primary,
                        ),
                      ),
                      Text(
                        'Lihat semua (${_viewedDetailTitles.length}/${item.details.length})',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: _allDetailsViewed
                              ? const Color(0xFF2E7D32)
                              : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...item.details.map((detail) => _buildInteractiveDetailCard(detail, isDark)),
                  const SizedBox(height: 16),
                  StudyNotesSection(
                    itemType: 'culture',
                    itemId: item.id,
                    itemTitle: item.title,
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadingStatusPill(bool isDark) {
    final remaining = (_requiredReadSeconds - _elapsedSeconds).clamp(0, _requiredReadSeconds);
    final viewed = _viewedDetailTitles.length;
    final total = widget.item.details.length;

    final String label;
    if (_isLearned) {
      label = 'Selesai Dipelajari';
    } else if (!_allDetailsViewed) {
      label = 'Lihat semua adat ($viewed/$total)';
    } else if (remaining > 0) {
      label = 'Membaca (${remaining}d)...';
    } else {
      label = 'Gulir ke bawah untuk selesai';
    }

    return InkWell(
      onTap: _handleLearnedBadgeTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: _isLearned
              ? const Color(0xFF2E7D32).withOpacity(isDark ? 0.3 : 0.15)
              : AppColors.primary.withOpacity(isDark ? 0.22 : 0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _isLearned
                ? const Color(0xFF2E7D32)
                : (isDark ? AppColors.accent.withOpacity(0.6) : AppColors.primary.withOpacity(0.45)),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isLearned)
              Icon(
                Icons.check_circle_rounded,
                size: 15,
                color: isDark ? const Color(0xFF81C784) : const Color(0xFF2E7D32),
              )
            else
              SizedBox(
                width: 13,
                height: 13,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  value: total == 0
                      ? 1.0
                      : ((viewed / total) * 0.5 +
                              (_elapsedSeconds / _requiredReadSeconds).clamp(0.0, 1.0) * 0.5)
                          .clamp(0.05, 1.0),
                  color: isDark ? AppColors.accent : AppColors.primary,
                  backgroundColor: Colors.grey.withOpacity(0.25),
                ),
              ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: _isLearned
                    ? (isDark ? const Color(0xFFA5D6A7) : const Color(0xFF1B5E20))
                    : (isDark ? AppColors.accentLight : AppColors.primaryDark),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInteractiveDetailCard(CultureDetail detail, bool isDark) {
    IconData iconData = Icons.palette_rounded;
    Color iconColor = isDark ? AppColors.accent : AppColors.primary;
    String badgeText = 'Lihat Info';

    final lowerTitle = detail.title.toLowerCase();
    if (lowerTitle.contains('tari')) {
      iconData = Icons.accessibility_new_rounded;
      iconColor = const Color(0xFFFFA726);
      badgeText = 'Video Tari';
    } else if (lowerTitle.contains('rumah')) {
      iconData = Icons.home_rounded;
      iconColor = const Color(0xFF42A5F5);
      badgeText = 'Foto Rumah';
    } else if (lowerTitle.contains('bahasa')) {
      iconData = Icons.record_voice_over_rounded;
      iconColor = const Color(0xFF66BB6A);
      badgeText = 'Detail Bahasa';
    }

    final isViewed = _viewedDetailTitles.contains(detail.title);

    return _InteractiveCultureCard(
      detail: detail,
      iconData: iconData,
      iconColor: iconColor,
      badgeText: isViewed ? 'Sudah dilihat' : badgeText,
      isViewed: isViewed,
      isDark: isDark,
      onTap: () {
        SoundService.playClick();
        setState(() {
          _viewedDetailTitles.add(detail.title);
        });
        _tryCompleteReading();
        _showCultureMediaSheet(detail, iconData, iconColor, isDark);
      },
    );
  }

  void _showCultureMediaSheet(
    CultureDetail detail,
    IconData iconData,
    Color iconColor,
    bool isDark,
  ) {
    final lowerTitle = detail.title.toLowerCase();
    final isTari = lowerTitle.contains('tari');
    final isRumah = lowerTitle.contains('rumah');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _CultureMediaModal(
        item: widget.item,
        detail: detail,
        iconData: iconData,
        iconColor: iconColor,
        isTari: isTari,
        isRumah: isRumah,
        isDark: isDark,
      ),
    );
  }
}

class _InteractiveCultureCard extends StatefulWidget {
  final CultureDetail detail;
  final IconData iconData;
  final Color iconColor;
  final String badgeText;
  final bool isViewed;
  final bool isDark;
  final VoidCallback onTap;

  const _InteractiveCultureCard({
    required this.detail,
    required this.iconData,
    required this.iconColor,
    required this.badgeText,
    required this.isViewed,
    required this.isDark,
    required this.onTap,
  });

  @override
  State<_InteractiveCultureCard> createState() => _InteractiveCultureCardState();
}

class _InteractiveCultureCardState extends State<_InteractiveCultureCard> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final double scale = _isPressed ? 0.98 : (_isHovered ? 1.015 : 1.0);
    final bool active = _isHovered || _isPressed;
    final Color badgeColor = widget.isViewed ? const Color(0xFF2E7D32) : widget.iconColor;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: active
                  ? (widget.isDark
                      ? widget.iconColor.withOpacity(0.12)
                      : widget.iconColor.withOpacity(0.06))
                  : (widget.isDark ? AppColors.surfaceDark : Colors.white),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: active
                      ? widget.iconColor.withOpacity(0.22)
                      : (widget.isDark ? Colors.black26 : Colors.black.withOpacity(0.04)),
                  blurRadius: active ? 16 : 10,
                  offset: Offset(0, active ? 6 : 4),
                ),
              ],
              border: Border.all(
                color: active
                    ? widget.iconColor.withOpacity(0.65)
                    : (widget.isViewed
                        ? const Color(0xFF2E7D32).withOpacity(0.35)
                        : (widget.isDark ? AppColors.borderDark : Colors.black.withOpacity(0.05))),
                width: active ? 1.5 : 1.0,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: widget.iconColor.withOpacity(widget.isDark ? 0.22 : 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(widget.iconData, color: widget.iconColor, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.detail.title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: widget.iconColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.detail.content,
                        style: TextStyle(
                          fontSize: 13,
                          color: widget.isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: badgeColor.withOpacity(widget.isDark ? 0.2 : 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.isViewed) ...[
                        Icon(Icons.check_rounded, size: 12, color: badgeColor),
                        const SizedBox(width: 3),
                      ],
                      Text(
                        widget.badgeText,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: badgeColor,
                        ),
                      ),
                      if (!widget.isViewed) ...[
                        const SizedBox(width: 3),
                        Icon(Icons.arrow_forward_ios_rounded, size: 11, color: badgeColor),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CultureMediaModal extends StatefulWidget {
  final CultureItem item;
  final CultureDetail detail;
  final IconData iconData;
  final Color iconColor;
  final bool isTari;
  final bool isRumah;
  final bool isDark;

  const _CultureMediaModal({
    required this.item,
    required this.detail,
    required this.iconData,
    required this.iconColor,
    required this.isTari,
    required this.isRumah,
    required this.isDark,
  });

  @override
  State<_CultureMediaModal> createState() => _CultureMediaModalState();
}

class _CultureMediaModalState extends State<_CultureMediaModal> {
  bool _isCheckingNetwork = true;
  bool _isOnline = false;
  WebViewController? _webViewController;

  String? get _danceUrl => CultureMediaLinks.danceVideoUrls[widget.item.id];
  String? get _danceVideoId => CultureMediaLinks.extractYouTubeVideoId(_danceUrl);
  String? get _houseUrl => CultureMediaLinks.housePhotoUrls[widget.item.id];
  String? get _directHouseImageUrl => CultureMediaLinks.resolveDirectImageUrl(_houseUrl);

  @override
  void initState() {
    super.initState();
    _checkConnectivityAndPrepareMedia();
  }

  Future<void> _checkConnectivityAndPrepareMedia() async {
    if (mounted) {
      setState(() {
        _isCheckingNetwork = true;
      });
    }

    bool online = false;
    if (kIsWeb) {
      online = true;
    } else {
      try {
        final result = await InternetAddress.lookup('www.youtube.com')
            .timeout(const Duration(seconds: 3));
        online = result.isNotEmpty && result.first.rawAddress.isNotEmpty;
      } catch (_) {
        online = false;
      }
    }

    if (!mounted) return;

    WebViewController? controller;
    if (online && widget.isTari && _danceVideoId != null) {
      final videoId = _danceVideoId!;
      if (kIsWeb) {
        controller = WebViewController()
          ..loadRequest(
            Uri.parse('https://www.youtube.com/embed/$videoId?autoplay=1&rel=0'),
          );
      } else {
        controller = WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..setBackgroundColor(Colors.black)
          ..setUserAgent(
            'Mozilla/5.0 (Linux; Android 14; Pixel 7a) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36',
          )
          ..loadRequest(
            Uri.parse(
              'https://www.youtube.com/embed/$videoId?autoplay=1&playsinline=1&rel=0',
            ),
            headers: const {'Referer': 'https://nusalearn.app/'},
          );
      }
    }

    setState(() {
      _isOnline = online;
      _webViewController = controller;
      _isCheckingNetwork = false;
    });
  }

  Future<void> _openExternalUrl(String? rawUrl, String errorMsg) async {
    if (rawUrl == null || rawUrl.isEmpty) return;
    SoundService.playClick();
    final url = Uri.parse(rawUrl);
    try {
      final launched = await launchUrl(url, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMsg)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMsg)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bg = widget.isDark ? AppColors.surfaceDark : Colors.white;
    final textPrimary = widget.isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final textSecondary = widget.isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: widget.iconColor.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(widget.iconData, color: widget.iconColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.detail.title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: widget.iconColor,
                        ),
                      ),
                      Text(
                        '${widget.item.title} • ${widget.item.region}',
                        style: TextStyle(fontSize: 12, color: textSecondary),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close_rounded, color: textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (widget.isTari) ...[
              _buildTariSection(textSecondary),
            ] else if (widget.isRumah) ...[
              _buildRumahSection(textSecondary),
            ],
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: widget.isDark ? AppColors.backgroundDark : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: widget.isDark ? AppColors.borderDark : Colors.black.withOpacity(0.06),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.detail.content,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Bagian dari warisan budaya Provinsi ${widget.item.title} di wilayah ${widget.item.region}.',
                    style: TextStyle(fontSize: 12, color: textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTariSection(Color textSecondary) {
    if (_isCheckingNetwork) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Container(
            color: Colors.black12,
            child: const Center(child: CircularProgressIndicator()),
          ),
        ),
      );
    }

    if (_isOnline && _webViewController != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: WebViewWidget(controller: _webViewController!),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Video YouTube tersemat langsung di aplikasi.',
                  style: TextStyle(fontSize: 11.5, color: textSecondary),
                ),
              ),
              TextButton.icon(
                onPressed: () => _openExternalUrl(
                  _danceUrl,
                  'Tidak dapat membuka YouTube di perangkat ini.',
                ),
                icon: const Icon(Icons.open_in_new_rounded, size: 16, color: Color(0xFFFF0000)),
                label: const Text(
                  'Buka YouTube',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFFF0000)),
                ),
              ),
            ],
          ),
        ],
      );
    }

    // Mode Offline: hanya bisa melihat pratinjau lokal, video tidak dapat diputar
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  widget.item.img,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stack) => Container(
                    color: widget.iconColor.withOpacity(0.2),
                  ),
                ),
                Container(
                  color: Colors.black.withOpacity(0.62),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.wifi_off_rounded, color: Colors.white, size: 34),
                      const SizedBox(height: 8),
                      const Text(
                        'Tidak Ada Sinyal Internet (Mode Lihat)',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Hubungkan ke internet untuk memutar video tari adat langsung di aplikasi.',
                        style: TextStyle(color: Colors.white70, fontSize: 11.5),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _checkConnectivityAndPrepareMedia,
                        icon: const Icon(Icons.refresh_rounded, size: 16, color: Colors.white),
                        label: const Text(
                          'Coba Lagi',
                          style: TextStyle(color: Colors.white, fontSize: 12),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.white70),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRumahSection(Color textSecondary) {
    final directUrl = _directHouseImageUrl;
    final canLoadNetworkImage = _isOnline && directUrl != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: InteractiveViewer(
              minScale: 1.0,
              maxScale: 3.0,
              child: canLoadNetworkImage
                  ? Image.network(
                      directUrl,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(widget.item.img, fit: BoxFit.cover),
                            Container(
                              color: Colors.black38,
                              child: const Center(
                                child: CircularProgressIndicator(color: Colors.white),
                              ),
                            ),
                          ],
                        );
                      },
                      errorBuilder: (context, error, stack) => Image.asset(
                        widget.item.img,
                        fit: BoxFit.cover,
                      ),
                    )
                  : Image.asset(
                      widget.item.img,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stack) => Container(
                        color: widget.iconColor.withOpacity(0.2),
                        child: const Icon(Icons.home_rounded, size: 48),
                      ),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (_isCheckingNetwork)
          Text(
            'Memeriksa koneksi internet untuk foto rumah adat...',
            style: TextStyle(fontSize: 11.5, color: textSecondary),
          )
        else if (!_isOnline)
          Row(
            children: [
              Icon(Icons.wifi_off_rounded, size: 15, color: textSecondary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Mode Offline: hanya menampilkan foto lokal. Hubungkan internet untuk foto rumah adat asli.',
                  style: TextStyle(fontSize: 11.5, color: textSecondary),
                ),
              ),
              TextButton(
                onPressed: _checkConnectivityAndPrepareMedia,
                child: const Text('Muat Ulang', style: TextStyle(fontSize: 11.5)),
              ),
            ],
          )
        else if (directUrl != null)
          Text(
            'Foto rumah adat dimuat langsung dari tautan resmi (cubit untuk memperbesar).',
            style: TextStyle(fontSize: 11.5, color: textSecondary, fontStyle: FontStyle.italic),
          )
        else ...[
          Text(
            'Pratinjau lokal ditampilkan (cubit untuk memperbesar).',
            style: TextStyle(fontSize: 11.5, color: textSecondary, fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _openExternalUrl(
                _houseUrl,
                'Tidak dapat membuka browser Google di perangkat ini.',
              ),
              icon: const Icon(Icons.image_search_rounded, size: 20),
              label: Text('Lihat Foto Rumah Adat ${widget.item.title}'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A73E8),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
