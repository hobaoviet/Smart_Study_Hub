import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../data/models/wifi_qr_payload.dart';
import '../../state/wifi_qr_notifier.dart';

class WifiQrScreen extends ConsumerStatefulWidget {
  const WifiQrScreen({super.key});

  @override
  ConsumerState<WifiQrScreen> createState() => _WifiQrScreenState();
}

class _WifiQrScreenState extends ConsumerState<WifiQrScreen> {
  late final TextEditingController _ssidCtrl;
  late final TextEditingController _pwdCtrl;
  late final TextEditingController _backendCtrl;
  late final TextEditingController _mqttCtrl;
  late final TextEditingController _keyCtrl;

  @override
  void initState() {
    super.initState();
    final initial = ref.read(wifiQrNotifierProvider);
    _ssidCtrl = TextEditingController(text: initial.ssid);
    _pwdCtrl = TextEditingController(text: initial.password);
    _backendCtrl = TextEditingController(text: initial.backendHostPort);
    _mqttCtrl = TextEditingController(text: initial.mqttHostPort);
    _keyCtrl = TextEditingController(text: initial.apiKey);
  }

  @override
  void dispose() {
    _ssidCtrl.dispose();
    _pwdCtrl.dispose();
    _backendCtrl.dispose();
    _mqttCtrl.dispose();
    _keyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(wifiQrNotifierProvider);
    final notifier = ref.read(wifiQrNotifierProvider.notifier);
    final colors = Theme.of(context).colorScheme;
    final overLimit = state.byteLength >= WifiQrPayload.maxPayloadBytes;

    return Scaffold(
      appBar: AppBar(title: const Text('QR Cấu hình Wi-Fi')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _field(
            key: const Key('qr_ssid_field'),
            controller: _ssidCtrl,
            label: 'Wi-Fi SSID (1..32 byte UTF-8)',
            onChanged: (v) => notifier.updateFields(ssid: v),
          ),
          _field(
            key: const Key('qr_password_field'),
            controller: _pwdCtrl,
            label: 'Mật khẩu Wi-Fi (0..64 byte, trống nếu mạng mở)',
            obscureText: true,
            onChanged: (v) => notifier.updateFields(password: v),
          ),
          _field(
            key: const Key('qr_backend_field'),
            controller: _backendCtrl,
            label: 'Backend host:port',
            onChanged: (v) => notifier.updateFields(backendHostPort: v),
          ),
          _field(
            key: const Key('qr_mqtt_field'),
            controller: _mqttCtrl,
            label: 'EMQX Broker host:port',
            onChanged: (v) => notifier.updateFields(mqttHostPort: v),
          ),
          _field(
            key: const Key('qr_key_field'),
            controller: _keyCtrl,
            label: 'API / MQTT Key (1..32 ký tự ASCII)',
            onChanged: (v) => notifier.updateFields(apiKey: v),
          ),
          Text(
            'Kích thước payload: ${state.byteLength} / 199 byte UTF-8',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: overLimit ? colors.error : colors.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('qr_generate_button'),
            onPressed: notifier.generateQr,
            icon: const Icon(Icons.qr_code_rounded),
            label: const Text('Tạo mã QR'),
          ),
          if (state.errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              state.errorMessage!,
              style: TextStyle(color: colors.error),
            ),
          ],
          if (state.qrJson != null) ...[
            const SizedBox(height: 20),
            Center(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      QrImageView(
                        data: state.qrJson!,
                        size: 220,
                        errorCorrectionLevel: QrErrorCorrectLevel.M,
                        backgroundColor: Colors.white,
                      ),
                      const SizedBox(height: 8),
                      const Text('Đưa mã QR trước camera Smart Study Hub'),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _field({
    required Key key,
    required TextEditingController controller,
    required String label,
    required ValueChanged<String> onChanged,
    bool obscureText = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        key: key,
        controller: controller,
        obscureText: obscureText,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        onChanged: onChanged,
      ),
    );
  }
}
