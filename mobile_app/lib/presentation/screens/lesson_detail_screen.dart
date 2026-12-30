import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/content/audio_playback_service.dart';
import '../../state/content_providers.dart';
import '../widgets/error_retry_view.dart';
import '../widgets/lesson/flashcard_tab.dart';
import '../widgets/lesson/paragraph_tab.dart';
import '../widgets/lesson/shadowing_tab.dart';

class LessonDetailScreen extends ConsumerStatefulWidget {
  const LessonDetailScreen({super.key, required this.lessonId});

  final String lessonId;

  @override
  ConsumerState<LessonDetailScreen> createState() => _LessonDetailScreenState();
}

class _LessonDetailScreenState extends ConsumerState<LessonDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final AudioPlaybackService _audioService;
  StreamSubscription<String?>? _audioFileSub;
  StreamSubscription<bool>? _playingSub;

  String? _activeAudioFile;
  bool _isPlaying = false;
  int _lastTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChanged);
    _audioService = ref.read(audioPlaybackServiceProvider);
    _activeAudioFile = _audioService.currentAudioFile;
    _isPlaying = _audioService.isPlaying;
    _audioFileSub = _audioService.currentAudioFileStream.listen((file) {
      if (mounted) setState(() => _activeAudioFile = file);
    });
    _playingSub = _audioService.isPlayingStream.listen((playing) {
      if (mounted) setState(() => _isPlaying = playing);
    });
  }

  void _onTabChanged() {
    if (_tabController.index != _lastTabIndex) {
      _lastTabIndex = _tabController.index;
      _audioService.stop();
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _audioFileSub?.cancel();
    _playingSub?.cancel();
    _audioService.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(contentLessonDetailProvider(widget.lessonId));
    final audioManifest = ref.watch(audioManifestProvider).valueOrNull;
    final playbackSpeed = ref.watch(playbackSpeedProvider);
    final detail = detailAsync.valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              detail?.titleEn ?? widget.lessonId,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (detail != null)
              Text(
                '${detail.lessonId} • ${detail.titleVi}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Flashcard'),
            Tab(text: 'Shadowing'),
            Tab(text: 'Paragraph'),
          ],
        ),
      ),
      body: detailAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => ErrorRetryView(
          message: 'Không thể tải bài học ${widget.lessonId}.',
          onRetry: () =>
              ref.invalidate(contentLessonDetailProvider(widget.lessonId)),
        ),
        data: (lesson) => Column(
          children: [
            _SpeedControlBar(
              speed: playbackSpeed,
              activeAudioFile: _activeAudioFile,
              isPlaying: _isPlaying,
              onSelectSpeed: (s) =>
                  ref.read(playbackSpeedProvider.notifier).setSpeed(s),
              onStop: _audioService.stop,
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  FlashcardTab(
                    cards: lesson.flashcards,
                    chapter: lesson.chapter,
                    audioService: _audioService,
                    playbackSpeed: playbackSpeed,
                    audioManifest: audioManifest,
                    activeAudioFile: _activeAudioFile,
                    isPlaying: _isPlaying,
                  ),
                  ShadowingTab(
                    lines: lesson.shadowing,
                    chapter: lesson.chapter,
                    audioService: _audioService,
                    playbackSpeed: playbackSpeed,
                    audioManifest: audioManifest,
                    activeAudioFile: _activeAudioFile,
                    isPlaying: _isPlaying,
                  ),
                  ParagraphTab(
                    paragraph: lesson.paragraph,
                    chapter: lesson.chapter,
                    audioService: _audioService,
                    playbackSpeed: playbackSpeed,
                    audioManifest: audioManifest,
                    activeAudioFile: _activeAudioFile,
                    isPlaying: _isPlaying,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpeedControlBar extends StatelessWidget {
  const _SpeedControlBar({
    required this.speed,
    required this.activeAudioFile,
    required this.isPlaying,
    required this.onSelectSpeed,
    required this.onStop,
  });

  final double speed;
  final String? activeAudioFile;
  final bool isPlaying;
  final ValueChanged<double> onSelectSpeed;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            const Icon(Icons.speed_rounded, size: 18),
            const SizedBox(width: 6),
            Text('Tốc độ:', style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(width: 8),
            for (final s in AudioPlaybackService.standardSpeeds) ...[
              ChoiceChip(
                key: Key('speed_chip_${s}x'),
                label: Text('${s}x'),
                selected: (speed - s).abs() < 0.001,
                onSelected: (_) => onSelectSpeed(s),
                visualDensity: VisualDensity.compact,
              ),
              const SizedBox(width: 6),
            ],
            const Spacer(),
            if (isPlaying && activeAudioFile != null)
              IconButton(
                key: const Key('stop_audio_bar_btn'),
                tooltip: 'Dừng phát',
                visualDensity: VisualDensity.compact,
                onPressed: onStop,
                icon: Icon(Icons.stop_circle_rounded, color: colors.error),
              ),
          ],
        ),
      ),
    );
  }
}
