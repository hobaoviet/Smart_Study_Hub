import 'package:flutter/material.dart';

import '../../data/content/audio_playback_service.dart';
import '../../theme/lingokit_theme.dart';
import '../screens/upload_pdf_screen.dart';
import 'creator_custom_sentence_sheet.dart';
import 'creator_preview_card.dart';

class LessonCreatorScreen extends StatefulWidget {
  const LessonCreatorScreen({super.key});

  @override
  State<LessonCreatorScreen> createState() => _LessonCreatorScreenState();
}

class _LessonCreatorScreenState extends State<LessonCreatorScreen> {
  final _topicCtrl = TextEditingController();
  final _promptCtrl = TextEditingController();
  final List<String> _customSentences = <String>[];

  String _level = 'B1';
  String _contentType = 'Cả hai';
  String _hubFormat = 'Video MJPEG';
  String _voice = 'Andrew (en-US-AndrewNeural)';
  double _speed = AudioPlaybackService.defaultSpeed;
  int _vocabCount = 10;
  int _dialogueCount = 6;
  String? _validationError;

  @override
  void dispose() {
    _topicCtrl.dispose();
    _promptCtrl.dispose();
    super.dispose();
  }

  List<String> get _parsedSeeds => _promptCtrl.text
      .split(RegExp(r'[,;\n]+'))
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList(growable: false);

  void _onGeneratePressed() {
    if (_topicCtrl.text.trim().length < 3) {
      setState(() => _validationError =
          'Vui lòng nhập tên chủ đề (tối thiểu 3 ký tự).');
      return;
    }
    if (_parsedSeeds.isEmpty) {
      setState(() => _validationError =
          'Vui lòng nhập ít nhất 1 từ hoặc câu tiếng Việt muốn học.');
      return;
    }
    setState(() => _validationError = null);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Chờ kết nối Backend AI'),
        content: const Text(
          'Sinh bài học tự động sẽ kết nối Backend (FastAPI/Qwen) ở giai đoạn tiếp theo.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const UploadPdfScreen(),
                ),
              );
            },
            child: const Text('Sang Tải PDF / RAG'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Về Ch01–Ch02'),
          ),
        ],
      ),
    );
  }

  Future<void> _openAddSentence() async {
    final added = await showAddCustomSentenceSheet(context);
    if (added != null && mounted) {
      setState(() => _customSentences.add(added));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tạo bài học',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            Text(
              'Tùy chỉnh chủ đề, giọng đọc & cấu trúc bài',
              style: TextStyle(fontSize: 12, color: LingoKitColors.onSurfaceVariant),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            key: const Key('creator_shortcut_pdf_btn'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const UploadPdfScreen()),
            ),
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
            label: const Text('PDF'),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: LingoKitColors.pageGradient),
        child: ListView(
          key: const Key('creator_list_view'),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            _buildFormCard(theme),
            const SizedBox(height: 12),
            LessonBlueprintPreviewCard(
              topic: _topicCtrl.text.trim(),
              level: _level,
              contentTypeLabel: _contentType,
              vocabCount: _vocabCount,
              dialogueCount: _dialogueCount,
              voiceLabel: _voice,
              speed: _speed,
              hubFormatLabel: _hubFormat,
              vietnameseSeeds: _parsedSeeds,
              customSentences: _customSentences,
              onAddCustomSentence: _openAddSentence,
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              key: const Key('creator_generate_btn'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _onGeneratePressed,
              icon: const Icon(Icons.auto_awesome_rounded),
              label: const Text('Sinh bài học'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('1. Nhập nội dung', style: theme.textTheme.titleSmall),
            const SizedBox(height: 10),
            TextField(
              key: const Key('creator_topic_field'),
              controller: _topicCtrl,
              onChanged: (_) => setState(() => _validationError = null),
              decoration: const InputDecoration(
                labelText: 'Tên chủ đề / Tiêu đề bài',
                hintText: 'VD: Đặt món tại nhà hàng',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('creator_prompt_field'),
              controller: _promptCtrl,
              maxLines: 3,
              onChanged: (_) => setState(() => _validationError = null),
              decoration: const InputDecoration(
                labelText: 'Từ vựng hoặc câu tiếng Việt muốn học',
                hintText: 'Cách nhau bằng dấu phẩy hoặc xuống dòng...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Text('Trình độ', style: theme.textTheme.labelLarge),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final lvl in const ['A1', 'A2', 'B1', 'B2'])
                  ChoiceChip(
                    label: Text(lvl),
                    selected: _level == lvl,
                    onSelected: (_) => setState(() => _level = lvl),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Nội dung & Số lượng mục tiêu',
                style: theme.textTheme.labelLarge),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final t in const ['Hội thoại', 'Đoạn văn ngắn', 'Cả hai'])
                  ChoiceChip(
                    label: Text(t),
                    selected: _contentType == t,
                    onSelected: (_) => setState(() => _contentType = t),
                    visualDensity: VisualDensity.compact,
                  ),
                ChoiceChip(
                  label: const Text('6 thẻ / 4 câu'),
                  selected: _vocabCount == 6,
                  onSelected: (_) => setState(() {
                    _vocabCount = 6;
                    _dialogueCount = 4;
                  }),
                  visualDensity: VisualDensity.compact,
                ),
                ChoiceChip(
                  label: const Text('10 thẻ / 6 câu'),
                  selected: _vocabCount == 10,
                  onSelected: (_) => setState(() {
                    _vocabCount = 10;
                    _dialogueCount = 6;
                  }),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Giọng đọc & Tốc độ phát (DATA_CONTRACT)',
                style: theme.textTheme.labelLarge),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final v in const [
                  'Andrew (en-US-AndrewNeural)',
                  'Ava (en-US-AvaNeural)',
                ])
                  ChoiceChip(
                    label: Text(v.split(' ').first),
                    selected: _voice == v,
                    onSelected: (_) => setState(() => _voice = v),
                    visualDensity: VisualDensity.compact,
                  ),
                for (final s in AudioPlaybackService.standardSpeeds)
                  ChoiceChip(
                    key: Key('creator_speed_${s}x'),
                    label: Text('${s}x'),
                    selected: (_speed - s).abs() < 0.001,
                    onSelected: (_) => setState(() => _speed = s),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Định dạng phát trên Hub', style: theme.textTheme.labelLarge),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final f in const ['Audio', 'Video MJPEG', 'AI Lip-sync'])
                  ChoiceChip(
                    label: Text(f),
                    selected: _hubFormat == f,
                    onSelected: (_) => setState(() => _hubFormat = f),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            if (_validationError != null) ...[
              const SizedBox(height: 10),
              Text(
                _validationError!,
                key: const Key('creator_validation_error'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: LingoKitColors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
