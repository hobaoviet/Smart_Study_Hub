import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'presentation/screens/lessons_screen.dart';
import 'theme/lingokit_theme.dart';

void main() {
  final enablePreview = !kReleaseMode &&
      (kIsWeb ||
          defaultTargetPlatform == TargetPlatform.linux ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.windows);

  runApp(
    DevicePreview(
      enabled: enablePreview,
      builder: (_) => ProviderScope(
        child: SmartStudyHubApp(useDevicePreview: enablePreview),
      ),
    ),
  );
}

class SmartStudyHubApp extends StatelessWidget {
  const SmartStudyHubApp({super.key, this.useDevicePreview = false});

  final bool useDevicePreview;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Study Hub',
      debugShowCheckedModeBanner: false,
      locale: useDevicePreview ? DevicePreview.locale(context) : null,
      builder: useDevicePreview ? DevicePreview.appBuilder : null,
      theme: LingoKitTheme.light(),
      home: const LessonsScreen(),
    );
  }
}
