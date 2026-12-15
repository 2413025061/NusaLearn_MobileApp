import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../services/database_service.dart';
import '../services/sound_service.dart';

/// Komponen CRUD Catatan Belajar Siswa berbasis SQLite (`study_notes`).
/// Dapat digunakan pada halaman detail budaya maupun pahlawan.
class StudyNotesSection extends StatefulWidget {
  final String itemType; // 'culture' atau 'hero'
  final String itemId;
  final String itemTitle;

  const StudyNotesSection({
    super.key,
    required this.itemType,
    required this.itemId,
    required this.itemTitle,
  });

  @override
  State<StudyNotesSection> createState() => _StudyNotesSectionState();
}

class _StudyNotesSectionState extends State<StudyNotesSection> {
  List<Map<String, dynamic>> _notes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  Future<void> _loadNotes() async {
    final data = await DatabaseService.getStudyNotes(widget.itemType, widget.itemId);
    if (!mounted) return;
    setState(() {
      _notes = data;
      _isLoading = false;
    });
  }

  Future<void> _showNoteEditor({int? noteId, String initialText = ''}) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isEdit = noteId != null;

    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => _NoteEditorDialog(
        itemTitle: widget.itemTitle,
        initialText: initialText,
        isEdit: isEdit,
        isDark: isDark,
      ),
    );

    if (saved == null || saved.isEmpty) return;

    SoundService.playClick();
    await DatabaseService.saveStudyNote(
      id: noteId,
      itemType: widget.itemType,
      itemId: widget.itemId,
      content: saved,
    );
    await _loadNotes();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isEdit ? 'Catatan diperbarui.' : 'Catatan disimpan.'),
        duration: const Duration(milliseconds: 1500),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _deleteNote(int id) async {
    SoundService.playClick();
    await DatabaseService.deleteStudyNote(id);
    await _loadNotes();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Catatan dihapus.'),
        duration: const Duration(milliseconds: 1500),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  String _formatDate(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$d/$m • $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark ? AppColors.accent : AppColors.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Catatan Belajar Saya',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),
            TextButton.icon(
              onPressed: () {
                SoundService.playClick();
                _showNoteEditor();
              },
              icon: Icon(Icons.add_circle_outline_rounded, size: 18, color: primaryColor),
              label: Text(
                'Tambah',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (_isLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(12),
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
        else if (_notes.isEmpty)
          InkWell(
            onTap: () {
              SoundService.playClick();
              _showNoteEditor();
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? AppColors.borderDark : Colors.black.withOpacity(0.06),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.edit_note_rounded,
                    size: 26,
                    color: primaryColor.withOpacity(0.75),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Belum ada catatan. Ketuk untuk menulis ringkasan belajarmu sendiri!',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ..._notes.map((note) {
            final noteId = note['id'] as int;
            final content = note['content'] as String? ?? '';
            final updatedAt = note['updated_at'] as String? ?? '';
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? AppColors.borderDark : Colors.black.withOpacity(0.06),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          content,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.45,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                          ),
                        ),
                        if (updatedAt.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            _formatDate(updatedAt),
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark ? AppColors.textMutedDark : AppColors.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit catatan',
                    icon: Icon(Icons.edit_outlined, size: 18, color: primaryColor),
                    onPressed: () => _showNoteEditor(noteId: noteId, initialText: content),
                  ),
                  IconButton(
                    tooltip: 'Hapus catatan',
                    icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent),
                    onPressed: () => _deleteNote(noteId),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}

class _NoteEditorDialog extends StatefulWidget {
  final String itemTitle;
  final String initialText;
  final bool isEdit;
  final bool isDark;

  const _NoteEditorDialog({
    required this.itemTitle,
    required this.initialText,
    required this.isEdit,
    required this.isDark,
  });

  @override
  State<_NoteEditorDialog> createState() => _NoteEditorDialogState();
}

class _NoteEditorDialogState extends State<_NoteEditorDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: widget.isDark ? AppColors.surfaceDark : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        widget.isEdit ? 'Edit Catatan Belajar' : 'Tambah Catatan Belajar',
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.bold,
          color: widget.isDark ? AppColors.accent : AppColors.primary,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.itemTitle,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: widget.isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _controller,
            maxLines: 4,
            autofocus: true,
            style: TextStyle(
              fontSize: 13.5,
              color: widget.isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'Tulis ringkasan atau hal penting yang kamu pelajari...',
              hintStyle: TextStyle(
                fontSize: 12.5,
                color: widget.isDark ? AppColors.textMutedDark : AppColors.textMuted,
              ),
              filled: true,
              fillColor: widget.isDark ? AppColors.backgroundDark : const Color(0xFFF8FAFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: widget.isDark ? AppColors.borderDark : Colors.black12,
                ),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Batal',
            style: TextStyle(
              color: widget.isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
            ),
          ),
        ),
        ElevatedButton(
          onPressed: () {
            final text = _controller.text.trim();
            if (text.isEmpty) return;
            Navigator.pop(context, text);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: widget.isDark ? AppColors.accent : AppColors.primary,
            foregroundColor: widget.isDark ? Colors.black87 : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
