part of 'app_state.dart';

/// Uploads and the libraries of the server.
extension AppStateLibraries on AppState {
  Future<void> upload(List<PlatformFile> files, Library library) async {
    final jobs = [for (final file in files) JobInfo(title: file.name, library: library.name)];
    uploads.insertAll(0, jobs);
    uploadsAddedToQueueEvent.broadcast(Value(jobs));
    // several at once (#45), but not too many: a browser holds every file it sends in memory
    await runLimited([for (final (index, file) in files.indexed) (file, jobs[index])], kIsWeb ? 2 : 3, (item) async {
      final (file, job) = item;
      try {
        final upload = await _storage.uploadEbook(file, library: library.source);
        job.progress = 0;
        upload.stream.listen((percent) {
          job.progress = percent / 100;
          fileUploadProgressUpdate.broadcast(Value(job));
        }, onError: (_) {});
        // from here on the import is a task of the server
        await (upload.task ?? upload.book);
        uploads.remove(job);
        unawaited(upload.book.then((_) => load(), onError: (_) => loadTasks()));
      } catch (error) {
        job.error = error.toString();
      }
      fileUploadCompletedOrErrorEvent.broadcast(Value(job));
    });
    unawaited(loadTasks().catchError((_) {}));
  }

  void dismiss(JobInfo upload) {
    uploads.remove(upload);
    jobRemovedEvent.broadcast(Value(upload));
  }

  Future<List<String>> folders() async =>
      (await client!.getFolderContent()).where((name) => !name.startsWith('.')).toList();

  Future<void> createFolder(String path) => client!.createFolder(path);

  Future<void> addLibrary(String name, String path, {bool fetchDetails = false, bool adultContent = false}) async {
    await client!.createLibrary(name, path, fetchDetails: fetchDetails, adultContent: adultContent);
    final known = {for (final library in libraries) library.id};
    await load();
    for (final library in libraries) {
      if (!known.contains(library.id) && !isPinned(library)) togglePin(library);
    }
  }

  Future<void> updateLibrary(
    Library library,
    String name,
    String path, {
    bool? fetchDetails,
    bool? adultContent,
  }) async {
    library.source!
      ..name = name
      ..path = path
      ..fetchDetails = fetchDetails ?? library.source!.fetchDetails
      ..adultContent = adultContent ?? library.source!.adultContent;
    await library.source!.update();
    library.name = name;
    libraryUpdatedEvent.broadcast(Value(library));
  }

  Future<void> removeLibrary(Library library) async {
    await library.source!.delete();
    _pinned.remove(library.id);
    await load();
  }

  Future<void> scan(Library library) async {
    await library.source!.scan();
    await loadTasks();
  }

  Future<void> renewMetadata(Library library) async {
    await library.source!.renewMetadata();
    await loadTasks();
  }

  // -------------------------------------------------------------------------------- tasks and reviews
}
