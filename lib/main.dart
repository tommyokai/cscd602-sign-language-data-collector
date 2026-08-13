import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

// THESIS: A field instrument that makes the next safe action obvious; it refuses the desktop dashboard compressed into cards.
// OWN-WORLD: Warm surfaces, deep ink, restrained teal actions, coral recording signals, flat groups, and generous native touch targets.
// STORY: Identify the participant, confirm readiness, configure the run, capture each phrase with unmistakable feedback, then verify and export.
// FIRST VIEWPORT: A quiet session home with one dominant new-participant action, recovery context beneath, and settings kept secondary.
// FORM: Mobile-first guided field workflow, pinned from the confirmed redesign direction.
// FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, and DESIGN.md

part "app/app.dart";
part "models/models.dart";
part "services/collector_storage.dart";
part "state/session_controller.dart";
part "screens/landing_screen.dart";
part "screens/participant_screen.dart";
part "screens/session_setup_screen.dart";
part "screens/collection_run_screen.dart";
part "widgets/shared_widgets.dart";
part "widgets/recording_widgets.dart";
part "screens/storage_screens.dart";
