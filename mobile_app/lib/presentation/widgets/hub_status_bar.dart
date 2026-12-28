import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/device_models.dart';
import '../../state/providers.dart';

class HubStatusBar extends ConsumerWidget {
  const HubStatusBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final devicesAsync = ref.watch(devicesProvider);
    final activeDevice = ref.watch(activeDeviceProvider);
    final colors = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: devicesAsync.when(
        loading: () => const ListTile(
          leading: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          title: Text('Đang tìm Smart Study Hub...'),
        ),
        error: (_, __) => ListTile(
          leading: Icon(Icons.router_outlined, color: colors.error),
          title: const Text('Hub không khả dụng'),
          subtitle: const Text('Chạm để thử tải lại danh sách Hub'),
          onTap: () => ref.invalidate(devicesProvider),
        ),
        data: (devices) => _buildLoadedTile(context, ref, devices, activeDevice),
      ),
    );
  }

  Widget _buildLoadedTile(
    BuildContext context,
    WidgetRef ref,
    List<HubDevice> devices,
    HubDevice? active,
  ) {
    if (devices.isEmpty || active == null) {
      return const ListTile(
        leading: Icon(Icons.devices_other_rounded),
        title: Text('Chưa có Hub nào được đăng ký'),
        subtitle: Text('Quét QR Wi-Fi để kết nối Hub mới'),
      );
    }
    final statusColor = active.online ? Colors.green.shade600 : Colors.grey;
    final sdGb = (active.sdFreeMb / 1024).toStringAsFixed(1);
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: statusColor.withValues(alpha: 0.15),
        child: Icon(Icons.memory_rounded, color: statusColor),
      ),
      title: Row(
        children: [
          Text(
            active.deviceId,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              active.online ? 'Online' : 'Offline',
              style: TextStyle(
                color: statusColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      subtitle: Text('FW ${active.fw} • SD trống $sdGb GB'),
      trailing: const Icon(Icons.expand_more_rounded),
      onTap: () => _showHubPicker(context, ref, devices, active.deviceId),
    );
  }

  Future<void> _showHubPicker(
    BuildContext context,
    WidgetRef ref,
    List<HubDevice> devices,
    String currentId,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Chọn Smart Study Hub',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const Divider(height: 1),
            for (final device in devices)
              ListTile(
                leading: Icon(
                  device.online ? Icons.cloud_done_rounded : Icons.cloud_off,
                  color: device.online ? Colors.green.shade600 : Colors.grey,
                ),
                title: Text(device.deviceId),
                subtitle: Text(
                  '${device.online ? "Online" : "Offline"} • FW ${device.fw} • ${device.sdFreeMb} MB trống',
                ),
                trailing: device.deviceId == currentId
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () {
                  ref.read(selectedDeviceIdProvider.notifier).state =
                      device.deviceId;
                  Navigator.of(sheetContext).pop();
                },
              ),
          ],
        ),
      ),
    );
  }
}
