import 'package:kuebiko_client/kuebiko_client.dart' as api;

/// An import, a scan and so on, or an upload that is still running on this device.
class JobInfo {
  JobInfo({
    required this.title,
    this.type,
    this.format,
    this.status,
    this.progress,
    this.error,
    this.taskId,
    this.library,
  });

  final String title;

  /// `null` for an upload.
  final api.JobType? type;
  final String? format;
  final api.JobStatus? status;
  final String? library;

  /// 0 to 1, `null` while waiting.
  double? progress;
  String? error;
  final String? taskId;

  bool get isDone => status == api.JobStatus.completed;
  bool get hasFailed => error != null || status == api.JobStatus.failed;
}
