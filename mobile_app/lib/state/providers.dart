import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/device_models.dart';
import '../data/models/lesson_models.dart';
import '../data/repositories/mock_study_repository.dart';
import '../data/repositories/study_repository.dart';

final mockOfflineProvider = StateProvider<bool>((ref) => false);

final isMockRepositoryProvider = Provider<bool>((ref) => true);

final uploadPollIntervalProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 450),
);

final studyRepositoryProvider = Provider<StudyRepository>((ref) {
  return MockStudyRepository(
    isOfflineOverride: () => ref.read(mockOfflineProvider),
  );
});

final devicesProvider = FutureProvider<List<HubDevice>>((ref) {
  ref.watch(mockOfflineProvider);
  return ref.watch(studyRepositoryProvider).getDevices();
});

final selectedDeviceIdProvider = StateProvider<String?>((ref) => null);

final activeDeviceProvider = Provider<HubDevice?>((ref) {
  final devices = ref.watch(devicesProvider).valueOrNull;
  if (devices == null || devices.isEmpty) return null;
  final selectedId = ref.watch(selectedDeviceIdProvider);
  if (selectedId != null) {
    for (final device in devices) {
      if (device.deviceId == selectedId) return device;
    }
  }
  for (final device in devices) {
    if (device.online) return device;
  }
  return devices.first;
});

final lessonsProvider = FutureProvider<LessonPage>((ref) {
  ref.watch(mockOfflineProvider);
  return ref.watch(studyRepositoryProvider).getLessons();
});

final lessonDetailProvider =
    FutureProvider.family<LessonDetail, String>((ref, lessonId) {
  ref.watch(mockOfflineProvider);
  return ref.watch(studyRepositoryProvider).getLessonDetail(lessonId);
});
