import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/api_error.dart';
import '../../data/models/lesson_models.dart';
import '../../state/providers.dart';
import '../widgets/error_retry_view.dart';

class LessonDetailScreen extends ConsumerWidget {
  const LessonDetailScreen({super.key, required this.lessonId});

  final String lessonId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(lessonDetailProvider(lessonId));
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(detailAsync.valueOrNull?.title ?? 'Chi tiết bài học'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Bước 1: Từ vựng'),
              Tab(text: 'Bước 2: Hội thoại'),
              Tab(text: 'Bước 3: Luyện tập'),
            ],
          ),
        ),
        body: detailAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => ErrorRetryView(
            message: err is AppException
                ? err.message
                : 'Không thể tải nội dung bài học.',
            onRetry: () => ref.invalidate(lessonDetailProvider(lessonId)),
          ),
          data: (detail) => TabBarView(
            children: [
              _VocabTab(items: detail.step1Vocab),
              _DialogueTab(segments: detail.step2Dialogue),
              _PracticeTab(items: detail.step3Practice),
            ],
          ),
        ),
      ),
    );
  }
}

class _VocabTab extends StatelessWidget {
  const _VocabTab({required this.items});

  final List<VocabItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Center(child: Text('Chưa có từ vựng cho bài học này.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item.word}  ${item.ipa}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 6),
                Text(item.meaning),
                const SizedBox(height: 6),
                Text(
                  '"${item.example}"',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontStyle: FontStyle.italic,
                      ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DialogueTab extends StatelessWidget {
  const _DialogueTab({required this.segments});

  final List<DialogueSegment> segments;

  @override
  Widget build(BuildContext context) {
    if (segments.isEmpty) {
      return const Center(child: Text('Chưa có hội thoại cho bài học này.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: segments.length,
      itemBuilder: (context, index) {
        final seg = segments[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: CircleAvatar(child: Text('${seg.segId}')),
            title: Text(
              seg.speaker,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(seg.text),
            ),
            trailing: Text(
              '${_fmt(seg.startMs)}–${_fmt(seg.endMs)}',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
        );
      },
    );
  }

  String _fmt(int ms) {
    final s = ms ~/ 1000;
    final m = (s ~/ 60).toString().padLeft(2, '0');
    final sec = (s % 60).toString().padLeft(2, '0');
    return '$m:$sec';
  }
}

class _PracticeTab extends StatelessWidget {
  const _PracticeTab({required this.items});

  final List<PracticeItem> items;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final item in items)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: const Icon(Icons.assignment_outlined),
              title: Text(item.prompt),
              subtitle: Text(
                'Câu mục tiêu: ${item.targetSegIds.map((id) => "#$id").join(", ")}',
              ),
            ),
          ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Điều khiển Shadowing sẽ được hoàn thiện trong Task APP-02.',
                ),
              ),
            );
          },
          icon: const Icon(Icons.mic_rounded),
          label: const Text('Luyện Shadowing (APP-02)'),
        ),
      ],
    );
  }
}
