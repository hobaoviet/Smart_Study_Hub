import 'package:flutter/material.dart';

import '../../../data/content/models/content_models.dart';
import '../../../theme/lingokit_theme.dart';

Future<void> showLessonCompleteSheet({
  required BuildContext context,
  required LessonDetail lesson,
  required String? nextLessonId,
  required VoidCallback onBackToList,
  required ValueChanged<String> onOpenNextLesson,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: LingoKitColors.surfaceLowest,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: LingoKitColors.outlineVariant,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: LingoKitColors.secondaryContainer,
                shape: BoxShape.circle,
                border: Border.all(
                  color: LingoKitColors.nodeEmerald,
                  width: 2,
                ),
              ),
              child: const Icon(
                Icons.emoji_events_rounded,
                size: 34,
                color: LingoKitColors.secondary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Hoàn thành bài học!',
              style: Theme.of(sheetContext).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              '${lesson.lessonId} · ${lesson.titleEn}',
              textAlign: TextAlign.center,
              style: Theme.of(sheetContext).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _StatPill(
                  label: 'Flashcard',
                  value: '${lesson.flashcards.length} thẻ',
                ),
                const SizedBox(width: 8),
                _StatPill(
                  label: 'Shadowing',
                  value: '${lesson.shadowing.length} câu',
                ),
                const SizedBox(width: 8),
                _StatPill(
                  label: 'Đoạn văn',
                  value: '${lesson.paragraph?.wordCount ?? 0} từ',
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Chế độ Offline · Tiến độ chưa đồng bộ server',
              style: Theme.of(sheetContext).textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const Key('lesson_complete_back_btn'),
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      onBackToList();
                    },
                    child: const Text('Về danh sách'),
                  ),
                ),
                if (nextLessonId != null) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('lesson_complete_next_btn'),
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        onOpenNextLesson(nextLessonId);
                      },
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: const Text('Bài tiếp theo'),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: LingoKitColors.mapSky,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: LingoKitColors.outlineVariant),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: LingoKitColors.primary,
              ),
            ),
            const SizedBox(height: 2),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
