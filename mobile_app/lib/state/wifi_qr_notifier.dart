import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/wifi_qr_payload.dart';

class WifiQrState {
  const WifiQrState({
    this.ssid = '',
    this.password = '',
    this.backendHostPort = '192.168.1.10:8000',
    this.mqttHostPort = '192.168.1.10:1883',
    this.apiKey = 'ssh_dev_key',
    this.qrJson,
    this.errorMessage,
    this.byteLength = 0,
  });

  final String ssid;
  final String password;
  final String backendHostPort;
  final String mqttHostPort;
  final String apiKey;
  final String? qrJson;
  final String? errorMessage;
  final int byteLength;

  WifiQrPayload toPayload() => WifiQrPayload(
        ssid: ssid.trim(),
        password: password,
        backendHostPort: backendHostPort.trim(),
        mqttHostPort: mqttHostPort.trim(),
        apiKey: apiKey.trim(),
      );

  WifiQrState copyWith({
    String? ssid,
    String? password,
    String? backendHostPort,
    String? mqttHostPort,
    String? apiKey,
    String? qrJson,
    bool clearQr = false,
    String? errorMessage,
    bool clearError = false,
    int? byteLength,
  }) {
    return WifiQrState(
      ssid: ssid ?? this.ssid,
      password: password ?? this.password,
      backendHostPort: backendHostPort ?? this.backendHostPort,
      mqttHostPort: mqttHostPort ?? this.mqttHostPort,
      apiKey: apiKey ?? this.apiKey,
      qrJson: clearQr ? null : (qrJson ?? this.qrJson),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      byteLength: byteLength ?? this.byteLength,
    );
  }
}

class WifiQrNotifier extends AutoDisposeNotifier<WifiQrState> {
  @override
  WifiQrState build() {
    const initial = WifiQrState();
    return initial.copyWith(byteLength: initial.toPayload().utf8ByteLength);
  }

  void updateFields({
    String? ssid,
    String? password,
    String? backendHostPort,
    String? mqttHostPort,
    String? apiKey,
  }) {
    final next = state.copyWith(
      ssid: ssid,
      password: password,
      backendHostPort: backendHostPort,
      mqttHostPort: mqttHostPort,
      apiKey: apiKey,
      clearQr: true,
      clearError: true,
    );
    state = next.copyWith(byteLength: next.toPayload().utf8ByteLength);
  }

  void generateQr() {
    final payload = state.toPayload();
    final error = payload.validate();
    final bytes = payload.utf8ByteLength;
    if (error != null) {
      state = state.copyWith(
        clearQr: true,
        errorMessage: error,
        byteLength: bytes,
      );
      return;
    }
    state = state.copyWith(
      qrJson: payload.toJsonString(),
      clearError: true,
      byteLength: bytes,
    );
  }
}

final wifiQrNotifierProvider =
    AutoDisposeNotifierProvider<WifiQrNotifier, WifiQrState>(
  WifiQrNotifier.new,
);
