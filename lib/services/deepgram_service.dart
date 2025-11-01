import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

class DeepgramService {
  final String apiKey;

  DeepgramService({required this.apiKey});

  Future<String> speechBytesToText({
    required Uint8List bytes,
    required String mimeType,
  }) async {
    // Deepgram için desteklenen formatı belirle
    String contentType;
    
    if (mimeType.contains('ogg') || mimeType.contains('opus')) {
      contentType = 'audio/ogg';
    } else if (mimeType.contains('mp4') || mimeType.contains('m4a')) {
      contentType = 'audio/mp4';
    } else if (mimeType.contains('webm')) {
      contentType = 'audio/webm';
    } else if (mimeType.contains('wav')) {
      contentType = 'audio/wav';
    } else {
      // Default olarak wav formatı kullan
      contentType = 'audio/wav';
    }

    final url = Uri.parse('https://api.deepgram.com/v1/listen?language=en&punctuate=true');

    // Raw binary data olarak gönder
    final response = await http.post(
      url,
      headers: {
        'Authorization': 'Token $apiKey',
        'Content-Type': contentType,
      },
      body: bytes,
    );

    if (response.statusCode != 200) {
      throw Exception('Deepgram STT failed: ${response.statusCode} ${response.body}');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final results = decoded['results'] as Map<String, dynamic>?;
    final channels = results?['channels'] as List<dynamic>?;
    
    if (channels != null && channels.isNotEmpty) {
      final alternatives = channels[0]['alternatives'] as List<dynamic>?;
      if (alternatives != null && alternatives.isNotEmpty) {
        final transcript = alternatives[0]['transcript'] as String?;
        if (transcript != null) {
          return transcript.trim();
        }
      }
    }

    throw Exception('Deepgram response format error: ${response.body}');
  }

  Future<List<Map<String, dynamic>>> speechBytesToTextWithWords({
    required Uint8List bytes,
    required String mimeType,
  }) async {
    // Deepgram için desteklenen formatı belirle
    String contentType;
    
    if (mimeType.contains('ogg') || mimeType.contains('opus')) {
      contentType = 'audio/ogg';
    } else if (mimeType.contains('mp4') || mimeType.contains('m4a')) {
      contentType = 'audio/mp4';
    } else if (mimeType.contains('webm')) {
      contentType = 'audio/webm';
    } else if (mimeType.contains('wav')) {
      contentType = 'audio/wav';
    } else {
      // Default olarak wav formatı kullan
      contentType = 'audio/wav';
    }

    final url = Uri.parse('https://api.deepgram.com/v1/listen?language=en&punctuate=true&model=nova-2');

    // Raw binary data olarak gönder
    final response = await http.post(
      url,
      headers: {
        'Authorization': 'Token $apiKey',
        'Content-Type': contentType,
      },
      body: bytes,
    );

    if (response.statusCode != 200) {
      throw Exception('Deepgram STT failed: ${response.statusCode} ${response.body}');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final results = decoded['results'] as Map<String, dynamic>?;
    final channels = results?['channels'] as List<dynamic>?;
    
    if (channels != null && channels.isNotEmpty) {
      final alternatives = channels[0]['alternatives'] as List<dynamic>?;
      if (alternatives != null && alternatives.isNotEmpty) {
        final words = alternatives[0]['words'] as List<dynamic>?;
        if (words != null) {
          return words.map((word) => {
            'word': (word['word'] as String? ?? '').toLowerCase().trim(),
            'confidence': (word['confidence'] as num? ?? 0.0).toDouble(),
            'start': word['start'] ?? 0.0,
            'end': word['end'] ?? 0.0,
          }).toList().cast<Map<String, dynamic>>();
        }
      }
    }

    return [];
  }
}

