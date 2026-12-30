import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_study_hub/data/content/audio_playback_service.dart';
import 'package:smart_study_hub/data/content/content_repository.dart';
import 'package:smart_study_hub/data/content/models/audio_manifest.dart';
import 'package:smart_study_hub/data/content/models/content_models.dart';

class _DiskAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final bytes = await File(key).readAsBytes();
    return ByteData.sublistView(bytes);
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) {
    return File(key).readAsString(encoding: utf8);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ContentRepository & real Ch01-Ch02 assets', () {
    late ContentRepository repo;

    setUp(() {
      repo = ContentRepository(bundle: _DiskAssetBundle());
    });

    test('parses manifest.json (72 lessons) and filters by chapter', () async {
      final manifest = await repo.loadManifest();
      expect(manifest.schemaVersion, '1.0');
      expect(manifest.audioDir, 'audio');
      expect(manifest.chaptersExported, [1, 2]);
      expect(manifest.totals.lessons, 72);
      expect(manifest.totals.flashcards, 720);
      expect(manifest.totals.shadowing, 432);
      expect(manifest.totals.paragraphs, 72);
      expect(manifest.lessons, hasLength(72));

      final ch1 = await repo.getLessons(chapter: 1);
      final ch2 = await repo.getLessons(chapter: 2);
      expect(ch1, hasLength(36));
      expect(ch2, hasLength(36));
      expect(ch1.every((l) => l.chapter == 1), isTrue);
      expect(ch2.every((l) => l.chapter == 2), isTrue);
    });

    test('parses audio_manifest.json (1,944 items) and resolves paths',
        () async {
      final audioManifest = await repo.loadAudioManifest();
      expect(audioManifest.totals.files, 1944);
      expect(audioManifest.items, hasLength(1944));
      expect(audioManifest.voices.voiceA, 'en-US-AndrewNeural');
      expect(audioManifest.voices.voiceB, 'en-US-AvaNeural');
      expect(audioManifest.encoding.channels, 1);
      expect(audioManifest.encoding.sampleRateHz, 24000);
      expect(audioManifest.encoding.bitrateKbps, 48);

      final wordPath = await repo.resolveAudioAssetPath('C01_T01_L01_FC01.mp3');
      final exPath =
          await repo.resolveAudioAssetPath('C01_T01_L01_FC01_ex.mp3');
      final ch2Path = await repo.resolveAudioAssetPath('C02_T01_L01_FC01.mp3');
      expect(wordPath, 'assets/content/audio/C01/C01_T01_L01_FC01.mp3');
      expect(exPath, 'assets/content/audio/C01/C01_T01_L01_FC01_ex.mp3');
      expect(ch2Path, 'assets/content/audio/C02/C02_T01_L01_FC01.mp3');

      final fallbackPath = await repo.resolveAudioAssetPath(
        'C03_T01_L01_FC01.mp3',
        chapter: 3,
      );
      expect(fallbackPath, 'assets/content/audio/C03/C03_T01_L01_FC01.mp3');

      expect(await repo.getAudioDurationMs('C01_T01_L01_FC01.mp3'), 1920);
      expect(await repo.getAudioDurationMs('C01_T01_L01_FC01_ex.mp3'), 3192);
    });

    test('parses ALL 72 lessons/*.json with intact UTF-8 IPA and Vietnamese',
        () async {
      final manifest = await repo.loadManifest();
      final audioManifest = await repo.loadAudioManifest();
      var parsedCount = 0;

      for (final summary in manifest.lessons) {
        final detail = await repo.loadLessonDetail(summary.lessonId);
        parsedCount++;

        expect(detail.lessonId, summary.lessonId);
        expect(detail.chapter, summary.chapter);
        expect(detail.flashcards, hasLength(10));
        expect(detail.shadowing, hasLength(6));
        expect(detail.paragraph, isNotNull);

        for (final card in detail.flashcards) {
          expect(card.wordEn, isNotEmpty);
          expect(card.ipa, isNotEmpty);
          expect(card.meaningVi, isNotEmpty);
          expect(card.audioFile, '${card.cardId}.mp3');
          expect(card.exampleAudioFile, '${card.cardId}_ex.mp3');
          expect(card.audioFile, isNot(card.exampleAudioFile));
          expect(audioManifest.items.containsKey(card.audioFile), isTrue);
          expect(audioManifest.items.containsKey(card.exampleAudioFile), isTrue);
        }

        expect(
          detail.shadowing.map((s) => s.order).toList(),
          [1, 2, 3, 4, 5, 6],
        );
        for (final line in detail.shadowing) {
          expect(line.textEn, isNotEmpty);
          expect(line.textVi, isNotEmpty);
          expect(audioManifest.items.containsKey(line.audioFile), isTrue);
        }

        final para = detail.paragraph!;
        expect(para.contentEn, isNotEmpty);
        expect(para.contentVi, isNotEmpty);
        expect(para.wordCount, inInclusiveRange(35, 45));
        expect(audioManifest.items.containsKey(para.audioFile), isTrue);
      }

      expect(parsedCount, 72);

      // Verify exact IPA & Vietnamese diacritics on C01_T01_L01.
      final first = await repo.loadLessonDetail('C01_T01_L01');
      expect(first.titleVi, 'Chào buổi sáng, chiều và tối');
      expect(first.subtopic.vi, 'Chào hỏi hằng ngày & Phép lịch sự');
      expect(first.flashcards.first.wordEn, 'morning');
      expect(first.flashcards.first.ipa, '/ˈmɔːr.nɪŋ/');
      expect(first.flashcards.first.meaningVi, 'Buổi sáng');
    });

    test('gracefully handles missing optional fields and unknown future keys',
        () {
      final card = FlashcardItem.fromJson(<String, dynamic>{
        'card_id': 'C01_T01_L01_FC01',
        'word_en': 'morning',
        'future_field': 'ignored',
      });
      expect(card.audioFile, 'C01_T01_L01_FC01.mp3');
      expect(card.exampleAudioFile, 'C01_T01_L01_FC01_ex.mp3');

      final lesson = LessonDetail.fromJson(<String, dynamic>{
        'lesson_id': 'C01_T01_L01',
        'chapter': 1,
      });
      expect(lesson.flashcards, isEmpty);
      expect(lesson.shadowing, isEmpty);
      expect(lesson.paragraph, isNull);

      final meta = AudioMeta.fromJson('x.mp3', <String, dynamic>{
        'type': 'future_type',
      });
      expect(meta.type, AudioItemType.unknown);
    });
  });

  group('AudioPlaybackService speed & duration logic', () {
    test('calculates effectiveDurationMs for 0.85, 1.0, 1.25 and rejects 0.75',
        () {
      expect(AudioPlaybackService.effectiveDurationMs(10000, 0.85), 11765);
      expect(AudioPlaybackService.effectiveDurationMs(10000, 1.0), 10000);
      expect(AudioPlaybackService.effectiveDurationMs(10000, 1.25), 8000);
      expect(AudioPlaybackService.effectiveDurationMs(10000, 1.5), 6667);
      expect(AudioPlaybackService.effectiveDurationMs(1920, 0.85), 2259);
      expect(AudioPlaybackService.effectiveDurationMs(1920, 1.25), 1536);

      expect(
        () => AudioPlaybackService.effectiveDurationMs(10000, 0.75),
        throwsArgumentError,
      );
      expect(
        () => AudioPlaybackService.effectiveDurationMs(-1, 1.0),
        throwsArgumentError,
      );
    });

    test('persists playback_speed across service instances and rejects 0.75',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final repo = ContentRepository(bundle: _DiskAssetBundle());
      final service = AudioPlaybackService(repository: repo);

      expect(await service.init(), 1.0);
      await service.setPlaybackSpeed(0.85);
      expect(service.playbackSpeed, 0.85);
      expect(await service.getEffectiveDurationMs('C01_T01_L01_FC01.mp3'), 2259);

      await expectLater(
        () => service.setPlaybackSpeed(0.75),
        throwsArgumentError,
      );
      await service.dispose();

      // Re-create service to confirm persisted playback speed is retained.
      final restored = AudioPlaybackService(repository: repo);
      expect(await restored.init(), 0.85);
      expect(restored.playbackSpeed, 0.85);
      await restored.dispose();

      // Unsupported persisted value falls back safely to 1.0x.
      SharedPreferences.setMockInitialValues(<String, Object>{
        AudioPlaybackService.speedPrefsKey: 0.75,
      });
      final sanitized = AudioPlaybackService(repository: repo);
      expect(await sanitized.init(), 1.0);
      await sanitized.dispose();
    });
  });
}
