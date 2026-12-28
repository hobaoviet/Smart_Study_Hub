import '../models/api_error.dart';
import '../models/device_models.dart';
import '../models/lesson_models.dart';
import '../models/picked_pdf_file.dart';
import 'mock_seed_data.dart';
import 'study_repository.dart';

class _MockJob {
  _MockJob({
    required this.jobId,
    required this.lessonId,
    required this.title,
    required this.mediaMode,
  });

  final String jobId;
  final String lessonId;
  final String title;
  final MediaMode mediaMode;
  int pollCount = 0;
}

class MockStudyRepository implements StudyRepository {
  MockStudyRepository({
    bool Function()? isOfflineOverride,
    this.simulateOffline = false,
    this.simulateCacheHit = false,
    this.simulateInvalidPdf = false,
    this.networkDelay = Duration.zero,
  }) : _isOfflineOverride = isOfflineOverride {
    _devices.addAll(buildMockDevices());
    _registerLesson(
      buildStandupDetail(),
      packageSizeBytes: 14205000,
      createdAt: DateTime.utc(2026, 12, 27, 9, 10),
    );
    _registerLesson(
      buildCoffeeDetail(),
      packageSizeBytes: 6420000,
      createdAt: DateTime.utc(2026, 12, 26, 15, 30),
    );
  }

  final bool Function()? _isOfflineOverride;
  bool simulateOffline;
  bool simulateCacheHit;
  bool simulateInvalidPdf;
  Duration networkDelay;

  final List<HubDevice> _devices = [];
  final List<LessonSummary> _lessons = [];
  final Map<String, LessonDetail> _details = {};
  final Map<String, _MockJob> _jobs = {};
  int _seq = 1;

  bool get _isOffline => simulateOffline || (_isOfflineOverride?.call() ?? false);

  Future<void> _guardNetwork() async {
    if (networkDelay > Duration.zero) await Future<void>.delayed(networkDelay);
    if (_isOffline) throw AppException.offline();
  }

  @override
  Future<List<HubDevice>> getDevices() async {
    await _guardNetwork();
    return List<HubDevice>.unmodifiable(_devices);
  }

  @override
  Future<LessonPage> getLessons({int limit = 20, int offset = 0}) async {
    await _guardNetwork();
    final safeOffset = offset < 0 ? 0 : offset;
    final slice = _lessons.skip(safeOffset).take(limit).toList(growable: false);
    return LessonPage(items: slice, total: _lessons.length);
  }

  @override
  Future<LessonDetail> getLessonDetail(String lessonId) async {
    await _guardNetwork();
    final detail = _details[lessonId];
    if (detail == null) {
      throw AppException.server(
        ApiError(code: 'NOT_FOUND', message: 'Không tìm thấy bài học $lessonId'),
      );
    }
    return detail;
  }

  @override
  Future<UploadResponse> uploadPdf({
    required PickedPdfFile file,
    String? title,
    MediaMode mediaMode = MediaMode.mjpegVideo,
    PickedPdfFile? sourceVideo,
  }) async {
    await _guardNetwork();
    if (simulateInvalidPdf || !file.isPdfExtension || file.isEmpty) {
      throw AppException.server(
        const ApiError(
          code: 'INVALID_PDF',
          message: 'PDF rỗng hoặc không có text layer',
        ),
      );
    }
    if (file.exceedsMaxSize) {
      throw AppException.server(
        const ApiError(code: 'FILE_TOO_LARGE', message: 'PDF vượt quá 20 MB'),
      );
    }
    if (simulateCacheHit) {
      return UploadResponse(
        jobId: 'job_cache_${_seq++}',
        lessonId: 'les_a1b2c3',
        contentHash: sampleContentHash,
        cacheHit: true,
        status: JobPhase.completed,
      );
    }
    final id = _seq++;
    final jobId = 'job_$id';
    final lessonId = 'les_new_$id';
    final resolvedTitle = (title == null || title.trim().isEmpty)
        ? file.name.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '')
        : title.trim();
    _jobs[jobId] = _MockJob(
      jobId: jobId,
      lessonId: lessonId,
      title: resolvedTitle,
      mediaMode: mediaMode,
    );
    return UploadResponse(
      jobId: jobId,
      lessonId: lessonId,
      contentHash: sampleContentHash,
      cacheHit: false,
      status: JobPhase.queued,
    );
  }

  @override
  Future<JobStatus> getJobStatus(String jobId) async {
    await _guardNetwork();
    final job = _jobs[jobId];
    if (job == null) {
      throw AppException.server(
        ApiError(code: 'JOB_NOT_FOUND', message: 'Không tìm thấy job $jobId'),
      );
    }
    job.pollCount += 1;
    final (phase, progress) = switch (job.pollCount) {
      1 => (JobPhase.ragScript, 25),
      2 => (JobPhase.ttsAudio, 55),
      3 => (JobPhase.mediaPack, 85),
      _ => (JobPhase.completed, 100),
    };
    if (phase == JobPhase.completed && !_details.containsKey(job.lessonId)) {
      _registerLesson(
        buildGeneratedDetail(
          lessonId: job.lessonId,
          title: job.title,
          mediaMode: job.mediaMode,
        ),
        packageSizeBytes: job.mediaMode == MediaMode.audioOnly ? 3200000 : 9800000,
        createdAt: DateTime.now().toUtc(),
      );
    }
    return JobStatus(
      jobId: job.jobId,
      lessonId: job.lessonId,
      status: phase,
      progress: progress,
      error: null,
      updatedAt: DateTime.now().toUtc(),
    );
  }

  void _registerLesson(
    LessonDetail detail, {
    required int packageSizeBytes,
    required DateTime createdAt,
  }) {
    _details[detail.lessonId] = detail;
    _lessons.insert(
      0,
      LessonSummary(
        lessonId: detail.lessonId,
        title: detail.title,
        mediaMode: detail.mediaMode,
        durationMs: detail.durationMs,
        packageSizeBytes: packageSizeBytes,
        status: 'ready',
        createdAt: createdAt,
      ),
    );
  }
}
