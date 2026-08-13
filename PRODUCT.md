# GhSL Collector

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

## Users

The primary user is a researcher or trained data collector conducting in-person Ghanaian Sign Language video sessions on an iPhone or Android phone. Participants interact with the protocol, consent, framing, countdown, and phrase-prompt portions of the experience under the researcher's guidance.

## Product Purpose

GhSL Collector captures repeatable, correctly labelled Ghanaian Sign Language video clips for healthcare communication research. Success means the researcher can register or resume a participant, complete the prescribed phrase queue, recover safely from interruptions, verify saved clips, and export the participant dataset without ambiguity.

## Positioning

The app joins the phrase prompt, timed recording protocol, participant metadata, local file naming, acceptance or retake decision, checkpoint recovery, and verified participant export in one offline-first field workflow.

## Operating Context

The app is used on a handheld phone in clinics, research rooms, and other field environments with variable lighting, interruptions, and connectivity. The researcher positions the participant so their face, torso, and both hands remain visible, guides consent and setup, supervises repeated phrase takes, and later transfers participant ZIP exports to approved research storage.

## Capabilities and Constraints

- Preserve participant drafts, existing-participant selection, active-session checkpoints, camera interruption recovery, timed countdown and recording, take review and retake, local private storage, clip browsing, ZIP export, and upload-verification records.
- Preserve the timed dataset CSV format with metadata columns followed by `Sentence ID`, `Sentence Text`, `Category`, and `duration_seconds`, while retaining support for the legacy phrase CSV headers.
- The app must function without network access during collection and must not depend on automatic cloud upload.
- The implementation remains Flutter and must adapt to iPhone and Android system insets, back behavior, text scaling, and touch-target expectations.
- UI and interaction flow may change; research data semantics, storage behavior, and recording behavior must not.

## Brand Commitments

The product name is GhSL Collector. Its voice is concise, calm, respectful, and operational. Existing app icon and Outfit font assets may be retained. The confirmed redesign direction is warm, clinical, calm, mobile-first, and field-ready, using restrained teal for ordinary actions and coral/red only for recording, warnings, and destructive actions.

## Evidence on Hand

- Bundled phrase list at `assets/phrases.csv`.
- Timed dataset example at `06 DataSets/csv_data/timed_dataset_part_001.csv` outside this app directory.
- Participant guidance and transfer procedure in `PARTICIPANT_GUIDELINES.md`.
- Existing working recording, storage, checkpoint, and export implementation under `lib/`.
- No participant photography, institutional logo, or approved study branding is currently included and none should be fabricated.

## Product Principles

- Make recording status and data safety unmistakable.
- Prevent errors before increasing collection speed.
- Show only the information needed in the current recording phase.
- Keep recovery paths visible and preserve collected work.
- Use language that a researcher can confidently explain to a participant.

## Accessibility & Inclusion

The interface must support system text scaling, high contrast, screen-reader labels, reduced motion, safe areas, and minimum native touch targets. Recording guidance must not rely on sound or color alone because the task serves Deaf and signing participants.
