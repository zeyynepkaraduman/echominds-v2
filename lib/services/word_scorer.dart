class WordScore {
  final String word;
  final String correctWord;
  final bool isCorrect;
  final double confidence;
  final int score;

  WordScore({
    required this.word,
    required this.correctWord,
    required this.isCorrect,
    required this.confidence,
    required this.score,
  });
}

class WordScorer {
  static List<WordScore> compareWords({
    required String spokenText,
    required String correctText,
    List<Map<String, dynamic>>? wordDetails,
  }) {
    // Normalize texts: lowercase, remove punctuation, split into words
    final spokenWords = _normalizeAndSplit(spokenText);
    final correctWords = _normalizeAndSplit(correctText);

    final scores = <WordScore>[];
    final wordDetailsMap = <int, Map<String, dynamic>>{};

    // Create a map of word positions to word details
    if (wordDetails != null) {
      for (var i = 0; i < wordDetails.length && i < spokenWords.length; i++) {
        wordDetailsMap[i] = wordDetails[i];
      }
    }

    final maxLength = spokenWords.length > correctWords.length
        ? spokenWords.length
        : correctWords.length;

    for (var i = 0; i < maxLength; i++) {
      final spoken = i < spokenWords.length ? spokenWords[i] : '';
      final correct = i < correctWords.length ? correctWords[i] : '';
      final details = wordDetailsMap[i];

      final isCorrect = spoken.toLowerCase() == correct.toLowerCase();
      final confidence = details?['confidence'] as double? ?? 0.0;
      
      // Scoring logic:
      // - Exact match: 100 points
      // - Similar (fuzzy match): 50 points
      // - Wrong: 0 points
      // - Missing word: -10 points
      int score = 0;
      if (isCorrect) {
        score = 100;
      } else if (spoken.isEmpty && correct.isNotEmpty) {
        score = -10; // Missing word
      } else if (correct.isEmpty && spoken.isNotEmpty) {
        score = 0; // Extra word
      } else {
        // Fuzzy match check
        final similarity = _calculateSimilarity(spoken, correct);
        if (similarity > 0.7) {
          score = 50;
        } else {
          score = 0;
        }
      }

      scores.add(WordScore(
        word: spoken.isEmpty ? '(eksik)' : spoken,
        correctWord: correct.isEmpty ? '(yok)' : correct,
        isCorrect: isCorrect,
        confidence: confidence,
        score: score,
      ));
    }

    return scores;
  }

  static List<String> _normalizeAndSplit(String text) {
    // Remove punctuation, lowercase, and split
    final normalized = text
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), ' ')
        .trim();
    return normalized.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  }

  static double _calculateSimilarity(String s1, String s2) {
    if (s1.isEmpty || s2.isEmpty) return 0.0;
    if (s1 == s2) return 1.0;

    // Levenshtein distance based similarity
    final distance = _levenshteinDistance(s1, s2);
    final maxLength = s1.length > s2.length ? s1.length : s2.length;
    if (maxLength == 0) return 1.0;
    
    return 1.0 - (distance / maxLength);
  }

  static int _levenshteinDistance(String s1, String s2) {
    if (s1.isEmpty) return s2.length;
    if (s2.isEmpty) return s1.length;

    final matrix = List.generate(
      s1.length + 1,
      (i) => List.generate(s2.length + 1, (j) => 0),
    );

    for (var i = 0; i <= s1.length; i++) {
      matrix[i][0] = i;
    }
    for (var j = 0; j <= s2.length; j++) {
      matrix[0][j] = j;
    }

    for (var i = 1; i <= s1.length; i++) {
      for (var j = 1; j <= s2.length; j++) {
        final cost = s1[i - 1] == s2[j - 1] ? 0 : 1;
        matrix[i][j] = [
          matrix[i - 1][j] + 1,
          matrix[i][j - 1] + 1,
          matrix[i - 1][j - 1] + cost,
        ].reduce((a, b) => a < b ? a : b);
      }
    }

    return matrix[s1.length][s2.length];
  }

  static int calculateTotalScore(List<WordScore> scores) {
    return scores.fold(0, (sum, score) => sum + score.score);
  }

  static int calculateMaxScore(List<WordScore> scores) {
    return scores.length * 100; // Each word is worth 100 points max
  }

  static double calculatePercentage(int totalScore, int maxScore) {
    if (maxScore == 0) return 0.0;
    return (totalScore / maxScore) * 100;
  }
}

