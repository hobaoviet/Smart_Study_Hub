enum MediaMode {
  audioOnly('audio_only', 'Audio'),
  mjpegVideo('mjpeg_video', 'MJPEG'),
  lipsyncVideo('lipsync_video', 'Lip-sync');

  const MediaMode(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static MediaMode fromApi(String value) {
    for (final mode in MediaMode.values) {
      if (mode.apiValue == value) return mode;
    }
    throw FormatException('Unknown MediaMode: $value');
  }
}

enum JobPhase {
  queued('queued', 'Đang xếp hàng'),
  ragScript('rag_script', 'Phân tích PDF'),
  ttsAudio('tts_audio', 'Tạo giọng nói'),
  mediaPack('media_pack', 'Đóng gói media'),
  completed('completed', 'Hoàn tất'),
  failed('failed', 'Thất bại');

  const JobPhase(this.apiValue, this.label);

  final String apiValue;
  final String label;

  bool get isTerminal => this == JobPhase.completed || this == JobPhase.failed;

  static JobPhase fromApi(String value) {
    for (final phase in JobPhase.values) {
      if (phase.apiValue == value) return phase;
    }
    throw FormatException('Unknown JobPhase: $value');
  }
}

class UploadResponse {
  const UploadResponse({
    required this.jobId,
    required this.lessonId,
    required this.contentHash,
    required this.cacheHit,
    required this.status,
  });

  final String jobId;
  final String lessonId;
  final String contentHash;
  final bool cacheHit;
  final JobPhase status;

  factory UploadResponse.fromJson(Map<String, dynamic> json) {
    return UploadResponse(
      jobId: json['job_id'] as String,
      lessonId: json['lesson_id'] as String,
      contentHash: json['content_hash'] as String,
      cacheHit: json['cache_hit'] as bool,
      status: JobPhase.fromApi(json['status'] as String),
    );
  }
}

class JobStatus {
  const JobStatus({
    required this.jobId,
    required this.lessonId,
    required this.status,
    required this.progress,
    required this.error,
    required this.updatedAt,
  });

  final String jobId;
  final String lessonId;
  final JobPhase status;
  final int progress;
  final String? error;
  final DateTime updatedAt;

  factory JobStatus.fromJson(Map<String, dynamic> json) {
    return JobStatus(
      jobId: json['job_id'] as String,
      lessonId: json['lesson_id'] as String,
      status: JobPhase.fromApi(json['status'] as String),
      progress: (json['progress'] as num).toInt(),
      error: json['error'] as String?,
      updatedAt: DateTime.parse(json['updated_at'] as String).toUtc(),
    );
  }
}

class LessonSummary {
  const LessonSummary({
    required this.lessonId,
    required this.title,
    required this.mediaMode,
    required this.durationMs,
    required this.packageSizeBytes,
    required this.status,
    required this.createdAt,
  });

  final String lessonId;
  final String title;
  final MediaMode mediaMode;
  final int durationMs;
  final int packageSizeBytes;
  final String status;
  final DateTime createdAt;

  factory LessonSummary.fromJson(Map<String, dynamic> json) {
    return LessonSummary(
      lessonId: json['lesson_id'] as String,
      title: json['title'] as String,
      mediaMode: MediaMode.fromApi(json['media_mode'] as String),
      durationMs: (json['duration_ms'] as num).toInt(),
      packageSizeBytes: (json['package_size_bytes'] as num).toInt(),
      status: json['status'] as String,
      createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
    );
  }
}

class LessonPage {
  const LessonPage({required this.items, required this.total});

  final List<LessonSummary> items;
  final int total;

  factory LessonPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>;
    return LessonPage(
      items: rawItems
          .map((e) => LessonSummary.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      total: (json['total'] as num).toInt(),
    );
  }
}

class VocabItem {
  const VocabItem({
    required this.word,
    required this.ipa,
    required this.meaning,
    required this.example,
  });

  final String word;
  final String ipa;
  final String meaning;
  final String example;

  factory VocabItem.fromJson(Map<String, dynamic> json) {
    return VocabItem(
      word: json['word'] as String,
      ipa: json['ipa'] as String,
      meaning: json['meaning'] as String,
      example: json['example'] as String,
    );
  }
}

class DialogueSegment {
  const DialogueSegment({
    required this.segId,
    required this.speaker,
    required this.text,
    required this.startMs,
    required this.endMs,
  });

  final int segId;
  final String speaker;
  final String text;
  final int startMs;
  final int endMs;

  factory DialogueSegment.fromJson(Map<String, dynamic> json) {
    return DialogueSegment(
      segId: (json['seg_id'] as num).toInt(),
      speaker: json['speaker'] as String,
      text: json['text'] as String,
      startMs: (json['start_ms'] as num).toInt(),
      endMs: (json['end_ms'] as num).toInt(),
    );
  }
}

class PracticeItem {
  const PracticeItem({required this.prompt, required this.targetSegIds});

  final String prompt;
  final List<int> targetSegIds;

  factory PracticeItem.fromJson(Map<String, dynamic> json) {
    final ids = json['target_seg_ids'] as List<dynamic>;
    return PracticeItem(
      prompt: json['prompt'] as String,
      targetSegIds: ids.map((e) => (e as num).toInt()).toList(growable: false),
    );
  }
}

class LessonDetail {
  const LessonDetail({
    required this.lessonId,
    required this.title,
    required this.mediaMode,
    required this.durationMs,
    required this.manifestUrl,
    required this.manifestSha256,
    required this.step1Vocab,
    required this.step2Dialogue,
    required this.step3Practice,
  });

  final String lessonId;
  final String title;
  final MediaMode mediaMode;
  final int durationMs;
  final String manifestUrl;
  final String manifestSha256;
  final List<VocabItem> step1Vocab;
  final List<DialogueSegment> step2Dialogue;
  final List<PracticeItem> step3Practice;

  factory LessonDetail.fromJson(Map<String, dynamic> json) {
    return LessonDetail(
      lessonId: json['lesson_id'] as String,
      title: json['title'] as String,
      mediaMode: MediaMode.fromApi(json['media_mode'] as String),
      durationMs: (json['duration_ms'] as num).toInt(),
      manifestUrl: json['manifest_url'] as String,
      manifestSha256: json['manifest_sha256'] as String,
      step1Vocab: (json['step1_vocab'] as List<dynamic>)
          .map((e) => VocabItem.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      step2Dialogue: (json['step2_dialogue'] as List<dynamic>)
          .map((e) => DialogueSegment.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      step3Practice: (json['step3_practice'] as List<dynamic>)
          .map((e) => PracticeItem.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}
