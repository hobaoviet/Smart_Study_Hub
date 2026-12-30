import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_study_hub/data/content/content_repository.dart';
import 'package:smart_study_hub/main.dart';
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

  Widget buildApp() {
    return ProviderScope(
      overrides: [
        contentRepositoryProvider.overrideWithValue(
          ContentRepository(bundle: _DiskBundle()),
        ),
      ],
      child: const SmartStudyHubApp(),
    );
  }

  Finder scrollableOf(Key listKey) => find.descendant(
        of: find.byKey(listKey),
        matching: find.byType(Scrollable),
      ).first;

  testWidgets('2A: WifiQrScreen 3-step flow & QR generation on 360x780',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Cấu hình Wi-Fi QR'));
    await tester.pumpAndSettle();

    // Check Step 1 (camera scan pending).
    await tester.tap(find.byKey(const Key('provisioning_step_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('provisioning_camera_scan_btn')));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Kết nối trực tiếp thiết bị qua BLE/MQTT sẽ hoàn thiện cùng Firmware',
      ),
      findsOneWidget,
    );
    // Let SnackBar dismiss before interacting with Step 2 form.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // Go to Step 2, enter SSID/password, toggle password visibility, generate QR.
    await tester.tap(find.byKey(const Key('provisioning_step_2')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('qr_ssid_field')), 'HomeWiFi');
    await tester.enterText(
      find.byKey(const Key('qr_password_field')),
      'Secret123',
    );
    await tester.tap(find.byKey(const Key('qr_toggle_password_btn')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('qr_generate_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('qr_generate_button')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byType(QrImageView),
      200,
      scrollable: scrollableOf(const Key('wifi_qr_list_view')),
    );
    expect(find.byType(QrImageView), findsOneWidget);

    // Step 3 shows honest pending status (not fake online).
    await tester.tap(find.byKey(const Key('provisioning_step_3')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Chờ Kit quét QR'), findsOneWidget);
  });

  testWidgets('2B: LessonCreator local validation & pending AI dialog on 360x780',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tạo bài học'));
    await tester.pumpAndSettle();

    // Ensure 0.75x is NOT offered per DATA_CONTRACT.md.
    expect(find.text('0.75x'), findsNothing);
    expect(find.byKey(const Key('creator_speed_0.85x')), findsOneWidget);
    expect(find.byKey(const Key('creator_speed_1.0x')), findsOneWidget);
    expect(find.byKey(const Key('creator_speed_1.25x')), findsOneWidget);

    final listScroll = scrollableOf(const Key('creator_list_view'));

    // Empty form triggers local validation error.
    await tester.scrollUntilVisible(
      find.byKey(const Key('creator_generate_btn')),
      220,
      scrollable: listScroll,
    );
    await tester.ensureVisible(find.byKey(const Key('creator_generate_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('creator_generate_btn')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('creator_validation_error')),
      -220,
      scrollable: listScroll,
    );
    expect(find.byKey(const Key('creator_validation_error')), findsOneWidget);

    // Fill valid topic & Vietnamese prompts -> honest Backend pending dialog.
    await tester.scrollUntilVisible(
      find.byKey(const Key('creator_topic_field')),
      -220,
      scrollable: listScroll,
    );
    await tester.enterText(
      find.byKey(const Key('creator_topic_field')),
      'Đặt món tại nhà hàng',
    );
    await tester.enterText(
      find.byKey(const Key('creator_prompt_field')),
      'Cho tôi xem thực đơn, tính tiền giúp tôi',
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('creator_generate_btn')),
      220,
      scrollable: listScroll,
    );
    await tester.ensureVisible(find.byKey(const Key('creator_generate_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('creator_generate_btn')));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Sinh bài học tự động sẽ kết nối Backend (FastAPI/Qwen) ở giai đoạn tiếp theo.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
      '2C: RAG / UploadPdfScreen local demo badge & RAG pending on 360x780',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('RAG'));
    await tester.pumpAndSettle();

    // Clearly labeled local demo mode.
    expect(find.text('Chế độ demo cục bộ'), findsOneWidget);

    // Scroll to RAG Q&A input, enter question and submit -> Backend pending SnackBar.
    await tester.scrollUntilVisible(
      find.byKey(const Key('rag_question_field')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const Key('rag_question_field')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('rag_question_field')),
      'Tóm tắt ý chính của bài học?',
    );
    await tester.tap(find.byKey(const Key('rag_send_btn')));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Hỏi đáp PDF RAG (pgvector + Qwen) sẽ kết nối Backend ở giai đoạn tiếp theo',
      ),
      findsOneWidget,
    );

    // Open RAG History screen -> honest empty state.
    await tester.ensureVisible(find.byKey(const Key('rag_open_history_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('rag_open_history_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Chưa có lịch sử hỏi đáp RAG'), findsOneWidget);
  });
}
