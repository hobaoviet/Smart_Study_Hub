import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_study_hub/data/models/api_error.dart';
import 'package:smart_study_hub/state/providers.dart';

void main() {
  test('loads >= 2 mock hubs (online + offline) and selects online by default',
      () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final devices = await container.read(devicesProvider.future);
    expect(devices.length, greaterThanOrEqualTo(2));
    expect(devices.any((d) => d.online), isTrue);
    expect(devices.any((d) => !d.online), isTrue);

    final active = container.read(activeDeviceProvider);
    expect(active?.deviceId, 'hub_01');
    expect(active?.online, isTrue);

    container.read(selectedDeviceIdProvider.notifier).state = 'hub_02';
    expect(container.read(activeDeviceProvider)?.deviceId, 'hub_02');
    expect(container.read(activeDeviceProvider)?.online, isFalse);
  });

  test('loads LessonPage and LessonDetail with 3 steps', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final page = await container.read(lessonsProvider.future);
    expect(page.total, page.items.length);
    expect(page.total, greaterThanOrEqualTo(2));

    final detail = await container.read(
      lessonDetailProvider(page.items.first.lessonId).future,
    );
    expect(detail.step1Vocab, isNotEmpty);
    expect(detail.step2Dialogue, isNotEmpty);
    expect(detail.step3Practice, isNotEmpty);
  });

  test('toggling mockOfflineProvider surfaces AppException.offline cleanly',
      () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(mockOfflineProvider.notifier).state = true;
    await expectLater(
      container.read(lessonsProvider.future),
      throwsA(
        isA<AppException>().having((e) => e.kind, 'kind', AppErrorKind.offline),
      ),
    );

    container.read(mockOfflineProvider.notifier).state = false;
    final recovered = await container.read(lessonsProvider.future);
    expect(recovered.items, isNotEmpty);
  });
}
