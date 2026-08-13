part of "../main.dart";

class CollectionRunScreen extends ConsumerStatefulWidget {
  const CollectionRunScreen({super.key});

  @override
  ConsumerState<CollectionRunScreen> createState() =>
      _CollectionRunScreenState();
}

class _CollectionRunScreenState extends ConsumerState<CollectionRunScreen>
    with WidgetsBindingObserver {
  final _storage = CollectorStorage();
  final _logs = <RecordingLog>[];
  final _failures = <String>[];
  final _elapsed = Stopwatch();
  final _takeStopwatch = Stopwatch();
  final _noteController = TextEditingController();
  CameraController? _cameraController;
  Timer? _timer;
  RecordingLog? _pendingLog;
  late final Participant _participant;
  late final SessionSettings _settings;
  late List<PhraseTake> _queue;
  late int _queueIndex;
  int _countdown = 5;
  int _remaining = 0;
  late int _attemptNumber;
  RunPhase _phase = RunPhase.initializing;
  String? _statusMessage;
  double _phraseTextScale = 1;

  PhraseTake? get _currentTake {
    if (_queueIndex >= _queue.length) {
      return null;
    }
    return _queue[_queueIndex];
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final session = ref.read(sessionControllerProvider).valueOrNull!;
    _participant = session.participant!;
    _settings = session.settings!;
    _queue = _buildQueue(session.phrases);
    _queueIndex = session.queueIndex.clamp(0, _queue.length);
    _attemptNumber = session.attemptNumber.clamp(1, 2);
    final resumeCountdown = session.countdown;
    _countdown = _settings.prepSeconds;
    if (resumeCountdown != null) {
      _countdown = resumeCountdown.clamp(1, _settings.prepSeconds);
    }
    unawaited(_prepareAndStart(initialCountdown: resumeCountdown));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) {
      return;
    }
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      unawaited(_handleInterruption(controller));
    } else if (state == AppLifecycleState.resumed &&
        _phase != RunPhase.complete) {
      unawaited(_initializeCamera());
    }
  }

  Future<void> _handleInterruption(CameraController controller) async {
    _timer?.cancel();
    if (_phase == RunPhase.recording && controller.value.isRecordingVideo) {
      try {
        final interrupted = await controller.stopVideoRecording();
        final file = File(interrupted.path);
        if (file.existsSync()) await file.delete();
      } on Object catch (error) {
        _failures.add('Interrupted recording cleanup: $error');
      }
    }
    await controller.dispose();
    if (!mounted) return;
    _cameraController = null;
    setState(() {
      _phase = RunPhase.error;
      _statusMessage =
          'Session interrupted. Return to the session and retry the current phrase.';
    });
    _saveCheckpoint();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _cameraController?.dispose();
    _noteController.dispose();
    super.dispose();
  }

  List<PhraseTake> _buildQueue(List<Phrase> phrases) {
    final queue = <PhraseTake>[];
    final startIndex = _settings.startPhraseIndex - 1;
    final requestedCount = _settings.isTestRun
        ? _settings.testPhraseCount
        : _settings.phraseCount;
    final phraseLimit = (requestedCount ?? phrases.length - startIndex).clamp(
      1,
      phrases.length - startIndex,
    );
    final endIndex = (startIndex + phraseLimit).clamp(0, phrases.length);
    for (
      var phraseIndex = startIndex;
      phraseIndex < endIndex;
      phraseIndex += 1
    ) {
      for (
        var repetition = 1;
        repetition <= _settings.repetitions;
        repetition += 1
      ) {
        queue.add(
          PhraseTake(
            phrase: phrases[phraseIndex],
            repetition: repetition,
            phraseNumber: phraseIndex + 1,
          ),
        );
      }
    }
    return queue;
  }

  void _saveCheckpoint() {
    unawaited(
      ref
          .read(sessionControllerProvider.notifier)
          .updateRunProgress(
            queueIndex: _queueIndex,
            attemptNumber: _attemptNumber,
            countdown: _countdown,
          ),
    );
  }

  Future<void> _prepareAndStart({int? initialCountdown}) async {
    try {
      await _storage.saveParticipant(_participant);
      await _storage.appendAuditEvent(
        participantId: _participant.id,
        event: 'session_started',
        isTestRun: _settings.isTestRun,
      );
      _saveCheckpoint();
      await _initializeCamera();
      if (!mounted) {
        return;
      }
      _elapsed.start();
      _showPhrasePreview();
    } on CameraException catch (error) {
      _showFatalError('Camera unavailable: ${error.description ?? error.code}');
    } on Object catch (error) {
      _showFatalError('Could not start session: $error');
    }
  }

  Future<void> _initializeCamera() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      throw CameraException('no_camera', 'No camera found on this device');
    }

    final camera = cameras.firstWhere(
      (camera) => camera.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );
    final controller = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: false,
    );
    await controller.initialize();
    if (!mounted) {
      await controller.dispose();
      return;
    }
    setState(() => _cameraController = controller);
  }

  void _showFatalError(String message) {
    if (!mounted) {
      return;
    }
    _timer?.cancel();
    setState(() {
      _phase = RunPhase.error;
      _statusMessage = message;
    });
  }

  void _beginCountdown({int? initialCountdown}) {
    _timer?.cancel();
    setState(() {
      _phase = RunPhase.countdown;
      _countdown = initialCountdown ?? _settings.prepSeconds;
      _remaining = _recordingDurationFor(_currentTake);
      _statusMessage = null;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_countdown <= 1) {
        timer.cancel();
        unawaited(_startRecording());
      } else {
        setState(() => _countdown -= 1);
      }
    });
  }

  void _showPhrasePreview() {
    _timer?.cancel();
    if (_currentTake == null) {
      _completeSession();
      return;
    }
    setState(() {
      _phase = RunPhase.preview;
      _countdown = _settings.prepSeconds;
      _remaining = _recordingDurationFor(_currentTake);
      _statusMessage = null;
    });
    _saveCheckpoint();
  }

  Future<void> _startRecording() async {
    final take = _currentTake;
    final controller = _cameraController;
    if (take == null) {
      _completeSession();
      return;
    }
    if (controller == null || !controller.value.isInitialized) {
      _showFatalError('Camera is not ready.');
      return;
    }

    try {
      await controller.startVideoRecording();
      await HapticFeedback.mediumImpact();
      _takeStopwatch
        ..reset()
        ..start();
      setState(() {
        _phase = RunPhase.recording;
        _remaining = _recordingDurationFor(take);
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (_remaining <= 1) {
          timer.cancel();
          unawaited(_stopRecording());
        } else {
          setState(() => _remaining -= 1);
        }
      });
    } on CameraException catch (error) {
      _failures.add('${take.phrase.id} R${take.repetition}: ${error.code}');
      _advance();
    }
  }

  Future<void> _stopRecording() async {
    final take = _currentTake;
    final controller = _cameraController;
    if (take == null || controller == null) {
      _completeSession();
      return;
    }

    setState(() => _phase = RunPhase.saving);
    try {
      final video = await controller.stopVideoRecording();
      await HapticFeedback.lightImpact();
      _takeStopwatch.stop();
      final timestamp = DateTime.now();
      final target = await _storage.videoFile(
        participantId: _participant.id,
        phrase: take.phrase,
        attemptNumber: _attemptNumber,
        isTestRun: _settings.isTestRun,
      );
      await File(video.path).copy(target.path);

      final savedLength = await target.length();
      final expected = _recordingDurationFor(take);
      final actual = _takeStopwatch.elapsed.inMilliseconds / 1000;
      if (savedLength == 0 || actual < expected * 0.7) {
        if (target.existsSync()) await target.delete();
        throw StateError(
          'Recording validation failed. Expected about $expected seconds but captured ${actual.toStringAsFixed(1)} seconds.',
        );
      }

      final log = RecordingLog(
        participantId: _participant.id,
        phrase: take.phrase,
        repetition: take.repetition,
        attemptNumber: _attemptNumber,
        filename: target.uri.pathSegments.last,
        filePath: target.path,
        timestamp: timestamp,
        actualDuration: _takeStopwatch.elapsed,
        prepSeconds: _settings.prepSeconds,
        appVersion: CollectorStorage.appVersion,
        isTestRun: _settings.isTestRun,
      );
      setState(() {
        _pendingLog = log;
        _phase = RunPhase.review;
      });
      return;
    } on Object catch (error) {
      _failures.add('${take.phrase.id} R${take.repetition}: $error');
    }

    _advance();
  }

  Future<void> _keepTake() async {
    final pending = _pendingLog;
    final log = pending == null
        ? null
        : RecordingLog(
            participantId: pending.participantId,
            phrase: pending.phrase,
            repetition: pending.repetition,
            attemptNumber: pending.attemptNumber,
            filename: pending.filename,
            filePath: pending.filePath,
            timestamp: pending.timestamp,
            actualDuration: pending.actualDuration,
            prepSeconds: pending.prepSeconds,
            appVersion: pending.appVersion,
            isTestRun: pending.isTestRun,
            note: _noteController.text.trim(),
          );
    if (log == null) {
      _advance();
      return;
    }

    setState(() => _phase = RunPhase.saving);
    try {
      // Only accepted takes become part of the dataset. Rejected takes are
      // removed in _retake so they cannot be mistaken for valid samples.
      await _storage.appendVideoTakeRecord(log);
      await _storage.appendSessionLog(log);
      _logs.add(log);
      final replacementPath = _settings.replacementFilePath;
      if (replacementPath != null && replacementPath != log.filePath) {
        await _storage.removeSessionLogForFile(
          participantId: _participant.id,
          filePath: replacementPath,
        );
        final replaced = File(replacementPath);
        if (replaced.existsSync()) await replaced.delete();
        await _storage.appendAuditEvent(
          participantId: _participant.id,
          event: 'video_replaced',
          phraseId: log.phrase.id,
          reason: replacementPath,
        );
      }
      _noteController.clear();
      _pendingLog = null;
      _advance();
    } on Object catch (error) {
      _failures.add('${log.phrase.id} R${log.repetition}: $error');
      _advance();
    }
  }

  Future<void> _retake() async {
    _timer?.cancel();
    final rejected = _pendingLog;
    if (rejected != null) {
      // Keep an audit record even though the rejected media is removed. This
      // lets later analyses distinguish a deliberate retake from a missing
      // or failed recording.
      try {
        await _storage.appendDatabaseRecord({
          'type': 'video_take_rejected',
          'participant_id': rejected.participantId,
          'phrase_id': rejected.phrase.id,
          'repetition': rejected.repetition,
          'attempt': rejected.attemptNumber,
          'filename': rejected.filename,
          'timestamp': rejected.timestamp.toIso8601String(),
          'actual_duration_seconds':
              (rejected.actualDuration.inMilliseconds / 1000).toStringAsFixed(
                2,
              ),
          'app_version': rejected.appVersion,
        });
      } on Object catch (error) {
        _failures.add('${rejected.phrase.id} rejection log: $error');
      }
      final file = File(rejected.filePath);
      if (file.existsSync()) {
        try {
          await file.delete();
        } on Object catch (error) {
          _failures.add('${rejected.phrase.id} cleanup: $error');
        }
      }
    }
    _pendingLog = null;
    _attemptNumber = 2;
    _noteController.clear();
    await _storage.appendAuditEvent(
      participantId: _participant.id,
      event: 'take_rejected',
      phraseId: _currentTake?.phrase.id,
      isTestRun: _settings.isTestRun,
    );
    _saveCheckpoint();
    _showPhrasePreview();
  }

  Future<void> _pauseSession() async {
    _timer?.cancel();
    _elapsed.stop();

    final controller = _cameraController;
    if (_phase == RunPhase.recording &&
        controller != null &&
        controller.value.isRecordingVideo) {
      try {
        final cancelledVideo = await controller.stopVideoRecording();
        final file = File(cancelledVideo.path);
        if (file.existsSync()) {
          await file.delete();
        }
      } on Object catch (error) {
        _failures.add('Cancel cleanup: $error');
      }
    }

    final pending = _pendingLog;
    if (pending != null) {
      final file = File(pending.filePath);
      if (file.existsSync()) await file.delete();
    }
    _pendingLog = null;
    await _storage.appendAuditEvent(
      participantId: _participant.id,
      event: 'session_paused',
      phraseId: _currentTake?.phrase.id,
      isTestRun: _settings.isTestRun,
    );
    _saveCheckpoint();
    if (!mounted) {
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _advance() {
    if (!mounted) {
      return;
    }
    _pendingLog = null;
    _attemptNumber = 1;
    _queueIndex += 1;
    _saveCheckpoint();
    if (_queueIndex >= _queue.length) {
      _completeSession();
    } else {
      _showPhrasePreview();
    }
  }

  Future<void> _skipPhrase() async {
    final take = _currentTake;
    if (take == null) return;
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Skip this phrase?'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Reason for skipping',
            hintText: 'For example: participant unsure',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Go back'),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isNotEmpty) Navigator.of(dialogContext).pop(value);
            },
            child: const Text('Record skip'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason == null) return;
    await _storage.appendAuditEvent(
      participantId: _participant.id,
      event: 'phrase_skipped',
      phraseId: take.phrase.id,
      reason: reason,
      isTestRun: _settings.isTestRun,
    );
    _advance();
  }

  void _completeSession() {
    _timer?.cancel();
    _elapsed.stop();
    unawaited(ref.read(sessionControllerProvider.notifier).completeSession());
    unawaited(
      _storage.appendAuditEvent(
        participantId: _participant.id,
        event: 'session_completed',
        isTestRun: _settings.isTestRun,
      ),
    );
    setState(() => _phase = RunPhase.complete);
  }

  int _recordingDurationFor(PhraseTake? take) {
    if (_settings.replacementFilePath != null) {
      return _settings.defaultDurationSeconds;
    }
    return take?.phrase.durationSeconds ?? _settings.defaultDurationSeconds;
  }

  @override
  Widget build(BuildContext context) {
    final take = _currentTake;
    final isComplete = _phase == RunPhase.complete;
    if (take != null &&
        (_phase == RunPhase.preview ||
            _phase == RunPhase.countdown ||
            _phase == RunPhase.recording ||
            _phase == RunPhase.saving ||
            _phase == RunPhase.review)) {
      return RecordingStage(
        phase: _phase,
        take: take,
        queueIndex: _queueIndex,
        queueLength: _queue.length,
        repetitions: _settings.repetitions,
        countdown: _countdown,
        remaining: _remaining,
        recordingDuration: _recordingDurationFor(take),
        attemptNumber: _attemptNumber,
        cameraController: _cameraController,
        participantId: _participant.id,
        onPause: _pauseSession,
        onRecordPhrase: _beginCountdown,
        onKeepTake: _keepTake,
        onRetake: _retake,
        onSkip: _skipPhrase,
        noteController: _noteController,
        isTestRun: _settings.isTestRun,
        phraseTextScale: _phraseTextScale,
        onPhraseTextScaleChanged: (value) {
          setState(() => _phraseTextScale = value);
        },
      );
    }

    return AppShell(
      compact: true,
      showBackButton: false,
      currentStep: isComplete ? 5 : 3,
      title: isComplete ? 'Session Summary' : 'Recording Session',
      subtitle: _participant.id,
      action: _phase == RunPhase.error || isComplete
          ? OutlinedButton.icon(
              onPressed: () => Navigator.of(context).popUntil((route) {
                return route.isFirst;
              }),
              icon: const Icon(Icons.home_outlined),
              label: const Text('Home'),
            )
          : null,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: switch (_phase) {
          RunPhase.initializing => const SessionLoadingView(),
          RunPhase.error => ErrorView(
            message: _statusMessage ?? 'Unknown error',
          ),
          RunPhase.complete => SummaryView(
            logs: _logs,
            failures: _failures,
            elapsed: _elapsed.elapsed,
            participantId: _participant.id,
            isTestRun: _settings.isTestRun,
          ),
          _ => const SessionLoadingView(),
        },
      ),
    );
  }
}
