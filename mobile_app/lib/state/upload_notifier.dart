import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/api_error.dart';
import '../data/models/lesson_models.dart';
import '../data/models/picked_pdf_file.dart';
import 'providers.dart';

enum UploadStage { idle, uploading, polling, completed, failed }

class UploadState {
  const UploadState({
    this.stage = UploadStage.idle,
    this.file,
    this.title = '',
    this.mediaMode = MediaMode.mjpegVideo,
    this.progress = 0,
    this.phase,
    this.cacheHit = false,
    this.lessonId,
    this.jobId,
    this.errorMessage,
  });

  final UploadStage stage;
  final PickedPdfFile? file;
  final String title;
  final MediaMode mediaMode;
  final int progress;
  final JobPhase? phase;
  final bool cacheHit;
  final String? lessonId;
  final String? jobId;
  final String? errorMessage;

  bool get isBusy =>
      stage == UploadStage.uploading || stage == UploadStage.polling;

  UploadState copyWith({
    UploadStage? stage,
    PickedPdfFile? file,
    bool clearFile = false,
    String? title,
    MediaMode? mediaMode,
    int? progress,
    JobPhase? phase,
    bool clearPhase = false,
    bool? cacheHit,
    String? lessonId,
    bool clearLessonId = false,
    String? jobId,
    bool clearJobId = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return UploadState(
      stage: stage ?? this.stage,
      file: clearFile ? null : (file ?? this.file),
      title: title ?? this.title,
      mediaMode: mediaMode ?? this.mediaMode,
      progress: progress ?? this.progress,
      phase: clearPhase ? null : (phase ?? this.phase),
      cacheHit: cacheHit ?? this.cacheHit,
      lessonId: clearLessonId ? null : (lessonId ?? this.lessonId),
      jobId: clearJobId ? null : (jobId ?? this.jobId),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class UploadNotifier extends AutoDisposeNotifier<UploadState> {
  bool _disposed = false;
  int _runToken = 0;

  @override
  UploadState build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _runToken += 1;
    });
    return const UploadState();
  }

  void selectFile(PickedPdfFile file) {
    final validationError = _validatePdf(file);
    if (validationError != null) {
      state = state.copyWith(
        stage: UploadStage.failed,
        clearFile: true,
        errorMessage: validationError,
        progress: 0,
        clearPhase: true,
      );
      return;
    }
    state = state.copyWith(
      stage: UploadStage.idle,
      file: file,
      clearError: true,
      progress: 0,
      cacheHit: false,
      clearLessonId: true,
      clearJobId: true,
      clearPhase: true,
    );
  }

  void updateTitle(String title) {
    state = state.copyWith(title: title);
  }

  void updateMediaMode(MediaMode mode) {
    state = state.copyWith(mediaMode: mode);
  }

  void reset() {
    _runToken += 1;
    state = const UploadState();
  }

  Future<void> submit({PickedPdfFile? sourceVideo}) async {
    final file = state.file;
    final error = file == null
        ? 'Vui lòng chọn một file PDF trước khi tải lên.'
        : _validatePdf(file);
    if (error != null || file == null) {
      state = state.copyWith(stage: UploadStage.failed, errorMessage: error);
      return;
    }

    final token = ++_runToken;
    state = state.copyWith(
      stage: UploadStage.uploading,
      progress: 5,
      cacheHit: false,
      clearError: true,
      clearLessonId: true,
      clearJobId: true,
      phase: JobPhase.queued,
    );

    try {
      final response = await ref.read(studyRepositoryProvider).uploadPdf(
            file: file,
            title: state.title.trim().isEmpty ? null : state.title.trim(),
            mediaMode: state.mediaMode,
            sourceVideo: sourceVideo,
          );
      if (!_isActive(token)) return;
      await _handleUploadResponse(response, token);
    } on AppException catch (e) {
      if (!_isActive(token)) return;
      state = state.copyWith(stage: UploadStage.failed, errorMessage: e.message);
    } catch (_) {
      if (!_isActive(token)) return;
      state = state.copyWith(
        stage: UploadStage.failed,
        errorMessage: 'Đã xảy ra lỗi không xác định khi tải PDF.',
      );
    }
  }

  Future<void> _handleUploadResponse(UploadResponse response, int token) async {
    if (response.cacheHit || response.status == JobPhase.completed) {
      ref.invalidate(lessonsProvider);
      state = state.copyWith(
        stage: UploadStage.completed,
        cacheHit: response.cacheHit,
        lessonId: response.lessonId,
        jobId: response.jobId,
        phase: JobPhase.completed,
        progress: 100,
        clearError: true,
      );
      return;
    }
    state = state.copyWith(
      stage: UploadStage.polling,
      lessonId: response.lessonId,
      jobId: response.jobId,
      phase: response.status,
      progress: 10,
    );
    await _pollJob(response.jobId, token);
  }

  Future<void> _pollJob(String jobId, int token) async {
    final interval = ref.read(uploadPollIntervalProvider);
    final repo = ref.read(studyRepositoryProvider);
    while (_isActive(token)) {
      await Future<void>.delayed(interval);
      if (!_isActive(token)) return;
      final job = await repo.getJobStatus(jobId);
      if (!_isActive(token)) return;
      if (job.status == JobPhase.completed) {
        ref.invalidate(lessonsProvider);
        state = state.copyWith(
          stage: UploadStage.completed,
          lessonId: job.lessonId,
          phase: job.status,
          progress: 100,
          clearError: true,
        );
        return;
      }
      if (job.status == JobPhase.failed) {
        state = state.copyWith(
          stage: UploadStage.failed,
          phase: job.status,
          progress: job.progress,
          errorMessage: job.error ?? 'Pipeline xử lý bài học thất bại.',
        );
        return;
      }
      state = state.copyWith(
        stage: UploadStage.polling,
        phase: job.status,
        progress: job.progress,
      );
    }
  }

  bool _isActive(int token) => !_disposed && token == _runToken;

  String? _validatePdf(PickedPdfFile file) {
    if (!file.isPdfExtension) {
      return 'Chỉ hỗ trợ tệp định dạng .pdf.';
    }
    if (file.isEmpty) {
      return 'Tệp PDF rỗng. Vui lòng chọn tệp khác.';
    }
    if (file.exceedsMaxSize) {
      return 'Tệp PDF vượt quá giới hạn 20 MB.';
    }
    return null;
  }
}

final uploadNotifierProvider =
    AutoDisposeNotifierProvider<UploadNotifier, UploadState>(
  UploadNotifier.new,
);
