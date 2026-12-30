import 'dart:convert';

import 'package:flutter/services.dart';

import 'models/audio_manifest.dart';
import 'models/content_models.dart';

class ContentRepository {
  ContentRepository({
    AssetBundle? bundle,
    this.baseAssetPath = 'assets/content',
  }) : _bundle = bundle ?? rootBundle;

  static final RegExp _chapterPrefixPattern = RegExp(r'^C(\d{2})_');

  final AssetBundle _bundle;
  final String baseAssetPath;

  ContentManifest? _manifestCache;
  AudioManifest? _audioManifestCache;
  final Map<String, LessonDetail> _lessonCache = <String, LessonDetail>{};

  Future<ContentManifest> loadManifest({bool forceRefresh = false}) async {
    if (!forceRefresh && _manifestCache != null) {
      return _manifestCache!;
    }
    final raw = await _bundle.loadString('$baseAssetPath/manifest.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final manifest = ContentManifest.fromJson(decoded);
    _manifestCache = manifest;
    return manifest;
  }

  Future<List<LessonSummary>> getLessons({int? chapter}) async {
    final manifest = await loadManifest();
    if (chapter == null) return manifest.lessons;
    return manifest.lessons
        .where((lesson) => lesson.chapter == chapter)
        .toList(growable: false);
  }

  Future<LessonDetail> loadLessonDetail(
    String lessonId, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _lessonCache.containsKey(lessonId)) {
      return _lessonCache[lessonId]!;
    }
    final manifest = await loadManifest();
    String relativePath = 'lessons/$lessonId.json';
    for (final entry in manifest.lessons) {
      if (entry.lessonId == lessonId) {
        relativePath = entry.file;
        break;
      }
    }
    final raw = await _bundle.loadString('$baseAssetPath/$relativePath');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final detail = LessonDetail.fromJson(decoded);
    _lessonCache[lessonId] = detail;
    return detail;
  }

  Future<AudioManifest> loadAudioManifest({bool forceRefresh = false}) async {
    if (!forceRefresh && _audioManifestCache != null) {
      return _audioManifestCache!;
    }
    final manifest = await loadManifest();
    final raw = await _bundle.loadString(
      '$baseAssetPath/${manifest.audioDir}/audio_manifest.json',
    );
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final audioManifest = AudioManifest.fromJson(decoded);
    _audioManifestCache = audioManifest;
    return audioManifest;
  }

  Future<AudioMeta?> getAudioMeta(String audioFile) async {
    final audioManifest = await loadAudioManifest();
    return audioManifest.items[audioFile];
  }

  Future<int?> getAudioDurationMs(String audioFile) async {
    final meta = await getAudioMeta(audioFile);
    return meta?.durationMs;
  }

  Future<String> resolveAudioAssetPath(
    String audioFile, {
    int? chapter,
  }) async {
    final manifest = await loadManifest();
    final audioRoot = '$baseAssetPath/${manifest.audioDir}';
    final meta = await getAudioMeta(audioFile);
    if (meta != null && meta.path.isNotEmpty) {
      return '$audioRoot/${meta.path}';
    }
    final fallbackChapter = chapter ?? _inferChapter(audioFile);
    if (fallbackChapter != null) {
      final folder = 'C${fallbackChapter.toString().padLeft(2, '0')}';
      return '$audioRoot/$folder/$audioFile';
    }
    throw StateError(
      'Unable to resolve audio asset path for "$audioFile": not in audio_manifest.json',
    );
  }

  int? _inferChapter(String audioFile) {
    final match = _chapterPrefixPattern.firstMatch(audioFile);
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  void clearCache() {
    _manifestCache = null;
    _audioManifestCache = null;
    _lessonCache.clear();
  }
}
