import '../models/device_models.dart';
import '../models/lesson_models.dart';
import '../models/picked_pdf_file.dart';

abstract interface class StudyRepository {
  Future<List<HubDevice>> getDevices();

  Future<LessonPage> getLessons({int limit = 20, int offset = 0});

  Future<LessonDetail> getLessonDetail(String lessonId);

  Future<UploadResponse> uploadPdf({
    required PickedPdfFile file,
    String? title,
    MediaMode mediaMode = MediaMode.mjpegVideo,
    PickedPdfFile? sourceVideo,
  });

  Future<JobStatus> getJobStatus(String jobId);
}
