import 'package:flutter/material.dart';

import '../../../data/content/audio_playback_service.dart';
import '../../../data/content/models/audio_manifest.dart';
import '../../../data/content/models/content_models.dart';

class ShadowingTab extends StatefulWidget {
  const ShadowingTab({
    super.key,
    required this.lines,
    required this.chapter,
    required this.audioService,
    required this.playbackSpeed,
    required this.audioManifest,
    required this.activeAudioFile,
    required this.isPlaying,
  });

  final List<ShadowingLine> lines;
  final int chapter;
  final AudioPlaybackService audioService;
  final double playbackSpeed;
  final AudioManifest? audioManifest;
  final String? activeAudioFile;
  final bool isPlaying;

  @override
  State<ShadowingTab> createState() => _ShadowingTabState();
}

class _ShadowingTabState extends State<ShadowingTab> {
  bool _showDetails = true;

  Future<void> _toggleLineAudio(ShadowingLine line) async {
    if (widget.isPlaying && widget.activeAudioFile == line.audioFile) {
      await widget.audioService.stop();
    } else {
      await widget.audioService
          .playLessonAudio(line.audioFile, chapter: widget.chapter);
    }
  }

  String _effectiveDurationText(String audioFile) {
    final raw = widget.audioManifest?.items[audioFile]?.durationMs;
    if (raw == null) return '';
    final eff = AudioPlaybackService.effectiveDurationMs(raw, widget.playbackSpeed);
    return '${(eff / 1000).toStringAsFixed(1)}s';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.lines.isEmpty) {
      return const Center(child: Text('Chưa có hội thoại shadowing.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      itemCount: widget.lines.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Hội thoại (${widget.lines.length} câu)',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              TextButton.icon(
                key: const Key('shadowing_toggle_details'),
                onPressed: () => setState(() => _showDetails = !_showDetails),
                icon: Icon(
                  _showDetails
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 18,
                ),
                label: Text(_showDetails ? 'Ẩn dịch & mẹo' : 'Hiện dịch & mẹo'),
              ),
            ],
          );
        }
        return _buildBubble(context, widget.lines[index - 1]);
      },
    );
  }

  Widget _buildBubble(BuildContext context, ShadowingLine line) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isSpeakerB = line.speaker.toUpperCase() == 'B';
    final isLinePlaying =
        widget.isPlaying && widget.activeAudioFile == line.audioFile;
    final durText = _effectiveDurationText(line.audioFile);

    return Align(
      alignment: isSpeakerB ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Card(
          key: Key('shadowing_line_${line.order}_${line.speaker}'),
          margin: EdgeInsets.only(
            bottom: 10,
            left: isSpeakerB ? 28 : 0,
            right: isSpeakerB ? 0 : 28,
          ),
          color: isLinePlaying
              ? colors.primaryContainer
              : isSpeakerB
                  ? colors.secondaryContainer.withValues(alpha: 0.65)
                  : colors.surfaceContainerHigh,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 13,
                      backgroundColor:
                          isSpeakerB ? colors.secondary : colors.primary,
                      foregroundColor:
                          isSpeakerB ? colors.onSecondary : colors.onPrimary,
                      child: Text(
                        line.speaker,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Speaker ${line.speaker} • #${line.order}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    if (durText.isNotEmpty)
                      Text(durText, style: theme.textTheme.labelSmall),
                    const SizedBox(width: 4),
                    IconButton.filledTonal(
                      key: Key('shadowing_play_${line.order}'),
                      visualDensity: VisualDensity.compact,
                      tooltip: isLinePlaying ? 'Dừng' : 'Phát câu ${line.order}',
                      onPressed: () => _toggleLineAudio(line),
                      icon: Icon(
                        isLinePlaying ? Icons.stop_rounded : Icons.play_arrow_rounded,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  line.textEn,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (_showDetails) ...[
                  const SizedBox(height: 6),
                  Text(
                    line.textVi,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  if (line.pronunciationTip.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: colors.surface.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Mẹo: ${line.pronunciationTip}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
