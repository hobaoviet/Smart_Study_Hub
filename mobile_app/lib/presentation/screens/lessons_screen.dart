import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/content/models/content_models.dart';
import '../../state/content_providers.dart';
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
    final selectedChapter = ref.watch(selectedChapterProvider);
    final manifestAsync = ref.watch(contentManifestProvider);
    final lessonsAsync = ref.watch(chapterLessonsProvider(selectedChapter));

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
          manifestAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (manifest) => _ChapterSelectorBar(
              manifest: manifest,
              selectedChapter: selectedChapter,
              onChanged: (ch) =>
                  ref.read(selectedChapterProvider.notifier).state = ch,
            ),
          ),
          Expanded(
            child: lessonsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => ErrorRetryView(
                message: 'Không thể tải danh sách bài học Chương $selectedChapter.',
                onRetry: () {
                  ref.invalidate(contentManifestProvider);
                  ref.invalidate(chapterLessonsProvider(selectedChapter));
                },
              ),
              data: (lessons) => _buildGroupedList(
                context,
                ref,
                selectedChapter,
                lessons,
              ),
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
      message: 'Mock: Giả lập mất mạng Hub',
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

  Widget _buildGroupedList(
    BuildContext context,
    WidgetRef ref,
    int chapter,
    List<LessonSummary> lessons,
  ) {
    if (lessons.isEmpty) {
      return Center(child: Text('Chưa có bài học cho Chương $chapter.'));
    }
    final groups = _groupBySubtopic(lessons);
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(devicesProvider);
        ref.invalidate(contentManifestProvider);
        ref.invalidate(chapterLessonsProvider(chapter));
      },
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
        itemCount: groups.length,
        itemBuilder: (context, index) => _SubtopicSection(group: groups[index]),
      ),
    );
  }

  List<_SubtopicGroup> _groupBySubtopic(List<LessonSummary> lessons) {
    final map = <int, List<LessonSummary>>{};
    for (final lesson in lessons) {
      map.putIfAbsent(lesson.subtopic.no, () => <LessonSummary>[]).add(lesson);
    }
    final sortedNos = map.keys.toList()..sort();
    return [
      for (final no in sortedNos)
        _SubtopicGroup(subtopic: map[no]!.first.subtopic, lessons: map[no]!),
    ];
  }
}

class _ChapterSelectorBar extends StatelessWidget {
  const _ChapterSelectorBar({
    required this.manifest,
    required this.selectedChapter,
    required this.onChanged,
  });

  final ContentManifest manifest;
  final int selectedChapter;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final chapters = manifest.chaptersExported.isEmpty
        ? const <int>[1, 2]
        : manifest.chaptersExported;
    final active = chapters.contains(selectedChapter)
        ? selectedChapter
        : chapters.first;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: SegmentedButton<int>(
              key: const Key('chapter_segmented_button'),
              segments: [
                for (final ch in chapters)
                  ButtonSegment<int>(
                    value: ch,
                    label: Text('Chương $ch'),
                  ),
              ],
              selected: {active},
              onSelectionChanged: (sel) => onChanged(sel.first),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${manifest.totals.lessons} bài',
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ],
      ),
    );
  }
}

class _SubtopicGroup {
  const _SubtopicGroup({required this.subtopic, required this.lessons});

  final Subtopic subtopic;
  final List<LessonSummary> lessons;
}

class _SubtopicSection extends StatelessWidget {
  const _SubtopicSection({required this.group});

  final _SubtopicGroup group;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Chủ đề ${group.subtopic.no}: ${group.subtopic.en}',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
              Text(
                group.subtopic.vi,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        for (final lesson in group.lessons) _LessonTile(lesson: lesson),
      ],
    );
  }
}

class _LessonTile extends StatelessWidget {
  const _LessonTile({required this.lesson});

  final LessonSummary lesson;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          child: Text('${lesson.lessonNo}'),
        ),
        title: Text(
          lesson.titleEn,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(lesson.titleVi),
            const SizedBox(height: 2),
            Text(
              '${lesson.lessonId} • ${lesson.counts.flashcards} thẻ • '
              '${lesson.counts.shadowing} câu • ${lesson.counts.paragraphs} đoạn',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => LessonDetailScreen(lessonId: lesson.lessonId),
          ),
        ),
      ),
    );
  }
}
