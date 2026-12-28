import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/api_error.dart';
import '../../data/models/lesson_models.dart';
import '../../state/providers.dart';
import '../widgets/error_retry_view.dart';
import '../widgets/hub_status_bar.dart';
import 'lesson_detail_screen.dart';
import 'upload_pdf_screen.dart';
import 'wifi_qr_screen.dart';

class LessonsScreen extends ConsumerWidget {
  const LessonsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMock = ref.watch(isMockRepositoryProvider);
    final mockOffline = ref.watch(mockOfflineProvider);
    final lessonsAsync = ref.watch(lessonsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Study Hub'),
        actions: [
          if (isMock) _buildOfflineToggle(ref, mockOffline),
          IconButton(
            tooltip: 'Cấu hình Wi-Fi QR',
            icon: const Icon(Icons.qr_code_2_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const WifiQrScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          const HubStatusBar(),
          Expanded(
            child: lessonsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => ErrorRetryView(
                message: err is AppException
                    ? err.message
                    : 'Không thể tải danh sách bài học.',
                onRetry: () {
                  ref.invalidate(devicesProvider);
                  ref.invalidate(lessonsProvider);
                },
              ),
              data: (page) => _buildLessonList(context, ref, page),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const UploadPdfScreen()),
        ),
        icon: const Icon(Icons.upload_file_rounded),
        label: const Text('Tải PDF'),
      ),
    );
  }

  Widget _buildOfflineToggle(WidgetRef ref, bool mockOffline) {
    return Tooltip(
      message: 'Mock: Giả lập mất mạng',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            mockOffline ? Icons.wifi_off_rounded : Icons.wifi_rounded,
            size: 18,
          ),
          Switch(
            key: const Key('mock_offline_switch'),
            value: mockOffline,
            onChanged: (value) {
              ref.read(mockOfflineProvider.notifier).state = value;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLessonList(
    BuildContext context,
    WidgetRef ref,
    LessonPage page,
  ) {
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(devicesProvider);
        ref.invalidate(lessonsProvider);
      },
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
        itemCount: page.items.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Tổng: ${page.total} bài học',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            );
          }
          return _LessonTile(lesson: page.items[index - 1]);
        },
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  const _LessonTile({required this.lesson});

  final LessonSummary lesson;

  @override
  Widget build(BuildContext context) {
    final sizeMb = (lesson.packageSizeBytes / (1024 * 1024)).toStringAsFixed(1);
    final duration = _formatDuration(lesson.durationMs);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(child: Icon(_modeIcon(lesson.mediaMode))),
        title: Text(
          lesson.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text('${lesson.mediaMode.label} • $duration • $sizeMb MB'),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => LessonDetailScreen(lessonId: lesson.lessonId),
          ),
        ),
      ),
    );
  }

  IconData _modeIcon(MediaMode mode) => switch (mode) {
        MediaMode.audioOnly => Icons.headphones_rounded,
        MediaMode.mjpegVideo => Icons.ondemand_video_rounded,
        MediaMode.lipsyncVideo => Icons.record_voice_over_rounded,
      };

  String _formatDuration(int ms) {
    final totalSeconds = ms ~/ 1000;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
