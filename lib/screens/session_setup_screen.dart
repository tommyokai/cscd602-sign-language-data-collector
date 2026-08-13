part of "../main.dart";

class CollectionProtocolScreen extends ConsumerWidget {
  const CollectionProtocolScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final participantId = ref
        .watch(sessionControllerProvider)
        .valueOrNull
        ?.participant
        ?.id;
    return AppShell(
      currentStep: 1,
      title: 'Before recording',
      subtitle: participantId ?? 'Collection protocol',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FieldGuidePanel(),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SessionSetupScreen(),
                ),
              );
            },
            icon: const Icon(Icons.check),
            label: const Text('All checks complete'),
          ),
        ],
      ),
    );
  }
}

class SessionSetupScreen extends ConsumerStatefulWidget {
  const SessionSetupScreen({super.key});

  @override
  ConsumerState<SessionSetupScreen> createState() => _SessionSetupScreenState();
}

class _SessionSetupScreenState extends ConsumerState<SessionSetupScreen> {
  final _startController = TextEditingController(text: '1');
  final _defaultDurationController = TextEditingController(text: '4');
  late Future<List<Phrase>> _phrasesFuture;
  int _repetitions = 3;
  int _prepSeconds = 5;
  bool _isTestRun = false;
  int _testPhraseCount = 5;

  @override
  void initState() {
    super.initState();
    _phrasesFuture = PhraseCatalog.load();
  }

  @override
  void dispose() {
    _startController.dispose();
    _defaultDurationController.dispose();
    super.dispose();
  }

  Future<void> _start(List<Phrase> phrases) async {
    final startPhrase = int.tryParse(_startController.text.trim()) ?? 1;
    final defaultDuration =
        int.tryParse(_defaultDurationController.text.trim()) ?? 4;
    final boundedStart = startPhrase.clamp(1, phrases.length);
    final settings = SessionSettings(
      repetitions: _repetitions,
      startPhraseIndex: boundedStart,
      prepSeconds: _prepSeconds,
      defaultDurationSeconds: defaultDuration.clamp(2, 30),
      isTestRun: _isTestRun,
      testPhraseCount: _isTestRun
          ? _testPhraseCount.clamp(1, phrases.length)
          : null,
    );

    await ref
        .read(sessionControllerProvider.notifier)
        .startSession(settings, phrases);
    if (!mounted) return;

    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const CollectionRunScreen()),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const StorageSettingsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final participantId = ref
        .watch(sessionControllerProvider)
        .valueOrNull
        ?.participant
        ?.id;
    return FutureBuilder<List<Phrase>>(
      future: _phrasesFuture,
      builder: (context, snapshot) {
        final phrases = snapshot.data ?? const <Phrase>[];
        return AppShell(
          currentStep: 2,
          title: 'Session setup',
          subtitle: participantId ?? '',
          action: IconButton(
            tooltip: 'Storage settings',
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
          child: snapshot.connectionState == ConnectionState.waiting
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SessionPlan(
                      phraseCount: _isTestRun
                          ? _testPhraseCount.clamp(1, phrases.length)
                          : phrases.length,
                      repetitions: _repetitions,
                      secondsPerClip:
                          int.tryParse(
                            _defaultDurationController.text.trim(),
                          ) ??
                          4,
                    ),
                    const SizedBox(height: 20),
                    SectionPanel(
                      icon: Icons.tune_outlined,
                      title: 'Run settings',
                      expandChild: false,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          NumberStepper(
                            label: 'Repetitions per phrase',
                            value: _repetitions,
                            min: 1,
                            max: 10,
                            onChanged: (value) {
                              setState(() => _repetitions = value);
                            },
                          ),
                          const SizedBox(height: 12),
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            value: _isTestRun,
                            onChanged: phrases.isEmpty
                                ? null
                                : (value) => setState(() => _isTestRun = value),
                            title: const Text('Test run'),
                            subtitle: const Text(
                              'Practise with a shorter phrase set before the full collection.',
                            ),
                          ),
                          if (_isTestRun) ...[
                            const SizedBox(height: 8),
                            NumberStepper(
                              label: 'Phrases in test run',
                              value: _testPhraseCount.clamp(1, phrases.length),
                              min: 1,
                              max: phrases.length,
                              onChanged: (value) {
                                setState(() => _testPhraseCount = value);
                              },
                            ),
                          ],
                          const SizedBox(height: 12),
                          NumberStepper(
                            label: 'Prep countdown',
                            value: _prepSeconds,
                            min: 3,
                            max: 10,
                            suffix: 'sec',
                            onChanged: (value) {
                              setState(() => _prepSeconds = value);
                            },
                          ),
                          const SizedBox(height: 12),
                          AppTextField(
                            controller: _startController,
                            label: 'Starting phrase index',
                            icon: Icons.skip_next_outlined,
                            keyboardType: TextInputType.number,
                            enabled: false,
                          ),
                          AppTextField(
                            controller: _defaultDurationController,
                            label: 'Default recording window',
                            icon: Icons.timer_outlined,
                            keyboardType: TextInputType.number,
                            suffixText: 'sec',
                            onChanged: (_) => setState(() {}),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      leading: const Icon(Icons.format_list_bulleted),
                      title: const Text('Review phrase list'),
                      subtitle: Text('${phrases.length} timed phrases loaded'),
                      children: [
                        SizedBox(
                          height: 360,
                          child: PhraseListPreview(phrases: phrases),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: phrases.isEmpty ? null : () => _start(phrases),
                      icon: const Icon(Icons.videocam_outlined),
                      label: Text(
                        _isTestRun
                            ? 'Start ${_testPhraseCount.clamp(1, phrases.length) * _repetitions}-clip test run'
                            : 'Start ${phrases.length * _repetitions}-clip session',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'The camera opens after you start. Progress is saved after every accepted clip.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _SessionPlan extends StatelessWidget {
  const _SessionPlan({
    required this.phraseCount,
    required this.repetitions,
    required this.secondsPerClip,
  });

  final int phraseCount;
  final int repetitions;
  final int secondsPerClip;

  @override
  Widget build(BuildContext context) {
    final total = phraseCount * repetitions;
    return Material(
      color: Theme.of(context).colorScheme.primaryContainer,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Icon(
              Icons.video_camera_front_outlined,
              color: Theme.of(context).colorScheme.onPrimaryContainer,
              size: 30,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$total clips planned',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text('$phraseCount phrases · $repetitions takes each'),
                  Text(
                    'About ${((total * (secondsPerClip + 8)) / 60).ceil()} minutes, excluding breaks',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
