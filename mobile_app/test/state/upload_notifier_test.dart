import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_study_hub/data/models/lesson_models.dart';
import 'package:smart_study_hub/data/models/picked_pdf_file.dart';
import 'package:smart_study_hub/data/repositories/mock_study_repository.dart';
import 'package:smart_study_hub/state/providers.dart';
import 'package:smart_study_hub/state/upload_notifier.dart';

PickedPdfFile _pdf({String name = 'lesson.pdf', int sizeBytes = 2048}) =>
    PickedPdfFile(
      name: name,
      sizeBytes: sizeBytes,
      bytes: Uint8List(sizeBytes > 64 ? 64 : (sizeBytes < 0 ? 0 : sizeBytes)),
    );

void main() {
  test('rejects non-pdf, empty, and > 20 MB files before uploading', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(uploadNotifierProvider.notifier);

    notifier.selectFile(_pdf(name: 'notes.txt'));
    expect(container.read(uploadNotifierProvider).stage, UploadStage.failed);
    expect(container.read(uploadNotifierProvider).errorMessage, contains('.pdf'));

    notifier.selectFile(_pdf(sizeBytes: 0));
    expect(container.read(uploadNotifierProvider).stage, UploadStage.failed);
    expect(container.read(uploadNotifierProvider).errorMessage, contains('rỗng'));

    notifier.selectFile(_pdf(sizeBytes: PickedPdfFile.maxPdfBytes + 1));
    expect(container.read(uploadNotifierProvider).stage, UploadStage.failed);
    expect(container.read(uploadNotifierProvider).errorMessage, contains('20 MB'));
  });

  test('completes immediately when backend returns cache_hit == true', () async {
    final repo = MockStudyRepository(simulateCacheHit: true);
    final container = ProviderContainer(
      overrides: [studyRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    final notifier = container.read(uploadNotifierProvider.notifier);
    notifier.selectFile(_pdf());
    await notifier.submit(sourceVideo: _pdf(name: 'clip.pdf'));

    final state = container.read(uploadNotifierProvider);
    expect(state.stage, UploadStage.completed);
    expect(state.cacheHit, isTrue);
    expect(state.progress, 100);
    expect(state.lessonId, isNotNull);
  });

  test('polls job phases to completed and updates lessonsProvider', () async {
    final container = ProviderContainer(
      overrides: [
        uploadPollIntervalProvider.overrideWithValue(
          const Duration(milliseconds: 5),
        ),
      ],
    );
    addTearDown(container.dispose);
    final sub = container.listen(uploadNotifierProvider, (_, __) {});
    addTearDown(sub.close);

    final before = await container.read(lessonsProvider.future);
    final notifier = container.read(uploadNotifierProvider.notifier);
    notifier.selectFile(_pdf(name: 'demo.pdf'));
    notifier.updateTitle('My PDF Lesson');
    notifier.updateMediaMode(MediaMode.audioOnly);
    await notifier.submit();

    final state = container.read(uploadNotifierProvider);
    expect(state.stage, UploadStage.completed);
    expect(state.phase, JobPhase.completed);
    expect(state.progress, 100);

    final after = await container.read(lessonsProvider.future);
    expect(after.total, before.total + 1);
    expect(after.items.first.title, 'My PDF Lesson');
  });

  test('handles offline error and stops polling safely on dispose', () async {
    final repo = MockStudyRepository(simulateOffline: true);
    final container = ProviderContainer(
      overrides: [
        studyRepositoryProvider.overrideWithValue(repo),
        uploadPollIntervalProvider.overrideWithValue(
          const Duration(milliseconds: 50),
        ),
      ],
    );

    final notifier = container.read(uploadNotifierProvider.notifier);
    notifier.selectFile(_pdf());
    await notifier.submit();
    expect(container.read(uploadNotifierProvider).stage, UploadStage.failed);

    repo.simulateOffline = false;
    final sub = container.listen(uploadNotifierProvider, (_, __) {});
    final future = notifier.submit();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    sub.close();
    container.dispose();
    await future;
  });
}
