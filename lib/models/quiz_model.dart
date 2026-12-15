import 'dart:convert';

class QuizQuestion {
  final int id;
  final String question;
  final List<String> options;
  final int answerIndex;
  final String explanation;
  final String category; // 'budaya' or 'pahlawan'

  const QuizQuestion({
    required this.id,
    required this.question,
    required this.options,
    required this.answerIndex,
    required this.explanation,
    required this.category,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'question': question,
        'options_json': jsonEncode(options),
        'answer_index': answerIndex,
        'explanation': explanation,
        'category': category,
      };

  factory QuizQuestion.fromMap(Map<String, dynamic> map) {
    final rawOptions = jsonDecode(map['options_json'] as String? ?? '[]') as List<dynamic>;
    return QuizQuestion(
      id: map['id'] as int,
      question: map['question'] as String,
      options: rawOptions.map((e) => e.toString()).toList(),
      answerIndex: map['answer_index'] as int,
      explanation: map['explanation'] as String,
      category: map['category'] as String,
    );
  }
}

class QuizResult {
  final int totalQuestions;
  final int correctAnswers;
  final int score;

  const QuizResult({
    required this.totalQuestions,
    required this.correctAnswers,
    required this.score,
  });

  String get feedbackTitle {
    if (score == 100) return 'LUAR BIASA! 🎆';
    if (score >= 70) return 'Bagus Sekali! 👏';
    return 'Ayo Semangat Belajar! 💪';
  }

  String get feedbackMessage {
    if (score == 100) {
      return 'Kamu berhasil menjawab semua pertanyaan dengan sempurna! Pengetahuanmu tentang Indonesia sungguh mengagumkan.';
    }
    if (score >= 70) {
      return 'Hasil yang sangat memuaskan! Pertahankan prestasimu dan terus cintai budaya bangsa.';
    }
    return 'Jangan berkecil hati, pelajari lagi materi budaya dan pahlawan lalu coba kuis ini kembali!';
  }
}
