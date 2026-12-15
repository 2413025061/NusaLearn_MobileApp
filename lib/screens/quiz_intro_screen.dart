import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../services/database_service.dart';
import '../services/storage_service.dart';
import '../services/sound_service.dart';
import 'quiz_play_screen.dart';

class QuizIntroScreen extends StatefulWidget {
  const QuizIntroScreen({super.key});

  @override
  State<QuizIntroScreen> createState() => _QuizIntroScreenState();
}

class _QuizIntroScreenState extends State<QuizIntroScreen> {
  int _highScore = 0;
  String _selectedCategory = 'semua'; // 'semua', 'budaya', 'pahlawan'

  @override
  void initState() {
    super.initState();
    _loadHighScore();
  }

  Future<void> _loadHighScore() async {
    final score = await StorageService.getHighScore();
    if (mounted) {
      setState(() {
        _highScore = score;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Kuis Interaktif'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 10),
              // Hero Illustration
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: isDark ? Colors.black38 : AppColors.primary.withOpacity(0.12),
                      blurRadius: 25,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Image.asset(
                  'assets/NusaLearn.png',
                  width: 170,
                  height: 170,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.sports_esports_rounded,
                      size: 70,
                      color: isDark ? AppColors.accent : AppColors.primary,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              Text(
                'Waktunya QUIZ! 🚀',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: isDark ? AppColors.accent : AppColors.primary,
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Uji seberapa dalam pengetahuanmu tentang keanekaragaman budaya daerah dan pahlawan nasional Indonesia!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 24),

              // Badges Grid
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildRuleBadge(icon: Icons.psychology_rounded, label: '10 Soal Acak', color: const Color(0xFF1565C0), isDark: isDark),
                  const SizedBox(width: 12),
                  _buildRuleBadge(icon: Icons.timer_rounded, label: '15 Detik / Soal', color: const Color(0xFFE65100), isDark: isDark),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildRuleBadge(icon: Icons.emoji_events_rounded, label: 'Skor Tertinggi: $_highScore', color: const Color(0xFF2E7D32), isDark: isDark),
                ],
              ),

              const SizedBox(height: 22),

              Text(
                'Pilih Kategori Soal',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _buildCategoryChip('semua', 'Semua Materi', isDark),
                  _buildCategoryChip('budaya', 'Khusus Budaya', isDark),
                  _buildCategoryChip('pahlawan', 'Khusus Pahlawan', isDark),
                ],
              ),

              const SizedBox(height: 28),

              // Tombol Mulai Quiz
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    SoundService.playClick();
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => QuizPlayScreen(category: _selectedCategory),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark ? AppColors.primaryDarkTheme : AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    elevation: 5,
                    shadowColor: AppColors.primary.withOpacity(0.4),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Mulai Quiz Sekarang',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.play_arrow_rounded, size: 24),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _showQuizHistoryModal(isDark),
                  icon: const Icon(Icons.history_rounded, size: 20),
                  label: const Text(
                    'Lihat Riwayat Kuis',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: isDark ? AppColors.accent : AppColors.primary,
                    side: BorderSide(
                      color: isDark ? AppColors.accent.withOpacity(0.7) : AppColors.primary.withOpacity(0.6),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),
              Text(
                'Setiap jawaban benar bernilai 10 poin',
                style: TextStyle(
                  color: isDark ? AppColors.textMutedDark : AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryChip(String key, String label, bool isDark) {
    final isSelected = _selectedCategory == key;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) {
        SoundService.playClick();
        setState(() {
          _selectedCategory = key;
        });
      },
      selectedColor: isDark ? AppColors.accent : AppColors.primary,
      checkmarkColor: isDark ? Colors.black87 : Colors.white,
      backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
      labelStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
        color: isSelected
            ? (isDark ? Colors.black87 : Colors.white)
            : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondary),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected
              ? (isDark ? AppColors.accent : AppColors.primary)
              : (isDark ? AppColors.borderDark : Colors.black12),
        ),
      ),
    );
  }

  Future<void> _showQuizHistoryModal(bool isDark) async {
    SoundService.playClick();
    final history = await DatabaseService.getQuizHistory(limit: 20);
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bg = isDark ? AppColors.surfaceDark : Colors.white;
        final textPrimary = isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
        final textSecondary = isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;

        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.72,
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Riwayat Sesi Kuis',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.accent : AppColors.primary,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: Icon(Icons.close_rounded, color: textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (history.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Column(
                    children: [
                      Icon(Icons.history_toggle_off_rounded, size: 48, color: textSecondary),
                      const SizedBox(height: 10),
                      Text(
                        'Belum ada riwayat kuis tersimpan.\nAyo mainkan kuis pertamamu!',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: textSecondary),
                      ),
                    ],
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: history.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final item = history[idx];
                      final score = item['score'] as int? ?? 0;
                      final correct = item['correct_answers'] as int? ?? 0;
                      final total = item['total_questions'] as int? ?? 10;
                      final cat = item['category'] as String? ?? 'semua';
                      final playedAt = DateTime.tryParse(item['played_at'] as String? ?? '');
                      final dateLabel = playedAt != null
                          ? '${playedAt.day.toString().padLeft(2, '0')}/${playedAt.month.toString().padLeft(2, '0')} • ${playedAt.hour.toString().padLeft(2, '0')}:${playedAt.minute.toString().padLeft(2, '0')}'
                          : '-';
                      final catLabel = cat == 'budaya'
                          ? 'Budaya'
                          : (cat == 'pahlawan' ? 'Pahlawan' : 'Semua Materi');

                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.backgroundDark : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDark ? AppColors.borderDark : Colors.black.withOpacity(0.06),
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: score >= 70
                                  ? const Color(0xFF2E7D32).withOpacity(0.15)
                                  : Colors.orange.withOpacity(0.15),
                              child: Text(
                                '$score',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: score >= 70 ? const Color(0xFF2E7D32) : Colors.orange[800],
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Kategori: $catLabel',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.bold,
                                      color: textPrimary,
                                    ),
                                  ),
                                  Text(
                                    'Benar $correct dari $total soal • $dateLabel',
                                    style: TextStyle(fontSize: 11.5, color: textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRuleBadge({required IconData icon, required String label, required Color color, required bool isDark}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(isDark ? 0.22 : 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
