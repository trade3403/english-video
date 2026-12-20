import 'dart:convert';
import 'dart:io';

abstract interface class SpeakingService {
  Future<String> reply(List<Map<String, String>> history, String message);
}

class DemoSpeakingService implements SpeakingService {
  @override
  Future<String> reply(List<Map<String, String>> history, String message) async {
    final value = message.toLowerCase();
    if (value.contains('hello') || value.contains('hi')) return 'Hello! Tell me more about yourself.';
    if (value.contains('coffee')) return 'How would you like your coffee?';
    if (value.contains('weekend')) return 'What did you enjoy most about your weekend?';
    return 'Could you add one more detail?';
  }
}

class HttpSpeakingService implements SpeakingService {
  HttpSpeakingService(this.endpoint);
  final Uri endpoint;
  @override
  Future<String> reply(List<Map<String, String>> history, String message) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client.postUrl(endpoint).timeout(const Duration(seconds: 15));
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode({'message': message, 'history': history}));
      final response = await request.close().timeout(const Duration(seconds: 30));
      final body = await utf8.decodeStream(response).timeout(const Duration(seconds: 30));
      if (response.statusCode < 200 || response.statusCode >= 300) throw HttpException('AI service HTTP ' + response.statusCode.toString());
      final data = jsonDecode(body);
      if (data is! Map || data['reply'] is! String || (data['reply'] as String).trim().isEmpty) throw const FormatException('Invalid AI response');
      return (data['reply'] as String).trim();
    } finally { client.close(force: true); }
  }
}
