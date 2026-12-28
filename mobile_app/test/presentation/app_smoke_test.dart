import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:smart_study_hub/main.dart';

void main() {
  testWidgets('switches hubs, toggles mock offline, opens 3-step tabs and QR',
      (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SmartStudyHubApp()));
    await tester.pumpAndSettle();

    expect(find.text('hub_01'), findsOneWidget);
    expect(find.text('Daily Standup'), findsOneWidget);

    // Tap HubStatusBar to switch to offline hub_02.
    await tester.tap(find.text('hub_01'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('hub_02'));
    await tester.pumpAndSettle();
    expect(find.text('hub_02'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);

    // Toggle mock offline switch -> ErrorRetryView -> recover.
    await tester.tap(find.byKey(const Key('mock_offline_switch')));
    await tester.pumpAndSettle();
    expect(find.text('Thử lại'), findsOneWidget);

    await tester.tap(find.byKey(const Key('mock_offline_switch')));
    await tester.pumpAndSettle();
    expect(find.text('Daily Standup'), findsOneWidget);

    // Open LessonDetailScreen and verify 3 tabs.
    await tester.tap(find.text('Daily Standup'));
    await tester.pumpAndSettle();
    expect(find.text('Bước 1: Từ vựng'), findsOneWidget);
    expect(find.text('Bước 2: Hội thoại'), findsOneWidget);
    expect(find.text('Bước 3: Luyện tập'), findsOneWidget);
    await tester.tap(find.text('Bước 2: Hội thoại'));
    await tester.pumpAndSettle();
    expect(find.text('Alice'), findsOneWidget);
    await tester.tap(find.text('Bước 3: Luyện tập'));
    await tester.pumpAndSettle();
    expect(find.text('Luyện Shadowing (APP-02)'), findsOneWidget);

    // Navigate back and open WifiQrScreen.
    await tester.pageBack();
    await tester.pumpAndSettle();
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
