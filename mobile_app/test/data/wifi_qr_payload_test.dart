import 'package:flutter_test/flutter_test.dart';
import 'package:smart_study_hub/data/models/wifi_qr_payload.dart';

void main() {
  test('round-trips ARCH-01 sample QR payload JSON', () {
    const raw =
        '{"v":1,"s":"HomeWiFi","p":"Secret123","b":"192.168.1.10:8000","m":"192.168.1.10:1883","k":"ssh_dev_key"}';
    final payload = WifiQrPayload.fromJsonString(raw);
    expect(payload.validate(), isNull);
    expect(payload.utf8ByteLength, lessThan(200));
    expect(payload.toJsonString(), raw);
  });

  test('allows open Wi-Fi with empty password', () {
    const payload = WifiQrPayload(
      ssid: 'CampusOpen',
      password: '',
      backendHostPort: '10.0.0.2:8000',
      mqttHostPort: '10.0.0.2:1883',
      apiKey: 'dev_key_1',
    );
    expect(payload.validate(), isNull);
  });

  test('rejects Vietnamese UTF-8 SSID exceeding 32 bytes', () {
    // Each "ắ" is 3 UTF-8 bytes; 12 chars = 36 bytes even though length == 12.
    final payload = WifiQrPayload(
      ssid: 'ắ' * 12,
      password: '',
      backendHostPort: '192.168.1.10:8000',
      mqttHostPort: '192.168.1.10:1883',
      apiKey: 'key1',
    );
    expect(payload.ssid.length, 12);
    expect(payload.validate(), contains('32 byte UTF-8'));
  });

  test('rejects invalid host:port and out-of-range port', () {
    const badHost = WifiQrPayload(
      ssid: 'Home',
      password: '123',
      backendHostPort: 'http://192.168.1.10:8000',
      mqttHostPort: '192.168.1.10:1883',
      apiKey: 'key1',
    );
    const badPort = WifiQrPayload(
      ssid: 'Home',
      password: '123',
      backendHostPort: '192.168.1.10:8000',
      mqttHostPort: '192.168.1.10:70000',
      apiKey: 'key1',
    );
    expect(badHost.validate(), isNotNull);
    expect(badPort.validate(), isNotNull);
  });

  test('rejects total JSON payload >= 200 UTF-8 bytes', () {
    final payload = WifiQrPayload(
      ssid: 'A' * 32,
      password: 'B' * 64,
      backendHostPort: 'very-long-backend-hostname.local.domain:8000',
      mqttHostPort: 'very-long-mqtt-broker.local.domain:1883',
      apiKey: 'K' * 32,
    );
    expect(payload.utf8ByteLength, greaterThanOrEqualTo(200));
    expect(payload.validate(), contains('< 200 byte'));
  });
}
