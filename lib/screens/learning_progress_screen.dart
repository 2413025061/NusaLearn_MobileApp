import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../data/app_data.dart';
import '../services/database_service.dart';
import '../services/storage_service.dart';
import 'culture_detail_screen.dart';
import 'hero_detail_screen.dart';

class LearningProgressScreen extends StatefulWidget {
  const LearningProgressScreen({super.key});

  @override
  State<LearningProgressScreen> createState() => _LearningProgressScreenState();
}

class _LearningProgressScreenState extends State<LearningProgressScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Set<String> _learnedCultures = {};
  Set<String> _learnedHeroes = {};
  int _highScore = 0;
  int _bookmarksCount = 0;
  int _notesCount = 0;
  bool _isLoading = true;

  String _cultureFilter = 'Semua'; // 'Semua', 'Selesai', 'Belum'
  String _heroFilter = 'Semua';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAllProgress();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAllProgress() async {
    final cultures = await StorageService.getLearnedCultures();
    final heroes = await StorageService.getLearnedHeroes();
    final highScore = await StorageService.getHighScore();
    final counts = await DatabaseService.getTableCounts();
    if (mounted) {
      setState(() {
        _learnedCultures = cultures;
        _learnedHeroes = heroes;
        _highScore = highScore;
        _bookmarksCount = counts['bookmarks'] ?? 0;
        _notesCount = counts['study_notes'] ?? 0;
        _isLoading = false;
      });
    }
  }

  List<_AchievementBadge> get _badges => [
        _AchievementBadge(
          title: 'Langkah Pertama',
          desc: 'Menyelesaikan bacaan materi pertamamu.',
          icon: Icons.flag_rounded,
          color: const Color(0xFF2E7D32),
          unlocked: (_learnedCultures.length + _learnedHeroes.length) >= 1,
        ),
        _AchievementBadge(
          title: 'Penjelajah Budaya',
          desc: 'Membaca minimal 10 provinsi budaya Indonesia.',
          icon: Icons.explore_rounded,
          color: const Color(0xFF1565C0),
          unlocked: _learnedCultures.length >= 10,
        ),
        _AchievementBadge(
          title: 'Pengagum Pahlawan',
          desc: 'Membaca minimal 10 biografi pahlawan nasional.',
          icon: Icons.military_tech_rounded,
          color: const Color(0xFFE65100),
          unlocked: _learnedHeroes.length >= 10,
        ),
        _AchievementBadge(
          title: 'Kolektor Favorit',
          desc: 'Menyimpan minimal 3 materi ke daftar favorit.',
          icon: Icons.bookmark_rounded,
          color: const Color(0xFFD97706),
          unlocked: _bookmarksCount >= 3,
        ),
        _AchievementBadge(
          title: 'Rajin Mencatat',
          desc: 'Menulis catatan belajarmu sendiri.',
          icon: Icons.edit_note_rounded,
          color: const Color(0xFF7B1FA2),
          unlocked: _notesCount >= 1,
        ),
        _AchievementBadge(
          title: 'Juara Kuis 100',
          desc: 'Meraih skor sempurna 100 pada sesi kuis.',
          icon: Icons.emoji_events_rounded,
          color: const Color(0xFFC62828),
          unlocked: _highScore >= 100,
        ),
      ];

  String _getLevelTitle(double percentage) {
    if (percentage >= 0.8) return 'Mahaguru Nusantara 👑';
    if (percentage >= 0.5) return 'Pendekar Wawasan 🥇';
    if (percentage >= 0.2) return 'Pengelana Nusantara 🥈';
    return 'Penjelajah Pemula 🥉';
  }

  String _getLevelMotivation(double percentage) {
    if (percentage >= 1.0) return 'Luar biasa! Seluruh materi budaya dan pahlawan telah kamu kuasai!';
    if (percentage >= 0.8) return 'Hebat sekali! Sedikit lagi seluruh materi terselesaikan!';
    if (percentage >= 0.5) return 'Lebih dari separuh materi telah kamu pelajari. Terus semangat!';
    if (percentage >= 0.2) return 'Awal yang hebat! Terus perluas wawasan kebangsaanmu!';
    return 'Mulailah membaca materi budaya dan pahlawan untuk menaikkan levelmu!';
  }

  Future<void> _confirmResetProgress() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.primary, size: 28),
            SizedBox(width: 8),
            Text('Reset Progres?'),
          ],
        ),
        content: const Text(
          'Semua catatan materi budaya dan pahlawan yang sudah dibaca akan dikembalikan ke awal.',
          style: TextStyle(fontSize: 14, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Ya, Reset'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await StorageService.resetLearningProgress();
      await _loadAllProgress();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Progres belajar berhasil direset.'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalCultures = AppData.cultures.length;
    final totalHeroes = AppData.heroes.length;
    final totalMateri = totalCultures + totalHeroes;

    final learnedCulturesCount = _learnedCultures.length;
    final learnedHeroesCount = _learnedHeroes.length;
    final totalLearned = learnedCulturesCount + learnedHeroesCount;

    final overallPercentage = totalMateri > 0 ? (totalLearned / totalMateri) : 0.0;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Progres Belajar Nusantara'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            tooltip: 'Reset Progres',
            icon: Icon(
              Icons.restart_alt_rounded,
              color: isDark ? AppColors.accent : AppColors.primary,
            ),
            onPressed: _confirmResetProgress,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : Column(
              children: [
                // Header Dashboard Ringkasan Progres
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isDark
                            ? [const Color(0xFF520B08), const Color(0xFF330604)]
                            : [AppColors.primary, AppColors.primaryLight],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: isDark ? Border.all(color: AppColors.accent.withOpacity(0.3)) : null,
                      boxShadow: [
                        BoxShadow(
                          color: isDark ? Colors.black45 : AppColors.primary.withOpacity(0.3),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            // Progress Circle
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                SizedBox(
                                  width: 68,
                                  height: 68,
                                  child: CircularProgressIndicator(
                                    value: overallPercentage,
                                    strokeWidth: 7,
                                    backgroundColor: Colors.white.withOpacity(0.2),
                                    valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accent),
                                  ),
                                ),
                                Text(
                                  '${(overallPercentage * 100).toStringAsFixed(0)}%',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 16),
                            // Level & Detail Title
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.accent,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      _getLevelTitle(overallPercentage),
                                      style: const TextStyle(
                                        color: AppColors.primaryDark,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '$totalLearned dari $totalMateri Materi Selesai',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _getLevelMotivation(overallPercentage),
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11.5,
                                      height: 1.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        // 2 Mini Progress Cards
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.16),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.white.withOpacity(0.25)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      '🎭 Budaya Daerah',
                                      style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '$learnedCulturesCount / $totalCultures Provinsi',
                                      style: const TextStyle(color: AppColors.accentLight, fontSize: 13, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.16),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.white.withOpacity(0.25)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      '🦸‍♂️ Pahlawan Nasional',
                                      style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '$learnedHeroesCount / $totalHeroes Tokoh',
                                      style: const TextStyle(color: AppColors.accentLight, fontSize: 13, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Tab Bar
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceDark : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark ? AppColors.borderDark : Colors.black.withOpacity(0.06),
                    ),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    indicatorColor: isDark ? AppColors.accent : AppColors.primary,
                    labelColor: isDark ? AppColors.accent : AppColors.primary,
                    unselectedLabelColor: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                    labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    unselectedLabelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                    labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                    indicatorWeight: 3,
                    indicatorSize: TabBarIndicatorSize.tab,
                    tabs: [
                      Tab(text: 'Budaya ($learnedCulturesCount/$totalCultures)'),
                      Tab(text: 'Pahlawan ($learnedHeroesCount/$totalHeroes)'),
                      Tab(text: 'Lencana (${_badges.where((b) => b.unlocked).length}/${_badges.length})'),
                    ],
                  ),
                ),

                const SizedBox(height: 8),

                // Tab Views
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildCulturesTab(isDark),
                      _buildHeroesTab(isDark),
                      _buildBadgesTab(isDark),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildCulturesTab(bool isDark) {
    final filtered = AppData.cultures.where((item) {
      if (_cultureFilter == 'Selesai') return _learnedCultures.contains(item.id);
      if (_cultureFilter == 'Belum') return !_learnedCultures.contains(item.id);
      return true;
    }).toList();

    return Column(
      children: [
        // Filter row
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              _buildFilterPill('Semua', 'Semua (${AppData.cultures.length})', _cultureFilter, isDark, (f) {
                setState(() => _cultureFilter = f);
              }),
              const SizedBox(width: 8),
              _buildFilterPill('Selesai', 'Selesai (${_learnedCultures.length})', _cultureFilter, isDark, (f) {
                setState(() => _cultureFilter = f);
              }),
              const SizedBox(width: 8),
              _buildFilterPill('Belum', 'Belum (${AppData.cultures.length - _learnedCultures.length})', _cultureFilter, isDark, (f) {
                setState(() => _cultureFilter = f);
              }),
            ],
          ),
        ),

        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    'Tidak ada data pada filter ini',
                    style: TextStyle(
                      color: isDark ? AppColors.textMutedDark : AppColors.textMuted,
                      fontSize: 14,
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: filtered.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    final isLearned = _learnedCultures.contains(item.id);
                    return _buildProgressItemCard(
                      title: item.title,
                      subtitle: 'Wilayah: ${item.region}',
                      imagePath: item.img,
                      isLearned: isLearned,
                      isDark: isDark,
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => CultureDetailScreen(item: item)),
                        );
                        _loadAllProgress();
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildHeroesTab(bool isDark) {
    final filtered = AppData.heroes.where((item) {
      if (_heroFilter == 'Selesai') return _learnedHeroes.contains(item.id);
      if (_heroFilter == 'Belum') return !_learnedHeroes.contains(item.id);
      return true;
    }).toList();

    return Column(
      children: [
        // Filter row
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              _buildFilterPill('Semua', 'Semua (${AppData.heroes.length})', _heroFilter, isDark, (f) {
                setState(() => _heroFilter = f);
              }),
              const SizedBox(width: 8),
              _buildFilterPill('Selesai', 'Selesai (${_learnedHeroes.length})', _heroFilter, isDark, (f) {
                setState(() => _heroFilter = f);
              }),
              const SizedBox(width: 8),
              _buildFilterPill('Belum', 'Belum (${AppData.heroes.length - _learnedHeroes.length})', _heroFilter, isDark, (f) {
                setState(() => _heroFilter = f);
              }),
            ],
          ),
        ),

        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    'Tidak ada data pada filter ini',
                    style: TextStyle(
                      color: isDark ? AppColors.textMutedDark : AppColors.textMuted,
                      fontSize: 14,
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: filtered.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    final isLearned = _learnedHeroes.contains(item.id);
                    return _buildProgressItemCard(
                      title: item.title,
                      subtitle: item.region,
                      imagePath: item.img,
                      isLearned: isLearned,
                      isDark: isDark,
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => HeroDetailScreen(item: item)),
                        );
                        _loadAllProgress();
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildFilterPill(String key, String label, String currentKey, bool isDark, Function(String) onSelect) {
    final isSelected = key == currentKey;
    return Expanded(
      child: GestureDetector(
        onTap: () => onSelect(key),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.accent.withOpacity(isDark ? 0.35 : 0.25)
                : (isDark ? AppColors.surfaceDark : Colors.white),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected
                  ? AppColors.accent
                  : (isDark ? AppColors.borderDark : Colors.black.withOpacity(0.08)),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected
                  ? (isDark ? AppColors.accentLight : AppColors.primaryDark)
                  : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondary),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressItemCard({
    required String title,
    required String subtitle,
    required String imagePath,
    required bool isLearned,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isLearned
              ? const Color(0xFF2E7D32).withOpacity(0.5)
              : (isDark ? AppColors.borderDark : Colors.black.withOpacity(0.05)),
          width: isLearned ? 1.2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black26 : Colors.black.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: onTap,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Image.asset(
              imagePath,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                color: AppColors.primary.withOpacity(0.1),
                child: Icon(Icons.image, color: isDark ? AppColors.accent : AppColors.primary),
              ),
            ),
          ),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            fontSize: 11.5,
            color: isDark ? AppColors.textMutedDark : AppColors.textMuted,
          ),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: isLearned
                ? const Color(0xFF2E7D32).withOpacity(0.2)
                : Colors.orange.withOpacity(0.15),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isLearned ? const Color(0xFF2E7D32) : Colors.orange,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isLearned ? Icons.check_circle_rounded : Icons.pending_rounded,
                size: 13,
                color: isLearned ? const Color(0xFF4CAF50) : Colors.orange[400],
              ),
              const SizedBox(width: 4),
              Text(
                isLearned ? 'Selesai' : 'Belum',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isLearned ? const Color(0xFF81C784) : Colors.orange[300],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

  Widget _buildBadgesTab(bool isDark) {
    final badges = _badges;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      itemCount: badges.length,
      itemBuilder: (context, index) {
        final badge = badges[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: badge.unlocked
                  ? badge.color.withOpacity(0.6)
                  : (isDark ? AppColors.borderDark : Colors.black.withOpacity(0.06)),
              width: badge.unlocked ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: isDark ? Colors.black26 : Colors.black.withOpacity(0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: badge.unlocked
                      ? badge.color.withOpacity(isDark ? 0.25 : 0.14)
                      : Colors.grey.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  badge.icon,
                  size: 26,
                  color: badge.unlocked ? badge.color : Colors.grey,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      badge.title,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: badge.unlocked
                            ? (isDark ? AppColors.textPrimaryDark : AppColors.textPrimary)
                            : Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      badge.desc,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: badge.unlocked
                      ? const Color(0xFF2E7D32).withOpacity(0.15)
                      : Colors.grey.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badge.unlocked ? 'Tercapai' : 'Terkunci',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: badge.unlocked ? const Color(0xFF2E7D32) : Colors.grey,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AchievementBadge {
  final String title;
  final String desc;
  final IconData icon;
  final Color color;
  final bool unlocked;

  const _AchievementBadge({
    required this.title,
    required this.desc,
    required this.icon,
    required this.color,
    required this.unlocked,
  });
}
