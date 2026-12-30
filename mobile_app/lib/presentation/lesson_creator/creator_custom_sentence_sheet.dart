import 'package:flutter/material.dart';

import '../../theme/lingokit_theme.dart';

Future<String?> showAddCustomSentenceSheet(BuildContext context) async {
  final ctrl = TextEditingController();
  final result = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: LingoKitColors.surfaceLowest,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetCtx) => Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(sheetCtx).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Thêm câu muốn học',
            style: Theme.of(sheetCtx).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            'Nhập câu tiếng Việt, bản dịch tiếng Anh sẽ được Backend AI sinh khi kết nối.',
            style: Theme.of(sheetCtx).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('creator_custom_sentence_input'),
            controller: ctrl,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText:
                  'VD: Tôi bị dị ứng hải sản, quán có món không tôm cua không?',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(sheetCtx).pop(),
                  child: const Text('Hủy'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  key: const Key('creator_confirm_custom_sentence_btn'),
                  onPressed: () {
                    final text = ctrl.text.trim();
                    if (text.isNotEmpty) Navigator.of(sheetCtx).pop(text);
                  },
                  child: const Text('Lưu câu chờ AI'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  ctrl.dispose();
  return result;
}
