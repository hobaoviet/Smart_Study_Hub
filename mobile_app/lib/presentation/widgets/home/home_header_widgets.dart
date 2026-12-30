import 'package:flutter/material.dart';

import '../../../data/content/models/content_models.dart';
import '../../../theme/lingokit_theme.dart';

class HomeHeroBanner extends StatelessWidget {
  const HomeHeroBanner({
    super.key,
    required this.selectedChapter,
    required this.chapterLessonCount,
    required this.totalLessons,
    required this.firstLesson,
    required this.onStartLesson,
  });

  final int selectedChapter;
  final int chapterLessonCount;
  final int totalLessons;
  final LessonSummary? firstLesson;
  final VoidCallback? onStartLesson;

  @override
  Widget build(BuildContext context) {
    final chapterName = switch (selectedChapter) {
      1 => 'Greetings & Introduction',
      2 => 'Numbers, Time & Dates',
      _ => 'Chương $selectedChapter',
    };
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LingoKitColors.heroGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F004AC6),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.offline_pin_rounded,
                      size: 14,
                      color: LingoKitColors.secondaryContainer,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Offline Ch01–Ch02',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$totalLessons bài sẵn có',
                style: const TextStyle(
                  color: LingoKitColors.onPrimaryContainer,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Chương $selectedChapter · $chapterName',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$chapterLessonCount bài học • 6 chủ đề con • Chưa lưu tiến độ',
            style: const TextStyle(
              color: LingoKitColors.onPrimaryContainer,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: 0,
              minHeight: 7,
              backgroundColor: Colors.white.withValues(alpha: 0.24),
              valueColor: const AlwaysStoppedAnimation<Color>(
                LingoKitColors.secondaryContainer,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  firstLesson != null
                      ? 'Gợi ý: ${firstLesson!.titleEn}'
                      : 'Chọn bài học bên dưới',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: LingoKitColors.onPrimaryContainer,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                key: const Key('hero_start_lesson_btn'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: LingoKitColors.primary,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: onStartLesson,
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: const Text(
                  'Học ngay',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ChapterPillBar extends StatelessWidget {
  const ChapterPillBar({
    super.key,
    required this.chapters,
    required this.selectedChapter,
    required this.onSelect,
  });

  final List<int> chapters;
  final int selectedChapter;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final items = chapters.isEmpty ? const <int>[1, 2] : chapters;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: _ChapterPill(
                chapter: items[i],
                selected: items[i] == selectedChapter,
                onTap: () => onSelect(items[i]),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChapterPill extends StatelessWidget {
  const _ChapterPill({
    required this.chapter,
    required this.selected,
    required this.onTap,
  });

  final int chapter;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: Key('chapter_pill_$chapter'),
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color:
              selected ? LingoKitColors.primary : LingoKitColors.surfaceLowest,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? LingoKitColors.primary
                : LingoKitColors.outlineVariant,
          ),
        ),
        child: Center(
          child: Text(
            'Chương $chapter',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color:
                  selected ? Colors.white : LingoKitColors.onSurfaceVariant,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class LingoKitBottomBar extends StatelessWidget {
  const LingoKitBottomBar({
    super.key,
    required this.onOpenLessonCreator,
    required this.onOpenRag,
    required this.onPendingFeature,
  });

  final VoidCallback onOpenLessonCreator, onOpenRag, onPendingFeature;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: LingoKitColors.surfaceLowest,
        border: Border(top: BorderSide(color: LingoKitColors.outlineVariant)),
      ),
      child: NavigationBar(
        height: 64,
        backgroundColor: LingoKitColors.surfaceLowest,
        indicatorColor: LingoKitColors.surfaceVariant,
        selectedIndex: 0,
        onDestinationSelected: (idx) {
          if (idx == 1) {
            onOpenLessonCreator();
          } else if (idx == 2) {
            onOpenRag();
          } else if (idx == 3) {
            onPendingFeature();
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon:
                Icon(Icons.home_rounded, color: LingoKitColors.primary),
            label: 'Trang chủ',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            label: 'Tạo bài học',
          ),
          NavigationDestination(
            icon: Icon(Icons.manage_search_rounded),
            label: 'RAG',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            label: 'Hồ sơ',
          ),
        ],
      ),
    );
  }
}
