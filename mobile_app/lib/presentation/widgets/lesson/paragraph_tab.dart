import 'package:flutter/material.dart';

import '../../../data/content/audio_playback_service.dart';
import '../../../data/content/models/audio_manifest.dart';
import '../../../data/content/models/content_models.dart';
import '../../../theme/lingokit_theme.dart';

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
    required this.onCompleteLesson,
  });

  final ParagraphContent? paragraph;
  final int chapter;
  final AudioPlaybackService audioService;
  final double playbackSpeed;
  final AudioManifest? audioManifest;
  final String? activeAudioFile;
  final bool isPlaying;
  final VoidCallback onCompleteLesson;

  @override
  State<ParagraphTab> createState() => _ParagraphTabState();
}

class _ParagraphTabState extends State<ParagraphTab> {
  bool _showTranslation = false;
  bool _largeFont = false;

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
    final eff = AudioPlaybackService.effectiveDurationMs(
      raw,
      widget.playbackSpeed,
    );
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
    final playing =
        widget.isPlaying && widget.activeAudioFile == para.audioFile;
    final durText = _formatEffectiveDuration(para.audioFile);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton.icon(
                  key: const Key('paragraph_play_btn'),
                  style: FilledButton.styleFrom(shape: const StadiumBorder()),
                  onPressed: () => _toggleParagraphAudio(para),
                  icon: Icon(
                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
                  label: Text(playing ? 'Tạm dừng' : 'Nghe đoạn văn'),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Thời lượng (${widget.playbackSpeed}x)',
                      style: theme.textTheme.labelSmall,
                    ),
                    Text(
                      durText,
                      key: const Key('paragraph_effective_duration'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: LingoKitColors.primary,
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        para.titleEn,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: LingoKitColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: LingoKitColors.mapSky,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: LingoKitColors.outlineVariant,
                        ),
                      ),
                      child: Text(
                        '${para.wordCount} từ',
                        style: theme.textTheme.labelSmall,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 20),
                Container(
                  decoration: const BoxDecoration(
                    border: Border(
                      left: BorderSide(
                        color: LingoKitColors.primary,
                        width: 3,
                      ),
                    ),
                  ),
                  padding: const EdgeInsets.only(left: 12),
                  child: Text(
                    para.contentEn,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontSize: _largeFont ? 18 : 16,
                      height: 1.6,
                      color: LingoKitColors.tftDark,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('paragraph_toggle_vi_btn'),
                      onPressed: () =>
                          setState(() => _showTranslation = !_showTranslation),
                      icon: Icon(
                        _showTranslation
                            ? Icons.visibility_off_outlined
                            : Icons.translate_rounded,
                        size: 16,
                      ),
                      label: Text(
                        _showTranslation ? 'Ẩn bản dịch' : 'Hiện bản dịch',
                      ),
                    ),
                    OutlinedButton(
                      key: const Key('paragraph_font_toggle_btn'),
                      onPressed: () => setState(() => _largeFont = !_largeFont),
                      child: Text(_largeFont ? 'Cỡ chữ A-' : 'Cỡ chữ A+'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (_showTranslation) ...[
          const SizedBox(height: 10),
          Card(
            color: LingoKitColors.surfaceLow,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                para.contentVi,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.55),
              ),
            ),
          ),
        ],
        if (para.keyNote.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: LingoKitColors.goldSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: LingoKitColors.goldBorder),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.lightbulb_outline_rounded,
                  color: LingoKitColors.tertiary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ghi chú trọng tâm',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: LingoKitColors.onTertiaryContainer,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        para.keyNote,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: LingoKitColors.onTertiaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        FilledButton.icon(
          key: const Key('lesson_complete_btn'),
          style: FilledButton.styleFrom(
            backgroundColor: LingoKitColors.heatmap4,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          onPressed: widget.onCompleteLesson,
          icon: const Icon(Icons.check_circle_outline_rounded),
          label: const Text('Hoàn thành bài học'),
        ),
      ],
    );
  }
}
