---
name: GhSL Collector
description: Calm, field-ready mobile UI for reliable sign-language data collection
colors:
  field-teal: "#08766C"
  field-teal-deep: "#075B54"
  recording-coral: "#C94835"
  warm-canvas: "#F8F7F2"
  deep-ink: "#17201F"
  quiet-text: "#56625F"
  soft-border: "#D8DDD7"
  night-canvas: "#101615"
  night-surface: "#1A2321"
typography:
  display:
    fontFamily: "Outfit"
    fontWeight: 800
    lineHeight: 1.08
    letterSpacing: "-0.8px"
  headline:
    fontFamily: "Outfit"
    fontWeight: 800
    letterSpacing: "-0.5px"
  title:
    fontFamily: "Outfit"
    fontWeight: 700
  body:
    fontFamily: "Outfit"
    lineHeight: 1.45
  label:
    fontFamily: "Outfit"
    fontWeight: 700
rounded:
  control: "14px"
  surface: "16px"
spacing:
  compact: "10px"
  control: "14px"
  section: "20px"
  screen: "28px"
components:
  button-primary:
    backgroundColor: "{colors.field-teal}"
    textColor: "#FFFFFF"
    rounded: "{rounded.control}"
    height: "54px"
    padding: "15px 20px"
  field:
    backgroundColor: "#FFFFFF"
    textColor: "{colors.deep-ink}"
    rounded: "{rounded.control}"
    padding: "17px 16px"
---

# Design System: GhSL Collector

## Overview

**Creative North Star: "The Field Protocol"**

GhSL Collector behaves like a well-prepared research instrument: calm before the session, unmistakable during recording, and explicit about what has been saved. Expression comes from disciplined hierarchy and phase-specific color rather than decoration.

The interface is mobile-first and adaptive. Native navigation expectations, safe areas, text scaling, dark mode, and large touch targets take precedence over dense dashboard composition.

**Key Characteristics:**

- Warm, quiet setup surfaces
- Teal for progress and safe primary actions
- Coral for recording, warning, and destructive meaning
- Full-screen, high-contrast recording mode
- Flat grouped content with minimal elevation

## Colors

The palette uses warm neutrals under normal field lighting and a dedicated near-black camera environment during recording.

- **Field Teal** (`#08766C`): primary actions, progress, focus, and safe active states.
- **Field Teal Deep** (`#075B54`): stronger teal roles requiring additional contrast.
- **Recording Coral** (`#C94835`): recording, warnings, errors, and destructive decisions only.
- **Warm Canvas** (`#F8F7F2`): light-mode screen background.
- **Deep Ink** (`#17201F`): primary light-mode text.
- **Quiet Text** (`#56625F`): secondary light-mode text.
- **Night Canvas** (`#101615`) and **Night Surface** (`#1A2321`): dark-mode foundations.

**The Recording Signal Rule.** Coral never decorates ordinary setup screens; its rarity protects its meaning during capture and failure states.

## Typography

**Display Font:** Outfit  
**Body Font:** Outfit

Friendly geometric forms keep operational copy approachable without losing the authority needed for research procedures. Display and headline roles use weight 800; titles and control labels use weight 700; body copy uses a 1.4–1.45 line height and follows system text scaling.

**The One Instruction Rule.** During countdown, recording, saving, and review, one instruction owns the strongest type at a time.

## Layout

Phone screens use 18px horizontal insets; wider layouts use 28px and constrain operational content to 760px. Major sections are separated by 20–30px. Setup screens scroll as one native surface under a large collapsing app bar. Recording replaces the shell with an immersive camera stage.

## Elevation & Depth

The system is flat by default. Tonal containers and background changes establish hierarchy; cards do not use ambient shadows. Camera overlays use translucent black only to preserve legibility over live video.

## Shapes

Controls use 14px corners and grouped surfaces use 16px corners. Small status labels may use tighter 8px corners. Rounded geometry communicates safety and touchability without turning every block into a pill.

## Components

- **Buttons:** minimum 54px height; filled teal is primary and outlined is secondary.
- **Inputs:** filled surface, 14px corners, quiet outline, and 2px teal focus outline.
- **Navigation:** native large app bar, system back behavior, named step, and linear progress.
- **Recording stage:** full camera, face-and-hands guide, phase-specific copy, protected exit, and high-contrast prompt panel.
- **Containers:** flat 16px tonal groups used only when they clarify state or group a real task.

## Do's and Don'ts

### Do:

- **Do** keep the next safe action obvious and reachable with one hand.
- **Do** use semantic Material color roles for light, dark, and contrast modes.
- **Do** explain saves, recovery, export, and verification in researcher-facing language.

### Don't:

- **Don't** return to equal-weight dashboard cards on mobile.
- **Don't** use coral as a decorative accent.
- **Don't** expose file paths before human-readable save and export status.
- **Don't** add animation that obscures countdown or recording state.
