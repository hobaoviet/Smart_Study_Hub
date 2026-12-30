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

class _TestDiskAssetBundle extends CachingAssetBundle {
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
  testWidgets(
      'switches hubs, opens 3-part lesson, Upload PDF, pending nav, and Wi-Fi QR',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          contentRepositoryProvider.overrideWithValue(
            ContentRepository(bundle: _TestDiskAssetBundle()),
          ),
        ],
        child: const SmartStudyHubApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('hub_01'), findsOneWidget);
    expect(find.text('LingoKit'), findsOneWidget);
    expect(
      find.text('Morning, Afternoon & Evening Greetings'),
      findsOneWidget,
    );

    // Switch Hub via HubStatusBar.
    await tester.tap(find.text('hub_01'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('hub_02'));
    await tester.pumpAndSettle();
    expect(find.text('hub_02'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);

    // Toggle mock offline switch and recover.
    await tester.tap(find.byKey(const Key('mock_offline_switch')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mock_offline_switch')));
    await tester.pumpAndSettle();

    // Open LessonDetailScreen via lesson card and verify 3 tabs.
    await tester.tap(find.text('Morning, Afternoon & Evening Greetings'));
    await tester.pumpAndSettle();
    expect(find.text('Flashcard'), findsOneWidget);
    expect(find.text('Shadowing'), findsOneWidget);
    expect(find.text('Paragraph'), findsOneWidget);
    await tester.tap(find.text('Shadowing'));
    await tester.pumpAndSettle();
    expect(find.text('Speaker A • #1'), findsOneWidget);
    await tester.tap(find.text('Paragraph'));
    await tester.pumpAndSettle();
    expect(find.text('Greetings Around the Clock'), findsOneWidget);

    // Return to Home and test bottom nav -> UploadPdfScreen & pending tab SnackBar.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tạo bài học'));
    await tester.pumpAndSettle();
    expect(find.text('Tải tài liệu PDF'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hồ sơ'));
    await tester.pumpAndSettle();
    expect(
      find.text('Tính năng đang hoàn thiện ở đợt tiếp theo'),
      findsOneWidget,
    );

    // Open WifiQrScreen and generate QR.
    await tester.tap(find.byTooltip('Cấu hình Wi-Fi QR'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('qr_ssid_field')), 'HomeWiFi');
    await tester.enterText(
      find.byKey(const Key('qr_password_field')),
      'Secret123',
    );
    await tester.tap(find.byKey(const Key('qr_generate_button')));
    await tester.pumpAndSettle();
    expect(find.byType(QrImageView), findsOneWidget);
  });
}
