import 'package:flutter/material.dart';

import '../../theme/lingokit_theme.dart';

class ActivationStatusStepView extends StatelessWidget {
  const ActivationStatusStepView({
    super.key,
    required this.deviceId,
    required this.ssid,
    required this.hasQr,
    required this.onCheckFirmwarePending,
    required this.onDone,
  });

  final String deviceId;
  final String ssid;
  final bool hasQr;
  final VoidCallback onCheckFirmwarePending;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Center(
          child: Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: hasQr
                  ? LingoKitColors.secondaryContainer
                  : LingoKitColors.surfaceContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              hasQr ? Icons.qr_code_2_rounded : Icons.router_outlined,
              size: 42,
              color: hasQr
                  ? LingoKitColors.onSecondaryContainer
                  : LingoKitColors.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          hasQr
              ? 'Mã QR cho ${deviceId.isEmpty ? "LingoKit" : deviceId} đã sẵn sàng'
              : 'Chưa tạo mã QR cấu hình Wi-Fi',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 6),
        Text(
          'Trạng thái đồng bộ trực tiếp (BLE/MQTT ACK) sẽ hoạt động khi kết nối Firmware ESP32-P4/C6.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _StepCheckRow(
                  done: hasQr,
                  label: hasQr
                      ? 'Đã đóng gói payload Wi-Fi (${ssid.isEmpty ? "SSID" : ssid}) dạng QR'
                      : 'Tạo mã QR Wi-Fi ở Bước 2',
                ),
                const Divider(height: 20),
                const _StepCheckRow(
                  done: false,
                  label: 'Chờ Kit quét QR & kết nối Wi-Fi (Firmware)',
                ),
                const Divider(height: 20),
                const _StepCheckRow(
                  done: false,
                  label: 'Chờ xác nhận online qua MQTT broker (Backend)',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          key: const Key('provisioning_ble_ack_btn'),
          onPressed: onCheckFirmwarePending,
          icon: const Icon(Icons.bluetooth_searching_rounded, size: 18),
          label: const Text('Gửi qua BLE / Kiểm tra ACK thiết bị'),
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: onDone,
          child: const Text('Quay về Trang chủ'),
        ),
      ],
    );
  }
}

class _StepCheckRow extends StatelessWidget {
  const _StepCheckRow({required this.done, required this.label});

  final bool done;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          done ? Icons.check_circle_rounded : Icons.schedule_rounded,
          color: done ? LingoKitColors.success : LingoKitColors.onSurfaceVariant,
          size: 20,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    );
  }
}
