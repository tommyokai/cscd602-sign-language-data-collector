part of "../main.dart";

class ParticipantDraft {
  const ParticipantDraft({
    this.name = '',
    this.dateOfBirth,
    this.gender = 'Female',
    this.region,
    this.cityTown = '',
    this.dominantHand = 'Right',
    this.yearsSigning = '0',
    this.consentGiven = false,
  });

  final String name;
  // ISO-8601 date string, or null if not yet picked.
  final String? dateOfBirth;
  final String gender;
  final String? region;
  final String cityTown;
  final String dominantHand;
  final String yearsSigning;
  final bool consentGiven;

  Map<String, Object?> toJson() => {
    'name': name,
    'dateOfBirth': dateOfBirth,
    'gender': gender,
    'region': region,
    'cityTown': cityTown,
    'dominantHand': dominantHand,
    'yearsSigning': yearsSigning,
    'consentGiven': consentGiven,
  };

  static ParticipantDraft fromJson(Map<String, dynamic> json) {
    return ParticipantDraft(
      name: json['name'] as String? ?? '',
      dateOfBirth: json['dateOfBirth'] as String?,
      gender: json['gender'] as String? ?? 'Female',
      region: json['region'] as String?,
      cityTown: json['cityTown'] as String? ?? '',
      dominantHand: json['dominantHand'] as String? ?? 'Right',
      yearsSigning: json['yearsSigning'] as String? ?? '0',
      consentGiven: json['consentGiven'] as bool? ?? false,
    );
  }
}

class SessionState {
  const SessionState({
    this.participant,
    this.settings,
    this.phrases = const [],
    this.participantDraft,
    this.queueIndex = 0,
    this.attemptNumber = 1,
    this.countdown,
    this.hasCheckpoint = false,
  });

  final Participant? participant;
  final SessionSettings? settings;
  final List<Phrase> phrases;
  final ParticipantDraft? participantDraft;
  final int queueIndex;
  final int attemptNumber;
  final int? countdown;
  final bool hasCheckpoint;

  SessionState copyWith({
    Participant? participant,
    SessionSettings? settings,
    List<Phrase>? phrases,
    ParticipantDraft? participantDraft,
    bool clearParticipantDraft = false,
    int? queueIndex,
    int? attemptNumber,
    int? countdown,
    bool? hasCheckpoint,
  }) {
    return SessionState(
      participant: participant ?? this.participant,
      settings: settings ?? this.settings,
      phrases: phrases ?? this.phrases,
      participantDraft: clearParticipantDraft
          ? null
          : (participantDraft ?? this.participantDraft),
      queueIndex: queueIndex ?? this.queueIndex,
      attemptNumber: attemptNumber ?? this.attemptNumber,
      countdown: countdown ?? this.countdown,
      hasCheckpoint: hasCheckpoint ?? this.hasCheckpoint,
    );
  }
}

final sessionControllerProvider =
    AsyncNotifierProvider<SessionController, SessionState>(
      SessionController.new,
    );

/// Single source of truth for participant/session/run-progress state and its
/// draft+checkpoint persistence. Replaces the previous pattern of passing
/// Participant/SessionSettings through constructor chains and building
/// separate camelCase (draft) and snake_case (checkpoint) maps per screen.
class SessionController extends AsyncNotifier<SessionState> {
  final _storage = CollectorStorage();

  @override
  Future<SessionState> build() async {
    final draftJson = await _storage.loadSessionDraft();
    final checkpointJson = await _storage.loadSessionCheckpoint();
    final draft = draftJson != null
        ? ParticipantDraft.fromJson(draftJson)
        : null;

    if (checkpointJson == null) {
      return SessionState(participantDraft: draft);
    }

    final participant = Participant(
      id: checkpointJson['participant_id'] as String,
      name: checkpointJson['name'] as String,
      age: checkpointJson['age'] as int,
      gender: checkpointJson['gender'] as String,
      region: checkpointJson['region'] as String,
      city: checkpointJson['city'] as String,
      town: checkpointJson['town'] as String,
      dominantHand: checkpointJson['dominant_hand'] as String,
      yearsSigning: checkpointJson['years_signing'] as int,
      consentVersion: checkpointJson['consent_version'] as String,
      consentAt: DateTime.parse(checkpointJson['consent_at'] as String),
    );
    final settings = SessionSettings(
      repetitions: checkpointJson['repetitions'] as int,
      startPhraseIndex: checkpointJson['start_phrase_index'] as int,
      prepSeconds: checkpointJson['prep_seconds'] as int,
      defaultDurationSeconds: checkpointJson['default_duration_seconds'] as int,
      isTestRun: checkpointJson['is_test_run'] as bool? ?? false,
      testPhraseCount: checkpointJson['test_phrase_count'] as int?,
      phraseCount: checkpointJson['phrase_count'] as int?,
      replacementFilePath: checkpointJson['replacement_file_path'] as String?,
    );

    return SessionState(
      participant: participant,
      settings: settings,
      participantDraft: draft,
      queueIndex: checkpointJson['queue_index'] as int? ?? 0,
      attemptNumber: checkpointJson['attempt_number'] as int? ?? 1,
      countdown: checkpointJson['countdown'] as int?,
      hasCheckpoint: true,
    );
  }

  static String initialsFor(String name) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) return 'P';
    final initials = words.length == 1
        ? words.first.substring(0, 1)
        : '${words.first.substring(0, 1)}${words.last.substring(0, 1)}';
    return initials.toUpperCase();
  }

  Future<void> updateDraft(ParticipantDraft draft) async {
    final current = state.valueOrNull ?? const SessionState();
    state = AsyncData(current.copyWith(participantDraft: draft));
    await _storage.saveSessionDraft(draft.toJson());
  }

  Future<void> clearDraft() async {
    final current = state.valueOrNull ?? const SessionState();
    state = AsyncData(current.copyWith(clearParticipantDraft: true));
    await _storage.clearSessionDraft();
  }

  Future<Participant> finalizeParticipant({
    required String name,
    required int age,
    required String gender,
    required String region,
    required String cityTown,
    required String dominantHand,
    required int yearsSigning,
  }) async {
    final id = await _storage.nextParticipantId(initialsFor(name));
    final participant = Participant(
      id: id,
      name: name,
      age: age,
      gender: gender,
      region: region,
      city: cityTown,
      town: '',
      dominantHand: dominantHand,
      yearsSigning: yearsSigning,
      consentVersion: 'v1',
      consentAt: DateTime.now().toUtc(),
    );
    final current = state.valueOrNull ?? const SessionState();
    state = AsyncData(
      current.copyWith(participant: participant, clearParticipantDraft: true),
    );
    await _storage.clearSessionDraft();
    return participant;
  }

  /// Selects an already-registered participant (from `allParticipants()`) to
  /// take more videos for, skipping the new-participant form entirely. No
  /// draft/checkpoint write here — "checkpoint" means an active recording
  /// session, which only begins once `startSession` runs.
  void selectExistingParticipant(Participant participant) {
    final current = state.valueOrNull ?? const SessionState();
    state = AsyncData(current.copyWith(participant: participant));
  }

  Future<void> startSession(
    SessionSettings settings,
    List<Phrase> phrases,
  ) async {
    final current = state.valueOrNull ?? const SessionState();
    final updated = current.copyWith(
      settings: settings,
      phrases: phrases,
      queueIndex: 0,
      attemptNumber: 1,
      hasCheckpoint: true,
    );
    state = AsyncData(updated);
    await _persistCheckpoint(updated);
  }

  Future<void> updateRunProgress({
    int? queueIndex,
    int? attemptNumber,
    int? countdown,
  }) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final updated = current.copyWith(
      queueIndex: queueIndex,
      attemptNumber: attemptNumber,
      countdown: countdown,
    );
    state = AsyncData(updated);
    await _persistCheckpoint(updated);
  }

  Future<void> _persistCheckpoint(SessionState value) async {
    final participant = value.participant;
    final settings = value.settings;
    if (participant == null || settings == null) return;
    await _storage.saveSessionCheckpoint({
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
      'repetitions': settings.repetitions,
      'start_phrase_index': settings.startPhraseIndex,
      'prep_seconds': settings.prepSeconds,
      'default_duration_seconds': settings.defaultDurationSeconds,
      'is_test_run': settings.isTestRun,
      'test_phrase_count': settings.testPhraseCount,
      'phrase_count': settings.phraseCount,
      'replacement_file_path': settings.replacementFilePath,
      'queue_index': value.queueIndex,
      'attempt_number': value.attemptNumber,
      'countdown': value.countdown,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<void> completeSession() async {
    await _storage.clearSessionCheckpoint();
    await _storage.clearSessionDraft();
    state = const AsyncData(SessionState());
  }

  Future<void> resumeFromCheckpoint() async {
    final current = state.valueOrNull;
    if (current == null || current.participant == null) return;
    final phrases = await PhraseCatalog.load();
    state = AsyncData(current.copyWith(phrases: phrases));
  }
}
