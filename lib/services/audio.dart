import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';

import 'storage.dart';

enum Track { menu, game }

/// Background music: one looping player, switched between menu and game tracks.
/// Pauses while the app is in background.
class Music with WidgetsBindingObserver {
  Music._();
  static final Music instance = Music._();

  final AudioPlayer _player = AudioPlayer(playerId: 'music');
  Track? _current;
  bool _started = false;

  Future<void> init() async {
    WidgetsBinding.instance.addObserver(this);
    try {
      await AudioPlayer.global.setAudioContext(AudioContextConfig(
        focus: AudioContextConfigFocus.mixWithOthers,
      ).build());
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.setVolume(Store.musicVolume);
    } catch (e) {
      debugPrint('Audio init failed: $e');
    }
  }

  static String _asset(Track t) => switch (t) {
        Track.menu => 'audio/menu.ogg',
        Track.game => 'audio/game.ogg',
      };

  Future<void> play(Track t) async {
    if (!Store.music) {
      _current = t;
      return;
    }
    if (_current == t && _started) return;
    _current = t;
    _started = true;
    try {
      await _player.stop();
      await _player.play(AssetSource(_asset(t)), volume: Store.musicVolume);
    } catch (e) {
      // Web blocks audio until the first user gesture: retry on the next play.
      _started = false;
      debugPrint('Music play failed: $e');
    }
  }

  int _games = 0;

  /// Game screens can replace each other (retry, next level): count them so
  /// the menu track only comes back once the last one is gone.
  void enterGame() {
    _games++;
    play(Track.game);
  }

  void leaveGame() {
    _games--;
    if (_games <= 0) {
      _games = 0;
      play(Track.menu);
    }
  }

  /// Starts the wanted track if it could not start yet (e.g. web autoplay block).
  void retry() {
    if (!_started && _current != null && Store.music) play(_current!);
  }

  /// Called after the music setting changes.
  Future<void> refresh() async {
    if (!Store.music) {
      _started = false;
      await _player.stop();
    } else {
      await _player.setVolume(Store.musicVolume);
      if (_current != null && !_started) await play(_current!);
    }
  }

  Future<void> pause() async {
    if (_started) await _player.pause();
  }

  Future<void> resume() async {
    if (_started && Store.music) await _player.resume();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      resume();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      pause();
    }
  }
}
