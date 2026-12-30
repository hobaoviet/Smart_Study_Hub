String _str(Map<String, dynamic> json, String key, [String fallback = '']) {
  final value = json[key];
  return value is String ? value : fallback;
}

int _int(Map<String, dynamic> json, String key, [int fallback = 0]) {
  final value = json[key];
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

bool _bool(Map<String, dynamic> json, String key, [bool fallback = false]) {
  final value = json[key];
  return value is bool ? value : fallback;
}

Map<String, dynamic> _map(Map<String, dynamic> json, String key) {
  final value = json[key];
  return value is Map<String, dynamic> ? value : const <String, dynamic>{};
}

enum AudioItemType {
  flashcard('flashcard'),
  flashcardExample('flashcard_example'),
  shadowing('shadowing'),
  paragraph('paragraph'),
  unknown('unknown');

  const AudioItemType(this.apiValue);

  final String apiValue;

  static AudioItemType fromApi(String value) {
    for (final item in AudioItemType.values) {
      if (item.apiValue == value) return item;
    }
    return AudioItemType.unknown;
  }
}

class AudioVoices {
  const AudioVoices({
    required this.voiceA,
    required this.voiceB,
    required this.voiceEx,
  });

  final String voiceA;
  final String voiceB;
  final String voiceEx;

  factory AudioVoices.fromJson(Map<String, dynamic> json) {
    final voiceA = _str(json, 'voice_a');
    return AudioVoices(
      voiceA: voiceA,
      voiceB: _str(json, 'voice_b'),
      voiceEx: _str(json, 'voice_ex', voiceA),
    );
  }
}

class AudioRates {
  const AudioRates({
    required this.flashcard,
    required this.flashcardExample,
    required this.shadowing,
    required this.paragraph,
  });

  final String flashcard;
  final String flashcardExample;
  final String shadowing;
  final String paragraph;

  factory AudioRates.fromJson(Map<String, dynamic> json) {
    return AudioRates(
      flashcard: _str(json, 'flashcard', '-8%'),
      flashcardExample: _str(json, 'flashcard_example', '-3%'),
      shadowing: _str(json, 'shadowing', '-5%'),
      paragraph: _str(json, 'paragraph', '-8%'),
    );
  }
}

class AudioEncoding {
  const AudioEncoding({
    required this.normalizedWithFfmpeg,
    required this.codec,
    required this.channels,
    required this.sampleRateHz,
    required this.bitrateKbps,
  });

  final bool normalizedWithFfmpeg;
  final String codec;
  final int channels;
  final int sampleRateHz;
  final int bitrateKbps;

  factory AudioEncoding.fromJson(Map<String, dynamic> json) {
    return AudioEncoding(
      normalizedWithFfmpeg: _bool(json, 'normalized_with_ffmpeg'),
      codec: _str(json, 'codec', 'mp3'),
      channels: _int(json, 'channels', 1),
      sampleRateHz: _int(json, 'sample_rate_hz', 24000),
      bitrateKbps: _int(json, 'bitrate_kbps', 48),
    );
  }
}

class AudioTotals {
  const AudioTotals({
    required this.files,
    required this.sizeBytes,
    required this.durationMs,
  });

  final int files;
  final int sizeBytes;
  final int durationMs;

  factory AudioTotals.fromJson(Map<String, dynamic> json) {
    return AudioTotals(
      files: _int(json, 'files'),
      sizeBytes: _int(json, 'size_bytes'),
      durationMs: _int(json, 'duration_ms'),
    );
  }
}

class AudioMeta {
  const AudioMeta({
    required this.fileName,
    required this.path,
    required this.type,
    required this.lessonId,
    required this.speaker,
    required this.durationMs,
    required this.sizeBytes,
  });

  final String fileName;
  final String path;
  final AudioItemType type;
  final String lessonId;
  final String speaker;
  final int durationMs;
  final int sizeBytes;

  factory AudioMeta.fromJson(String fileName, Map<String, dynamic> json) {
    return AudioMeta(
      fileName: fileName,
      path: _str(json, 'path'),
      type: AudioItemType.fromApi(_str(json, 'type')),
      lessonId: _str(json, 'lesson_id'),
      speaker: _str(json, 'speaker', 'A'),
      durationMs: _int(json, 'duration_ms'),
      sizeBytes: _int(json, 'size_bytes'),
    );
  }
}

class AudioManifest {
  const AudioManifest({
    required this.generatedAt,
    required this.voices,
    required this.rates,
    required this.encoding,
    required this.totals,
    required this.items,
  });

  final DateTime? generatedAt;
  final AudioVoices voices;
  final AudioRates rates;
  final AudioEncoding encoding;
  final AudioTotals totals;
  final Map<String, AudioMeta> items;

  factory AudioManifest.fromJson(Map<String, dynamic> json) {
    final generatedRaw = _str(json, 'generated_at');
    final rawItems = _map(json, 'items');
    final parsedItems = <String, AudioMeta>{};
    for (final entry in rawItems.entries) {
      if (entry.value is Map<String, dynamic>) {
        parsedItems[entry.key] = AudioMeta.fromJson(
          entry.key,
          entry.value as Map<String, dynamic>,
        );
      }
    }
    return AudioManifest(
      generatedAt:
          generatedRaw.isEmpty ? null : DateTime.tryParse(generatedRaw)?.toUtc(),
      voices: AudioVoices.fromJson(_map(json, 'voices')),
      rates: AudioRates.fromJson(_map(json, 'rates')),
      encoding: AudioEncoding.fromJson(_map(json, 'encoding')),
      totals: AudioTotals.fromJson(_map(json, 'totals')),
      items: Map<String, AudioMeta>.unmodifiable(parsedItems),
    );
  }
}
