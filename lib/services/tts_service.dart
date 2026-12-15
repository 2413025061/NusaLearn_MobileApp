import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Layanan Text-to-Speech (TTS) Bahasa Indonesia untuk membacakan materi
/// budaya daerah dan biografi pahlawan secara ramah anak.
class TtsService {
  static FlutterTts? _tts;
  static bool _isInitialized = false;

  static final ValueNotifier<bool> isSpeakingNotifier = ValueNotifier<bool>(false);
  static final ValueNotifier<String?> activeItemIdNotifier = ValueNotifier<String?>(null);

  static Future<void> init() async {
    if (_isInitialized) return;
    try {
      final tts = FlutterTts();
      await tts.setLanguage('id-ID');
      await tts.setSpeechRate(0.48);
      await tts.setPitch(1.0);
      await tts.setVolume(1.0);

      tts.setStartHandler(() {
        isSpeakingNotifier.value = true;
      });
      tts.setCompletionHandler(() {
        isSpeakingNotifier.value = false;
        activeItemIdNotifier.value = null;
      });
      tts.setCancelHandler(() {
        isSpeakingNotifier.value = false;
        activeItemIdNotifier.value = null;
      });
      tts.setErrorHandler((_) {
        isSpeakingNotifier.value = false;
        activeItemIdNotifier.value = null;
      });

      _tts = tts;
      _isInitialized = true;
    } catch (e) {
      debugPrint('TtsService init skipped: $e');
      _tts = null;
    }
  }

  /// Membacakan teks materi. Jika item yang sama sedang dibacakan, hentikan pemutaran.
  static Future<void> toggleSpeak({
    required String itemId,
    required String text,
  }) async {
    if (!_isInitialized) {
      await init();
    }
    if (_tts == null) return;

    try {
      if (isSpeakingNotifier.value && activeItemIdNotifier.value == itemId) {
        await stop();
        return;
      }

      await _tts!.stop();
      activeItemIdNotifier.value = itemId;
      isSpeakingNotifier.value = true;
      await _tts!.speak(text);
    } catch (e) {
      debugPrint('TtsService speak error: $e');
      isSpeakingNotifier.value = false;
      activeItemIdNotifier.value = null;
    }
  }

  static Future<void> stop() async {
    if (_tts == null) return;
    try {
      await _tts!.stop();
    } catch (_) {
      // Abaikan bila plugin tidak aktif pada lingkungan uji.
    } finally {
      isSpeakingNotifier.value = false;
      activeItemIdNotifier.value = null;
    }
  }
}
