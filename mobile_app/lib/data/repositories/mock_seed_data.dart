import '../models/device_models.dart';
import '../models/lesson_models.dart';

const String sampleManifestSha256 =
    '7d8f9c2a4b6e1d0f3a5c7e9b1d3f5a7c9e0b2d4f6a8c0e2a4b6d8f0c2e4a6b8d';
const String sampleContentHash =
    'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855';

List<HubDevice> buildMockDevices() => [
      HubDevice(
        deviceId: 'hub_01',
        online: true,
        fw: '1.0.0',
        sdFreeMb: 12400,
        lastSeen: DateTime.utc(2026, 12, 27, 9, 20),
      ),
      HubDevice(
        deviceId: 'hub_02',
        online: false,
        fw: '0.9.8',
        sdFreeMb: 8200,
        lastSeen: DateTime.utc(2026, 12, 27, 8, 45),
      ),
    ];

LessonDetail buildStandupDetail() => const LessonDetail(
      lessonId: 'les_a1b2c3',
      title: 'Daily Standup',
      mediaMode: MediaMode.mjpegVideo,
      durationMs: 185000,
      manifestUrl: '/api/v1/lessons/les_a1b2c3/package/manifest.json',
      manifestSha256: sampleManifestSha256,
      step1Vocab: [
        VocabItem(
          word: 'standup',
          ipa: '/ˈstænd.ʌp/',
          meaning: 'họp nhanh đầu ngày',
          example: 'We have a daily standup at 9 AM.',
        ),
        VocabItem(
          word: 'blocker',
          ipa: '/ˈblɒk.ər/',
          meaning: 'trở ngại làm chậm tiến độ',
          example: 'I have no blockers today.',
        ),
      ],
      step2Dialogue: [
        DialogueSegment(
          segId: 1,
          speaker: 'Alice',
          text: 'Good morning everyone. Let us start our standup.',
          startMs: 1200,
          endMs: 3850,
        ),
        DialogueSegment(
          segId: 2,
          speaker: 'Bob',
          text: 'Yesterday I finished the API contract. No blockers.',
          startMs: 4100,
          endMs: 7900,
        ),
      ],
      step3Practice: [
        PracticeItem(
          prompt: 'Lặp lại câu chào và nêu tiến độ hôm qua.',
          targetSegIds: [1, 2],
        ),
      ],
    );

LessonDetail buildCoffeeDetail() => const LessonDetail(
      lessonId: 'les_d4e5f6',
      title: 'Ordering Coffee',
      mediaMode: MediaMode.audioOnly,
      durationMs: 124000,
      manifestUrl: '/api/v1/lessons/les_d4e5f6/package/manifest.json',
      manifestSha256: sampleManifestSha256,
      step1Vocab: [
        VocabItem(
          word: 'oat milk',
          ipa: '/əʊt mɪlk/',
          meaning: 'sữa yến mạch',
          example: 'Could I get an iced latte with oat milk?',
        ),
      ],
      step2Dialogue: [
        DialogueSegment(
          segId: 1,
          speaker: 'Barista',
          text: 'Hi there, what can I get started for you?',
          startMs: 800,
          endMs: 3200,
        ),
        DialogueSegment(
          segId: 2,
          speaker: 'Guest',
          text: 'One medium cappuccino for here, please.',
          startMs: 3500,
          endMs: 6400,
        ),
      ],
      step3Practice: [
        PracticeItem(
          prompt: 'Đóng vai khách hàng gọi một ly cà phê dùng tại quán.',
          targetSegIds: [2],
        ),
      ],
    );

LessonDetail buildGeneratedDetail({
  required String lessonId,
  required String title,
  required MediaMode mediaMode,
}) =>
    LessonDetail(
      lessonId: lessonId,
      title: title,
      mediaMode: mediaMode,
      durationMs: 95000,
      manifestUrl: '/api/v1/lessons/$lessonId/package/manifest.json',
      manifestSha256: sampleManifestSha256,
      step1Vocab: const [
        VocabItem(
          word: 'summary',
          ipa: '/ˈsʌm.ər.i/',
          meaning: 'bản tóm tắt nội dung',
          example: 'Please read the summary first.',
        ),
      ],
      step2Dialogue: const [
        DialogueSegment(
          segId: 1,
          speaker: 'Tutor',
          text: 'Let us practice the key points from your PDF.',
          startMs: 1000,
          endMs: 4200,
        ),
      ],
      step3Practice: const [
        PracticeItem(
          prompt: 'Đọc theo câu mở đầu với tốc độ tự nhiên.',
          targetSegIds: [1],
        ),
      ],
    );
