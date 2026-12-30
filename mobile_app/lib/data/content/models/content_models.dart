String _readString(Map<String, dynamic> json, String key, [String fallback = '']) {
  final value = json[key];
  return value is String ? value : fallback;
}

int _readInt(Map<String, dynamic> json, String key, [int fallback = 0]) {
  final value = json[key];
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

Map<String, dynamic> _readMap(Map<String, dynamic> json, String key) {
  final value = json[key];
  return value is Map<String, dynamic> ? value : const <String, dynamic>{};
}

List<dynamic> _readList(Map<String, dynamic> json, String key) {
  final value = json[key];
  return value is List<dynamic> ? value : const <dynamic>[];
}

class ContentTotals {
  const ContentTotals({required this.lessons, required this.flashcards, required this.shadowing, required this.paragraphs});

  final int lessons, flashcards, shadowing, paragraphs;

  factory ContentTotals.fromJson(Map<String, dynamic> json) => ContentTotals(
        lessons: _readInt(json, 'lessons'),
        flashcards: _readInt(json, 'flashcards'),
        shadowing: _readInt(json, 'shadowing'),
        paragraphs: _readInt(json, 'paragraphs'),
      );
}

class Subtopic {
  const Subtopic({required this.no, required this.en, required this.vi});

  final int no;
  final String en, vi;

  factory Subtopic.fromJson(Map<String, dynamic> json) => Subtopic(
        no: _readInt(json, 'no'),
        en: _readString(json, 'en'),
        vi: _readString(json, 'vi'),
      );
}

class LessonCounts {
  const LessonCounts({required this.flashcards, required this.shadowing, required this.paragraphs});

  final int flashcards, shadowing, paragraphs;

  factory LessonCounts.fromJson(Map<String, dynamic> json) => LessonCounts(
        flashcards: _readInt(json, 'flashcards'),
        shadowing: _readInt(json, 'shadowing'),
        paragraphs: _readInt(json, 'paragraphs'),
      );
}

class LessonSummary {
  const LessonSummary({
    required this.lessonId,
    required this.chapter,
    required this.lessonNo,
    required this.subtopic,
    required this.titleEn,
    required this.titleVi,
    required this.status,
    required this.file,
    required this.counts,
  });

  final String lessonId;
  final int chapter;
  final int lessonNo;
  final Subtopic subtopic;
  final String titleEn;
  final String titleVi;
  final String status;
  final String file;
  final LessonCounts counts;

  factory LessonSummary.fromJson(Map<String, dynamic> json) {
    final lessonId = _readString(json, 'lesson_id');
    return LessonSummary(
      lessonId: lessonId,
      chapter: _readInt(json, 'chapter'),
      lessonNo: _readInt(json, 'lesson_no'),
      subtopic: Subtopic.fromJson(_readMap(json, 'subtopic')),
      titleEn: _readString(json, 'title_en'),
      titleVi: _readString(json, 'title_vi'),
      status: _readString(json, 'status'),
      file: _readString(json, 'file', 'lessons/$lessonId.json'),
      counts: LessonCounts.fromJson(_readMap(json, 'counts')),
    );
  }
}

class ContentManifest {
  const ContentManifest({
    required this.schemaVersion,
    required this.exportedAt,
    required this.audioDir,
    required this.chaptersExported,
    required this.totals,
    required this.lessons,
  });

  final String schemaVersion;
  final DateTime? exportedAt;
  final String audioDir;
  final List<int> chaptersExported;
  final ContentTotals totals;
  final List<LessonSummary> lessons;

  factory ContentManifest.fromJson(Map<String, dynamic> json) {
    final exportedRaw = _readString(json, 'exported_at');
    return ContentManifest(
      schemaVersion: _readString(json, 'schema_version', '1.0'),
      exportedAt: exportedRaw.isEmpty ? null : DateTime.tryParse(exportedRaw)?.toUtc(),
      audioDir: _readString(json, 'audio_dir', 'audio'),
      chaptersExported: _readList(json, 'chapters_exported')
          .whereType<num>()
          .map((e) => e.toInt())
          .toList(growable: false),
      totals: ContentTotals.fromJson(_readMap(json, 'totals')),
      lessons: _readList(json, 'lessons')
          .whereType<Map<String, dynamic>>()
          .map(LessonSummary.fromJson)
          .toList(growable: false),
    );
  }
}

class FlashcardItem {
  const FlashcardItem({
    required this.cardId,
    required this.wordEn,
    required this.ipa,
    required this.pos,
    required this.meaningVi,
    required this.exampleEn,
    required this.exampleVi,
    required this.audioFile,
    required this.exampleAudioFile,
  });

  final String cardId;
  final String wordEn;
  final String ipa;
  final String pos;
  final String meaningVi;
  final String exampleEn;
  final String exampleVi;
  final String audioFile;
  final String exampleAudioFile;

  factory FlashcardItem.fromJson(Map<String, dynamic> json) {
    final cardId = _readString(json, 'card_id');
    final fallbackWordAudio = cardId.isEmpty ? '' : '$cardId.mp3';
    final fallbackExAudio = cardId.isEmpty ? '' : '${cardId}_ex.mp3';
    return FlashcardItem(
      cardId: cardId,
      wordEn: _readString(json, 'word_en'),
      ipa: _readString(json, 'ipa'),
      pos: _readString(json, 'pos'),
      meaningVi: _readString(json, 'meaning_vi'),
      exampleEn: _readString(json, 'example_en'),
      exampleVi: _readString(json, 'example_vi'),
      audioFile: _readString(json, 'audio_file', fallbackWordAudio),
      exampleAudioFile: _readString(json, 'example_audio_file', fallbackExAudio),
    );
  }
}

class ShadowingLine {
  const ShadowingLine({
    required this.sentenceId,
    required this.order,
    required this.speaker,
    required this.textEn,
    required this.textVi,
    required this.pronunciationTip,
    required this.audioFile,
  });

  final String sentenceId;
  final int order;
  final String speaker;
  final String textEn;
  final String textVi;
  final String pronunciationTip;
  final String audioFile;

  factory ShadowingLine.fromJson(Map<String, dynamic> json) {
    final sentenceId = _readString(json, 'sentence_id');
    return ShadowingLine(
      sentenceId: sentenceId,
      order: _readInt(json, 'order'),
      speaker: _readString(json, 'speaker', 'A'),
      textEn: _readString(json, 'text_en'),
      textVi: _readString(json, 'text_vi'),
      pronunciationTip: _readString(json, 'pronunciation_tip'),
      audioFile: _readString(json, 'audio_file', sentenceId.isEmpty ? '' : '$sentenceId.mp3'),
    );
  }
}

class ParagraphContent {
  const ParagraphContent({
    required this.paraId,
    required this.titleEn,
    required this.contentEn,
    required this.contentVi,
    required this.keyNote,
    required this.wordCount,
    required this.audioFile,
  });

  final String paraId;
  final String titleEn;
  final String contentEn;
  final String contentVi;
  final String keyNote;
  final int wordCount;
  final String audioFile;

  factory ParagraphContent.fromJson(Map<String, dynamic> json) {
    final paraId = _readString(json, 'para_id');
    return ParagraphContent(
      paraId: paraId,
      titleEn: _readString(json, 'title_en'),
      contentEn: _readString(json, 'content_en'),
      contentVi: _readString(json, 'content_vi'),
      keyNote: _readString(json, 'key_note'),
      wordCount: _readInt(json, 'word_count'),
      audioFile: _readString(json, 'audio_file', paraId.isEmpty ? '' : '$paraId.mp3'),
    );
  }
}

class LessonDetail {
  const LessonDetail({
    required this.lessonId,
    required this.chapter,
    required this.lessonNo,
    required this.subtopic,
    required this.titleEn,
    required this.titleVi,
    required this.status,
    required this.flashcards,
    required this.shadowing,
    required this.paragraph,
  });

  final String lessonId;
  final int chapter;
  final int lessonNo;
  final Subtopic subtopic;
  final String titleEn;
  final String titleVi;
  final String status;
  final List<FlashcardItem> flashcards;
  final List<ShadowingLine> shadowing;
  final ParagraphContent? paragraph;

  factory LessonDetail.fromJson(Map<String, dynamic> json) {
    final rawParagraph = json['paragraph'];
    final shadowing = _readList(json, 'shadowing')
        .whereType<Map<String, dynamic>>()
        .map(ShadowingLine.fromJson)
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    return LessonDetail(
      lessonId: _readString(json, 'lesson_id'),
      chapter: _readInt(json, 'chapter'),
      lessonNo: _readInt(json, 'lesson_no'),
      subtopic: Subtopic.fromJson(_readMap(json, 'subtopic')),
      titleEn: _readString(json, 'title_en'),
      titleVi: _readString(json, 'title_vi'),
      status: _readString(json, 'status'),
      flashcards: _readList(json, 'flashcards')
          .whereType<Map<String, dynamic>>()
          .map(FlashcardItem.fromJson)
          .toList(growable: false),
      shadowing: List<ShadowingLine>.unmodifiable(shadowing),
      paragraph: rawParagraph is Map<String, dynamic>
          ? ParagraphContent.fromJson(rawParagraph)
          : null,
    );
  }
}
