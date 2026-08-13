part of "../main.dart";

class PhraseCatalog {
  /// Loads the custom phrase list imported via Storage Settings, if one has
  /// been saved; otherwise falls back to the phrase list bundled with the
  /// app (assets/phrases.csv).
  static Future<List<Phrase>> load() async {
    final customFile = await CollectorStorage().phraseListFile;
    final csv = customFile.existsSync()
        ? await customFile.readAsString()
        : await rootBundle.loadString('assets/phrases.csv');
    return parseCsv(csv);
  }

  /// Same parsing rules used at load time, exposed so imported files can be
  /// validated (row count, required columns) before being saved.
  static List<Phrase> parseCsv(String csv) {
    final lines = csv
        .split(RegExp(r'\r?\n'))
        .where((line) => line.trim().isNotEmpty)
        .toList();
    if (lines.length <= 1) {
      return const [];
    }

    final headers = _splitCsvLine(lines.first);
    final columns = <String, int>{};
    for (var index = 0; index < headers.length; index += 1) {
      columns[_normalizeCsvHeader(headers[index])] = index;
    }

    final idIndex = _findCsvColumn(columns, const [
      'phrase_id',
      'sentence_id',
      'id',
    ]);
    final textIndex = _findCsvColumn(columns, const [
      'phrase_text',
      'sentence_text',
      'text',
      'sentence',
      'phrase',
    ]);
    final categoryIndex = _findCsvColumn(columns, const ['category']);
    final durationIndex = _findCsvColumn(columns, const [
      'duration_seconds',
      'duration',
    ]);

    // Header-based lookup supports both the bundled phrase list and exported
    // timed datasets that include metadata columns before the sentence data.
    // Keep the original positional fallback for older headerless conventions.
    final resolvedIdIndex = idIndex ?? 0;
    final resolvedTextIndex = textIndex ?? 1;
    final resolvedCategoryIndex = categoryIndex ?? 2;
    final resolvedDurationIndex = durationIndex ?? 3;

    return lines
        .skip(1)
        .map((line) {
          final cells = _splitCsvLine(line);
          String cellAt(int index) =>
              index >= 0 && index < cells.length ? cells[index].trim() : '';

          return Phrase(
            id: cellAt(resolvedIdIndex),
            text: cellAt(resolvedTextIndex),
            category: cellAt(resolvedCategoryIndex),
            durationSeconds: int.tryParse(cellAt(resolvedDurationIndex)),
          );
        })
        .where((phrase) => phrase.id.isNotEmpty && phrase.text.isNotEmpty)
        .toList();
  }
}

String _normalizeCsvHeader(String header) {
  return header
      .replaceFirst('\uFEFF', '')
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
}

int? _findCsvColumn(Map<String, int> columns, List<String> aliases) {
  for (final alias in aliases) {
    final index = columns[alias];
    if (index != null) return index;
  }
  return null;
}

List<String> _splitCsvLine(String line) {
  final cells = <String>[];
  final buffer = StringBuffer();
  var inQuotes = false;

  for (var i = 0; i < line.length; i += 1) {
    final char = line[i];
    if (char == '"') {
      if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
        buffer.write('"');
        i += 1;
      } else {
        inQuotes = !inQuotes;
      }
    } else if (char == ',' && !inQuotes) {
      cells.add(buffer.toString());
      buffer.clear();
    } else {
      buffer.write(char);
    }
  }
  cells.add(buffer.toString());
  return cells;
}

class CollectorStorage {
  static const appVersion = '1.0.0';
  static const rootFolderName = 'GhSL_Data';

  Future<Directory> get root async {
    final documents = await _documentsDirectory();
    final directory = Directory('${documents.path}/$rootFolderName');
    if (!directory.existsSync()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  Future<Directory> ensureStructure() async {
    final rootDirectory = await root;
    final phrases = Directory('${rootDirectory.path}/Phrases');
    final participants = Directory('${rootDirectory.path}/Participants');
    final database = await databaseDirectory();

    for (final directory in [phrases, participants, database]) {
      if (!directory.existsSync()) {
        await directory.create(recursive: true);
      }
    }

    final readme = File('${rootDirectory.path}/README.txt');
    if (!readme.existsSync()) {
      await readme.writeAsString(
        'GhSL data collection folder.\n\n'
        'Videos are saved in Phrases/<phrase>/video takes/.\n'
        'Participant and manifest data are saved in database/.\n',
      );
    }

    return rootDirectory;
  }

  Future<Directory> _documentsDirectory() async {
    if (Platform.isAndroid) {
      return Directory('/data/user/0/com.example.data_collector/files');
    }

    final home = Platform.environment['HOME'];
    if (home != null && home.isNotEmpty) {
      if (Platform.isIOS || Platform.isMacOS || Platform.isLinux) {
        return Directory('$home/Documents');
      }
      return Directory(home);
    }

    final userProfile = Platform.environment['USERPROFILE'];
    if (userProfile != null && userProfile.isNotEmpty) {
      return Directory('$userProfile\\Documents');
    }

    return Directory.systemTemp;
  }

  Future<Directory> databaseDirectory() async {
    final directory = Directory('${(await root).path}/database');
    if (!directory.existsSync()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  Future<Directory> participantDirectory(String participantId) async {
    final directory = Directory(
      '${(await root).path}/Participants/$participantId',
    );
    if (!directory.existsSync()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  Future<Directory> phraseVideoDirectory(Phrase phrase) async {
    final directory = Directory(
      '${(await root).path}/Phrases/${_phraseFolderName(phrase)}/video takes',
    );
    if (!directory.existsSync()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  Future<Directory> testVideoDirectory(Phrase phrase) async {
    final directory = Directory(
      '${(await root).path}/Test_Runs/${_phraseFolderName(phrase)}/video takes',
    );
    if (!directory.existsSync()) await directory.create(recursive: true);
    return directory;
  }

  /// Names the file `<participantId>_<NN>[_retake].mp4`, where NN is the
  /// next sequential take number for this participant in this phrase's
  /// folder. Scanning for the count (rather than using the in-session
  /// repetition counter) means numbering continues correctly across
  /// separate "continue session" passes for the same participant, and a
  /// retake naturally reuses the same number: the rejected take's file is
  /// deleted before the retake is recorded (see `_retake` in
  /// CollectionRunScreen), so the rescan reproduces the same count.
  Future<File> videoFile({
    required String participantId,
    required Phrase phrase,
    required int attemptNumber,
    bool isTestRun = false,
  }) async {
    final directory = isTestRun
        ? await testVideoDirectory(phrase)
        : await phraseVideoDirectory(phrase);
    final safeId = _safePathSegment(participantId);
    final existing = directory
        .listSync()
        .whereType<File>()
        .where((file) => file.uri.pathSegments.last.startsWith('${safeId}_'))
        .length;
    final filename = _videoFilename(safeId, existing + 1, attemptNumber);
    return File('${directory.path}/$filename');
  }

  Future<List<File>> participantVideos(String participantId) async {
    final phrasesDirectory = Directory('${(await root).path}/Phrases');
    if (!phrasesDirectory.existsSync()) {
      return const [];
    }
    final files =
        phrasesDirectory.listSync(recursive: true).whereType<File>().where((
          file,
        ) {
          final filename = file.uri.pathSegments.last;
          return filename.toLowerCase().endsWith('.mp4') &&
              filename.startsWith('${_safePathSegment(participantId)}_');
        }).toList()..sort((a, b) => a.path.compareTo(b.path));
    return files;
  }

  Future<List<File>> allVideos() async {
    final phrasesDirectory = Directory('${(await root).path}/Phrases');
    if (!phrasesDirectory.existsSync()) {
      return const [];
    }
    final files =
        phrasesDirectory
            .listSync(recursive: true)
            .whereType<File>()
            .where((file) => file.path.toLowerCase().endsWith('.mp4'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    return files;
  }

  Future<void> saveParticipant(Participant participant) async {
    await participantDirectory(participant.id);
    if (await participantExists(participant.id)) return;
    final file = File('${(await databaseDirectory()).path}/participants.csv');
    final row = [
      participant.id,
      participant.name,
      participant.age.toString(),
      participant.gender,
      participant.region,
      participant.city,
      participant.town,
      participant.dominantHand,
      participant.yearsSigning.toString(),
      participant.consentVersion,
      participant.consentAt.toIso8601String(),
      DateTime.now().toIso8601String(),
    ].map(_csv).join(',');

    if (!file.existsSync()) {
      await file.writeAsString(
        'participant_id,name,age,gender,region,city,town,dominant_hand,years_signing,consent_version,consent_at,created_at\n',
      );
    }
    await file.writeAsString('$row\n', mode: FileMode.append);
    await appendDatabaseRecord({
      'type': 'participant',
      'participant_id': participant.id,
      'name': participant.name,
      'age': participant.age,
      'gender': participant.gender,
      'region': participant.region,
      'city': participant.city,
      'town': participant.town,
      'dominant_hand': participant.dominantHand,
      'years_signing': participant.yearsSigning,
      'consent_version': participant.consentVersion,
      'consent_at': participant.consentAt.toIso8601String(),
      'created_at': DateTime.now().toIso8601String(),
      'app_version': appVersion,
    });
  }

  Future<bool> participantExists(String participantId) async {
    final file = File('${(await databaseDirectory()).path}/participants.csv');
    if (!file.existsSync()) return false;
    final safeId = participantId.trim();
    return (await file.readAsLines()).skip(1).any((line) {
      final firstCell = line.split(',').first.trim();
      return firstCell == safeId || firstCell == '"$safeId"';
    });
  }

  Future<List<Participant>> allParticipants() async {
    final file = File('${(await databaseDirectory()).path}/participants.csv');
    if (!file.existsSync()) return const [];
    final lines = await file.readAsLines();
    if (lines.length <= 1) return const [];

    final byId = <String, Participant>{};
    for (final line in lines.skip(1)) {
      final cells = _splitCsvLine(line);
      if (cells.length < 11 || cells[0].isEmpty) continue;
      byId[cells[0]] = Participant(
        id: cells[0],
        name: cells[1],
        age: int.tryParse(cells[2]) ?? 0,
        gender: cells[3],
        region: cells[4],
        city: cells[5],
        town: cells[6],
        dominantHand: cells[7],
        yearsSigning: int.tryParse(cells[8]) ?? 0,
        consentVersion: cells[9],
        consentAt: DateTime.tryParse(cells[10]) ?? DateTime.now(),
      );
    }
    return byId.values.toList().reversed.toList();
  }

  Future<List<ParticipantSummary>> participantSummaries() async {
    final participants = await allParticipants();
    final phrases = await PhraseCatalog.load();
    final exports = await exportRecords();
    final latestExport = <String, ExportRecord>{};
    for (final record in exports) {
      latestExport.putIfAbsent(record.participantId, () => record);
    }
    return Future.wait(
      participants.map((participant) async {
        final videos = await participantVideos(participant.id);
        DateTime? lastActivity;
        for (final video in videos) {
          final modified = await video.lastModified();
          if (lastActivity == null || modified.isAfter(lastActivity)) {
            lastActivity = modified;
          }
        }
        return ParticipantSummary(
          participant: participant,
          acceptedClips: videos.length,
          lastActivity: lastActivity,
          exportStatus: latestExport[participant.id]?.status ?? 'not_exported',
          collectionComplete: (await collectionCompleteness(
            participant.id,
            phrases,
          )).missingPhraseIds.isEmpty,
        );
      }),
    );
  }

  Future<CollectionCompleteness> collectionCompleteness(
    String participantId,
    List<Phrase> phrases,
  ) async {
    final safeId = _safePathSegment(participantId);
    final file = File(
      '${(await databaseDirectory()).path}/sessions/${safeId}_session.csv',
    );
    final completed = <String>{};
    var accepted = 0;
    if (file.existsSync()) {
      final lines = await file.readAsLines();
      for (final line in lines.skip(1)) {
        final cells = _splitCsvLine(line);
        if (cells.length > 1) {
          completed.add(cells[1]);
          accepted += 1;
        }
      }
    }
    return CollectionCompleteness(
      acceptedClips: accepted,
      completedPhraseIds: completed,
      missingPhraseIds: phrases
          .where((phrase) => !completed.contains(phrase.id))
          .map((phrase) => phrase.id)
          .toList(),
    );
  }

  Future<String> nextParticipantId(String initials) async {
    final file = File('${(await databaseDirectory()).path}/participants.csv');
    var highest = 0;
    if (file.existsSync()) {
      for (final line in await file.readAsLines()) {
        final match = RegExp(
          '^${RegExp.escape(initials)}-(\\d+),',
        ).firstMatch(line);
        final number = int.tryParse(match?.group(1) ?? '');
        if (number != null && number > highest) highest = number;
      }
    }
    return '$initials-${(highest + 1).toString().padLeft(3, '0')}';
  }

  Future<void> appendSessionLog(RecordingLog log) async {
    final sessionsDirectory = Directory(
      '${(await databaseDirectory()).path}/${log.isTestRun ? 'test_sessions' : 'sessions'}',
    );
    if (!sessionsDirectory.existsSync()) {
      await sessionsDirectory.create(recursive: true);
    }
    final file = File(
      '${sessionsDirectory.path}/${log.participantId}_session.csv',
    );
    if (!file.existsSync()) {
      await file.writeAsString(
        'participant_id,phrase_id,phrase_text,category,repetition,attempt,filename,file_path,timestamp,'
        'actual_duration_seconds,prep_countdown_seconds,app_version,run_type,note,accepted\n',
      );
    }

    final row = [
      log.participantId,
      log.phrase.id,
      log.phrase.text,
      log.phrase.category,
      log.repetition.toString(),
      log.attemptNumber.toString(),
      log.filename,
      log.filePath,
      log.timestamp.toIso8601String(),
      (log.actualDuration.inMilliseconds / 1000).toStringAsFixed(2),
      log.prepSeconds.toString(),
      log.appVersion,
      log.isTestRun ? 'test' : 'collection',
      log.note,
      'true',
    ].map(_csv).join(',');

    await file.writeAsString('$row\n', mode: FileMode.append);
  }

  Future<void> removeSessionLogForFile({
    required String participantId,
    required String filePath,
  }) async {
    final file = File(
      '${(await databaseDirectory()).path}/sessions/${_safePathSegment(participantId)}_session.csv',
    );
    if (!file.existsSync()) return;
    final lines = await file.readAsLines();
    if (lines.isEmpty) return;
    final kept = <String>[lines.first];
    for (final line in lines.skip(1)) {
      final cells = _splitCsvLine(line);
      if (cells.length <= 7 || cells[7] != filePath) kept.add(line);
    }
    await file.writeAsString('${kept.join('\n')}\n');
  }

  Future<void> appendVideoTakeRecord(RecordingLog log) async {
    await appendDatabaseRecord({
      'type': 'video_take',
      'participant_id': log.participantId,
      'phrase_id': log.phrase.id,
      'phrase_text': log.phrase.text,
      'category': log.phrase.category,
      'repetition': log.repetition,
      'attempt': log.attemptNumber,
      'filename': log.filename,
      'file_path': log.filePath,
      'timestamp': log.timestamp.toIso8601String(),
      'actual_duration_seconds': (log.actualDuration.inMilliseconds / 1000)
          .toStringAsFixed(2),
      'prep_countdown_seconds': log.prepSeconds,
      'app_version': log.appVersion,
      'run_type': log.isTestRun ? 'test' : 'collection',
      'note': log.note,
    });
  }

  Future<void> appendAuditEvent({
    required String participantId,
    required String event,
    String? phraseId,
    String? reason,
    bool isTestRun = false,
  }) async {
    await appendDatabaseRecord({
      'type': 'audit_event',
      'participant_id': participantId,
      'event': event,
      'phrase_id': phraseId,
      'reason': reason,
      'run_type': isTestRun ? 'test' : 'collection',
      'timestamp': DateTime.now().toUtc().toIso8601String(),
      'app_version': appVersion,
    });
  }

  Future<void> appendDatabaseRecord(Map<String, Object?> record) async {
    final file = File('${(await databaseDirectory()).path}/ghsl_data.jsonl');
    await file.writeAsString('${jsonEncode(record)}\n', mode: FileMode.append);
  }

  Future<File> get phraseListFile async {
    final directory = Directory('${(await databaseDirectory()).path}/phrases');
    if (!directory.existsSync()) await directory.create(recursive: true);
    return File('${directory.path}/phrase_list.csv');
  }

  Future<void> saveCustomPhraseList(String csv) async {
    final file = await phraseListFile;
    await file.writeAsString(csv);
  }

  Future<void> clearCustomPhraseList() async {
    final file = await phraseListFile;
    if (file.existsSync()) await file.delete();
  }

  Future<bool> get hasCustomPhraseList async =>
      (await phraseListFile).existsSync();

  Future<File> get sessionDraftFile async {
    final directory = Directory('${(await databaseDirectory()).path}/drafts');
    if (!directory.existsSync()) await directory.create(recursive: true);
    return File('${directory.path}/session_draft.json');
  }

  Future<void> saveSessionDraft(Map<String, Object?> draft) async {
    final file = await sessionDraftFile;
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(draft));
  }

  Future<Map<String, dynamic>?> loadSessionDraft() async {
    final file = await sessionDraftFile;
    if (!file.existsSync()) return null;
    try {
      final value = jsonDecode(await file.readAsString());
      return value is Map<String, dynamic> ? value : null;
    } on Object {
      return null;
    }
  }

  Future<void> clearSessionDraft() async {
    final file = await sessionDraftFile;
    if (file.existsSync()) await file.delete();
  }

  Future<File> get sessionCheckpointFile async {
    final directory = Directory(
      '${(await databaseDirectory()).path}/checkpoints',
    );
    if (!directory.existsSync()) await directory.create(recursive: true);
    return File('${directory.path}/active_session.json');
  }

  Future<void> saveSessionCheckpoint(Map<String, Object?> checkpoint) async {
    final file = await sessionCheckpointFile;
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(checkpoint),
    );
  }

  Future<Map<String, dynamic>?> loadSessionCheckpoint() async {
    final file = await sessionCheckpointFile;
    if (!file.existsSync()) return null;
    try {
      final value = jsonDecode(await file.readAsString());
      return value is Map<String, dynamic> ? value : null;
    } on Object {
      return null;
    }
  }

  Future<void> clearSessionCheckpoint() async {
    final file = await sessionCheckpointFile;
    if (file.existsSync()) await file.delete();
  }

  Future<Directory> createExportBundle() async {
    final source = await root;
    final stamp = DateTime.now().toUtc().toIso8601String().replaceAll(':', '-');
    final destination = Directory('${source.path}/exports/GhSL_export_$stamp');
    await destination.create(recursive: true);
    final copiedFiles = <String>[];

    Future<void> copyTree(Directory directory, Directory target) async {
      for (final entity in directory.listSync()) {
        if (entity.path == '${source.path}/exports') continue;
        final name = entity.uri.pathSegments.last;
        if (entity is Directory) {
          final child = Directory('${target.path}/$name');
          await child.create(recursive: true);
          await copyTree(entity, child);
        } else if (entity is File) {
          final copied = await entity.copy('${target.path}/$name');
          copiedFiles.add(copied.path.substring(destination.path.length + 1));
        }
      }
    }

    await copyTree(source, destination);
    await File('${destination.path}/export_manifest.json').writeAsString(
      const JsonEncoder.withIndent('  ')
          .convert({
            'format': 'GhSL Collector export',
            'version': 1,
            'created_at': null,
          })
          .replaceFirst(
            '"created_at": null',
            '"created_at": "${DateTime.now().toUtc().toIso8601String()}",\n  "file_count": ${copiedFiles.length}',
          ),
    );
    return destination;
  }

  Future<File> createParticipantZip(
    String participantId, {
    ValueChanged<double>? onProgress,
  }) async {
    onProgress?.call(0);
    final rootDirectory = await root;
    final safeId = _safePathSegment(participantId);
    final videos = await participantVideos(participantId);
    if (videos.isEmpty) {
      throw StateError(
        'No accepted videos found for participant $participantId.',
      );
    }
    final totalBytes = videos.fold<int>(
      0,
      (sum, file) => sum + file.lengthSync(),
    );
    var processedBytes = 0;
    final checksums = <String, String>{};
    final archiveFiles = <(File, String)>[];
    for (final video in videos) {
      final length = await video.length();
      if (length == 0) throw StateError('Video file is empty: ${video.path}');
      final relative = video.path.substring(rootDirectory.path.length + 1);
      checksums[relative] = (await sha256.bind(video.openRead()).first)
          .toString();
      archiveFiles.add((video, relative));
      processedBytes += length;
      onProgress?.call(0.55 * processedBytes / totalBytes);
    }

    final database = await databaseDirectory();
    final exportDirectory = Directory('${rootDirectory.path}/exports');
    await exportDirectory.create(recursive: true);
    final staging = Directory('${exportDirectory.path}/.${safeId}_staging');
    await staging.create(recursive: true);
    final participantFile = File('${database.path}/participants.csv');
    if (participantFile.existsSync()) {
      final lines = await participantFile.readAsLines();
      const exportHeader =
          'participant_id,age,gender,region,city,town,dominant_hand,years_signing,consent_version,consent_at,created_at';
      final matching = <String>[exportHeader];
      for (final line
          in lines.skip(1).where((line) => line.startsWith('$safeId,'))) {
        final cells = _splitCsvLine(line);
        if (cells.length >= 12) {
          matching.add([cells[0], ...cells.sublist(2, 12)].map(_csv).join(','));
        }
      }
      final staged = File('${staging.path}/participant.csv');
      await staged.writeAsString(
        '${matching.where((line) => line.isNotEmpty).join('\n')}\n',
      );
      archiveFiles.add((staged, 'database/participant.csv'));
    }

    final sessionFile = File('${database.path}/sessions/${safeId}_session.csv');
    if (sessionFile.existsSync()) {
      archiveFiles.add((sessionFile, 'database/session.csv'));
    }

    final manifestFile = File('${staging.path}/manifest.json');
    await manifestFile.writeAsString(
      const JsonEncoder.withIndent('  ').convert({
        'participant_id': safeId,
        'protocol_version': 'ghsl-collection-v1',
        'phrase_list_version': 'phrases-v1',
        'device_platform': Platform.operatingSystem,
        'app_version': appVersion,
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'video_count': videos.length,
        'sha256': checksums,
      }),
    );
    archiveFiles.add((manifestFile, 'manifest.json'));
    onProgress?.call(0.65);
    final output = File('${exportDirectory.path}/${safeId}_GhSL_export.zip');
    final encoder = ZipFileEncoder();
    encoder.create(output.path);
    for (var index = 0; index < archiveFiles.length; index += 1) {
      final entry = archiveFiles[index];
      await encoder.addFile(entry.$1, entry.$2);
      onProgress?.call(0.65 + 0.25 * (index + 1) / archiveFiles.length);
    }
    await encoder.close();
    final zipChecksum = (await sha256.bind(output.openRead()).first).toString();
    final verificationCode = _verificationCode(zipChecksum);
    final history = File('${database.path}/export_history.jsonl');
    await history.writeAsString(
      '${jsonEncode({'participant_id': safeId, 'filename': output.path, 'created_at': DateTime.now().toUtc().toIso8601String(), 'video_count': videos.length, 'sha256': zipChecksum, 'verification_code': verificationCode, 'status': 'ready_to_share'})}\n',
      mode: FileMode.append,
    );
    if (staging.existsSync()) await staging.delete(recursive: true);
    onProgress?.call(1);
    return output;
  }

  Future<void> recordExportShared(
    File file,
    String participantId, {
    String status = 'handed_to_share_sheet',
  }) async {
    final history = File(
      '${(await databaseDirectory()).path}/export_history.jsonl',
    );
    final checksum = file.existsSync()
        ? (await sha256.bind(file.openRead()).first).toString()
        : '';
    await history.writeAsString(
      '${jsonEncode({'participant_id': participantId, 'filename': file.path, 'created_at': DateTime.now().toUtc().toIso8601String(), 'status': status, 'sha256': checksum, 'verification_code': _verificationCode(checksum)})}\n',
      mode: FileMode.append,
    );
  }

  Future<List<ExportRecord>> exportRecords() async {
    final file = File(
      '${(await databaseDirectory()).path}/export_history.jsonl',
    );
    if (!file.existsSync()) return const [];
    final records = <ExportRecord>[];
    for (final line in await file.readAsLines()) {
      try {
        final json = jsonDecode(line) as Map<String, dynamic>;
        final checksum = json['sha256'] as String? ?? '';
        records.add(
          ExportRecord(
            participantId: json['participant_id'] as String? ?? '',
            filePath: json['filename'] as String? ?? '',
            createdAt:
                DateTime.tryParse(json['created_at'] as String? ?? '') ??
                DateTime.fromMillisecondsSinceEpoch(0),
            status: json['status'] as String? ?? 'unknown',
            checksum: checksum,
            verificationCode:
                json['verification_code'] as String? ??
                _verificationCode(checksum),
            videoCount: json['video_count'] as int? ?? 0,
          ),
        );
      } on Object {
        // Ignore malformed legacy history rows while keeping valid exports.
      }
    }
    records.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return records;
  }

  Future<ExportRecord?> latestExportFor(String participantId) async {
    for (final record in await exportRecords()) {
      if (record.participantId == participantId) return record;
    }
    return null;
  }

  Future<int> withdrawParticipantData(String participantId) async {
    final safeId = _safePathSegment(participantId);
    var removed = 0;
    for (final folderName in ['Phrases', 'Test_Runs']) {
      final directory = Directory('${(await root).path}/$folderName');
      if (!directory.existsSync()) continue;
      for (final file
          in directory.listSync(recursive: true).whereType<File>()) {
        if (file.uri.pathSegments.last.startsWith('${safeId}_')) {
          await file.delete();
          removed += 1;
        }
      }
    }
    final participantDirectoryPath = Directory(
      '${(await root).path}/Participants/$safeId',
    );
    if (participantDirectoryPath.existsSync()) {
      await participantDirectoryPath.delete(recursive: true);
      removed += 1;
    }
    final database = await databaseDirectory();
    for (final relative in [
      'sessions/${safeId}_session.csv',
      'test_sessions/${safeId}_session.csv',
    ]) {
      final file = File('${database.path}/$relative');
      if (file.existsSync()) {
        await file.delete();
        removed += 1;
      }
    }
    final participantsFile = File('${database.path}/participants.csv');
    if (participantsFile.existsSync()) {
      final lines = await participantsFile.readAsLines();
      await participantsFile.writeAsString(
        '${lines.where((line) => !line.startsWith('$safeId,')).join('\n')}\n',
      );
    }
    final jsonl = File('${database.path}/ghsl_data.jsonl');
    if (jsonl.existsSync()) {
      final kept = <String>[];
      for (final line in await jsonl.readAsLines()) {
        try {
          final record = jsonDecode(line) as Map<String, dynamic>;
          if (record['participant_id'] != safeId) kept.add(line);
        } on Object {
          kept.add(line);
        }
      }
      await jsonl.writeAsString(kept.isEmpty ? '' : '${kept.join('\n')}\n');
    }
    final exportHistory = File('${database.path}/export_history.jsonl');
    if (exportHistory.existsSync()) {
      final kept = <String>[];
      for (final line in await exportHistory.readAsLines()) {
        try {
          final record = jsonDecode(line) as Map<String, dynamic>;
          if (record['participant_id'] != safeId) kept.add(line);
        } on Object {
          kept.add(line);
        }
      }
      await exportHistory.writeAsString(
        kept.isEmpty ? '' : '${kept.join('\n')}\n',
      );
    }
    final checkpoint = await loadSessionCheckpoint();
    if (checkpoint?['participant_id'] == safeId) await clearSessionCheckpoint();
    final exportDirectory = Directory('${(await root).path}/exports');
    if (exportDirectory.existsSync()) {
      for (final file in exportDirectory.listSync().whereType<File>()) {
        if (file.uri.pathSegments.last.startsWith('${safeId}_')) {
          await file.delete();
          removed += 1;
        }
      }
    }
    return removed;
  }

  static String _verificationCode(String checksum) {
    if (checksum.length < 8) return 'PENDING';
    return '${checksum.substring(0, 4).toUpperCase()}-${checksum.substring(4, 8).toUpperCase()}';
  }

  Future<String> storageDescription() async {
    final rootPath = (await root).path;
    if (Platform.isIOS) {
      return 'Files > On My iPhone > GhSL Collector > $rootFolderName';
    }
    return rootPath;
  }

  static String _videoFilename(
    String safeParticipantId,
    int takeIndex,
    int attemptNumber,
  ) {
    final paddedIndex = takeIndex.toString().padLeft(2, '0');
    final suffix = attemptNumber > 1 ? '_retake' : '';
    return '${safeParticipantId}_$paddedIndex$suffix.mp4';
  }

  static String _phraseFolderName(Phrase phrase) {
    final text = _safePathSegment(phrase.text);
    if (text.isEmpty) {
      return _safePathSegment(phrase.id);
    }
    return '${_safePathSegment(phrase.id)}_$text';
  }

  static String _safePathSegment(String value) {
    return value
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
  }

  static String _csv(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }
}
