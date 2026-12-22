import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/deck.dart';

class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.unavailable = false,
    this.needsCode = false,
  });

  /// Ready to show on screen.
  final String message;

  /// The AI or the connection is the problem, not what was sent. Trying again
  /// now may not help, so the screen can offer something that works offline.
  final bool unavailable;

  /// The access code is missing or wrong.
  final bool needsCode;
}

/// Talks to our own server. The AI key lives there and never in this app,
/// because anything shipped inside an app can be read by whoever has it.
class CardApi {
  CardApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// Sent with each request, for servers that ask for one.
  String accessCode = '';

  static const _configured = String.fromEnvironment('API_URL');

  static Uri get _base {
    if (_configured.isNotEmpty) return Uri.parse(_configured);
    // The published web app is served from the same address as the API.
    if (kIsWeb && kReleaseMode) return Uri.base;
    // The Android emulator reaches the PC it runs on at this address.
    final emulator = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return Uri.parse('http://${emulator ? '10.0.2.2' : 'localhost'}:3000');
  }

  Future<Deck> fromNotes(String notes, int count) => _generate(
    'application/json',
    utf8.encode(jsonEncode({'notes': notes})),
    count,
  );

  Future<Deck> fromPdf(Uint8List pdf, int count) =>
      _generate('application/pdf', pdf, count);

  Future<Deck> _generate(String type, List<int> body, int count) async {
    final http.Response response;
    try {
      response = await _client
          .post(
            _base.resolve('/api/generate?count=$count'),
            headers: {
              'Content-Type': type,
              // Headers can't carry every character, and real codes are plain.
              if (accessCode.isNotEmpty)
                'X-Access-Code': accessCode.replaceAll(
                  RegExp(r'[^\x20-\x7E]'),
                  '?',
                ),
            },
            body: body,
          )
          .timeout(const Duration(minutes: 3));
    } on TimeoutException {
      throw const ApiException(
        'That took too long. Try shorter notes.',
        unavailable: true,
      );
    } on http.ClientException {
      throw const ApiException(
        "Can't reach the server. Check that it's running and you're online.",
        unavailable: true,
      );
    }

    try {
      final json =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      if (response.statusCode == 200) return Deck.fromJson(json);
      throw ApiException(
        json['error'] as String,
        // 429 means a limit was reached, and 5xx that the AI or server failed.
        unavailable: response.statusCode == 429 || response.statusCode >= 500,
        needsCode: response.statusCode == 401,
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        'The server had a problem. Please try again.',
        unavailable: true,
      );
    }
  }

  /// Also cancels a request that is still running.
  void close() => _client.close();
}
