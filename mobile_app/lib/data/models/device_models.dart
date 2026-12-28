class HubDevice {
  const HubDevice({
    required this.deviceId,
    required this.online,
    required this.fw,
    required this.sdFreeMb,
    required this.lastSeen,
  });

  final String deviceId;
  final bool online;
  final String fw;
  final int sdFreeMb;
  final DateTime lastSeen;

  factory HubDevice.fromJson(Map<String, dynamic> json) {
    return HubDevice(
      deviceId: json['device_id'] as String,
      online: json['online'] as bool,
      fw: json['fw'] as String,
      sdFreeMb: (json['sd_free_mb'] as num).toInt(),
      lastSeen: DateTime.parse(json['last_seen'] as String).toUtc(),
    );
  }

  Map<String, dynamic> toJson() => {
        'device_id': deviceId,
        'online': online,
        'fw': fw,
        'sd_free_mb': sdFreeMb,
        'last_seen': lastSeen.toUtc().toIso8601String(),
      };
}

class DeviceListResponse {
  const DeviceListResponse({required this.items, required this.total});

  final List<HubDevice> items;
  final int total;

  factory DeviceListResponse.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>;
    return DeviceListResponse(
      items: rawItems
          .map((e) => HubDevice.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      total: (json['total'] as num).toInt(),
    );
  }
}
