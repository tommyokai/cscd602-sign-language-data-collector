part of "../main.dart";

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _cityTownController = TextEditingController();
  final _yearsController = TextEditingController(text: '0');
  late Future<List<Participant>> _participantsFuture;
  DateTime? _dateOfBirth;
  String? _region;
  String _gender = 'Female';
  String _dominantHand = 'Right';
  bool _consentGiven = false;

  @override
  void initState() {
    super.initState();
    _participantsFuture = CollectorStorage().allParticipants();
    final draft = ref
        .read(sessionControllerProvider)
        .valueOrNull
        ?.participantDraft;
    if (draft != null) {
      _nameController.text = draft.name;
      _dateOfBirth = draft.dateOfBirth != null
          ? DateTime.tryParse(draft.dateOfBirth!)
          : null;
      _yearsController.text = draft.yearsSigning;
      _gender = draft.gender;
      _region = draft.region;
      _cityTownController.text = draft.cityTown;
      _dominantHand = draft.dominantHand;
      _consentGiven = draft.consentGiven;
    }
  }

  void _saveDraft() {
    unawaited(
      ref
          .read(sessionControllerProvider.notifier)
          .updateDraft(
            ParticipantDraft(
              name: _nameController.text,
              dateOfBirth: _dateOfBirth?.toIso8601String(),
              gender: _gender,
              region: _region,
              cityTown: _cityTownController.text,
              dominantHand: _dominantHand,
              yearsSigning: _yearsController.text,
              consentGiven: _consentGiven,
            ),
          ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _cityTownController.dispose();
    _yearsController.dispose();
    super.dispose();
  }

  Future<void> _pickDateOfBirth(FormFieldState<DateTime> field) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth ?? DateTime(now.year - 30, now.month, now.day),
      firstDate: DateTime(now.year - 120),
      lastDate: now,
    );
    if (picked == null) return;
    setState(() => _dateOfBirth = picked);
    field.didChange(picked);
    _saveDraft();
  }

  Future<void> _continue() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (!_consentGiven) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Consent is required before recording.')),
      );
      return;
    }
    final confirmed = await _confirmConsent();
    if (!confirmed || !mounted) return;

    await ref
        .read(sessionControllerProvider.notifier)
        .finalizeParticipant(
          name: _nameController.text.trim(),
          age: _ageFromDob(_dateOfBirth!),
          gender: _gender,
          region: _region!,
          cityTown: _cityTownController.text.trim(),
          dominantHand: _dominantHand,
          yearsSigning: int.parse(_yearsController.text.trim()),
        );
    if (!mounted) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const CollectionProtocolScreen()),
    );
  }

  Future<bool> _confirmConsent() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm participant consent'),
        content: const Text(
          'Please confirm that the participant has understood the study, '
          'agreed to video recording, and agreed that the recording may be '
          'used for GhSL healthcare communication research. The participant '
          'may withdraw according to the approved study protocol.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Go back'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('I confirm consent'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const StorageSettingsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      currentStep: 0,
      title: 'Participant setup',
      subtitle: 'Identity, profile and consent',
      action: IconButton(
        tooltip: 'Storage settings',
        onPressed: _openSettings,
        icon: const Icon(Icons.settings_outlined),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 18),
            leading: const Icon(Icons.groups_outlined),
            title: const Text('Use a previous participant'),
            subtitle: const Text('Continue collecting for an existing ID'),
            children: [
              SizedBox(
                height: 240,
                child: FutureBuilder<List<Participant>>(
                  future: _participantsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final participants = snapshot.data ?? const <Participant>[];
                    if (participants.isEmpty) {
                      return const Center(
                        child: Text('No participants registered yet.'),
                      );
                    }
                    return ListView.separated(
                      itemCount: participants.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) =>
                          _ParticipantTile(participant: participants[index]),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            'New participant',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Enter the details required by the study protocol. A participant ID is assigned after confirmation.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 20),
          SectionPanel(
            icon: Icons.badge_outlined,
            title: 'Participant details',
            expandChild: false,
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  AppTextField(
                    controller: _nameController,
                    label: 'Participant name',
                    icon: Icons.person_outline,
                    validator: _required,
                    onChanged: (_) {
                      setState(() {});
                      _saveDraft();
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: TextFormField(
                      readOnly: true,
                      controller: TextEditingController(
                        text:
                            '${SessionController.initialsFor(_nameController.text)}-001',
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Participant ID',
                        prefixIcon: Icon(Icons.badge_outlined),
                        helperText:
                            'Initials plus the next available number are generated on Continue.',
                      ),
                    ),
                  ),
                  FormField<DateTime>(
                    initialValue: _dateOfBirth,
                    validator: (value) =>
                        value == null ? 'Select a date of birth' : null,
                    builder: (field) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _pickDateOfBirth(field),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'Date of birth',
                              prefixIcon: const Icon(Icons.cake_outlined),
                              suffixText: _dateOfBirth == null
                                  ? null
                                  : '${_ageFromDob(_dateOfBirth!)} yrs',
                              errorText: field.errorText,
                            ),
                            child: Text(
                              _dateOfBirth == null
                                  ? 'Select date of birth'
                                  : _formatDate(_dateOfBirth!),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: DropdownButtonFormField<String>(
                      initialValue: _gender,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Gender',
                        prefixIcon: Icon(Icons.wc_outlined),
                      ),
                      items: const ['Female', 'Male']
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(value),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => setState(() {
                        _gender = value!;
                        _saveDraft();
                      }),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: DropdownButtonFormField<String>(
                      initialValue: _region,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Region',
                        prefixIcon: Icon(Icons.map_outlined),
                      ),
                      items: ghanaRegions
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(value),
                            ),
                          )
                          .toList(),
                      validator: (value) =>
                          value == null ? 'Select a region' : null,
                      onChanged: (value) => setState(() {
                        _region = value;
                        _saveDraft();
                      }),
                    ),
                  ),
                  AppTextField(
                    controller: _cityTownController,
                    label: 'City / town',
                    icon: Icons.place_outlined,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a city or town'
                        : null,
                    onChanged: (_) => _saveDraft(),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: DropdownButtonFormField<String>(
                      initialValue: _dominantHand,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Dominant hand',
                        prefixIcon: Icon(Icons.back_hand_outlined),
                      ),
                      items: const ['Right', 'Left', 'Both']
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(value),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          _dominantHand = value!;
                          _saveDraft();
                        });
                      },
                    ),
                  ),
                  AppTextField(
                    controller: _yearsController,
                    label: 'Years signing',
                    icon: Icons.timeline_outlined,
                    keyboardType: TextInputType.number,
                    validator: _nonNegativeNumber,
                    onChanged: (_) => _saveDraft(),
                  ),
                  const SizedBox(height: 4),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _consentGiven,
                    onChanged: (value) => setState(() {
                      _consentGiven = value ?? false;
                      _saveDraft();
                    }),
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text('Participant consent confirmed'),
                    subtitle: const Text(
                      'The participant agreed to video recording and research use of the data.',
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _continue,
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Review consent and continue'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }
    return null;
  }

  String? _nonNegativeNumber(String? value) {
    final parsed = int.tryParse(value?.trim() ?? '');
    if (parsed == null || parsed < 0) {
      return 'Enter a valid number';
    }
    return null;
  }

  static int _ageFromDob(DateTime dob) {
    final now = DateTime.now();
    var age = now.year - dob.year;
    if (now.month < dob.month ||
        (now.month == dob.month && now.day < dob.day)) {
      age -= 1;
    }
    return age;
  }

  static String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}

class _ParticipantTile extends ConsumerStatefulWidget {
  const _ParticipantTile({required this.participant});

  final Participant participant;

  @override
  ConsumerState<_ParticipantTile> createState() => _ParticipantTileState();
}

class _ParticipantTileState extends ConsumerState<_ParticipantTile> {
  void _continueSession() {
    ref
        .read(sessionControllerProvider.notifier)
        .selectExistingParticipant(widget.participant);
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const CollectionProtocolScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final participant = widget.participant;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: _continueSession,
      leading: const Icon(Icons.person_outline),
      title: Text('${participant.name} (${participant.id})'),
      subtitle: Text('${participant.region} · tap to continue collection'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'View videos',
            icon: const Icon(Icons.video_library_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    SavedVideosScreen(participantId: participant.id),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Continue session',
            icon: const Icon(Icons.videocam_outlined),
            onPressed: _continueSession,
          ),
        ],
      ),
    );
  }
}
