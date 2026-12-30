import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../data/models/wifi_qr_payload.dart';
import '../../state/wifi_qr_notifier.dart';
import '../../theme/lingokit_theme.dart';

class WifiQrFormStepView extends StatelessWidget {
  const WifiQrFormStepView({
    super.key,
    required this.deviceId,
    required this.state,
    required this.ssidCtrl,
    required this.pwdCtrl,
    required this.backendCtrl,
    required this.mqttCtrl,
    required this.keyCtrl,
    required this.obscurePassword,
    required this.showAdvanced,
    required this.onTogglePassword,
    required this.onToggleAdvanced,
    required this.onScanWifiPending,
    required this.onUpdateFields,
    required this.onGenerateQr,
    required this.onGoToStatusStep,
  });

  final String deviceId;
  final WifiQrState state;
  final TextEditingController ssidCtrl, pwdCtrl, backendCtrl, mqttCtrl, keyCtrl;
  final bool obscurePassword, showAdvanced;
  final VoidCallback onTogglePassword, onToggleAdvanced, onScanWifiPending;
  final VoidCallback onGenerateQr, onGoToStatusStep;
  final void Function({String? ssid, String? password, String? backendHostPort, String? mqttHostPort, String? apiKey}) onUpdateFields;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final overLimit = state.byteLength >= WifiQrPayload.maxPayloadBytes;
    return ListView(
      key: const Key('wifi_qr_list_view'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _buildDeviceHeader(theme),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Mạng Wi-Fi 2.4 GHz cho Kit',
                        style: theme.textTheme.titleSmall),
                    OutlinedButton.icon(
                      key: const Key('provisioning_rescan_wifi_btn'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: onScanWifiPending,
                      icon: const Icon(Icons.refresh_rounded, size: 15),
                      label:
                          const Text('Dò Wi-Fi', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('qr_ssid_field'),
                  controller: ssidCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tên mạng Wi-Fi / SSID (1..32 byte UTF-8)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => onUpdateFields(ssid: v),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('qr_password_field'),
                  controller: pwdCtrl,
                  obscureText: obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Mật khẩu Wi-Fi (trống nếu mạng mở)',
                    border: const OutlineInputBorder(),
                    isDense: true,
                    suffixIcon: IconButton(
                      key: const Key('qr_toggle_password_btn'),
                      tooltip:
                          obscurePassword ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                      onPressed: onTogglePassword,
                      icon: Icon(obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                    ),
                  ),
                  onChanged: (v) => onUpdateFields(password: v),
                ),
                const SizedBox(height: 8),
                InkWell(
                  key: const Key('qr_toggle_advanced_btn'),
                  onTap: onToggleAdvanced,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Cấu hình nâng cao (Backend LAN / MQTT / Key)',
                            style: theme.textTheme.bodySmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Icon(
                          showAdvanced
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
                if (showAdvanced) ..._buildAdvancedFields(),
                const SizedBox(height: 8),
                Text(
                  'Kích thước payload: ${state.byteLength} / 199 byte UTF-8',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: overLimit
                        ? LingoKitColors.error
                        : LingoKitColors.onSurfaceVariant,
                  ),
                ),
                if (state.errorMessage != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    state.errorMessage!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: LingoKitColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('qr_generate_button'),
                    onPressed: onGenerateQr,
                    icon: const Icon(Icons.qr_code_rounded),
                    label: const Text('Tạo mã QR cấu hình'),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (state.qrJson != null) ...[
          const SizedBox(height: 14),
          _buildQrCard(theme, state.qrJson!),
        ],
      ],
    );
  }

  Widget _buildDeviceHeader(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: LingoKitColors.secondaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.memory_rounded,
                color: LingoKitColors.onSecondaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('LingoKit Smart Box', style: theme.textTheme.titleSmall),
                  Text(
                    'ID: ${deviceId.isEmpty ? "Chưa nhập" : deviceId} · ESP32-P4/C6',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: LingoKitColors.surfaceLow,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                state.qrJson == null ? 'Chờ tạo QR' : 'Có mã QR',
                style: theme.textTheme.labelSmall,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildAdvancedFields() => [
        const SizedBox(height: 8),
        TextField(
          key: const Key('qr_backend_field'),
          controller: backendCtrl,
          decoration: const InputDecoration(
            labelText: 'Backend host:port',
            border: OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: (v) => onUpdateFields(backendHostPort: v),
        ),
        const SizedBox(height: 10),
        TextField(
          key: const Key('qr_mqtt_field'),
          controller: mqttCtrl,
          decoration: const InputDecoration(
            labelText: 'EMQX Broker host:port',
            border: OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: (v) => onUpdateFields(mqttHostPort: v),
        ),
        const SizedBox(height: 10),
        TextField(
          key: const Key('qr_key_field'),
          controller: keyCtrl,
          decoration: const InputDecoration(
            labelText: 'API / MQTT Key (1..32 ASCII)',
            border: OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: (v) => onUpdateFields(apiKey: v),
        ),
      ];

  Widget _buildQrCard(ThemeData theme, String qrJson) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: LingoKitColors.outlineVariant),
              ),
              child: QrImageView(
                data: qrJson,
                size: 210,
                errorCorrectionLevel: QrErrorCorrectLevel.M,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Đưa mã QR trước camera trên Smart Study Hub',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('provisioning_view_status_btn'),
              onPressed: onGoToStatusStep,
              icon: const Icon(Icons.checklist_rounded, size: 18),
              label: const Text('Xem bước xác nhận thiết bị'),
            ),
          ],
        ),
      ),
    );
  }
}
