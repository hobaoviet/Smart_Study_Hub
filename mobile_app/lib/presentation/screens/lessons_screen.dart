import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/content/models/content_models.dart';
import '../../state/content_providers.dart';
import '../../state/providers.dart';
import '../../theme/lingokit_theme.dart';
import '../lesson_creator/lesson_creator_screen.dart';
import '../widgets/error_retry_view.dart';
import '../widgets/home/home_header_widgets.dart';
import '../widgets/home/subtopic_section.dart';
import '../widgets/hub_status_bar.dart';
import 'lesson_detail_screen.dart';
import 'upload_pdf_screen.dart';
import 'wifi_qr_screen.dart';

class LessonsScreen extends ConsumerStatefulWidget {
  const LessonsScreen({super.key});

  @override
  ConsumerState<LessonsScreen> createState() => _LessonsScreenState();
}

class _LessonsScreenState extends ConsumerState<LessonsScreen> {
  int? _selectedSubtopicNo;

  void _showPendingSnack(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Tính năng đang hoàn thiện ở đợt tiếp theo'),
        ),
      );
  }

  void _openLesson(BuildContext context, String lessonId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LessonDetailScreen(lessonId: lessonId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMock = ref.watch(isMockRepositoryProvider);
    final mockOffline = ref.watch(mockOfflineProvider);
    final selectedChapter = ref.watch(selectedChapterProvider);
    final manifestAsync = ref.watch(contentManifestProvider);
    final lessonsAsync = ref.watch(chapterLessonsProvider(selectedChapter));

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'LingoKit',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
            Text(
              'Smart Study Hub · Offline',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: LingoKitColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          if (isMock) _buildOfflineToggle(mockOffline),
          IconButton(
            tooltip: 'Cấu hình Wi-Fi QR',
            icon: const Icon(Icons.qr_code_scanner_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const WifiQrScreen()),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: LingoKitColors.pageGradient),
        child: Column(
          children: [
            const HubStatusBar(),
            Expanded(
              child: lessonsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => ErrorRetryView(
                  message:
                      'Không thể tải danh sách bài học Chương $selectedChapter.',
                  onRetry: () {
                    ref.invalidate(contentManifestProvider);
                    ref.invalidate(chapterLessonsProvider(selectedChapter));
                  },
                ),
                data: (lessons) => _buildBody(
                  context,
                  manifestAsync.valueOrNull,
                  selectedChapter,
                  lessons,
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: LingoKitBottomBar(
        onOpenLessonCreator: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const LessonCreatorScreen()),
        ),
        onOpenRag: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const UploadPdfScreen()),
        ),
        onPendingFeature: () => _showPendingSnack(context),
      ),
    );
  }

  Widget _buildOfflineToggle(bool mockOffline) {
    return Tooltip(
      message: 'Mock: Giả lập mất mạng Hub',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            mockOffline ? Icons.wifi_off_rounded : Icons.wifi_rounded,
            size: 18,
            color: mockOffline
                ? LingoKitColors.error
                : LingoKitColors.secondary,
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

  Widget _buildBody(
    BuildContext context,
    ContentManifest? manifest,
    int chapter,
    List<LessonSummary> lessons,
  ) {
    final allGroups = _groupBySubtopic(lessons);
    final visibleGroups = _selectedSubtopicNo == null
        ? allGroups
        : allGroups.where((g) => g.subtopic.no == _selectedSubtopicNo).toList();
    final firstLesson = lessons.isEmpty ? null : lessons.first;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(devicesProvider);
        ref.invalidate(contentManifestProvider);
        ref.invalidate(chapterLessonsProvider(chapter));
      },
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          HomeHeroBanner(
            selectedChapter: chapter,
            chapterLessonCount: lessons.length,
            totalLessons: manifest?.totals.lessons ?? lessons.length,
            firstLesson: firstLesson,
            onStartLesson: firstLesson == null
                ? null
                : () => _openLesson(context, firstLesson.lessonId),
          ),
          ChapterPillBar(
            chapters: manifest?.chaptersExported ?? const <int>[1, 2],
            selectedChapter: chapter,
            onSelect: (ch) {
              setState(() => _selectedSubtopicNo = null);
              ref.read(selectedChapterProvider.notifier).state = ch;
            },
          ),
          if (allGroups.isNotEmpty) _buildSubtopicFilterRow(allGroups),
          if (visibleGroups.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text('Chưa có bài học cho Chương $chapter.'),
              ),
            )
          else
            for (final group in visibleGroups)
              SubtopicSection(
                group: group,
                onTapLesson: (id) => _openLesson(context, id),
              ),
        ],
      ),
    );
  }

  Widget _buildSubtopicFilterRow(List<SubtopicGroup> groups) {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          ChoiceChip(
            label: const Text('Tất cả (6)'),
            selected: _selectedSubtopicNo == null,
            onSelected: (_) => setState(() => _selectedSubtopicNo = null),
            visualDensity: VisualDensity.compact,
          ),
          for (final g in groups) ...[
            const SizedBox(width: 6),
            ChoiceChip(
              key: Key('subtopic_filter_${g.subtopic.no}'),
              label: Text('CĐ ${g.subtopic.no}'),
              selected: _selectedSubtopicNo == g.subtopic.no,
              onSelected: (_) =>
                  setState(() => _selectedSubtopicNo = g.subtopic.no),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ],
      ),
    );
  }

  List<SubtopicGroup> _groupBySubtopic(List<LessonSummary> lessons) {
    final map = <int, List<LessonSummary>>{};
    for (final lesson in lessons) {
      map.putIfAbsent(lesson.subtopic.no, () => <LessonSummary>[]).add(lesson);
    }
    final keys = map.keys.toList()..sort();
    return [
      for (final no in keys)
        SubtopicGroup(subtopic: map[no]!.first.subtopic, lessons: map[no]!),
    ];
  }
}
