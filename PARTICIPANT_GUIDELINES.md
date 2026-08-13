# GhSL Video Collection Guidelines

## Purpose

Thank you for taking part in this study. The session collects Ghanaian Sign Language videos for healthcare communication research.

## Before recording

- Ask the researcher any questions you have.
- Read or listen to the study information provided.
- Participate only after you understand the study and agree to take part.
- You may refuse a question or stop the session at any time.
- Remove objects that cover your face or hands.
- Avoid clothing that makes your hands difficult to see.
- Use a well-lit, quiet space where possible.
- Keep your face, upper body, and hands visible in the camera frame.
- Silence nearby phones and reduce interruptions.

## Registration

The researcher will enter basic information such as your name, age, gender, region, city or town, and signing experience.

The app generates a participant ID from your initials. Your name and participant information are stored according to the approved study protocol.

## During recording

- The researcher will show you a phrase before each recording.
- Sign the phrase naturally and clearly.
- Wait for the countdown before beginning.
- Keep your face and hands inside the camera frame.
- Complete the phrase before stopping.
- If you make a mistake, pause and tell the researcher.
- The researcher may ask you to repeat a phrase. This is normal and helps improve recording quality.

## Breaks and stopping

You may request a break at any time. You may also ask to repeat or skip a phrase, stop the session, or withdraw according to the study information and consent process.

## Privacy and data protection

- Videos will be used only for the purposes explained in the study information.
- The research team will store recordings securely.
- A participant ID will organize your recordings.
- Your name will not normally be used in research reports or publications.
- Do not share copies of your recording unless the researcher instructs you to do so.
- Ask the researcher about storage, access, or withdrawal.

## After recording

The researcher will check that the recordings were saved correctly. Files may be transferred to a secure research Google Drive folder or another approved storage location.

Before leaving, confirm that the session is complete, ask any remaining questions, and report any concern or withdrawal request.

## Contact

- Researcher: ______________________________
- Institution: ______________________________
- Email or telephone: _______________________
- Ethics/contact office: _____________________

---

# Researcher and Instructor File Transfer Guide

## Recommended Google Drive setup

Create a dedicated research Google account and a shared folder such as:

```text
GhSL Study Data/
  Incoming Exports/
```

Share the folder only with approved members of the research team, including the instructor's institutional Google account. Avoid using a personal public email address.

## Exporting one participant

After a participant session is complete:

1. Open the session summary.
2. Select **Share participant ZIP**.
3. The app creates a file such as `P001_GhSL_export.zip`.
4. Select Google Drive in the device share sheet.
5. Save the ZIP in the shared `Incoming Exports` folder.

Each participant ZIP contains:

- Accepted video recordings for that participant
- Participant metadata
- Session metadata
- `manifest.json`
- SHA-256 checksums for the videos

## How the instructor receives the files

The instructor opens the shared Google Drive folder and downloads each participant ZIP. Files are organized individually, for example:

```text
Incoming Exports/
  P001_GhSL_export.zip
  P002_GhSL_export.zip
  P003_GhSL_export.zip
```

Participants should not need to upload files themselves. The researcher or data collector should perform the export and upload.

## Transfer safety

- Keep the ZIP on the collection device until the upload is confirmed.
- If Google Drive is unavailable, keep the ZIP locally and retry later.
- Do not delete local recordings immediately after sharing.
- Confirm the ZIP appears in the correct Drive folder before removing local copies.
- Restrict Drive access to the approved research team.
- Do not place participant ZIP files in public or personal folders.
- Keep a record of the participant ID, export time, and upload status.

## Current app behavior

The app stores recordings locally in `GhSL_Data`, creates participant-specific ZIP exports under `GhSL_Data/exports`, and opens the device's native sharing menu. Google Drive handles the account login and destination selection. The app does not automatically email files or upload them without user confirmation.
