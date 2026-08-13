part of "../main.dart";

class Participant {
  const Participant({
    required this.id,
    required this.name,
    required this.age,
    required this.gender,
    required this.region,
    required this.city,
    required this.town,
    required this.dominantHand,
    required this.yearsSigning,
    required this.consentVersion,
    required this.consentAt,
  });

  final String id;
  final String name;
  final int age;
  final String gender;
  final String region;
  final String city;
  final String town;
  final String dominantHand;
  final int yearsSigning;
  final String consentVersion;
  final DateTime consentAt;
}

class Phrase {
  const Phrase({
    required this.id,
    required this.text,
    required this.category,
    required this.durationSeconds,
  });

  final String id;
  final String text;
  final String category;
  final int? durationSeconds;
}

class PhraseTake {
  const PhraseTake({
    required this.phrase,
    required this.repetition,
    required this.phraseNumber,
  });

  final Phrase phrase;
  final int repetition;
  final int phraseNumber;
}

class SessionSettings {
  const SessionSettings({
    required this.repetitions,
    required this.startPhraseIndex,
    required this.prepSeconds,
    required this.defaultDurationSeconds,
    this.isTestRun = false,
    this.testPhraseCount,
    this.phraseCount,
    this.replacementFilePath,
  });

  final int repetitions;
  final int startPhraseIndex;
  final int prepSeconds;
  final int defaultDurationSeconds;
  final bool isTestRun;
  final int? testPhraseCount;
  final int? phraseCount;
  final String? replacementFilePath;
}

class RecordingLog {
  const RecordingLog({
    required this.participantId,
    required this.phrase,
    required this.repetition,
    required this.attemptNumber,
    required this.filename,
    required this.filePath,
    required this.timestamp,
    required this.actualDuration,
    required this.prepSeconds,
    required this.appVersion,
    this.isTestRun = false,
    this.note = '',
  });

  final String participantId;
  final Phrase phrase;
  final int repetition;
  final int attemptNumber;
  final String filename;
  final String filePath;
  final DateTime timestamp;
  final Duration actualDuration;
  final int prepSeconds;
  final String appVersion;
  final bool isTestRun;
  final String note;
}

class ParticipantSummary {
  const ParticipantSummary({
    required this.participant,
    required this.acceptedClips,
    required this.lastActivity,
    required this.exportStatus,
    required this.collectionComplete,
  });

  final Participant participant;
  final int acceptedClips;
  final DateTime? lastActivity;
  final String exportStatus;
  final bool collectionComplete;
}

class ExportRecord {
  const ExportRecord({
    required this.participantId,
    required this.filePath,
    required this.createdAt,
    required this.status,
    required this.checksum,
    required this.verificationCode,
    required this.videoCount,
  });

  final String participantId;
  final String filePath;
  final DateTime createdAt;
  final String status;
  final String checksum;
  final String verificationCode;
  final int videoCount;
}

class CollectionCompleteness {
  const CollectionCompleteness({
    required this.acceptedClips,
    required this.completedPhraseIds,
    required this.missingPhraseIds,
  });

  final int acceptedClips;
  final Set<String> completedPhraseIds;
  final List<String> missingPhraseIds;
}

enum RunPhase {
  initializing,
  preview,
  countdown,
  recording,
  saving,
  review,
  complete,
  error,
}
