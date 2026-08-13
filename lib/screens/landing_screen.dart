part of "../main.dart";

const ghanaRegions = <String>[
  'Ahafo',
  'Ashanti',
  'Bono',
  'Bono East',
  'Central',
  'Eastern',
  'Greater Accra',
  'North East',
  'Northern',
  'Oti',
  'Savannah',
  'Upper East',
  'Upper West',
  'Volta',
  'Western',
  'Western North',
];

class LandingScreen extends ConsumerStatefulWidget {
  const LandingScreen({super.key});

  @override
  ConsumerState<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends ConsumerState<LandingScreen> {
  late Future<List<ParticipantSummary>> _participantsFuture;
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _participantsFuture = CollectorStorage().participantSummaries();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _start(BuildContext context, {bool keepDraft = false}) async {
    if (!keepDraft) {
      await ref.read(sessionControllerProvider.notifier).clearDraft();
    }
    if (!context.mounted) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const HomeScreen()));
    if (mounted) {
      setState(() {
        _participantsFuture = CollectorStorage().participantSummaries();
      });
    }
  }

  Future<void> _resume(BuildContext context) async {
    await ref.read(sessionControllerProvider.notifier).resumeFromCheckpoint();
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const CollectionRunScreen()),
    );
  }

  Future<void> _openParticipant(ParticipantSummary summary) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ParticipantDetailScreen(summary: summary),
      ),
    );
    if (mounted) {
      setState(() {
        _participantsFuture = CollectorStorage().participantSummaries();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionAsync = ref.watch(sessionControllerProvider);

    return sessionAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) =>
          Scaffold(body: ErrorView(message: 'Could not load session: $error')),
      data: (session) {
        final hasDraft = session.participantDraft != null;
        final hasCheckpoint =
            session.hasCheckpoint && session.participant != null;
        return AppShell(
          currentStep: 0,
          title: 'GhSL Collector',
          subtitle: 'Ready for field collection',
          action: IconButton(
            tooltip: 'Storage settings',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const StorageSettingsScreen(),
              ),
            ),
            icon: const Icon(Icons.settings_outlined),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Participants',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Choose a previous participant to continue, or register someone new.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => _start(context),
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('Register new participant'),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _searchController,
                onChanged: (value) =>
                    setState(() => _query = value.trim().toLowerCase()),
                decoration: const InputDecoration(
                  labelText: 'Search participants',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 14),
              FutureBuilder<List<ParticipantSummary>>(
                future: _participantsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final summaries =
                      snapshot.data ?? const <ParticipantSummary>[];
                  final participants = summaries.where((summary) {
                    final participant = summary.participant;
                    return _query.isEmpty ||
                        participant.name.toLowerCase().contains(_query) ||
                        participant.id.toLowerCase().contains(_query);
                  }).toList();
                  if (summaries.isEmpty) {
                    return const Text('No previous participants yet.');
                  }
                  if (participants.isEmpty) {
                    return const Text('No participants match that search.');
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Previous participants',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      ...participants.map(
                        (summary) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            child: Text(
                              SessionController.initialsFor(
                                summary.participant.name,
                              ),
                            ),
                          ),
                          title: Text(summary.participant.name),
                          subtitle: Text(
                            '${summary.participant.id} · ${summary.acceptedClips} clips · ${_exportLabel(summary.exportStatus)}',
                          ),
                          trailing: summary.collectionComplete
                              ? IconButton(
                                  tooltip: 'View participant export',
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => ExportQueueScreen(
                                        participantId: summary.participant.id,
                                      ),
                                    ),
                                  ),
                                  icon: const Icon(Icons.archive_outlined),
                                )
                              : const Icon(Icons.chevron_right),
                          onTap: () => _openParticipant(summary),
                        ),
                      ),
                    ],
                  );
                },
              ),
              if (hasCheckpoint) ...[
                const SizedBox(height: 26),
                Text(
                  'Active recording',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                _ResumePanel(
                  participantId: session.participant!.id,
                  completedClips: session.queueIndex,
                  onResume: () => _resume(context),
                ),
              ],
              if (hasDraft) ...[
                const SizedBox(height: 26),
                Text(
                  'Saved participant draft',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => _start(context, keepDraft: true),
                  icon: const Icon(Icons.restore),
                  label: const Text('Continue participant setup'),
                ),
              ],
              const SizedBox(height: 30),
              const _PrivacyNote(),
            ],
          ),
        );
      },
    );
  }

  static String _exportLabel(String status) => switch (status) {
    'upload_verified_by_researcher' => 'Verified',
    'ready_to_share' => 'Export ready',
    'not_exported' => 'Not exported',
    _ => 'Verification pending',
  };
}

class ParticipantDetailScreen extends ConsumerWidget {
  const ParticipantDetailScreen({super.key, required this.summary});

  final ParticipantSummary summary;

  void _continue(BuildContext context, WidgetRef ref) {
    ref
        .read(sessionControllerProvider.notifier)
        .selectExistingParticipant(summary.participant);
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const CollectionProtocolScreen()),
    );
  }

  Future<void> _withdraw(BuildContext context) async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Withdraw participant data?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'This permanently removes this participant’s recordings, logs, local exports and registration from this device. It cannot be undone.',
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              decoration: InputDecoration(
                labelText: 'Type ${summary.participant.id} to confirm',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(
              dialogContext,
            ).pop(controller.text.trim() == summary.participant.id),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Remove participant data'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (confirmed != true || !context.mounted) return;
    final count = await CollectorStorage().withdrawParticipantData(
      summary.participant.id,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Participant data removed ($count stored items).'),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storage = CollectorStorage();
    return AppShell(
      currentStep: 0,
      title: summary.participant.name,
      subtitle: summary.participant.id,
      child: FutureBuilder<List<Phrase>>(
        future: PhraseCatalog.load(),
        builder: (context, phraseSnapshot) {
          final phrases = phraseSnapshot.data ?? const <Phrase>[];
          return FutureBuilder<CollectionCompleteness>(
            future: storage.collectionCompleteness(
              summary.participant.id,
              phrases,
            ),
            builder: (context, snapshot) {
              final completeness = snapshot.data;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    completeness == null
                        ? 'Checking collection…'
                        : '${completeness.completedPhraseIds.length} of ${phrases.length} phrases represented',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${summary.acceptedClips} accepted clips · ${_LandingScreenState._exportLabel(summary.exportStatus)}',
                  ),
                  const SizedBox(height: 20),
                  if (completeness != null &&
                      completeness.missingPhraseIds.isNotEmpty)
                    SectionPanel(
                      icon: Icons.pending_actions_outlined,
                      title: 'Missing phrases',
                      expandChild: false,
                      child: Text(
                        completeness.missingPhraseIds.take(12).join(', ') +
                            (completeness.missingPhraseIds.length > 12
                                ? '…'
                                : ''),
                      ),
                    )
                  else if (completeness != null)
                    const SectionPanel(
                      icon: Icons.verified_outlined,
                      title: 'Phrase coverage complete',
                      expandChild: false,
                      child: Text(
                        'Every phrase has at least one accepted clip.',
                      ),
                    ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: () => _continue(context, ref),
                    icon: const Icon(Icons.videocam_outlined),
                    label: const Text('Continue collection'),
                  ),
                  if (summary.collectionComplete) ...[
                    const SizedBox(height: 10),
                    FilledButton.tonalIcon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ExportQueueScreen(
                            participantId: summary.participant.id,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.archive_outlined),
                      label: const Text('View export ZIP'),
                    ),
                  ],
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => SavedVideosScreen(
                          participantId: summary.participant.id,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.video_library_outlined),
                    label: const Text('View saved clips'),
                  ),
                  const SizedBox(height: 24),
                  TextButton.icon(
                    onPressed: () => _withdraw(context),
                    icon: const Icon(Icons.person_remove_outlined),
                    label: const Text('Withdraw participant data'),
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _ResumePanel extends StatelessWidget {
  const _ResumePanel({
    required this.participantId,
    required this.completedClips,
    required this.onResume,
  });

  final String participantId;
  final int completedClips;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.primaryContainer,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.pause_circle_outline,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        participantId,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text('$completedClips clips completed'),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onResume,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Resume recording'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.lock_outline,
          size: 21,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Text(
            'Recordings remain in private app storage until the researcher exports them.',
          ),
        ),
      ],
    );
  }
}
