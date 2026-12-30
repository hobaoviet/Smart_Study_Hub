import 'package:flutter/material.dart';

import '../../../data/content/models/content_models.dart';
import '../../../theme/lingokit_theme.dart';

class SubtopicGroup {
  const SubtopicGroup({required this.subtopic, required this.lessons});

  final Subtopic subtopic;
  final List<LessonSummary> lessons;
}

class SubtopicSection extends StatelessWidget {
  const SubtopicSection({
    super.key,
    required this.group,
    required this.onTapLesson,
  });

  final SubtopicGroup group;
  final ValueChanged<String> onTapLesson;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: LingoKitColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Chủ đề ${group.subtopic.no}',
                  style: const TextStyle(
                    color: LingoKitColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  group.subtopic.en,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${group.lessons.length} bài',
                style: theme.textTheme.labelSmall,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 3, bottom: 8),
            child: Text(group.subtopic.vi, style: theme.textTheme.bodySmall),
          ),
          for (final lesson in group.lessons)
            _LessonCard(
              lesson: lesson,
              onTap: () => onTapLesson(lesson.lessonId),
            ),
        ],
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({required this.lesson, required this.onTap});

  final LessonSummary lesson;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final numLabel = lesson.lessonNo.toString().padLeft(2, '0');
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: LingoKitColors.mapSky,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: LingoKitColors.outlineVariant),
                ),
                alignment: Alignment.center,
                child: Text(
                  numLabel,
                  style: const TextStyle(
                    color: LingoKitColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(lesson.titleEn, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text(lesson.titleVi, style: theme.textTheme.bodySmall),
                    const SizedBox(height: 4),
                    Text(
                      '${lesson.lessonId} • ${lesson.counts.flashcards} thẻ • '
                      '${lesson.counts.shadowing} câu • ${lesson.counts.paragraphs} đoạn',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: LingoKitColors.secondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                color: LingoKitColors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
