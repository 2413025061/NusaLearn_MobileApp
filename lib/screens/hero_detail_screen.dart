import 'dart:async';
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../models/hero_model.dart';
import '../services/database_service.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../services/tts_service.dart';
import '../widgets/study_notes_section.dart';

class HeroDetailScreen extends StatefulWidget {
  final HeroItem item;

  const HeroDetailScreen({super.key, required this.item});

  @override
  State<HeroDetailScreen> createState() => _HeroDetailScreenState();
}

class _HeroDetailScreenState extends State<HeroDetailScreen> {
  static const int _requiredReadSeconds = 8;

  final ScrollController _scrollController = ScrollController();
  Timer? _readTimer;
  int _elapsedSeconds = 0;
  bool _hasScrolledEnough = false;
  bool _isLearned = false;
  bool _isBookmarked = false;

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
    final learned = await StorageService.isHeroLearned(widget.item.id);
    final bookmarked = await DatabaseService.isBookmarked('hero', widget.item.id);
    if (!mounted) return;
    setState(() {
      _isLearned = learned;
      _isBookmarked = bookmarked;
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
    if (_elapsedSeconds >= _requiredReadSeconds && _hasScrolledEnough) {
      _readTimer?.cancel();
      await StorageService.markHeroAsLearned(widget.item.id);
      SoundService.playClick();
      if (!mounted) return;
      setState(() {
        _isLearned = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Biografi selesai dibaca & ditandai dipelajari!'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  Future<void> _toggleBookmark() async {
    SoundService.playClick();
    final newState = await DatabaseService.toggleBookmark('hero', widget.item.id);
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
      final msg = remaining > 0
          ? 'Baca biografi minimal $remaining detik lagi & gulir ke bawah untuk menandai selesai.'
          : 'Gulir layar ke bawah sampai selesai membaca untuk menandai selesai.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    await StorageService.toggleHeroLearned(widget.item.id);
    final status = await StorageService.isHeroLearned(widget.item.id);
    if (!mounted) return;
    setState(() {
      _isLearned = status;
      _elapsedSeconds = 0;
      _hasScrolledEnough = false;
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
          // Sliver App Bar with Hero Image
          SliverAppBar(
            expandedHeight: 280.0,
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
                    tag: 'hero-img-${item.id}',
                    child: Image.asset(
                      item.img,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: AppColors.primary.withOpacity(0.2),
                        child: const Icon(Icons.person, size: 80, color: Colors.white),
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

          // Content Body
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Info & Status Bar
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceDark : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? AppColors.borderDark : Colors.black.withOpacity(0.05),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: isDark ? Colors.black26 : Colors.black.withOpacity(0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.accent.withOpacity(0.18)
                                    : AppColors.primary.withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.military_tech_rounded,
                                color: isDark ? AppColors.accent : AppColors.primary,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.region,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.accent,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.info,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Divider(
                          height: 1,
                          color: isDark ? AppColors.borderDark : Colors.grey[200],
                        ),
                        const SizedBox(height: 10),
                        // Status Progres Belajar Pill
                        _buildReadingStatusPill(isDark),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Peran Penting / Perjuangan
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Peran Penting & Perjuangan',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.accent : AppColors.primary,
                          ),
                        ),
                      ),
                      ValueListenableBuilder<bool>(
                        valueListenable: TtsService.isSpeakingNotifier,
                        builder: (context, isSpeaking, _) {
                          final isThisSpeaking = isSpeaking &&
                              TtsService.activeItemIdNotifier.value == 'hero_${item.id}';
                          return InkWell(
                            onTap: () {
                              SoundService.playClick();
                              TtsService.toggleSpeak(
                                itemId: 'hero_${item.id}',
                                text: '${item.title}. ${item.info}. ${item.desc}. Fakta menarik: ${item.fakta}',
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
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceDark : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? AppColors.borderDark : Colors.black.withOpacity(0.04),
                      ),
                    ),
                    child: Text(
                      item.desc,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.7,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Fakta Menarik Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isDark
                            ? [
                                AppColors.accent.withOpacity(0.18),
                                AppColors.accentLight.withOpacity(0.08),
                              ]
                            : [
                                AppColors.accent.withOpacity(0.2),
                                AppColors.accentLight.withOpacity(0.3),
                              ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.accent.withOpacity(0.5)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.lightbulb_rounded, color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Fakta Menarik:',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? AppColors.accentLight : AppColors.primaryDark,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                item.fakta,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.6,
                                  fontWeight: FontWeight.w500,
                                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  StudyNotesSection(
                    itemType: 'hero',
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
    final String label;
    if (_isLearned) {
      label = 'Selesai Dipelajari';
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
                  value: (_elapsedSeconds / _requiredReadSeconds).clamp(0.0, 1.0),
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
}
