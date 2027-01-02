import 'package:flutter/material.dart';

import '../../../data/content/audio_playback_service.dart';
import '../../../data/content/models/audio_manifest.dart';
import '../../../data/content/models/content_models.dart';
import '../../../theme/lingokit_theme.dart';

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

  void _showAiPendingSnack(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Chấm phát âm AI sẽ kết nối Backend ở giai đoạn tiếp theo',
          ),
        ),
      );
  }

  String _effectiveDurationText(String audioFile) {
    final raw = widget.audioManifest?.items[audioFile]?.durationMs;
    if (raw == null) return '';
    final eff = AudioPlaybackService.effectiveDurationMs(
      raw,
      widget.playbackSpeed,
    );
    return '${(eff / 1000).toStringAsFixed(1)}s';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.lines.isEmpty) {
      return const Center(child: Text('Chưa có hội thoại shadowing.'));
    }
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            itemCount: widget.lines.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Hội thoại (${widget.lines.length} câu)',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      TextButton.icon(
                        key: const Key('shadowing_toggle_details'),
                        onPressed: () =>
                            setState(() => _showDetails = !_showDetails),
                        icon: Icon(
                          _showDetails
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 18,
                        ),
                        label: Text(
                          _showDetails ? 'Ẩn dịch & mẹo' : 'Hiện dịch & mẹo',
                        ),
                      ),
                    ],
                  ),
                );
              }
              return _buildBubble(context, widget.lines[index - 1]);
            },
          ),
        ),
        _buildBottomAiDock(context),
      ],
    );
  }

  Widget _buildBubble(BuildContext context, ShadowingLine line) {
    final theme = Theme.of(context);
    final isSpeakerB = line.speaker.toUpperCase() == 'B';
    final isLinePlaying =
        widget.isPlaying && widget.activeAudioFile == line.audioFile;
    final durText = _effectiveDurationText(line.audioFile);
    final badgeColor =
        isSpeakerB ? LingoKitColors.secondary : LingoKitColors.primary;

    return Align(
      alignment: isSpeakerB ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          key: Key('shadowing_line_${line.order}_${line.speaker}'),
          margin: EdgeInsets.only(
            bottom: 10,
            left: isSpeakerB ? 24 : 0,
            right: isSpeakerB ? 0 : 24,
          ),
          decoration: BoxDecoration(
            color: isLinePlaying
                ? LingoKitColors.surfaceLowest
                : isSpeakerB
                    ? LingoKitColors.mapSky
                    : LingoKitColors.surfaceLowest,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isLinePlaying
                  ? LingoKitColors.primary
                  : LingoKitColors.outlineVariant,
              width: isLinePlaying ? 2 : 1,
            ),
            boxShadow: isLinePlaying
                ? const [
                    BoxShadow(
                      color: Color(0x18004AC6),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Speaker ${line.speaker} • #${line.order}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: badgeColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (durText.isNotEmpty)
                    Text(durText, style: theme.textTheme.labelSmall),
                  const SizedBox(width: 4),
                  IconButton.filledTonal(
                    key: Key('shadowing_play_${line.order}'),
                    style: IconButton.styleFrom(
                      backgroundColor: isLinePlaying
                          ? LingoKitColors.primary
                          : LingoKitColors.surfaceVariant,
                      foregroundColor:
                          isLinePlaying ? Colors.white : LingoKitColors.primary,
                    ),
                    visualDensity: VisualDensity.compact,
                    tooltip: isLinePlaying ? 'Dừng' : 'Phát câu ${line.order}',
                    onPressed: () => _toggleLineAudio(line),
                    icon: Icon(
                      isLinePlaying
                          ? Icons.stop_rounded
                          : Icons.play_arrow_rounded,
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                line.textEn,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (_showDetails) ...[
                const SizedBox(height: 6),
                Text(
                  line.textVi,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: LingoKitColors.onSurfaceVariant,
                  ),
                ),
                if (line.pronunciationTip.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: LingoKitColors.surfaceLow,
                      borderRadius: BorderRadius.circular(10),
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
    );
  }

  Widget _buildBottomAiDock(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: const BoxDecoration(
        color: LingoKitColors.surfaceLowest,
        border: Border(top: BorderSide(color: LingoKitColors.outlineVariant)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Chấm phát âm AI (Đợt sau)',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                Text(
                  'Bấm câu bất kỳ phía trên để luyện nghe mẫu',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          InkWell(
            key: const Key('shadowing_ai_mic_btn'),
            borderRadius: BorderRadius.circular(999),
            onTap: () => _showAiPendingSnack(context),
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: LingoKitColors.surfaceContainer,
                shape: BoxShape.circle,
                border: Border.all(color: LingoKitColors.outlineVariant),
              ),
              child: const Icon(
                Icons.mic_none_rounded,
                color: LingoKitColors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
