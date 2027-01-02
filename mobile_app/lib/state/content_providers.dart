import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/content/audio_playback_service.dart';
import '../data/content/content_repository.dart';
import '../data/content/models/audio_manifest.dart';
import '../data/content/models/content_models.dart';

final contentRepositoryProvider = Provider<ContentRepository>((ref) {
  return ContentRepository();
});

final selectedChapterProvider = StateProvider<int>((ref) => 1);

final contentManifestProvider = FutureProvider<ContentManifest>((ref) {
  return ref.watch(contentRepositoryProvider).loadManifest();
});

final chapterLessonsProvider =
    FutureProvider.family<List<LessonSummary>, int?>((ref, chapter) {
  return ref.watch(contentRepositoryProvider).getLessons(chapter: chapter);
});

final contentLessonDetailProvider =
    FutureProvider.family<LessonDetail, String>((ref, lessonId) {
  return ref.watch(contentRepositoryProvider).loadLessonDetail(lessonId);
});

final audioManifestProvider = FutureProvider<AudioManifest>((ref) {
  return ref.watch(contentRepositoryProvider).loadAudioManifest();
});

final audioPlaybackServiceProvider = Provider<AudioPlaybackService>((ref) {
  final service = AudioPlaybackService(
    repository: ref.watch(contentRepositoryProvider),
  );
  ref.onDispose(() {
    service.dispose();
  });
  return service;
});

class PlaybackSpeedNotifier extends StateNotifier<double> {
  PlaybackSpeedNotifier(this._service) : super(_service.playbackSpeed) {
    _loadSavedSpeed();
  }

  final AudioPlaybackService _service;

  Future<void> _loadSavedSpeed() async {
    final saved = await _service.init();
    if (mounted) state = saved;
  }

  Future<void> setSpeed(double speed) async {
    if (!AudioPlaybackService.isSupportedSpeed(speed)) return;
    state = AudioPlaybackService.normalizeSpeed(speed);
    await _service.setPlaybackSpeed(state);
  }
}

final playbackSpeedProvider =
    StateNotifierProvider<PlaybackSpeedNotifier, double>((ref) {
  return PlaybackSpeedNotifier(ref.watch(audioPlaybackServiceProvider));
});
