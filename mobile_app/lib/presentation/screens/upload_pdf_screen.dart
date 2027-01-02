import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/lesson_models.dart';
import '../../data/models/picked_pdf_file.dart';
import '../../state/providers.dart';
import '../../state/upload_notifier.dart';
import '../../theme/lingokit_theme.dart';
import '../rag_pdf/rag_qa_section.dart';
import 'lesson_detail_screen.dart';

class UploadPdfScreen extends ConsumerWidget {
  const UploadPdfScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(uploadNotifierProvider);
    final notifier = ref.read(uploadNotifierProvider.notifier);
    final isMock = ref.watch(isMockRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ôn tập RAG & Tải PDF',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            Text(
              'Tải tài liệu PDF và hỏi đáp trích dẫn',
              style: TextStyle(fontSize: 12, color: LingoKitColors.onSurfaceVariant),
            ),
          ],
        ),
        actions: [
          if (isMock)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: LingoKitColors.goldSurface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: LingoKitColors.goldBorder),
                ),
                child: const Text(
                  'Chế độ demo cục bộ',
                  style: TextStyle(color: LingoKitColors.onTertiaryContainer, fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
            ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: LingoKitColors.pageGradient),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            _buildUploadCard(context, state, notifier, isMock),
            const SizedBox(height: 12),
            _buildStatusSection(context, state, notifier, isMock),
            const SizedBox(height: 12),
            RagQaSection(hasSelectedPdf: state.file != null),
          ],
        ),
      ),
    );
  }

  Widget _buildUploadCard(
    BuildContext context,
    UploadState state,
    UploadNotifier notifier,
    bool isMock,
  ) {
    final theme = Theme.of(context);
    final file = state.file;
    final subtitle = file == null
        ? 'PDF có text layer, tối đa 20 MB'
        : '${(file.sizeBytes / 1024).toStringAsFixed(1)} KB · Đã chọn cục bộ';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Tài liệu PDF ôn tập',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                Text(
                  file == null ? '0 tài liệu' : '1 tài liệu',
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
            const SizedBox(height: 10),
            InkWell(
              key: const Key('pdf_pick_dropzone'),
              borderRadius: BorderRadius.circular(12),
              onTap: state.isBusy ? null : () => _pickPdf(notifier),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: LingoKitColors.mapSky,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: LingoKitColors.primary),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: LingoKitColors.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.upload_file_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            file?.name ?? 'Chọn tệp PDF từ máy',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall,
                          ),
                          Text(subtitle, style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              enabled: !state.isBusy,
              decoration: const InputDecoration(
                labelText: 'Tiêu đề bài học (tùy chọn)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: notifier.updateTitle,
            ),
            const SizedBox(height: 12),
            Text(
              'Chế độ media đầu ra',
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final mode in MediaMode.values)
                  ChoiceChip(
                    label: Text(mode.label),
                    selected: state.mediaMode == mode,
                    onSelected: state.isBusy
                        ? null
                        : (_) => notifier.updateMediaMode(mode),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('pdf_submit_btn'),
                onPressed: state.isBusy ? null : notifier.submit,
                icon: const Icon(Icons.cloud_upload_rounded),
                label: Text(state.isBusy
                    ? 'Đang xử lý...'
                    : (isMock
                        ? 'Chạy thử tạo bài (Demo cục bộ)'
                        : 'Tải lên & Lập chỉ mục PDF')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusSection(
    BuildContext context,
    UploadState state,
    UploadNotifier notifier,
    bool isMock,
  ) {
    if (state.stage == UploadStage.idle) return const SizedBox.shrink();

    if (state.stage == UploadStage.failed) {
      return Card(
        color: LingoKitColors.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                state.errorMessage ?? 'Tải lên thất bại.',
                style: const TextStyle(color: LingoKitColors.onErrorContainer),
              ),
              if (state.file != null) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: notifier.submit,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Thử lại'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${state.phase?.label ?? "Đang xử lý"} (${state.progress}%)',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (isMock)
                  const Chip(
                    label: Text('Demo cục bộ', style: TextStyle(fontSize: 11)),
                    visualDensity: VisualDensity.compact,
                  ),
                if (state.cacheHit)
                  const Chip(
                    label: Text('Cache Hit', style: TextStyle(fontSize: 11)),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: state.progress / 100),
            if (state.stage == UploadStage.completed &&
                state.lessonId != null) ...[
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        LessonDetailScreen(lessonId: state.lessonId!),
                  ),
                ),
                icon: const Icon(Icons.menu_book_rounded),
                label: const Text('Mở bài học 3 bước'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _pickPdf(UploadNotifier notifier) async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final picked = result.files.single;
    notifier.selectFile(PickedPdfFile(
      name: picked.name,
      sizeBytes: picked.size,
      bytes: picked.bytes,
      path: kIsWeb ? null : picked.path,
    ));
  }
}
