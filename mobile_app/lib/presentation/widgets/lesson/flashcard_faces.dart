import 'package:flutter/material.dart';

import '../../../data/content/models/content_models.dart';
import '../../../theme/lingokit_theme.dart';

class FlashcardFrontFace extends StatelessWidget {
  const FlashcardFrontFace({
    super.key,
    required this.card,
    required this.playingWord,
    required this.wordDurationLabel,
    required this.onToggleWordAudio,
  });

  final FlashcardItem card;
  final bool playingWord;
  final String wordDurationLabel;
  final VoidCallback onToggleWordAudio;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: LingoKitColors.mapSky,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: LingoKitColors.outlineVariant),
            ),
            child: Text(
              card.pos,
              style: theme.textTheme.labelSmall?.copyWith(
                color: LingoKitColors.onSurfaceVariant,
              ),
            ),
          ),
        ),
        const Spacer(),
        Text(
          card.wordEn,
          textAlign: TextAlign.center,
          style: theme.textTheme.displaySmall,
        ),
        const SizedBox(height: 8),
        Text(
          card.ipa,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            color: LingoKitColors.primary,
          ),
        ),
        const SizedBox(height: 22),
        FilledButton.tonalIcon(
          key: const Key('flashcard_front_word_audio'),
          style: FilledButton.styleFrom(
            backgroundColor: playingWord
                ? LingoKitColors.primary
                : LingoKitColors.surfaceVariant,
            foregroundColor:
                playingWord ? Colors.white : LingoKitColors.primary,
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
          onPressed: onToggleWordAudio,
          icon: Icon(
            playingWord ? Icons.stop_rounded : Icons.volume_up_rounded,
            size: 20,
          ),
          label: Text(
            playingWord ? 'Đang phát...' : 'Nghe từ$wordDurationLabel',
          ),
        ),
        const Spacer(),
        const Divider(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.autorenew_rounded,
              size: 16,
              color: LingoKitColors.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                'Chạm để lật xem nghĩa',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class FlashcardBackFace extends StatelessWidget {
  const FlashcardBackFace({
    super.key,
    required this.card,
    required this.playingWord,
    required this.playingExample,
    required this.wordDurationLabel,
    required this.exampleDurationLabel,
    required this.onToggleWordAudio,
    required this.onToggleExampleAudio,
  });

  final FlashcardItem card;
  final bool playingWord;
  final bool playingExample;
  final String wordDurationLabel;
  final String exampleDurationLabel;
  final VoidCallback onToggleWordAudio;
  final VoidCallback onToggleExampleAudio;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(card.wordEn, style: theme.textTheme.titleMedium),
                      Text(
                        card.ipa,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: LingoKitColors.primary,
                        ),
                      ),
                    ],
                  ),
                  OutlinedButton.icon(
                    key: const Key('flashcard_back_word_audio'),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: playingWord
                          ? LingoKitColors.primary
                          : LingoKitColors.surfaceVariant,
                      foregroundColor:
                          playingWord ? Colors.white : LingoKitColors.primary,
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: onToggleWordAudio,
                    icon: Icon(
                      playingWord
                          ? Icons.stop_rounded
                          : Icons.volume_up_rounded,
                      size: 16,
                    ),
                    label: Text(
                      playingWord ? 'Dừng từ' : 'Nghe từ$wordDurationLabel',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
              const Divider(height: 18),
              Text(
                card.meaningVi,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: LingoKitColors.primary,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: LingoKitColors.mapSky,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: LingoKitColors.outlineVariant.withValues(alpha: 0.7),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Ví dụ trong bài',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: LingoKitColors.primary,
                          ),
                        ),
                        FilledButton.icon(
                          key: const Key('flashcard_back_example_audio'),
                          style: FilledButton.styleFrom(
                            backgroundColor: playingExample
                                ? LingoKitColors.secondary
                                : LingoKitColors.primary,
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: onToggleExampleAudio,
                          icon: Icon(
                            playingExample
                                ? Icons.stop_rounded
                                : Icons.record_voice_over_rounded,
                            size: 16,
                          ),
                          label: Text(
                            playingExample
                                ? 'Dừng ví dụ'
                                : 'Nghe ví dụ$exampleDurationLabel',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      card.exampleEn,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(card.exampleVi, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Divider(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.autorenew_rounded,
                    size: 16,
                    color: LingoKitColors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Chạm để lật lại mặt trước',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
