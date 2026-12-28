import 'dart:convert';

class WifiQrPayload {
  const WifiQrPayload({
    this.v = 1,
    required this.ssid,
    required this.password,
    required this.backendHostPort,
    required this.mqttHostPort,
    required this.apiKey,
  });

  static const int schemaVersion = 1;
  static const int maxSsidBytes = 32;
  static const int maxPasswordBytes = 64;
  static const int maxKeyLength = 32;
  static const int maxPayloadBytes = 200;

  static final RegExp _apiKeyPattern = RegExp(r'^[\x21-\x7E]{1,32}$');
  static final RegExp _hostPortPattern = RegExp(r'^([A-Za-z0-9.-]+):(\d{1,5})$');

  final int v;
  final String ssid;
  final String password;
  final String backendHostPort;
  final String mqttHostPort;
  final String apiKey;

  Map<String, dynamic> toJson() => {
        'v': v,
        's': ssid,
        'p': password,
        'b': backendHostPort,
        'm': mqttHostPort,
        'k': apiKey,
      };

  String toJsonString() => jsonEncode(toJson());

  int get utf8ByteLength => utf8.encode(toJsonString()).length;

  factory WifiQrPayload.fromJsonString(String raw) {
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final version = (decoded['v'] as num).toInt();
    if (version != schemaVersion) {
      throw FormatException('Unsupported QR schema version: $version');
    }
    return WifiQrPayload(
      v: version,
      ssid: decoded['s'] as String,
      password: decoded['p'] as String,
      backendHostPort: decoded['b'] as String,
      mqttHostPort: decoded['m'] as String,
      apiKey: decoded['k'] as String,
    );
  }

  String? validate() {
    if (v != schemaVersion) return 'Phiên bản QR không hợp lệ.';
    final ssidLen = utf8.encode(ssid).length;
    if (ssidLen == 0 || ssidLen > maxSsidBytes) {
      return 'SSID phải từ 1 đến $maxSsidBytes byte UTF-8 (hiện tại: $ssidLen).';
    }
    final pwdLen = utf8.encode(password).length;
    if (pwdLen > maxPasswordBytes) {
      return 'Mật khẩu tối đa $maxPasswordBytes byte UTF-8 (hiện tại: $pwdLen).';
    }
    if (!_isValidHostPort(backendHostPort)) {
      return 'Backend phải đúng định dạng host:port (cổng 1..65535).';
    }
    if (!_isValidHostPort(mqttHostPort)) {
      return 'EMQX Broker phải đúng định dạng host:port (cổng 1..65535).';
    }
    if (!_apiKeyPattern.hasMatch(apiKey)) {
      return 'API/MQTT Key gồm 1..$maxKeyLength ký tự ASCII không dấu cách.';
    }
    final totalBytes = utf8ByteLength;
    if (totalBytes >= maxPayloadBytes) {
      return 'Tổng payload QR phải < $maxPayloadBytes byte (hiện tại: $totalBytes).';
    }
    return null;
  }

  static bool _isValidHostPort(String value) {
    final match = _hostPortPattern.firstMatch(value);
    if (match == null) return false;
    final host = match.group(1)!;
    final port = int.tryParse(match.group(2)!);
    if (host.startsWith('.') || host.endsWith('.')) return false;
    return port != null && port >= 1 && port <= 65535;
  }
}
