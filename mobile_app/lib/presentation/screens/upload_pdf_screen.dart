import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/lesson_models.dart';
import '../../data/models/picked_pdf_file.dart';
import '../../state/upload_notifier.dart';
import 'lesson_detail_screen.dart';

class UploadPdfScreen extends ConsumerWidget {
  const UploadPdfScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(uploadNotifierProvider);
    final notifier = ref.read(uploadNotifierProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Tải tài liệu PDF')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildFileCard(context, state, notifier),
          const SizedBox(height: 16),
          TextField(
            enabled: !state.isBusy,
            decoration: const InputDecoration(
              labelText: 'Tiêu đề bài học (tùy chọn)',
              border: OutlineInputBorder(),
            ),
            onChanged: notifier.updateTitle,
          ),
          const SizedBox(height: 16),
          Text(
            'Chế độ media đầu ra',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          SegmentedButton<MediaMode>(
            segments: [
              for (final mode in MediaMode.values)
                ButtonSegment(value: mode, label: Text(mode.label)),
            ],
            selected: {state.mediaMode},
            onSelectionChanged: state.isBusy
                ? null
                : (selection) => notifier.updateMediaMode(selection.first),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: state.isBusy ? null : notifier.submit,
            icon: const Icon(Icons.cloud_upload_rounded),
            label: Text(state.isBusy ? 'Đang xử lý...' : 'Tạo bài học'),
          ),
          const SizedBox(height: 20),
          _buildStatusSection(context, state, notifier),
        ],
      ),
    );
  }

  Widget _buildFileCard(
    BuildContext context,
    UploadState state,
    UploadNotifier notifier,
  ) {
    final file = state.file;
    final subtitle = file == null
        ? 'Hỗ trợ PDF có text layer, tối đa 20 MB'
        : '${(file.sizeBytes / 1024).toStringAsFixed(1)} KB';
    return Card(
      child: ListTile(
        leading: const Icon(Icons.picture_as_pdf_rounded),
        title: Text(file?.name ?? 'Chưa chọn tệp PDF'),
        subtitle: Text(subtitle),
        trailing: TextButton(
          onPressed: state.isBusy ? null : () => _pickPdf(notifier),
          child: const Text('Chọn PDF'),
        ),
      ),
    );
  }

  Widget _buildStatusSection(
    BuildContext context,
    UploadState state,
    UploadNotifier notifier,
  ) {
    final colors = Theme.of(context).colorScheme;
    if (state.stage == UploadStage.idle) return const SizedBox.shrink();

    if (state.stage == UploadStage.failed) {
      return Card(
        color: colors.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                state.errorMessage ?? 'Tải lên thất bại.',
                style: TextStyle(color: colors.onErrorContainer),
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
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${state.phase?.label ?? "Đang xử lý"} (${state.progress}%)',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                if (state.cacheHit)
                  const Chip(label: Text('Cache Hit')),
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
    notifier.selectFile(
      PickedPdfFile(
        name: picked.name,
        sizeBytes: picked.size,
        bytes: picked.bytes,
        path: kIsWeb ? null : picked.path,
      ),
    );
  }
}
