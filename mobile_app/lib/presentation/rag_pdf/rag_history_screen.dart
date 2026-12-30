import 'package:flutter/material.dart';

import '../../theme/lingokit_theme.dart';

class RagHistoryScreen extends StatelessWidget {
  const RagHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Lịch sử hỏi đáp RAG',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            Text(
              'Trích dẫn PDF & âm thanh đã phát',
              style: TextStyle(
                fontSize: 12,
                color: LingoKitColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: LingoKitColors.pageGradient),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: const BoxDecoration(
                        color: LingoKitColors.mapSky,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.history_toggle_off_rounded,
                        size: 30,
                        color: LingoKitColors.primary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Chưa có lịch sử hỏi đáp RAG',
                      style: theme.textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Hỏi đáp PDF RAG (pgvector + Qwen) sẽ kết nối Backend ở giai đoạn tiếp theo. Lịch sử trích dẫn theo số trang và audio phát qua Kit sẽ hiển thị tại đây.',
                      style: theme.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: const Text('Quay lại Ôn tập RAG'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
