import 'dart:math';

class Question {
  final String text;
  final List<String> options;
  final int correctIndex;

  Question({required this.text, required this.options, required this.correctIndex});

  /// Creates a Question with options shuffled via Random and updates correctIndex accurately.
  factory Question.shuffled({
    required String text,
    required List<String> options,
    required int correctIndex,
    Random? random,
  }) {
    if (options.isEmpty) {
      return Question(text: text, options: const [], correctIndex: 0);
    }
    final rng = random ?? Random();
    final indices = List<int>.generate(options.length, (i) => i)..shuffle(rng);
    final shuffledOptions = indices.map((i) => options[i]).toList();
    final safeCorrect = (correctIndex >= 0 && correctIndex < options.length) ? correctIndex : 0;
    final newCorrectIndex = indices.indexOf(safeCorrect);
    return Question(
      text: text,
      options: shuffledOptions,
      correctIndex: newCorrectIndex != -1 ? newCorrectIndex : 0,
    );
  }

  /// Returns a new Question with options freshly shuffled.
  Question withShuffledOptions([Random? random]) {
    return Question.shuffled(
      text: text,
      options: options,
      correctIndex: correctIndex,
      random: random,
    );
  }

  factory Question.fromJson(Map<String, dynamic> json) {
    final rawOptions = List<String>.from(json['options'] ?? []);
    final rawCorrectIndex = (json['correctIndex'] as num?)?.toInt() ?? 0;

    return Question.shuffled(
      text: (json['text'] ?? '').toString(),
      options: rawOptions,
      correctIndex: rawCorrectIndex,
    );
  }
}

class Quiz {
  final String title;
  final String topic;
  final String targetCrop;
  final String difficulty;
  final int reward;
  final List<Question> questions;
  final String estimatedTime;

  Quiz({
    required this.title,
    required this.topic,
    required this.targetCrop,
    required this.difficulty,
    required this.reward,
    required this.questions,
    required this.estimatedTime,
  });

  /// Returns a copy of this Quiz with both questions and every question's options shuffled.
  Quiz shuffled([Random? random]) {
    final rng = random ?? Random();
    final shuffledQuestions = questions.map((q) => q.withShuffledOptions(rng)).toList()
      ..shuffle(rng);
    return Quiz(
      title: title,
      topic: topic,
      targetCrop: targetCrop,
      difficulty: difficulty,
      reward: reward,
      questions: shuffledQuestions,
      estimatedTime: estimatedTime,
    );
  }

  factory Quiz.fromJson(Map<String, dynamic> json) {
    final rng = Random();
    return Quiz(
      title: json['title'] ?? 'Daily Quiz',
      topic: json['topic'] ?? 'Agriculture',
      targetCrop: json['targetCrop'] ?? 'Any',
      difficulty: json['difficulty'] ?? 'Medium',
      reward: (json['reward'] as num?)?.toInt() ?? 100,
      estimatedTime: json['estimatedTime'] ?? '2 Mins',
      questions: (json['questions'] as List? ?? [])
          .map((q) => Question.fromJson(q as Map<String, dynamic>))
          .toList()
        ..shuffle(rng),
    );
  }
}
