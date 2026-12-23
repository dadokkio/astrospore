import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';

class ScoreEntry {
  final String name;
  final int score;
  final String detail;
  ScoreEntry(this.name, this.score, this.detail);
}

/// Online leaderboard backed by Firebase (anonymous auth + Firestore).
/// Every method is a no-op when Firebase is not configured.
class Leaderboard {
  static bool available = false;

  static Future<void> init() async {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      if (FirebaseAuth.instance.currentUser == null) {
        await FirebaseAuth.instance.signInAnonymously();
      }
      available = true;
    } catch (e) {
      debugPrint('Classifica online non disponibile: $e');
      available = false;
    }
  }

  static String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  /// Marks the start of a game on the server. Firestore rules only accept a
  /// score that is plausible for the time passed since this mark.
  static final Map<String, Stopwatch> _sessions = {};

  static Future<void> startSession(String board) async {
    if (!available || _uid == null) return;
    _sessions[board] = Stopwatch()..start();
    try {
      await FirebaseFirestore.instance
          .collection('boards')
          .doc(board)
          .collection('sessions')
          .doc(_uid)
          .set({'start': FieldValue.serverTimestamp()});
    } catch (e) {
      debugPrint('Avvio sessione fallito: $e');
    }
  }

  /// Keeps only the best score per player and board.
  static Future<void> submit(String board, String name, int score, String detail) async {
    if (!available || _uid == null) return;
    try {
      final ref = FirebaseFirestore.instance
          .collection('boards')
          .doc(board)
          .collection('scores')
          .doc(_uid);
      final snap = await ref.get();
      final prev = (snap.data()?['score'] as num?)?.toInt() ?? 0;
      // Same ceiling as firestore.rules (minus a safety margin): a large jump,
      // e.g. progress made while offline, is sent in steps over several games.
      final secs = (_sessions[board]?.elapsed.inSeconds ?? 0) - 2;
      if (secs < 10) return;
      score = min(score, prev + 3000 + secs * 200);
      score = min(score, board == 'campaign' ? 450000 : 200000);
      if (score <= prev) return;
      _sessions.remove(board);
      await ref.set({
        'name': name.length > 16 ? name.substring(0, 16) : name,
        'score': score,
        'detail': detail,
        'at': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Invio punteggio fallito: $e');
    }
  }

  static Future<List<ScoreEntry>> top(String board, {int limit = 25}) async {
    if (!available) return [];
    final q = await FirebaseFirestore.instance
        .collection('boards')
        .doc(board)
        .collection('scores')
        .orderBy('score', descending: true)
        .limit(limit)
        .get();
    return [
      for (final d in q.docs)
        ScoreEntry(d['name'] as String? ?? '?', (d['score'] as num).toInt(),
            d.data()['detail'] as String? ?? ''),
    ];
  }
}
