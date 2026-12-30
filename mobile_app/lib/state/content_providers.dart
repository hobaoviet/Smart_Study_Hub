import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/content/audio_playback_service.dart';
import '../data/content/content_repository.dart';
import '../data/content/models/audio_manifest.dart';
import '../data/content/models/content_models.dart';

final contentRepositoryProvider = Provider<ContentRepository>((ref) {
  return ContentRepository();
});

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
