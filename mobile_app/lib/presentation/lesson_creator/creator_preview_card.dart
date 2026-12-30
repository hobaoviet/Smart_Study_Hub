import 'package:flutter/material.dart';

import '../../theme/lingokit_theme.dart';

class LessonBlueprintPreviewCard extends StatelessWidget {
  const LessonBlueprintPreviewCard({
    super.key,
    required this.topic,
    required this.level,
    required this.contentTypeLabel,
    required this.vocabCount,
    required this.dialogueCount,
    required this.voiceLabel,
    required this.speed,
    required this.hubFormatLabel,
    required this.vietnameseSeeds,
    required this.customSentences,
    required this.onAddCustomSentence,
  });

  final String topic;
  final String level;
  final String contentTypeLabel;
  final int vocabCount;
  final int dialogueCount;
  final String voiceLabel;
  final double speed;
  final String hubFormatLabel;
  final List<String> vietnameseSeeds;
  final List<String> customSentences;
  final VoidCallback onAddCustomSentence;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Xem trước cấu trúc bài sắp tạo',
                  style: theme.textTheme.titleSmall,
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: LingoKitColors.goldSurface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: LingoKitColors.goldBorder),
                  ),
                  child: const Text(
                    'Chờ Backend AI',
                    style: TextStyle(
                      color: LingoKitColors.onTertiaryContainer,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: LingoKitColors.mapSky,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: LingoKitColors.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    topic.isEmpty ? 'Chưa nhập tên chủ đề' : topic,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: LingoKitColors.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Trình độ $level • $contentTypeLabel • Hub: $hubFormatLabel',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Giọng: $voiceLabel • Tốc độ chuẩn: ${speed}x',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _BlueprintBox(label: 'Từ vựng', value: '$vocabCount thẻ'),
                const SizedBox(width: 8),
                _BlueprintBox(label: 'Hội thoại', value: '$dialogueCount câu'),
                const SizedBox(width: 8),
                const _BlueprintBox(label: 'Đoạn văn', value: '1 đoạn'),
              ],
            ),
            if (vietnameseSeeds.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Ý tiếng Việt đầu vào (${vietnameseSeeds.length}):',
                style: theme.textTheme.labelSmall,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final item in vietnameseSeeds.take(8))
                    Chip(
                      label: Text(item, style: const TextStyle(fontSize: 12)),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ],
            if (customSentences.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'Câu ngắn tự thêm (${customSentences.length} · chờ dịch AI):',
                style: theme.textTheme.labelSmall,
              ),
              const SizedBox(height: 6),
              for (final s in customSentences)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: LingoKitColors.surfaceLow,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(s, style: theme.textTheme.bodySmall),
                ),
            ],
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const Key('creator_add_custom_sentence_btn'),
                onPressed: onAddCustomSentence,
                icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                label: const Text('Thêm câu ngắn của bạn'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BlueprintBox extends StatelessWidget {
  const _BlueprintBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: LingoKitColors.surfaceLow,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: LingoKitColors.primary,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
