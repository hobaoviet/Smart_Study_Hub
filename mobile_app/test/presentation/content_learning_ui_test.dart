import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_study_hub/data/content/audio_playback_service.dart';
import 'package:smart_study_hub/data/content/content_repository.dart';
import 'package:smart_study_hub/main.dart';
import 'package:smart_study_hub/presentation/screens/lesson_detail_screen.dart';
import 'package:smart_study_hub/state/content_providers.dart';

class _DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) {
    final bytes = File(key).readAsBytesSync();
    return Future<ByteData>.value(ByteData.sublistView(bytes));
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) {
    return Future<String>.value(File(key).readAsStringSync(encoding: utf8));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets(
      'switches Chapter 1 <-> Chapter 2 cleanly on 360dp narrow phone width',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          contentRepositoryProvider.overrideWithValue(
            ContentRepository(bundle: _DiskBundle()),
          ),
        ],
        child: const SmartStudyHubApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Chapter 1 default view.
    expect(find.text('Chương 1'), findsOneWidget);
    expect(find.text('Chương 2'), findsOneWidget);
    expect(find.text('Everyday Greetings & Politeness'), findsOneWidget);
    expect(find.text('Chào hỏi hằng ngày & Phép lịch sự'), findsOneWidget);
    expect(
      find.text('Morning, Afternoon & Evening Greetings'),
      findsOneWidget,
    );

    // Switch to Chapter 2.
    await tester.tap(find.byKey(const Key('chapter_pill_2')));
    await tester.pumpAndSettle();
    expect(find.text('Essential Numbers in Daily Life'), findsOneWidget);
    expect(find.text('Con số thiết yếu hằng ngày'), findsOneWidget);
    expect(find.text('Counting 0–100 & Teen vs. Ty'), findsOneWidget);
    expect(
      find.text('Morning, Afternoon & Evening Greetings'),
      findsNothing,
    );

    // Switch back to Chapter 1.
    await tester.tap(find.byKey(const Key('chapter_pill_1')));
    await tester.pumpAndSettle();
    expect(
      find.text('Morning, Afternoon & Evening Greetings'),
      findsOneWidget,
    );
  });

  testWidgets(
      'navigates 3 lesson tabs, flips flashcard with 2 back audio buttons, tests AI mic pending, completion sheet, and shared speed',
      (tester) async {
    tester.view.physicalSize = const Size(380, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [
        contentRepositoryProvider.overrideWithValue(
          ContentRepository(bundle: _DiskBundle()),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: LessonDetailScreen(lessonId: 'C01_T01_L01'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify only 0.85x, 1.0x, 1.25x exist (never 0.75x).
    expect(find.byKey(const Key('speed_chip_0.85x')), findsOneWidget);
    expect(find.byKey(const Key('speed_chip_1.0x')), findsOneWidget);
    expect(find.byKey(const Key('speed_chip_1.25x')), findsOneWidget);
    expect(find.text('0.75x'), findsNothing);

    // Tab 1: Flashcard front face (IPA + word audio button).
    expect(find.text('Thẻ 1/10'), findsOneWidget);
    expect(find.text('morning'), findsOneWidget);
    expect(find.text('/ˈmɔːr.nɪŋ/'), findsOneWidget);
    expect(find.byKey(const Key('flashcard_front_word_audio')), findsOneWidget);

    // Flip flashcard -> back face has meaning, example, and 2 distinct audio buttons.
    await tester.tap(find.byKey(const Key('flashcard_flip_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Buổi sáng'), findsOneWidget);
    expect(
      find.text('I drink hot coffee every morning before class.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('flashcard_back_word_audio')), findsOneWidget);
    expect(
      find.byKey(const Key('flashcard_back_example_audio')),
      findsOneWidget,
    );

    // Move to next card (2/10) and verify reset to front face.
    await tester.tap(find.byKey(const Key('flashcard_next_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Thẻ 2/10'), findsOneWidget);
    expect(find.text('afternoon'), findsOneWidget);
    expect(find.text('/ˌæf.tərˈnuːn/'), findsOneWidget);

    // Tab 2: Shadowing displays Speaker A & B lines and pending AI mic snackbar.
    await tester.tap(find.text('Shadowing'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('shadowing_line_1_A')), findsOneWidget);
    expect(find.byKey(const Key('shadowing_line_2_B')), findsOneWidget);
    await tester.tap(find.byKey(const Key('shadowing_ai_mic_btn')));
    await tester.pumpAndSettle();
    expect(
      find.text('Chấm phát âm AI sẽ kết nối Backend ở giai đoạn tiếp theo'),
      findsOneWidget,
    );

    // Tab 3: Paragraph displays EN content, word count, and speed-adjusted duration.
    await tester.tap(find.text('Paragraph'));
    await tester.pumpAndSettle();
    expect(find.text('Greetings Around the Clock'), findsOneWidget);
    expect(find.text('43 từ'), findsOneWidget);
    expect(find.text('00:16'), findsOneWidget);

    // Shared playback speed chips: 0.85x -> 1.25x -> 1.0x.
    await tester.tap(find.byKey(const Key('speed_chip_0.85x')));
    await tester.pumpAndSettle();
    expect(container.read(playbackSpeedProvider), 0.85);
    expect(find.text('00:19'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getDouble(AudioPlaybackService.speedPrefsKey), 0.85);

    await tester.tap(find.byKey(const Key('speed_chip_1.25x')));
    await tester.pumpAndSettle();
    expect(container.read(playbackSpeedProvider), 1.25);
    expect(find.text('00:13'), findsOneWidget);

    await tester.tap(find.byKey(const Key('speed_chip_1.0x')));
    await tester.pumpAndSettle();
    expect(container.read(playbackSpeedProvider), 1.0);
    expect(find.text('00:16'), findsOneWidget);

    // Toggle Vietnamese translation, scroll to key note and completion sheet.
    await tester.ensureVisible(find.byKey(const Key('paragraph_toggle_vi_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('paragraph_toggle_vi_btn')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Mỗi ngày, tôi dậy sớm'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('lesson_complete_btn')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.byKey(const Key('lesson_complete_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Ghi chú trọng tâm'), findsOneWidget);
    await tester.tap(find.byKey(const Key('lesson_complete_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Hoàn thành bài học!'), findsOneWidget);
    expect(find.text('10 thẻ'), findsOneWidget);
    expect(find.text('6 câu'), findsOneWidget);
  });
}
