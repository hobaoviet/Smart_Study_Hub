import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/wifi_qr_notifier.dart';
import '../../theme/lingokit_theme.dart';
import '../device_provisioning/activation_status_step.dart';
import '../device_provisioning/kit_scan_step.dart';
import '../device_provisioning/wifi_qr_form_step.dart';

class WifiQrScreen extends ConsumerStatefulWidget {
  const WifiQrScreen({super.key});

  @override
  ConsumerState<WifiQrScreen> createState() => _WifiQrScreenState();
}

class _WifiQrScreenState extends ConsumerState<WifiQrScreen> {
  late final TextEditingController _deviceIdCtrl;
  late final TextEditingController _ssidCtrl;
  late final TextEditingController _pwdCtrl;
  late final TextEditingController _backendCtrl;
  late final TextEditingController _mqttCtrl;
  late final TextEditingController _keyCtrl;

  // Default to Step 2 (index 1) so SSID/Password/QR form is immediately ready.
  int _stepIndex = 1;
  bool _obscurePassword = true;
  bool _showAdvanced = false;

  @override
  void initState() {
    super.initState();
    final initial = ref.read(wifiQrNotifierProvider);
    _deviceIdCtrl = TextEditingController(text: 'LK-2048');
    _ssidCtrl = TextEditingController(text: initial.ssid);
    _pwdCtrl = TextEditingController(text: initial.password);
    _backendCtrl = TextEditingController(text: initial.backendHostPort);
    _mqttCtrl = TextEditingController(text: initial.mqttHostPort);
    _keyCtrl = TextEditingController(text: initial.apiKey);
  }

  @override
  void dispose() {
    _deviceIdCtrl.dispose();
    _ssidCtrl.dispose();
    _pwdCtrl.dispose();
    _backendCtrl.dispose();
    _mqttCtrl.dispose();
    _keyCtrl.dispose();
    super.dispose();
  }

  void _showFirmwarePending() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Kết nối trực tiếp thiết bị qua BLE/MQTT sẽ hoàn thiện cùng Firmware',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(wifiQrNotifierProvider);
    final notifier = ref.read(wifiQrNotifierProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Cấp phát Wi-Fi & QR Kit',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            Text(
              'Bước ${_stepIndex + 1}/3 · ESP32-P4/C6',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: LingoKitColors.pageGradient),
        child: Column(
          children: [
            _buildStepBar(),
            Expanded(
              child: switch (_stepIndex) {
                0 => KitScanStepView(
                    deviceIdCtrl: _deviceIdCtrl,
                    onCameraPending: _showFirmwarePending,
                    onProceedToWifi: () => setState(() => _stepIndex = 1),
                  ),
                1 => WifiQrFormStepView(
                    deviceId: _deviceIdCtrl.text.trim(),
                    state: state,
                    ssidCtrl: _ssidCtrl,
                    pwdCtrl: _pwdCtrl,
                    backendCtrl: _backendCtrl,
                    mqttCtrl: _mqttCtrl,
                    keyCtrl: _keyCtrl,
                    obscurePassword: _obscurePassword,
                    showAdvanced: _showAdvanced,
                    onTogglePassword: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                    onToggleAdvanced: () =>
                        setState(() => _showAdvanced = !_showAdvanced),
                    onScanWifiPending: _showFirmwarePending,
                    onUpdateFields: notifier.updateFields,
                    onGenerateQr: notifier.generateQr,
                    onGoToStatusStep: () => setState(() => _stepIndex = 2),
                  ),
                _ => ActivationStatusStepView(
                    deviceId: _deviceIdCtrl.text.trim(),
                    ssid: state.ssid.trim(),
                    hasQr: state.qrJson != null,
                    onCheckFirmwarePending: _showFirmwarePending,
                    onDone: () => Navigator.of(context).pop(),
                  ),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepBar() {
    const labels = <String>['1. Quét Kit', '2. Wi-Fi & QR', '3. Xác nhận'];
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: const BoxDecoration(
        color: LingoKitColors.surfaceLowest,
        border: Border(bottom: BorderSide(color: LingoKitColors.outlineVariant)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: InkWell(
                key: Key('provisioning_step_${i + 1}'),
                borderRadius: BorderRadius.circular(999),
                onTap: () => setState(() => _stepIndex = i),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  decoration: BoxDecoration(
                    color: _stepIndex == i
                        ? LingoKitColors.primary
                        : LingoKitColors.surfaceLow,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: _stepIndex == i
                          ? LingoKitColors.primary
                          : LingoKitColors.outlineVariant,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _stepIndex == i
                          ? Colors.white
                          : LingoKitColors.onSurfaceVariant,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
