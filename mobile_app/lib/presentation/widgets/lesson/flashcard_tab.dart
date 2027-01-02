import 'package:flutter/material.dart';

import '../../../data/content/audio_playback_service.dart';
import '../../../data/content/models/audio_manifest.dart';
import '../../../data/content/models/content_models.dart';
import '../../../theme/lingokit_theme.dart';
import 'flashcard_faces.dart';

class FlashcardTab extends StatefulWidget {
  const FlashcardTab({
    super.key,
    required this.cards,
    required this.chapter,
    required this.audioService,
    required this.playbackSpeed,
    required this.audioManifest,
    required this.activeAudioFile,
    required this.isPlaying,
  });

  final List<FlashcardItem> cards;
  final int chapter;
  final AudioPlaybackService audioService;
  final double playbackSpeed;
  final AudioManifest? audioManifest;
  final String? activeAudioFile;
  final bool isPlaying;

  @override
  State<FlashcardTab> createState() => _FlashcardTabState();
}

class _FlashcardTabState extends State<FlashcardTab> {
  final PageController _pageController = PageController();
  int _index = 0;
  bool _isFlipped = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goTo(int target) {
    if (target < 0 || target >= widget.cards.length) return;
    widget.audioService.stop();
    setState(() {
      _index = target;
      _isFlipped = false;
    });
    _pageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  Future<void> _toggleAudio(
    String file,
    Future<void> Function() playFn,
  ) async {
    if (widget.isPlaying && widget.activeAudioFile == file) {
      await widget.audioService.stop();
    } else {
      await playFn();
    }
  }

  String _durLabel(String audioFile) {
    final raw = widget.audioManifest?.items[audioFile]?.durationMs;
    if (raw == null) return '';
    final eff = AudioPlaybackService.effectiveDurationMs(
      raw,
      widget.playbackSpeed,
    );
    return ' (${(eff / 1000).toStringAsFixed(1)}s)';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.cards.isEmpty) {
      return const Center(child: Text('Chưa có flashcard cho bài học này.'));
    }
    final total = widget.cards.length;
    final progress = (_index + 1) / total;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Row(
            children: [
              Text(
                'Thẻ ${_index + 1}/$total',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    height: 8,
                    color: LingoKitColors.pathLocked,
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: progress,
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              LingoKitColors.primary,
                              LingoKitColors.nodeEmerald,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            itemCount: total,
            onPageChanged: (i) {
              if (i != _index) widget.audioService.stop();
              setState(() {
                _index = i;
                _isFlipped = false;
              });
            },
            itemBuilder: (context, i) => _buildStackedCard(widget.cards[i]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
          child: Row(
            children: [
              IconButton.outlined(
                key: const Key('flashcard_prev_btn'),
                tooltip: 'Thẻ trước',
                onPressed: _index > 0 ? () => _goTo(_index - 1) : null,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('flashcard_flip_btn'),
                  onPressed: () => setState(() => _isFlipped = !_isFlipped),
                  icon: const Icon(Icons.autorenew_rounded, size: 18),
                  label: Text(_isFlipped ? 'Xem mặt trước' : 'Lật thẻ'),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filled(
                key: const Key('flashcard_next_btn'),
                tooltip: 'Thẻ tiếp',
                onPressed: _index < total - 1 ? () => _goTo(_index + 1) : null,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStackedCard(FlashcardItem card) {
    final playingWord =
        widget.isPlaying && widget.activeAudioFile == card.audioFile;
    final playingExample =
        widget.isPlaying && widget.activeAudioFile == card.exampleAudioFile;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Stack(
        children: [
          Positioned(
            left: 16,
            right: 16,
            bottom: 0,
            height: 18,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: LingoKitColors.surfaceLowest.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: LingoKitColors.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
            ),
          ),
          Positioned.fill(
            bottom: 8,
            child: Material(
              color: LingoKitColors.surfaceLowest,
              borderRadius: BorderRadius.circular(20),
              elevation: 2,
              shadowColor: const Color(0x18004AC6),
              child: InkWell(
                key: Key('flashcard_surface_${card.cardId}'),
                borderRadius: BorderRadius.circular(20),
                onTap: () => setState(() => _isFlipped = !_isFlipped),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _isFlipped
                          ? LingoKitColors.nodeEmerald
                          : LingoKitColors.outlineVariant,
                      width: _isFlipped ? 1.5 : 1,
                    ),
                  ),
                  padding: const EdgeInsets.all(18),
                  child: _isFlipped
                      ? FlashcardBackFace(
                          card: card,
                          playingWord: playingWord,
                          playingExample: playingExample,
                          wordDurationLabel: _durLabel(card.audioFile),
                          exampleDurationLabel: _durLabel(card.exampleAudioFile),
                          onToggleWordAudio: () => _toggleAudio(
                            card.audioFile,
                            () => widget.audioService.playFlashcardWord(
                              card,
                              chapter: widget.chapter,
                            ),
                          ),
                          onToggleExampleAudio: () => _toggleAudio(
                            card.exampleAudioFile,
                            () => widget.audioService.playFlashcardExample(
                              card,
                              chapter: widget.chapter,
                            ),
                          ),
                        )
                      : FlashcardFrontFace(
                          card: card,
                          playingWord: playingWord,
                          wordDurationLabel: _durLabel(card.audioFile),
                          onToggleWordAudio: () => _toggleAudio(
                            card.audioFile,
                            () => widget.audioService.playFlashcardWord(
                              card,
                              chapter: widget.chapter,
                            ),
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
