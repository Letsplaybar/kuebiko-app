import 'dart:async';

import 'package:event/event.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show JobStatus, JobType;

import '../../data/models/job_info.dart';
import '../../generated/i18n/app_localizations.dart';
import '../../l10n.dart';
import '../../theme/brand.dart';
import '../../theme/kuebiko_colors.dart';
import '../../widget/common/feedback.dart';
import '../../widget/series/review_card.dart';
import 'admin_page.dart';
import '../../data/app_state.dart';

/// The jobs of the server and uploads of this device; for admins also what waits for a decision.
class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  Timer? _timer;
  final AppState state = GetIt.instance<AppState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _refresh());
    // the list itself; the progress of an upload only builds its row again
    state.tasksLoadedEvent.subscribe(_update);
    state.uploadsAddedToQueueEvent.subscribe(_update);
    state.fileUploadCompletedOrErrorEvent.subscribe(_update);
    state.jobRemovedEvent.subscribe(_update);
  }

  void _refresh() {
    if (mounted) state.loadTasks().catchError((_) {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    state.tasksLoadedEvent.unsubscribe(_update);
    state.uploadsAddedToQueueEvent.unsubscribe(_update);
    state.fileUploadCompletedOrErrorEvent.unsubscribe(_update);
    state.jobRemovedEvent.unsubscribe(_update);
    super.dispose();
  }

  void _update(_) {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    final jobs = state.jobs;
    return AdminPage(
      title: l.tasks,
      children: [
        if (state.reviews.isNotEmpty) ...[
          Text(l.toReview, style: text.titleLarge),
          const SizedBox(height: 4),
          Text(l.toReviewHint, style: text.bodySmall),
          const SizedBox(height: 12),
          for (final review in state.reviews) ReviewCard(key: ValueKey(review.id), review: review),
          const SizedBox(height: 20),
          Text(l.history, style: text.titleLarge),
        ],
        if (jobs.isEmpty) Text(l.noTasks),
        for (final job in jobs) _JobRow(job: job),
      ],
    );
  }
}

String _describeJob(AppLocalizations l, JobInfo job) {
  final what = switch (job.type) {
    null => l.jobUpload,
    JobType.import => l.jobImport,
    JobType.scan => l.jobScan,
    JobType.metadataRefresh => l.jobMetadata,
    JobType.convert => l.convertTo((job.format ?? '').toUpperCase()),
  };
  return job.library == null || job.library == job.title ? what : '$what · ${job.library}';
}

class _JobRow extends StatefulWidget {
  const _JobRow({required this.job});

  final JobInfo job;

  @override
  State<_JobRow> createState() => _JobRowState();
}

class _JobRowState extends State<_JobRow> {
  final AppState state = GetIt.instance<AppState>();

  @override
  void initState() {
    super.initState();
    // comes with every percent; an upload keeps its JobInfo, so only that row builds again
    state.fileUploadProgressUpdate.subscribe(_progressed);
  }

  @override
  void dispose() {
    state.fileUploadProgressUpdate.unsubscribe(_progressed);
    super.dispose();
  }

  void _progressed(Value<JobInfo>? args) {
    if (identical(args?.value, widget.job) && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final job = widget.job;
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final progress = job.progress;
    final failed = job.hasFailed;
    final running = progress != null && !job.isDone && !failed;
    final label = failed
        ? l.jobFailed
        : job.isDone
        ? l.jobDone
        : job.status == JobStatus.expired
        ? l.jobExpired
        : running
        ? '${(progress * 100).round()} %'
        : l.jobWaiting;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: KuebikoColors.of(context).hairline)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(job.title, style: text.titleSmall),
                Text(_describeJob(l, job), style: text.bodySmall),
                if (failed && job.error != null)
                  Text(job.error!, style: text.bodySmall?.copyWith(color: scheme.error)),
                if (running) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      color: scheme.brightness == Brightness.dark ? Brand.shadow2 : Brand.highlight,
                      backgroundColor: KuebikoColors.of(context).hairline,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 16),
          Text(label, style: text.titleSmall?.copyWith(color: failed ? scheme.error : null)),
          if (failed && job.taskId != null)
            IconButton(
              tooltip: l.tryAgain,
              icon: const Icon(Icons.refresh),
              onPressed: () => attempt(context, () => state.retry(job)),
            ),
          if (failed && job.taskId == null)
            IconButton(tooltip: l.remove, icon: const Icon(Icons.close), onPressed: () => state.dismiss(job)),
        ],
      ),
    );
  }
}
