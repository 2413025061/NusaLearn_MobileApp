import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nusalearn/data/app_data.dart';
import 'package:nusalearn/data/culture_media_links.dart';
import 'package:nusalearn/models/culture_model.dart';
import 'package:nusalearn/models/hero_model.dart';
import 'package:nusalearn/models/quiz_model.dart';
import 'package:nusalearn/services/storage_service.dart';

void main() {
  group('AppData & Media Links Integrity', () {
    test('AppData contains 38 cultures, 38 heroes, and 30 quiz questions', () {
      expect(AppData.cultures.length, 38);
      expect(AppData.heroes.length, 38);
      expect(AppData.questions.length, 30);

      final budayaCount = AppData.questions.where((q) => q.category == 'budaya').length;
      final pahlawanCount = AppData.questions.where((q) => q.category == 'pahlawan').length;
      expect(budayaCount, 15);
      expect(pahlawanCount, 15);
    });

    test('CultureMediaLinks maps all 38 culture IDs with valid YouTube & house links', () {
      for (final culture in AppData.cultures) {
        final danceUrl = CultureMediaLinks.danceVideoUrls[culture.id];
        final houseUrl = CultureMediaLinks.housePhotoUrls[culture.id];
        expect(danceUrl, isNotNull, reason: 'Missing dance URL for ${culture.id}');
        expect(houseUrl, isNotNull, reason: 'Missing house URL for ${culture.id}');
        expect(
          CultureMediaLinks.extractYouTubeVideoId(danceUrl),
          isNotNull,
          reason: 'Invalid YouTube ID for ${culture.id}',
        );
      }

      expect(
        CultureMediaLinks.resolveDirectImageUrl(
          'https://commons.wikimedia.org/wiki/File:Rumoh_Aceh.JPG',
        ),
        'https://commons.wikimedia.org/wiki/Special:FilePath/Rumoh_Aceh.JPG?width=900',
      );
      expect(
        CultureMediaLinks.resolveDirectImageUrl(
          'https://www.google.com/search?tbm=isch&q=Rumah+Belah+Bubung',
        ),
        isNull,
      );
    });
  });

  group('Model SQLite Serialization', () {
    test('CultureItem toMap and fromMap round-trip', () {
      final original = AppData.cultures.first;
      final restored = CultureItem.fromMap(original.toMap());
      expect(restored.id, original.id);
      expect(restored.title, original.title);
      expect(restored.region, original.region);
      expect(restored.details.length, original.details.length);
    });

    test('HeroItem toMap and fromMap round-trip', () {
      final original = AppData.heroes.first;
      final restored = HeroItem.fromMap(original.toMap());
      expect(restored.id, original.id);
      expect(restored.title, original.title);
      expect(restored.fakta, original.fakta);
    });

    test('QuizQuestion toMap and fromMap round-trip', () {
      final original = AppData.questions.first;
      final restored = QuizQuestion.fromMap(original.toMap());
      expect(restored.id, original.id);
      expect(restored.question, original.question);
      expect(restored.options, original.options);
      expect(restored.answerIndex, original.answerIndex);
    });

    test('QuizResult feedback tiers', () {
      expect(
        const QuizResult(totalQuestions: 10, correctAnswers: 10, score: 100).feedbackTitle,
        contains('LUAR BIASA'),
      );
      expect(
        const QuizResult(totalQuestions: 10, correctAnswers: 8, score: 80).feedbackTitle,
        contains('Bagus Sekali'),
      );
      expect(
        const QuizResult(totalQuestions: 10, correctAnswers: 4, score: 40).feedbackTitle,
        contains('Semangat'),
      );
    });
  });

  group('StorageService Persistence', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('High score updates only when new score is higher', () async {
      await StorageService.saveScore(60);
      expect(await StorageService.getHighScore(), 60);
      expect(await StorageService.getLastScore(), 60);
      expect(await StorageService.getTotalQuizPlayed(), 1);

      await StorageService.saveScore(40);
      expect(await StorageService.getHighScore(), 60);
      expect(await StorageService.getLastScore(), 40);
      expect(await StorageService.getTotalQuizPlayed(), 2);

      await StorageService.saveScore(90);
      expect(await StorageService.getHighScore(), 90);
    });

    test('Learning progress marks and resets cultures and heroes', () async {
      await StorageService.markCultureAsLearned('aceh');
      await StorageService.markHeroAsLearned('cutnyakdien');

      expect(await StorageService.isCultureLearned('aceh'), isTrue);
      expect(await StorageService.isHeroLearned('cutnyakdien'), isTrue);

      await StorageService.resetLearningProgress();
      expect(await StorageService.isCultureLearned('aceh'), isFalse);
      expect(await StorageService.isHeroLearned('cutnyakdien'), isFalse);
    });
  });
}
