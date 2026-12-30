import 'package:flutter/material.dart';

import '../../theme/lingokit_theme.dart';
import 'rag_history_screen.dart';

class RagQaSection extends StatefulWidget {
  const RagQaSection({super.key, required this.hasSelectedPdf});

  final bool hasSelectedPdf;

  @override
  State<RagQaSection> createState() => _RagQaSectionState();
}

class _RagQaSectionState extends State<RagQaSection> {
  final TextEditingController _questionCtrl = TextEditingController();

  static const List<String> _suggestions = <String>[
    'Tóm tắt 3 ý chính của tài liệu PDF này?',
    'Trích các từ vựng chuyên ngành quan trọng?',
    'Gợi ý 3 câu luyện nói ngắn từ trang đầu?',
  ];

  @override
  void dispose() {
    _questionCtrl.dispose();
    super.dispose();
  }

  void _showRagBackendPending() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Hỏi đáp PDF RAG (pgvector + Qwen) sẽ kết nối Backend ở giai đoạn tiếp theo',
          ),
        ),
      );
  }

  void _submitQuestion() {
    final q = _questionCtrl.text.trim();
    if (q.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Vui lòng nhập câu hỏi về tài liệu PDF.')),
        );
      return;
    }
    _showRagBackendPending();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Hỏi đáp RAG & Phát qua Kit',
                  style: theme.textTheme.titleSmall,
                ),
                TextButton.icon(
                  key: const Key('rag_open_history_btn'),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const RagHistoryScreen(),
                    ),
                  ),
                  icon: const Icon(Icons.history_rounded, size: 16),
                  label: const Text('Lịch sử'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: LingoKitColors.mapSky,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: LingoKitColors.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.manage_search_rounded,
                        size: 18,
                        color: LingoKitColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          widget.hasSelectedPdf
                              ? 'PDF đã chọn cục bộ · Chưa lập chỉ mục vector trên server'
                              : 'Chưa có tài liệu PDF nào được lập chỉ mục RAG',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: LingoKitColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Khi kết nối Backend (pgvector + Qwen), câu trả lời sẽ kèm trích dẫn số trang PDF và nút phát giọng nói trực tiếp qua LingoKit.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text('Gợi ý câu hỏi:', style: theme.textTheme.labelSmall),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final suggestion in _suggestions)
                  ActionChip(
                    label: Text(
                      suggestion,
                      style: const TextStyle(fontSize: 12),
                    ),
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      setState(() => _questionCtrl.text = suggestion);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('rag_question_field'),
                    controller: _questionCtrl,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _submitQuestion(),
                    decoration: const InputDecoration(
                      hintText: 'Hỏi về tài liệu PDF...',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.outlined(
                  key: const Key('rag_mic_btn'),
                  tooltip: 'Hỏi bằng giọng nói (Chờ Backend)',
                  visualDensity: VisualDensity.compact,
                  onPressed: _showRagBackendPending,
                  icon: const Icon(Icons.mic_none_rounded, size: 20),
                ),
                const SizedBox(width: 4),
                IconButton.filled(
                  key: const Key('rag_send_btn'),
                  tooltip: 'Gửi câu hỏi RAG',
                  visualDensity: VisualDensity.compact,
                  onPressed: _submitQuestion,
                  icon: const Icon(Icons.send_rounded, size: 18),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
