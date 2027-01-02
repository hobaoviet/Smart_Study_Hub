import 'dart:async';

import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'content_repository.dart';
import 'models/content_models.dart';

class AudioPlaybackService {
  AudioPlaybackService({
    required ContentRepository repository,
    AudioPlayer? player,
    Future<SharedPreferences> Function()? prefsLoader,
  })  : _repository = repository,
        _player = player,
        _ownsPlayer = player == null,
        _prefsLoader = prefsLoader ?? SharedPreferences.getInstance;

  /// Allowed speeds per DATA_CONTRACT.md (0.75x intentionally excluded).
  static const List<double> standardSpeeds = <double>[0.85, 1.0, 1.25];
  static const List<double> supportedSpeeds = <double>[0.85, 1.0, 1.25, 1.5];
  static const double defaultSpeed = 1.0;
  static const String speedPrefsKey = 'content_playback_speed';

  final ContentRepository _repository;
  AudioPlayer? _player;
  final bool _ownsPlayer;
  final Future<SharedPreferences> Function() _prefsLoader;

  final StreamController<double> _speedController =
      StreamController<double>.broadcast();
  final StreamController<String?> _currentAudioController =
      StreamController<String?>.broadcast();
  final StreamController<bool> _playingController =
      StreamController<bool>.broadcast();
  StreamSubscription<PlayerState>? _playerStateSub;

  double _playbackSpeed = defaultSpeed;
  String? _currentAudioFile;
  bool _isPlaying = false;
  bool _initialized = false;
  bool _disposed = false;

  AudioPlayer get _resolvedPlayer {
    if (_player == null) {
      _player = AudioPlayer();
      _attachPlayerListener(_player!);
    } else if (_playerStateSub == null) {
      _attachPlayerListener(_player!);
    }
    return _player!;
  }

  void _attachPlayerListener(AudioPlayer player) {
    _playerStateSub = player.playerStateStream.listen((state) {
      if (_disposed) return;
      final completed = state.processingState == ProcessingState.completed;
      _isPlaying = state.playing && !completed;
      _playingController.add(_isPlaying);
      if (completed) {
        _currentAudioFile = null;
        _currentAudioController.add(null);
      }
    });
  }

  double get playbackSpeed => _playbackSpeed;
  String? get currentAudioFile => _currentAudioFile;
  bool get isPlaying => _isPlaying;

  Stream<double> get speedStream => _speedController.stream;
  Stream<String?> get currentAudioFileStream => _currentAudioController.stream;
  Stream<bool> get isPlayingStream => _playingController.stream;
  Stream<PlayerState> get playerStateStream => _resolvedPlayer.playerStateStream;
  Stream<bool> get playingStream => _resolvedPlayer.playingStream;
  Stream<Duration> get positionStream => _resolvedPlayer.positionStream;
  Stream<Duration?> get durationStream => _resolvedPlayer.durationStream;

  static bool isSupportedSpeed(double speed) {
    return supportedSpeeds.any((s) => (s - speed).abs() < 0.001);
  }

  static double normalizeSpeed(double speed) {
    for (final candidate in supportedSpeeds) {
      if ((candidate - speed).abs() < 0.001) return candidate;
    }
    return defaultSpeed;
  }

  /// Computes displayed playback duration adjusted by [speed] per DATA_CONTRACT.md.
  static int effectiveDurationMs(int durationMs, double speed) {
    if (durationMs < 0) {
      throw ArgumentError.value(durationMs, 'durationMs', 'Must be >= 0');
    }
    if (!isSupportedSpeed(speed)) {
      throw ArgumentError.value(
        speed,
        'speed',
        'Unsupported playback speed. Allowed: $supportedSpeeds',
      );
    }
    return (durationMs / speed).round();
  }

  Future<double> init() async {
    if (_initialized) return _playbackSpeed;
    final prefs = await _prefsLoader();
    final saved = prefs.getDouble(speedPrefsKey);
    _playbackSpeed = saved == null ? defaultSpeed : normalizeSpeed(saved);
    _initialized = true;
    if (!_disposed) {
      _speedController.add(_playbackSpeed);
    }
    return _playbackSpeed;
  }

  Future<void> setPlaybackSpeed(double speed) async {
    if (!isSupportedSpeed(speed)) {
      throw ArgumentError.value(
        speed,
        'speed',
        'Unsupported playback speed. Allowed: $supportedSpeeds',
      );
    }
    final normalized = normalizeSpeed(speed);
    _playbackSpeed = normalized;
    _initialized = true;
    final prefs = await _prefsLoader();
    await prefs.setDouble(speedPrefsKey, normalized);
    if (_player != null) {
      await _player!.setSpeed(normalized);
    }
    if (!_disposed) {
      _speedController.add(normalized);
    }
  }

  Future<int?> getEffectiveDurationMs(String audioFile) async {
    final rawMs = await _repository.getAudioDurationMs(audioFile);
    if (rawMs == null) return null;
    return effectiveDurationMs(rawMs, _playbackSpeed);
  }

  Future<void> playLessonAudio(String audioFile, {int? chapter}) async {
    if (!_initialized) {
      await init();
    }
    final assetPath = await _repository.resolveAudioAssetPath(
      audioFile,
      chapter: chapter,
    );
    final player = _resolvedPlayer;
    _currentAudioFile = audioFile;
    if (!_disposed) {
      _currentAudioController.add(audioFile);
    }
    await player.stop();
    await player.setAsset(assetPath);
    await player.setSpeed(_playbackSpeed);
    await player.play();
  }

  /// Plays flashcard front/word audio (`word_en`), separate from example audio.
  Future<void> playFlashcardWord(FlashcardItem card, {int? chapter}) {
    return playLessonAudio(card.audioFile, chapter: chapter);
  }

  /// Plays flashcard example audio (`example_en`), separate from word audio.
  Future<void> playFlashcardExample(FlashcardItem card, {int? chapter}) {
    return playLessonAudio(card.exampleAudioFile, chapter: chapter);
  }

  Future<void> pause() async {
    if (_player != null) {
      await _player!.pause();
    }
  }

  Future<void> resume() async {
    if (_player != null) {
      await _player!.setSpeed(_playbackSpeed);
      await _player!.play();
    }
  }

  Future<void> stop() async {
    if (_player != null) {
      await _player!.stop();
    }
    _isPlaying = false;
    _currentAudioFile = null;
    if (!_disposed) {
      _playingController.add(false);
      _currentAudioController.add(null);
    }
  }

  Future<void> seek(Duration position) async {
    if (_player != null) {
      await _player!.seek(position);
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    await _playerStateSub?.cancel();
    await _speedController.close();
    await _currentAudioController.close();
    await _playingController.close();
    if (_ownsPlayer && _player != null) {
      await _player!.dispose();
    }
  }
}
