part of "../main.dart";

class RecordingStage extends StatelessWidget {
  const RecordingStage({
    super.key,
    required this.phase,
    required this.take,
    required this.queueIndex,
    required this.queueLength,
    required this.repetitions,
    required this.countdown,
    required this.remaining,
    required this.recordingDuration,
    required this.attemptNumber,
    required this.cameraController,
    required this.participantId,
    required this.onPause,
    required this.onRecordPhrase,
    required this.onKeepTake,
    required this.onRetake,
    required this.onSkip,
    required this.noteController,
    required this.isTestRun,
    required this.phraseTextScale,
    required this.onPhraseTextScaleChanged,
  });

  final RunPhase phase;
  final PhraseTake take;
  final int queueIndex;
  final int queueLength;
  final int repetitions;
  final int countdown;
  final int remaining;
  final int recordingDuration;
  final int attemptNumber;
  final CameraController? cameraController;
  final String participantId;
  final VoidCallback onPause;
  final VoidCallback onRecordPhrase;
  final VoidCallback onKeepTake;
  final VoidCallback onRetake;
  final VoidCallback onSkip;
  final TextEditingController noteController;
  final bool isTestRun;
  final double phraseTextScale;
  final ValueChanged<double> onPhraseTextScaleChanged;

  @override
  Widget build(BuildContext context) {
    final isRecording = phase == RunPhase.recording;
    final showStartCue = isRecording && remaining == recordingDuration;
    final progress = queueLength == 0 ? 0.0 : (queueIndex + 1) / queueLength;
    final phaseLabel = switch (phase) {
      RunPhase.preview => 'Phrase preview',
      RunPhase.countdown => attemptNumber == 1 ? 'Countdown' : 'Auto retake',
      RunPhase.recording =>
        attemptNumber == 1 ? 'Recording' : 'Retake recording',
      RunPhase.saving => 'Saving',
      RunPhase.review => 'Review take',
      _ => 'Session',
    };
    final phaseIcon = switch (phase) {
      RunPhase.preview => Icons.visibility_outlined,
      RunPhase.countdown => Icons.timer_outlined,
      RunPhase.recording => Icons.fiber_manual_record,
      RunPhase.saving => Icons.save_outlined,
      RunPhase.review => Icons.replay_outlined,
      _ => Icons.videocam_outlined,
    };

    return Scaffold(
      backgroundColor: const Color(0xFFF8F7F2),
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            CameraPane(controller: cameraController),
            const Positioned.fill(child: IgnorePointer(child: _FramingGuide())),
            Positioned(
              left: 16,
              right: 16,
              top: 14,
              child: _RecordingTopBar(
                participantId: participantId,
                phaseLabel: phaseLabel,
                phaseIcon: phaseIcon,
                isRecording: isRecording,
                isSaving: phase == RunPhase.saving,
                onPause: onPause,
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              top: 102,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  minHeight: 7,
                  value: progress,
                  backgroundColor: const Color(0xFFD8DDD7),
                  color: isRecording
                      ? Theme.of(context).colorScheme.secondary
                      : Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            if (phase == RunPhase.countdown)
              Center(child: CountdownOverlay(value: countdown)),
            if (isTestRun)
              Positioned(
                left: 16,
                top: 120,
                child: Chip(
                  avatar: const Icon(Icons.science_outlined, size: 18),
                  label: const Text('PRACTICE — NOT EXPORTED'),
                ),
              ),
            Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween<double>(
                      begin: 0.85,
                      end: 1,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: showStartCue
                    ? const StartCueOverlay(key: ValueKey('start-cue'))
                    : const SizedBox.shrink(key: ValueKey('no-start-cue')),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 18,
              child: RecordingOverlayPanel(
                phase: phase,
                take: take,
                queueIndex: queueIndex,
                queueLength: queueLength,
                repetitions: repetitions,
                remaining: remaining,
                attemptNumber: attemptNumber,
                onKeepTake: onKeepTake,
                onRetake: onRetake,
                onRecordPhrase: onRecordPhrase,
                onSkip: onSkip,
                noteController: noteController,
                phraseTextScale: phraseTextScale,
                onPhraseTextScaleChanged: onPhraseTextScaleChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecordingTopBar extends StatelessWidget {
  const _RecordingTopBar({
    required this.participantId,
    required this.phaseLabel,
    required this.phaseIcon,
    required this.isRecording,
    required this.isSaving,
    required this.onPause,
  });

  final String participantId;
  final String phaseLabel;
  final IconData phaseIcon;
  final bool isRecording;
  final bool isSaving;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 400;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 14,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F7F2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD8DDD7)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  compact ? 'Recording' : 'Recording Session',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Color(0xFF17201F),
                    fontSize: compact ? 19 : 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  participantId,
                  style: const TextStyle(
                    color: Color(0xFF56625F),
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 9 : 12,
              vertical: 9,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F1EE),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFC9D8D3)),
            ),
            child: Row(
              children: [
                if (isSaving)
                  SizedBox(
                    width: 19,
                    height: 19,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  )
                else
                  Icon(
                    phaseIcon,
                    color: isRecording
                        ? Theme.of(context).colorScheme.secondary
                        : Theme.of(context).colorScheme.primary,
                    size: 19,
                  ),
                if (!compact) ...[
                  const SizedBox(width: 7),
                  Text(
                    phaseLabel,
                    style: const TextStyle(
                      color: Color(0xFF17201F),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          PressableScale(
            child: IconButton.filledTonal(
              tooltip: 'Pause session',
              onPressed: isSaving ? null : () => _confirmPause(context),
              icon: const Icon(Icons.pause),
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFFE8F1EE),
                foregroundColor: const Color(0xFF17201F),
                side: const BorderSide(color: Color(0xFFC9D8D3)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmPause(BuildContext context) async {
    final pause = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Pause this session?'),
        content: const Text(
          'Accepted clips and your place are saved. Resume this participant from the home screen later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Continue recording'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Pause session'),
          ),
        ],
      ),
    );
    if (pause == true) onPause();
  }
}

class _FramingGuide extends StatelessWidget {
  const _FramingGuide();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: FractionallySizedBox(
        widthFactor: 0.9,
        heightFactor: 0.64,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0xFF08766C), width: 2),
          ),
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F7F2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Keep face and hands in frame',
                style: TextStyle(
                  color: Color(0xFF17201F),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CountdownOverlay extends StatelessWidget {
  const CountdownOverlay({super.key, required this.value});

  final int value;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          // Start from 0.85, not 0 — nothing in the real world pops in from
          // nothing, and a barely-smaller start still reads as an entrance.
          scale: Tween<double>(begin: 0.85, end: 1).animate(animation),
          child: child,
        ),
      ),
      child: Text(
        '$value',
        key: ValueKey(value),
        style: const TextStyle(
          color: Color(0xFF17201F),
          fontSize: 124,
          fontWeight: FontWeight.w900,
          fontFeatures: [FontFeature.tabularFigures()],
          shadows: [
            Shadow(blurRadius: 18, color: Colors.white, offset: Offset(0, 3)),
          ],
        ),
      ),
    );
  }
}

class StartCueOverlay extends StatelessWidget {
  const StartCueOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: const Text(
        'START SIGNING',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.white,
          fontSize: 42,
          fontWeight: FontWeight.w900,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

class RecordingOverlayPanel extends StatelessWidget {
  const RecordingOverlayPanel({
    super.key,
    required this.phase,
    required this.take,
    required this.queueIndex,
    required this.queueLength,
    required this.repetitions,
    required this.remaining,
    required this.attemptNumber,
    required this.onKeepTake,
    required this.onRetake,
    required this.onRecordPhrase,
    required this.onSkip,
    required this.noteController,
    required this.phraseTextScale,
    required this.onPhraseTextScaleChanged,
  });

  final RunPhase phase;
  final PhraseTake take;
  final int queueIndex;
  final int queueLength;
  final int repetitions;
  final int remaining;
  final int attemptNumber;
  final VoidCallback onKeepTake;
  final VoidCallback onRetake;
  final VoidCallback onRecordPhrase;
  final VoidCallback onSkip;
  final TextEditingController noteController;
  final double phraseTextScale;
  final ValueChanged<double> onPhraseTextScaleChanged;

  @override
  Widget build(BuildContext context) {
    final review = phase == RunPhase.review;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F7F2),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD8DDD7)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Phrase ${take.phraseNumber} · Take ${take.repetition} of $repetitions',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF56625F),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (phase == RunPhase.recording)
                Text(
                  '$remaining sec',
                  style: const TextStyle(
                    color: Color(0xFF17201F),
                    fontWeight: FontWeight.w900,
                    fontSize: 22,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
          if (attemptNumber > 1) ...[
            const SizedBox(height: 4),
            const Text(
              'Attempt 2 of 2',
              style: TextStyle(
                color: Color(0xFF56625F),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Text(
            take.phrase.text,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF17201F),
              fontSize: 28 * phraseTextScale,
              fontWeight: FontWeight.w900,
              height: 1.12,
            ),
          ),
          if (phase == RunPhase.preview) ...[
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onRecordPhrase,
              icon: const Icon(Icons.fiber_manual_record),
              label: const Text('Record phrase'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Take a moment to prepare. The countdown starts when you are ready.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF56625F)),
            ),
            Row(
              children: [
                const Icon(Icons.text_fields, color: Color(0xFF56625F)),
                Expanded(
                  child: Slider(
                    value: phraseTextScale,
                    min: 0.85,
                    max: 1.35,
                    onChanged: onPhraseTextScaleChanged,
                  ),
                ),
              ],
            ),
            TextButton.icon(
              onPressed: onSkip,
              icon: const Icon(Icons.skip_next_outlined),
              label: const Text('Skip with reason'),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            '${queueIndex + 1} of $queueLength clips · ${take.phrase.category}',
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFF56625F)),
          ),
          if (review) ...[
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Researcher note (optional)',
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: PressableScale(
                    child: OutlinedButton.icon(
                      onPressed: onRetake,
                      icon: const Icon(Icons.replay_outlined),
                      label: const Text('Retake'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF17201F),
                        side: const BorderSide(color: Color(0xFF87928F)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PressableScale(
                    child: FilledButton.icon(
                      onPressed: onKeepTake,
                      icon: const Icon(Icons.check),
                      label: const Text('Keep take'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class CameraPane extends StatelessWidget {
  const CameraPane({super.key, required this.controller});

  final CameraController? controller;

  @override
  Widget build(BuildContext context) {
    final camera = controller;
    if (camera == null || !camera.value.isInitialized) {
      return const Center(
        child: Text(
          'Camera preview',
          style: TextStyle(
            color: Color(0xFF56625F),
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: camera.value.previewSize!.height,
        height: camera.value.previewSize!.width,
        child: CameraPreview(camera),
      ),
    );
  }
}

class RecordingPromptPanel extends StatelessWidget {
  const RecordingPromptPanel({
    super.key,
    required this.phase,
    required this.take,
    required this.countdown,
    required this.remaining,
    required this.repetitions,
    required this.isRecording,
  });

  final RunPhase phase;
  final PhraseTake take;
  final int countdown;
  final int remaining;
  final int repetitions;
  final bool isRecording;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final phaseLabel = switch (phase) {
      RunPhase.countdown => 'Get ready',
      RunPhase.recording => 'Recording',
      RunPhase.saving => 'Saving',
      _ => 'Session',
    };
    final phaseIcon = switch (phase) {
      RunPhase.countdown => Icons.timer_outlined,
      RunPhase.recording => Icons.fiber_manual_record,
      RunPhase.saving => Icons.save_outlined,
      _ => Icons.videocam_outlined,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  phaseIcon,
                  color: isRecording ? Colors.red : colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(phaseLabel, style: Theme.of(context).textTheme.titleLarge),
                const Spacer(),
                Text(
                  take.phrase.id,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 26),
            Expanded(
              child: Center(
                child: Text(
                  take.phrase.text,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.displaySmall,
                ),
              ),
            ),
            const SizedBox(height: 22),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: phase == RunPhase.countdown
                  ? BigTimer(key: const ValueKey('countdown'), value: countdown)
                  : BigTimer(
                      key: const ValueKey('recording'),
                      value: remaining,
                    ),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                InfoChip(
                  icon: Icons.category_outlined,
                  label: take.phrase.category.isEmpty
                      ? 'uncategorized'
                      : take.phrase.category,
                ),
                InfoChip(
                  icon: Icons.repeat,
                  label: 'Take ${take.repetition} of $repetitions',
                ),
                InfoChip(icon: Icons.schedule, label: '$remaining sec window'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class BigTimer extends StatelessWidget {
  const BigTimer({super.key, required this.value});

  final int value;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 96,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFDDE5DE)),
      ),
      child: Text(
        '$value',
        style: const TextStyle(
          fontSize: 58,
          fontWeight: FontWeight.w900,
          color: Color(0xFF172126),
        ),
      ),
    );
  }
}

class InfoChip extends StatelessWidget {
  const InfoChip({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
