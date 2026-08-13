part of "../main.dart";

class StorageSettingsScreen extends StatefulWidget {
  const StorageSettingsScreen({super.key});

  @override
  State<StorageSettingsScreen> createState() => _StorageSettingsScreenState();
}

class _StorageSettingsScreenState extends State<StorageSettingsScreen> {
  final _storage = CollectorStorage();
  late Future<StorageSnapshot> _snapshotFuture;

  @override
  void initState() {
    super.initState();
    _snapshotFuture = _loadSnapshot();
  }

  void _reload() {
    setState(() {
      _snapshotFuture = _loadSnapshot();
    });
  }

  Future<StorageSnapshot> _loadSnapshot() async {
    final root = await _storage.ensureStructure();
    final displayPath = await _storage.storageDescription();
    final videos = await _storage.allVideos();
    final isCustomPhraseList = await _storage.hasCustomPhraseList;
    final phrases = await PhraseCatalog.load();
    return StorageSnapshot(
      root: root,
      displayPath: displayPath,
      videoCount: videos.length,
      phraseCount: phrases.length,
      isCustomPhraseList: isCustomPhraseList,
    );
  }

  Future<void> _loadPhraseListFromFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );
    final picked = result?.files.single;
    if (picked == null) return;

    // Prefer reading from the resolved file path over the plugin's in-memory
    // bytes buffer. For iCloud-backed files that aren't fully downloaded yet,
    // path-based reads go through the OS's normal file-provider APIs (which
    // wait for full materialization); the in-memory bytes path has been
    // observed to hand back a stale/incomplete copy for such files, silently
    // truncating trailing columns (e.g. duration_seconds).
    final path = picked.path;
    final content = path != null
        ? await File(path).readAsString()
        : picked.bytes != null
        ? utf8.decode(picked.bytes!)
        : null;
    if (content == null) return;
    if (!mounted) return;

    final phrases = PhraseCatalog.parseCsv(content);
    if (phrases.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No phrases found. Check the CSV has phrase_id and phrase_text columns.',
          ),
        ),
      );
      return;
    }

    await _storage.saveCustomPhraseList(content);
    if (!mounted) return;
    _reload();
    final missingDurations = phrases
        .where((phrase) => phrase.durationSeconds == null)
        .length;
    final message = missingDurations == 0
        ? 'Loaded ${phrases.length} phrases.'
        : 'Loaded ${phrases.length} phrases, but $missingDurations have no '
              'duration_seconds value and will use the session default.';
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _resetPhraseList() async {
    await _storage.clearCustomPhraseList();
    if (!mounted) return;
    _reload();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Reverted to the default phrase list.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      compact: true,
      currentStep: 1,
      title: 'Settings',
      subtitle: 'Storage',
      child: FutureBuilder<StorageSnapshot>(
        future: _snapshotFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SessionLoadingView();
          }
          if (snapshot.hasError) {
            return ErrorView(
              message: 'Could not read storage settings: ${snapshot.error}',
            );
          }

          final data = snapshot.data!;
          return Column(
            children: [
              SectionPanel(
                icon: Icons.folder_open_outlined,
                title: 'Save location',
                expandChild: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ActionTile(
                      icon: Icons.phone_iphone_outlined,
                      label: 'Files location',
                      value: data.displayPath,
                      actionIcon: Icons.copy,
                      tooltip: 'Copy location',
                      onPressed: () => _copy(context, data.displayPath),
                    ),
                    ActionTile(
                      icon: Icons.folder_outlined,
                      label: 'App path',
                      value: data.root.path,
                      actionIcon: Icons.copy,
                      tooltip: 'Copy app path',
                      onPressed: () => _copy(context, data.root.path),
                    ),
                    StatTile(
                      icon: Icons.video_library_outlined,
                      label: 'Video takes',
                      value: 'GhSL_Data/Phrases/<phrase>/video takes',
                    ),
                    StatTile(
                      icon: Icons.storage_outlined,
                      label: 'Local database',
                      value: 'GhSL_Data/database/ghsl_data.jsonl',
                    ),
                    StatTile(
                      icon: Icons.movie_creation_outlined,
                      label: 'Saved MP4 files found',
                      value: '${data.videoCount}',
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const FileBrowserScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.folder_open_outlined),
                      label: const Text('Browse folders'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SavedVideosScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.video_library_outlined),
                      label: const Text('All saved videos'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ExportQueueScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.outbox_outlined),
                      label: const Text('Export queue'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => _copy(context, data.root.path),
                      icon: const Icon(Icons.copy),
                      label: const Text('Copy folder path'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SectionPanel(
                icon: Icons.playlist_add_check_outlined,
                title: 'Phrase list',
                expandChild: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    StatTile(
                      icon: Icons.source_outlined,
                      label: 'Source',
                      value: data.isCustomPhraseList
                          ? 'Custom (imported CSV)'
                          : 'Default (bundled)',
                    ),
                    StatTile(
                      icon: Icons.format_list_numbered,
                      label: 'Phrases loaded',
                      value: '${data.phraseCount}',
                    ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: _loadPhraseListFromFile,
                      icon: const Icon(Icons.upload_file_outlined),
                      label: const Text('Load phrase list from file'),
                    ),
                    if (data.isCustomPhraseList) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _resetPhraseList,
                        icon: const Icon(Icons.restart_alt),
                        label: const Text('Reset to default phrase list'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _copy(BuildContext context, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Copied to clipboard')));
  }
}

class StorageSnapshot {
  const StorageSnapshot({
    required this.root,
    required this.displayPath,
    required this.videoCount,
    required this.phraseCount,
    required this.isCustomPhraseList,
  });

  final Directory root;
  final String displayPath;
  final int videoCount;
  final int phraseCount;
  final bool isCustomPhraseList;
}

class SummaryView extends StatefulWidget {
  const SummaryView({
    super.key,
    required this.logs,
    required this.failures,
    required this.elapsed,
    required this.participantId,
    this.isTestRun = false,
  });

  final List<RecordingLog> logs;
  final List<String> failures;
  final Duration elapsed;
  final String participantId;
  final bool isTestRun;

  @override
  State<SummaryView> createState() => _SummaryViewState();
}

class _SummaryViewState extends State<SummaryView> {
  double? _zipProgress;

  Future<void> _shareZip() async {
    setState(() => _zipProgress = 0);
    try {
      final storage = CollectorStorage();
      final previous = await storage.latestExportFor(widget.participantId);
      final previousFile = previous == null ? null : File(previous.filePath);
      final file = previousFile != null && previousFile.existsSync()
          ? previousFile
          : await storage.createParticipantZip(
              widget.participantId,
              onProgress: (progress) {
                if (mounted) setState(() => _zipProgress = progress);
              },
            );
      if (!mounted) return;
      final result = await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'GhSL data - ${widget.participantId}',
        text: 'Participant data export for ${widget.participantId}',
      );
      await storage.recordExportShared(
        file,
        widget.participantId,
        status: result.status.name,
      );
      if (!mounted) return;
      final export = await storage.latestExportFor(widget.participantId);
      if (!mounted) return;
      final verified = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Verify transfer'),
          content: Text(
            'Confirm the received file is visible and matches verification code ${export?.verificationCode ?? 'PENDING'}. Keep the local copy until verification succeeds.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Verify later'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Upload verified'),
            ),
          ],
        ),
      );
      if (verified == true) {
        await storage.recordExportShared(
          file,
          widget.participantId,
          status: 'upload_verified_by_researcher',
        );
      }
      if (!mounted) return;
      final size = await file.length();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Export ${result.status.name}: ${(size / (1024 * 1024)).toStringAsFixed(1)} MB, ${widget.logs.length} videos. You can retry sharing this ZIP.',
          ),
        ),
      );
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not prepare export: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _zipProgress = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SectionPanel(
          icon: widget.isTestRun
              ? Icons.science_outlined
              : Icons.done_all_outlined,
          title: widget.isTestRun ? 'Practice complete' : 'Recorded clips',
          expandChild: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${widget.logs.length}',
                style: const TextStyle(
                  fontSize: 58,
                  fontWeight: FontWeight.w900,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              Text('Elapsed time: ${_formatDuration(widget.elapsed)}'),
              const SizedBox(height: 16),
              StatTile(
                icon: Icons.folder_outlined,
                label: 'Video folder',
                value: widget.isTestRun
                    ? '/GhSL_Data/Test_Runs/<phrase>/video takes'
                    : '/GhSL_Data/Phrases/<phrase>/video takes',
              ),
              StatTile(
                icon: Icons.description_outlined,
                label: 'Session CSV',
                value: widget.isTestRun
                    ? 'database/test_sessions/${widget.participantId}_session.csv'
                    : 'database/sessions/${widget.participantId}_session.csv',
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SavedVideosScreen(
                        participantId: widget.participantId,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.video_library_outlined),
                label: const Text('View saved clips'),
              ),
              if (widget.isTestRun) ...[
                const SizedBox(height: 12),
                const Text(
                  'Practice recordings are isolated and never included in participant exports.',
                ),
              ] else if (_zipProgress != null) ...[
                const SizedBox(height: 8),
                LinearProgressIndicator(value: _zipProgress),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 10),
                    Text('Preparing ZIP… ${(_zipProgress! * 100).round()}%'),
                  ],
                ),
              ] else ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _shareZip,
                  icon: const Icon(Icons.cloud_upload_outlined),
                  label: const Text('Share participant ZIP'),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 360,
          child: SectionPanel(
            icon: widget.failures.isEmpty
                ? Icons.verified_outlined
                : Icons.warning_amber_outlined,
            title: widget.failures.isEmpty
                ? 'No save failures'
                : 'Save failures',
            child: widget.failures.isEmpty
                ? const Text('All completed recordings were saved and logged.')
                : ListView.separated(
                    itemCount: widget.failures.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.error_outline),
                      title: Text(widget.failures[index]),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  static String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}

class ExportQueueScreen extends StatefulWidget {
  const ExportQueueScreen({super.key, this.participantId});

  final String? participantId;

  @override
  State<ExportQueueScreen> createState() => _ExportQueueScreenState();
}

class _ExportQueueScreenState extends State<ExportQueueScreen> {
  final _storage = CollectorStorage();
  late Future<List<ExportRecord>> _future;
  double? _progress;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _future = _storage.exportRecords();
  }

  Future<void> _prepare() async {
    final participantId = widget.participantId;
    if (participantId == null) return;
    setState(() => _progress = 0);
    try {
      await _storage.createParticipantZip(
        participantId,
        onProgress: (value) {
          if (mounted) setState(() => _progress = value);
        },
      );
      if (mounted) {
        setState(() {
          _progress = null;
          _reload();
        });
      }
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _progress = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not prepare export: $error')),
      );
    }
  }

  Future<void> _share(ExportRecord record) async {
    final file = File(record.filePath);
    if (!file.existsSync()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'The local ZIP is missing. Build a new export from the participant summary.',
          ),
        ),
      );
      return;
    }
    final result = await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'GhSL data - ${record.participantId}',
      text: 'Verification code: ${record.verificationCode}',
    );
    await _storage.recordExportShared(
      file,
      record.participantId,
      status: result.status.name,
    );
    if (mounted) setState(_reload);
  }

  Future<void> _verify(ExportRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm verified receipt'),
        content: Text(
          'Only confirm after the destination file is present and its code matches ${record.verificationCode}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Not yet'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Code matches'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _storage.recordExportShared(
      File(record.filePath),
      record.participantId,
      status: 'upload_verified_by_researcher',
    );
    if (mounted) setState(_reload);
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      currentStep: 5,
      title: 'Export queue',
      subtitle: 'Send, retry and verify',
      child: FutureBuilder<List<ExportRecord>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SessionLoadingView();
          }
          final latest = <String, ExportRecord>{};
          for (final record in snapshot.data ?? const <ExportRecord>[]) {
            if (widget.participantId != null &&
                record.participantId != widget.participantId) {
              continue;
            }
            latest.putIfAbsent(record.participantId, () => record);
          }
          if (latest.isEmpty) {
            if (widget.participantId == null) {
              return const Text(
                'No participant exports have been prepared yet.',
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'No ZIP has been prepared for ${widget.participantId}.',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Build the participant export, then send or verify it from this screen.',
                ),
                const SizedBox(height: 20),
                if (_progress != null) ...[
                  LinearProgressIndicator(value: _progress),
                  const SizedBox(height: 8),
                  Text('Preparing ZIP… ${(_progress! * 100).round()}%'),
                ] else
                  FilledButton.icon(
                    onPressed: _prepare,
                    icon: const Icon(Icons.archive_outlined),
                    label: const Text('Prepare export ZIP'),
                  ),
              ],
            );
          }
          return Column(
            children: latest.values.map((record) {
              final verified = record.status == 'upload_verified_by_researcher';
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  verified ? Icons.verified_outlined : Icons.outbox_outlined,
                  color: verified
                      ? Theme.of(context).colorScheme.primary
                      : null,
                ),
                title: Text(record.participantId),
                subtitle: Text(
                  '${verified ? 'Verified' : 'Awaiting verification'} · ${record.verificationCode}',
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'share') _share(record);
                    if (value == 'verify') _verify(record);
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'share',
                      child: Text('Send again'),
                    ),
                    if (!verified)
                      const PopupMenuItem(
                        value: 'verify',
                        child: Text('Mark verified'),
                      ),
                  ],
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}

class SavedVideosScreen extends StatelessWidget {
  const SavedVideosScreen({super.key, this.participantId});

  final String? participantId;

  @override
  Widget build(BuildContext context) {
    final storage = CollectorStorage();
    return AppShell(
      compact: true,
      currentStep: 4,
      title: 'Saved Clips',
      subtitle: participantId ?? 'All participants',
      child: FutureBuilder<List<Object>>(
        future: Future.wait<Object>([
          storage.root,
          if (participantId == null)
            storage.allVideos()
          else
            storage.participantVideos(participantId!),
        ]),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SessionLoadingView();
          }
          if (snapshot.hasError) {
            return ErrorView(
              message: 'Could not read saved clips: ${snapshot.error}',
            );
          }

          final directory = snapshot.data![0] as Directory;
          final videos = snapshot.data![1] as List<File>;
          return SizedBox(
            height: 620,
            child: SectionPanel(
              icon: Icons.video_library_outlined,
              title: '${videos.length} saved clips',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatTile(
                    icon: Icons.folder_outlined,
                    label: 'Folder',
                    value: directory.path,
                  ),
                  const Divider(height: 18),
                  Expanded(
                    child: videos.isEmpty
                        ? const Center(child: Text('No saved clips yet.'))
                        : ListView.separated(
                            itemCount: videos.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final file = videos[index];
                              final stat = file.statSync();
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.movie_outlined),
                                title: Text(file.uri.pathSegments.last),
                                subtitle: Text(
                                  '${_formatBytes(stat.size)} • ${file.path}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: IconButton(
                                  tooltip: 'Copy path',
                                  icon: const Icon(Icons.copy),
                                  onPressed: () =>
                                      _copyPath(context, file.path),
                                ),
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => VideoPlaybackScreen(
                                        file: file,
                                        participantId: participantId,
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static String _formatBytes(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (bytes >= 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '$bytes B';
  }

  static void _copyPath(BuildContext context, String path) {
    Clipboard.setData(ClipboardData(text: path));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Video path copied')));
  }
}

class FileBrowserScreen extends StatefulWidget {
  const FileBrowserScreen({super.key, this.initialPath});

  final String? initialPath;

  @override
  State<FileBrowserScreen> createState() => _FileBrowserScreenState();
}

class _FileBrowserScreenState extends State<FileBrowserScreen> {
  final _storage = CollectorStorage();
  late Future<Directory> _currentDirectoryFuture;
  Directory? _rootDirectory;

  @override
  void initState() {
    super.initState();
    _currentDirectoryFuture = _initialDirectory();
  }

  Future<Directory> _initialDirectory() async {
    final root = await _storage.ensureStructure();
    _rootDirectory = root;
    final initialPath = widget.initialPath;
    if (initialPath == null || initialPath.isEmpty) {
      return root;
    }
    return Directory(initialPath);
  }

  void _openDirectory(Directory directory) {
    setState(() {
      _currentDirectoryFuture = Future.value(directory);
    });
  }

  void _goUp(Directory current) {
    final root = _rootDirectory;
    if (root == null || current.path == root.path) {
      return;
    }
    final parent = current.parent;
    if (!parent.path.startsWith(root.path)) {
      return;
    }
    _openDirectory(parent);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Directory>(
      future: _currentDirectoryFuture,
      builder: (context, snapshot) {
        final directory = snapshot.data;
        return AppShell(
          compact: true,
          currentStep: 4,
          title: 'Folders',
          subtitle:
              directory?.uri.pathSegments.lastWhere(
                (segment) => segment.isNotEmpty,
                orElse: () => CollectorStorage.rootFolderName,
              ) ??
              CollectorStorage.rootFolderName,
          action: directory != null
              ? IconButton.outlined(
                  tooltip: 'Up folder',
                  onPressed: () => _goUp(directory),
                  icon: const Icon(Icons.arrow_upward),
                )
              : null,
          child: _BrowserBody(
            snapshot: snapshot,
            onOpenDirectory: _openDirectory,
          ),
        );
      },
    );
  }
}

class _BrowserBody extends StatelessWidget {
  const _BrowserBody({required this.snapshot, required this.onOpenDirectory});

  final AsyncSnapshot<Directory> snapshot;
  final ValueChanged<Directory> onOpenDirectory;

  @override
  Widget build(BuildContext context) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const SessionLoadingView();
    }
    if (snapshot.hasError) {
      return ErrorView(message: 'Could not open folder: ${snapshot.error}');
    }

    final directory = snapshot.data!;
    final entries = directory.existsSync()
        ? (directory.listSync()..sort((a, b) {
            final aDirectory = a is Directory;
            final bDirectory = b is Directory;
            if (aDirectory != bDirectory) {
              return aDirectory ? -1 : 1;
            }
            return a.path.compareTo(b.path);
          }))
        : const <FileSystemEntity>[];

    return SizedBox(
      height: 620,
      child: SectionPanel(
        icon: Icons.folder_open_outlined,
        title: directory.path,
        child: entries.isEmpty
            ? const Center(child: Text('This folder is empty.'))
            : ListView.separated(
                itemCount: entries.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  final isDirectory = entry is Directory;
                  final isVideo =
                      entry is File &&
                      entry.path.toLowerCase().endsWith('.mp4');
                  final name = entry.uri.pathSegments.last;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      isDirectory
                          ? Icons.folder_outlined
                          : isVideo
                          ? Icons.movie_outlined
                          : Icons.insert_drive_file_outlined,
                    ),
                    title: Text(name),
                    subtitle: Text(
                      entry.path,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: IconButton(
                      tooltip: 'Copy path',
                      icon: const Icon(Icons.copy),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: entry.path));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Path copied')),
                        );
                      },
                    ),
                    onTap: () {
                      if (isDirectory) {
                        onOpenDirectory(entry);
                      } else if (isVideo) {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => VideoPlaybackScreen(file: entry),
                          ),
                        );
                      }
                    },
                  );
                },
              ),
      ),
    );
  }
}

class VideoPlaybackScreen extends ConsumerStatefulWidget {
  const VideoPlaybackScreen({
    super.key,
    required this.file,
    this.participantId,
  });

  final File file;
  final String? participantId;

  @override
  ConsumerState<VideoPlaybackScreen> createState() =>
      _VideoPlaybackScreenState();
}

class _VideoPlaybackScreenState extends ConsumerState<VideoPlaybackScreen> {
  late final VideoPlayerController _controller;
  late final Future<void> _initializeFuture;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.file(widget.file);
    _initializeFuture = _controller.initialize();
    _controller.setLooping(false);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _togglePlayback() {
    setState(() {
      if (_controller.value.isPlaying) {
        _controller.pause();
      } else {
        _controller.play();
      }
    });
  }

  Future<void> _startRetake() async {
    final participantId = widget.participantId;
    if (participantId == null) return;
    final phrases = await PhraseCatalog.load();
    final folderName = widget.file.parent.parent.uri.pathSegments.last;
    final phraseIndex = phrases.indexWhere(
      (phrase) => CollectorStorage._phraseFolderName(phrase) == folderName,
    );
    final participants = await CollectorStorage().allParticipants();
    final participant = participants
        .where((value) => value.id == participantId)
        .firstOrNull;
    if (!mounted) return;
    if (phraseIndex < 0 || participant == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not match this video to its participant and phrase.',
          ),
        ),
      );
      return;
    }

    var duration = phrases[phraseIndex].durationSeconds ?? 4;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Retake this video'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(phrases[phraseIndex].text),
              const SizedBox(height: 18),
              NumberStepper(
                label: 'Recording time',
                value: duration,
                min: 2,
                max: 30,
                suffix: 'sec',
                onChanged: (value) => setDialogState(() => duration = value),
              ),
              const SizedBox(height: 10),
              const Text(
                'The original video remains safe until the replacement take is accepted.',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              icon: const Icon(Icons.videocam_outlined),
              label: const Text('Start retake'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    await _controller.pause();
    ref
        .read(sessionControllerProvider.notifier)
        .selectExistingParticipant(participant);
    await ref
        .read(sessionControllerProvider.notifier)
        .startSession(
          SessionSettings(
            repetitions: 1,
            startPhraseIndex: phraseIndex + 1,
            prepSeconds: 5,
            defaultDurationSeconds: duration,
            phraseCount: 1,
            replacementFilePath: widget.file.path,
          ),
          phrases,
        );
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const CollectionRunScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      compact: true,
      currentStep: 4,
      title: 'Video Player',
      subtitle: widget.file.uri.pathSegments.last,
      child: FutureBuilder<void>(
        future: _initializeFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SessionLoadingView();
          }
          if (snapshot.hasError) {
            return ErrorView(
              message: 'Could not play video: ${snapshot.error}',
            );
          }

          return SizedBox(
            height: 620,
            child: SectionPanel(
              icon: Icons.play_circle_outline,
              title: widget.file.uri.pathSegments.last,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ColoredBox(
                      color: Colors.black,
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: _controller.value.aspectRatio,
                          child: VideoPlayer(_controller),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  VideoProgressIndicator(
                    _controller,
                    allowScrubbing: true,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  Row(
                    children: [
                      FilledButton.icon(
                        onPressed: _togglePlayback,
                        icon: Icon(
                          _controller.value.isPlaying
                              ? Icons.pause
                              : Icons.play_arrow,
                        ),
                        label: Text(
                          _controller.value.isPlaying ? 'Pause' : 'Play',
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: widget.file.path),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Video path copied')),
                          );
                        },
                        icon: const Icon(Icons.copy),
                        label: const Text('Copy path'),
                      ),
                    ],
                  ),
                  if (widget.participantId != null) ...[
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: _startRetake,
                      icon: const Icon(Icons.replay_outlined),
                      label: const Text('Retake with new timing'),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
