import 'package:flutter/material.dart';

import '../../../data/content/audio_playback_service.dart';
import '../../../data/content/models/audio_manifest.dart';
import '../../../data/content/models/content_models.dart';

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

  Future<void> _toggleAudio(String file, Future<void> Function() playFn) async {
    if (widget.isPlaying && widget.activeAudioFile == file) {
      await widget.audioService.stop();
    } else {
      await playFn();
    }
  }

  String _durLabel(String audioFile) {
    final raw = widget.audioManifest?.items[audioFile]?.durationMs;
    if (raw == null) return '';
    final eff = AudioPlaybackService.effectiveDurationMs(raw, widget.playbackSpeed);
    return ' (${(eff / 1000).toStringAsFixed(1)}s)';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.cards.isEmpty) {
      return const Center(child: Text('Chưa có flashcard cho bài học này.'));
    }
    final total = widget.cards.length;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              Text(
                'Thẻ ${_index + 1}/$total',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: LinearProgressIndicator(value: (_index + 1) / total),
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
            itemBuilder: (context, i) => _buildCard(context, widget.cards[i]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton.icon(
                key: const Key('flashcard_prev_btn'),
                onPressed: _index > 0 ? () => _goTo(_index - 1) : null,
                icon: const Icon(Icons.chevron_left_rounded),
                label: const Text('Trước'),
              ),
              TextButton.icon(
                key: const Key('flashcard_flip_btn'),
                onPressed: () => setState(() => _isFlipped = !_isFlipped),
                icon: const Icon(Icons.flip_rounded),
                label: Text(_isFlipped ? 'Xem mặt trước' : 'Lật thẻ'),
              ),
              FilledButton.tonalIcon(
                key: const Key('flashcard_next_btn'),
                onPressed: _index < total - 1 ? () => _goTo(_index + 1) : null,
                icon: const Icon(Icons.chevron_right_rounded),
                label: const Text('Tiếp'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCard(BuildContext context, FlashcardItem card) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Card(
        elevation: 2,
        color: _isFlipped ? colors.secondaryContainer.withValues(alpha: 0.45) : null,
        child: InkWell(
          key: Key('flashcard_surface_${card.cardId}'),
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => _isFlipped = !_isFlipped),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: _isFlipped
                ? _buildBackFace(context, card)
                : _buildFrontFace(context, card),
          ),
        ),
      ),
    );
  }

  Widget _buildFrontFace(BuildContext context, FlashcardItem card) {
    final theme = Theme.of(context);
    final playingWord =
        widget.isPlaying && widget.activeAudioFile == card.audioFile;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Chip(label: Text(card.pos)),
        const SizedBox(height: 16),
        Text(
          card.wordEn,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          card.ipa,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          key: const Key('flashcard_front_word_audio'),
          onPressed: () => _toggleAudio(
            card.audioFile,
            () => widget.audioService.playFlashcardWord(card, chapter: widget.chapter),
          ),
          icon: Icon(playingWord ? Icons.stop_rounded : Icons.volume_up_rounded),
          label: Text(
            playingWord ? 'Đang phát từ...' : 'Nghe từ${_durLabel(card.audioFile)}',
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Chạm vào thẻ để lật xem nghĩa & ví dụ',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildBackFace(BuildContext context, FlashcardItem card) {
    final theme = Theme.of(context);
    final playingWord =
        widget.isPlaying && widget.activeAudioFile == card.audioFile;
    final playingEx =
        widget.isPlaying && widget.activeAudioFile == card.exampleAudioFile;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  card.wordEn,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                card.ipa,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            card.meaningVi,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const Divider(height: 24),
          Text('Ví dụ:', style: theme.textTheme.labelMedium),
          const SizedBox(height: 6),
          Text(
            card.exampleEn,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            card.exampleVi,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                key: const Key('flashcard_back_word_audio'),
                onPressed: () => _toggleAudio(
            card.audioFile,
            () => widget.audioService.playFlashcardWord(card, chapter: widget.chapter),
          ),
                icon: Icon(
                  playingWord ? Icons.stop_rounded : Icons.volume_up_rounded,
                ),
                label: Text(
                  playingWord
                      ? 'Dừng từ'
                      : 'Nghe từ${_durLabel(card.audioFile)}',
                ),
              ),
              FilledButton.icon(
                key: const Key('flashcard_back_example_audio'),
                onPressed: () => _toggleAudio(
                  card.exampleAudioFile,
                  () => widget.audioService
                      .playFlashcardExample(card, chapter: widget.chapter),
                ),
                icon: Icon(
                  playingEx ? Icons.stop_rounded : Icons.record_voice_over_rounded,
                ),
                label: Text(
                  playingEx
                      ? 'Dừng ví dụ'
                      : 'Nghe ví dụ${_durLabel(card.exampleAudioFile)}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
