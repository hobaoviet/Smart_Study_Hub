import 'package:flutter/material.dart';

import '../../../data/content/audio_playback_service.dart';
import '../../../data/content/models/audio_manifest.dart';
import '../../../data/content/models/content_models.dart';

class ParagraphTab extends StatefulWidget {
  const ParagraphTab({
    super.key,
    required this.paragraph,
    required this.chapter,
    required this.audioService,
    required this.playbackSpeed,
    required this.audioManifest,
    required this.activeAudioFile,
    required this.isPlaying,
  });

  final ParagraphContent? paragraph;
  final int chapter;
  final AudioPlaybackService audioService;
  final double playbackSpeed;
  final AudioManifest? audioManifest;
  final String? activeAudioFile;
  final bool isPlaying;

  @override
  State<ParagraphTab> createState() => _ParagraphTabState();
}

class _ParagraphTabState extends State<ParagraphTab> {
  bool _showTranslation = false;

  Future<void> _toggleParagraphAudio(ParagraphContent para) async {
    if (widget.isPlaying && widget.activeAudioFile == para.audioFile) {
      await widget.audioService.pause();
    } else if (widget.activeAudioFile == para.audioFile && !widget.isPlaying) {
      await widget.audioService.resume();
    } else {
      await widget.audioService
          .playLessonAudio(para.audioFile, chapter: widget.chapter);
    }
  }

  String _formatEffectiveDuration(String audioFile) {
    final raw = widget.audioManifest?.items[audioFile]?.durationMs;
    if (raw == null) return '--:--';
    final eff = AudioPlaybackService.effectiveDurationMs(raw, widget.playbackSpeed);
    final totalSeconds = (eff / 1000).round();
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final para = widget.paragraph;
    if (para == null) {
      return const Center(child: Text('Chưa có đoạn văn cho bài học này.'));
    }
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final playing =
        widget.isPlaying && widget.activeAudioFile == para.audioFile;
    final durText = _formatEffectiveDuration(para.audioFile);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                para.titleEn,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Chip(label: Text('${para.wordCount} từ')),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                FilledButton.icon(
                  key: const Key('paragraph_play_btn'),
                  onPressed: () => _toggleParagraphAudio(para),
                  icon: Icon(
                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
                  label: Text(playing ? 'Tạm dừng' : 'Nghe đoạn văn'),
                ),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Thời lượng (${widget.playbackSpeed}x)',
                      style: theme.textTheme.labelSmall,
                    ),
                    Text(
                      durText,
                      key: const Key('paragraph_effective_duration'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              para.contentEn,
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.55),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('paragraph_toggle_vi_btn'),
            onPressed: () =>
                setState(() => _showTranslation = !_showTranslation),
            icon: Icon(
              _showTranslation
                  ? Icons.translate_rounded
                  : Icons.g_translate_rounded,
            ),
            label: Text(_showTranslation ? 'Ẩn bản dịch' : 'Hiện bản dịch'),
          ),
        ),
        if (_showTranslation)
          Card(
            color: colors.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                para.contentVi,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
              ),
            ),
          ),
        if (para.keyNote.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            color: colors.tertiaryContainer.withValues(alpha: 0.6),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    color: colors.onTertiaryContainer,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ghi chú trọng tâm',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colors.onTertiaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          para.keyNote,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onTertiaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
