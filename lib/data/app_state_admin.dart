part of 'app_state.dart';

/// Tasks, the review list, users, the profile and devices.
extension AppStateAdmin on AppState {
  /// The jobs of the server. Finished conversions tell which formats a book has.
  Future<void> loadTasks() async {
    final server = this.server;
    if (server == null) return;
    final generation = _generation;
    final running = tasks.where((t) => t.status?.isActive ?? false).map((t) => t.id).toSet();
    final found = await server.getSettings().tasks(state: api.TaskState.all, limit: 100);
    final open = isAdmin ? await server.getSettings().reviews() : const <api.Review>[];
    if (generation != _generation) return;
    tasks = found;
    reviews = open;
    for (final task in found) {
      if (task.type != api.JobType.convert || task.status != api.JobStatus.completed) continue;
      final format = bookFormats.where((f) => f.name == task.format).firstOrNull;
      if (format != null) _books[task.book]?.formats.add(format);
    }
    tasksLoadedEvent.broadcast();
    // an import or a scan may have brought new books
    final done = found.where((t) => running.contains(t.id) && t.status == api.JobStatus.completed);
    if (done.any((t) => t.type != api.JobType.convert)) {
      for (final book in books) {
        book.hasDetails = false;
      }
      await load();
    }
  }

  List<JobInfo> get jobs => [
    ...uploads,
    for (final task in tasks)
      if (task.status != api.JobStatus.needsReview)
        JobInfo(
          title: _books[task.book]?.name ?? task.filename ?? library(task.library ?? -1)?.name ?? '',
          type: task.type,
          format: task.format,
          status: task.status,
          library: library(task.library ?? -1)?.name,
          progress: task.status == api.JobStatus.running ? (task.progress ?? 0) / 100 : null,
          error: task.error,
          taskId: task.id,
        ),
  ];

  Future<void> retry(JobInfo job) async {
    await server!.getSettings().retryTask(job.taskId!);
    await loadTasks();
  }

  Future<void> decide(api.Review review, {int? candidate, api.PdfMode? pdfMode, bool reject = false}) async {
    await server!.getSettings().decideReview(
      review.id,
      reject ? api.ReviewAction.reject : api.ReviewAction.retry,
      candidate: candidate,
      pdfMode: pdfMode,
    );
    await loadTasks();
  }

  // ------------------------------------------------------------------------- users and settings

  Future<List<api.User>> users() => client!.getUsers();

  Future<void> createUser({
    required String name,
    required String email,
    required String password,
    required bool admin,
    List<int> libraries = const [],
    List<int> uploads = const [],
  }) async {
    api.User user = await client!.createUser(
        email,
        name,
        password,
        [admin ? api.User.roleAdmin : api.User.roleUser,],
        null,
        null,
        libraries,
        uploads
    );
    userCreatedEvent.broadcast(Value(user));
  }

  Future<void> updateUser(
    api.User user, {
    String? name,
    String? email,
    String? password,
    bool? admin,
    List<int>? libraries,
    List<int>? uploads,
  }) async {
    if (libraries != null && !AppState._sameIds(libraries, user.libraryIds)) user.libraryIds = libraries;
    if (uploads != null && !AppState._sameIds(uploads, user.uploadLibraryIds)) user.uploadLibraryIds = uploads;
    if (name != null && name != user.name) user.name = name;
    if (email != null && email != user.email) user.email = email;
    if (password != null && password.isNotEmpty) user.newPassword = password;
    if (admin != null && admin != user.isAdmin) user.roles = [admin ? api.User.roleAdmin : api.User.roleUser];
    await user.adminUpdate();
    userUpdatedEvent.broadcast(Value(user));
  }

  Future<void> saveProfile({
    required String name,
    required String email,
    required String anilist,
    required String newPassword,
    required String password,
  }) async {
    final user = await client!.currentUser();
    if (name != user.name) user.name = name;
    if (email != user.email) user.email = email;
    if (anilist != (user.anilistName ?? '')) user.setAnilist(name: anilist);
    if (newPassword.isNotEmpty) user.newPassword = newPassword;
    await user.update(password);
    this.user = user;
    userUpdatedEvent.broadcast(Value(user));
    currentUserChangedEvent.broadcast(Value(user));
  }

  Future<List<api.Device>> devices() => server!.devices();
}
