import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_study_hub/data/models/api_error.dart';
import 'package:smart_study_hub/data/models/device_models.dart';
import 'package:smart_study_hub/data/models/lesson_models.dart';

void main() {
  final sha256Pattern = RegExp(r'^[0-9a-f]{64}$');

  test('parses GET /api/v1/devices fixture from ARCH-01', () {
    const raw =
        '{"items":[{"device_id":"hub_01","online":true,"fw":"1.0.0","sd_free_mb":12400,"last_seen":"2026-12-27T09:20:00Z"}],"total":1}';
    final res = DeviceListResponse.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );
    expect(res.total, 1);
    expect(res.items.single.deviceId, 'hub_01');
    expect(res.items.single.online, isTrue);
    expect(res.items.single.fw, '1.0.0');
    expect(res.items.single.sdFreeMb, 12400);
    expect(res.items.single.lastSeen.isUtc, isTrue);
  });

  test('parses POST /api/v1/lessons/upload fixture', () {
    const raw =
        '{"job_id":"job_9f2a","lesson_id":"les_a1b2c3","content_hash":"e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855","cache_hit":false,"status":"queued"}';
    final res = UploadResponse.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );
    expect(res.jobId, 'job_9f2a');
    expect(res.lessonId, 'les_a1b2c3');
    expect(res.cacheHit, isFalse);
    expect(res.status, JobPhase.queued);
  });

  test('parses GET /api/v1/jobs/{job_id} fixture', () {
    const raw =
        '{"job_id":"job_9f2a","lesson_id":"les_a1b2c3","status":"tts_audio","progress":55,"error":null,"updated_at":"2026-12-27T09:15:00Z"}';
    final job = JobStatus.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    expect(job.status, JobPhase.ttsAudio);
    expect(job.progress, 55);
    expect(job.error, isNull);
    expect(job.updatedAt.isUtc, isTrue);
  });

  test('parses GET /api/v1/lessons fixture into LessonPage preserving total',
      () {
    const raw =
        '{"items":[{"lesson_id":"les_a1b2c3","title":"Daily Standup","media_mode":"mjpeg_video","duration_ms":185000,"package_size_bytes":14205000,"status":"ready","created_at":"2026-12-27T09:10:00Z"}],"total":12}';
    final page = LessonPage.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    expect(page.total, 12);
    expect(page.items, hasLength(1));
    expect(page.items.single.mediaMode, MediaMode.mjpegVideo);
  });

  test('parses GET /api/v1/lessons/{id} with 64-hex manifest_sha256', () {
    const raw =
        '{"lesson_id":"les_a1b2c3","title":"Daily Standup","media_mode":"mjpeg_video","duration_ms":185000,"manifest_url":"/api/v1/lessons/les_a1b2c3/package/manifest.json","manifest_sha256":"7d8f9c2a4b6e1d0f3a5c7e9b1d3f5a7c9e0b2d4f6a8c0e2a4b6d8f0c2e4a6b8d","step1_vocab":[{"word":"standup","ipa":"/ˈstænd.ʌp/","meaning":"họp nhanh đầu ngày","example":"We have a daily standup."}],"step2_dialogue":[{"seg_id":1,"speaker":"Alice","text":"Good morning everyone.","start_ms":1200,"end_ms":3850}],"step3_practice":[{"prompt":"Lặp lại câu chào và nêu tiến độ","target_seg_ids":[1,2]}]}';
    final detail = LessonDetail.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );
    expect(sha256Pattern.hasMatch(detail.manifestSha256), isTrue);
    expect(detail.step1Vocab.single.word, 'standup');
    expect(detail.step2Dialogue.single.segId, 1);
    expect(detail.step3Practice.single.targetSegIds, [1, 2]);
  });

  test('parses unified ApiError and rejects unknown enums', () {
    const raw =
        '{"error":{"code":"INVALID_PDF","message":"PDF rỗng hoặc không có text layer"}}';
    final err = ApiError.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    expect(err.code, 'INVALID_PDF');
    expect(() => MediaMode.fromApi('avi_video'), throwsFormatException);
    expect(() => JobPhase.fromApi('unknown_phase'), throwsFormatException);
  });
}
