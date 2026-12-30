import 'package:flutter/material.dart';

import '../../theme/lingokit_theme.dart';

class KitScanStepView extends StatelessWidget {
  const KitScanStepView({
    super.key,
    required this.deviceIdCtrl,
    required this.onCameraPending,
    required this.onProceedToWifi,
  });

  final TextEditingController deviceIdCtrl;
  final VoidCallback onCameraPending;
  final VoidCallback onProceedToWifi;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: LingoKitColors.tftDark,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: LingoKitColors.outlineVariant),
          ),
          child: Column(
            children: [
              Container(
                width: 176,
                height: 176,
                decoration: BoxDecoration(
                  color: const Color(0xFF1C2023),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: LingoKitColors.secondaryContainer,
                    width: 2,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.qr_code_scanner_rounded,
                      size: 56,
                      color: Colors.white70,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF262B2D),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Chờ plugin camera',
                        style: TextStyle(
                          color: LingoKitColors.secondaryContainer,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Đưa mã QR trên màn hình hoặc mặt sau thiết bị ESP32-P4/C6 vào giữa khung hình',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFC3C6D7), fontSize: 12),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('provisioning_camera_scan_btn'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white38),
                ),
                onPressed: onCameraPending,
                icon: const Icon(Icons.camera_alt_outlined, size: 18),
                label: const Text('Quét QR bằng camera (Chờ plugin)'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nhập mã thiết bị thủ công',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'Nhập mã in dưới đáy hộp LingoKit (VD: LK-2048) để chuyển sang bước tạo QR Wi-Fi.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('provisioning_kit_id_field'),
                        controller: deviceIdCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Mã thiết bị Kit',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      key: const Key('provisioning_to_wifi_btn'),
                      onPressed: onProceedToWifi,
                      child: const Text('Tiếp tục'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
