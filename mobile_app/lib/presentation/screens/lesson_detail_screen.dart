import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/content/audio_playback_service.dart';
import '../../data/content/models/content_models.dart';
import '../../state/content_providers.dart';
import '../../theme/lingokit_theme.dart';
import '../widgets/error_retry_view.dart';
import '../widgets/lesson/flashcard_tab.dart';
import '../widgets/lesson/lesson_complete_sheet.dart';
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

  String? _findNextLessonId(ContentManifest? manifest, String currentId) {
    if (manifest == null) return null;
    final list = manifest.lessons;
    for (var i = 0; i < list.length - 1; i++) {
      if (list[i].lessonId == currentId) return list[i + 1].lessonId;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(contentLessonDetailProvider(widget.lessonId));
    final audioManifest = ref.watch(audioManifestProvider).valueOrNull;
    final manifest = ref.watch(contentManifestProvider).valueOrNull;
    final playbackSpeed = ref.watch(playbackSpeedProvider);
    final detail = detailAsync.valueOrNull;

    return Scaffold(
      appBar: AppBar(
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: LingoKitColors.outlineVariant),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              labelColor: LingoKitColors.primary,
              unselectedLabelColor: LingoKitColors.onSurfaceVariant,
              indicatorColor: LingoKitColors.primary,
              tabs: const [
                Tab(text: 'Flashcard'),
                Tab(text: 'Shadowing'),
                Tab(text: 'Paragraph'),
              ],
            ),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              detail?.titleEn ?? widget.lessonId,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            if (detail != null)
              Text(
                '${detail.lessonId} · ${detail.titleVi}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: LingoKitColors.pageGradient),
        child: detailAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => ErrorRetryView(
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
                      onCompleteLesson: () {
                        _audioService.stop();
                        showLessonCompleteSheet(
                          context: context,
                          lesson: lesson,
                          nextLessonId:
                              _findNextLessonId(manifest, lesson.lessonId),
                          onBackToList: () => Navigator.of(context).pop(),
                          onOpenNextLesson: (nextId) =>
                              Navigator.of(context).pushReplacement(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  LessonDetailScreen(lessonId: nextId),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: const BoxDecoration(
        color: LingoKitColors.surfaceLowest,
        border: Border(bottom: BorderSide(color: LingoKitColors.outlineVariant)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.speed_rounded,
            size: 18,
            color: LingoKitColors.primary,
          ),
          const SizedBox(width: 8),
          for (final s in AudioPlaybackService.standardSpeeds) ...[
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: InkWell(
                  key: Key('speed_chip_${s}x'),
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => onSelectSpeed(s),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: (speed - s).abs() < 0.001
                          ? LingoKitColors.surfaceVariant
                          : LingoKitColors.surfaceLow,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: (speed - s).abs() < 0.001
                            ? LingoKitColors.primary
                            : LingoKitColors.outlineVariant,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${s}x',
                      style: TextStyle(
                        color: (speed - s).abs() < 0.001
                            ? LingoKitColors.primary
                            : LingoKitColors.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
          if (isPlaying && activeAudioFile != null)
            IconButton(
              key: const Key('stop_audio_bar_btn'),
              tooltip: 'Dừng phát',
              visualDensity: VisualDensity.compact,
              onPressed: onStop,
              icon: const Icon(
                Icons.stop_circle_rounded,
                color: LingoKitColors.error,
              ),
            ),
        ],
      ),
    );
  }
}
