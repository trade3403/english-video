class SpeakingAssessment {
  const SpeakingAssessment({required this.score, required this.wordCount, required this.fluencyScore, required this.feedback});
  final int score, wordCount, fluencyScore;
  final List<String> feedback;
}

SpeakingAssessment assessSpeaking(String transcript) {
  final words = transcript.trim().toLowerCase().split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();
  final fillers = words.where((word) => ['um', 'uh', 'erm', 'like'].contains(word.replaceAll(RegExp(r'[^a-z]'), ''))).length;
  final sentenceCount = RegExp(r'[.!?]').allMatches(transcript).length;
  final lengthScore = words.length >= 12 ? 40 : (words.length * 40 / 12).round();
  final fluencyScore = (100 - fillers * 12).clamp(0, 100);
  final structureScore = sentenceCount > 0 ? 20 : 8;
  final score = (lengthScore * 0.5 + fluencyScore * 0.3 + structureScore).round().clamp(0, 100);
  final feedback = <String>[];
  if (words.length < 6) feedback.add('Try speaking in a longer sentence with more details.');
  if (fillers > 0) feedback.add('Pause briefly instead of repeating filler words.');
  if (sentenceCount == 0) feedback.add('Finish your idea with a complete sentence.');
  if (feedback.isEmpty) feedback.add('Good effort. Add varied vocabulary to make your answer richer.');
  return SpeakingAssessment(score: score, wordCount: words.length, fluencyScore: fluencyScore, feedback: feedback);
}
