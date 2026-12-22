import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/deck.dart';

/// Keeps decks on this device (localStorage on the web).
class DeckStore {
  static const _key = 'decks.v1';
  static const _unreadableKey = 'decks.v1.unreadable';
  final _prefs = SharedPreferencesAsync();

  /// Returns null the first time the app runs. Decks that can't be read are
  /// copied first, because the next save replaces them.
  Future<List<Deck>?> load() async {
    final saved = await _prefs.getString(_key);
    if (saved == null) return null;
    try {
      return [
        for (final deck in jsonDecode(saved) as List)
          Deck.fromJson(deck as Map<String, dynamic>),
      ];
    } catch (_) {
      await _prefs.setString(_unreadableKey, saved);
      rethrow;
    }
  }

  Future<void> save(List<Deck> decks) =>
      _prefs.setString(_key, jsonEncode([for (final d in decks) d.toJson()]));
}
