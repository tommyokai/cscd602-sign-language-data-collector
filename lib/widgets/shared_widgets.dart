part of "../main.dart";

class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.currentStep,
    required this.title,
    required this.subtitle,
    required this.child,
    this.action,
    this.floatingActionButton,
    this.compact = false,
    this.stackActionOnNarrow = false,
    this.showBackButton = true,
  });

  final int currentStep;
  final String title;
  final String subtitle;
  final Widget child;
  final Widget? action;
  final Widget? floatingActionButton;
  final bool compact;
  final bool stackActionOnNarrow;
  // Set false for screens where popping mid-flow is unsafe (e.g. an active
  // recording session already provides its own intentional exit controls).
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    final canGoBack = showBackButton && Navigator.canPop(context);
    final horizontal = MediaQuery.sizeOf(context).width < 600 ? 18.0 : 28.0;
    return Scaffold(
      floatingActionButton: floatingActionButton,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverAppBar.large(
              pinned: true,
              automaticallyImplyLeading: false,
              leading: canGoBack
                  ? IconButton(
                      tooltip: 'Back',
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.arrow_back),
                    )
                  : null,
              title: Text(title),
              actions: [?action],
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(47),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(horizontal, 0, horizontal, 10),
                  child: StepRail(currentStep: currentStep, subtitle: subtitle),
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                horizontal,
                compact ? 16 : 22,
                horizontal,
                32 + MediaQuery.paddingOf(context).bottom,
              ),
              sliver: SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: child,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StepRail extends StatelessWidget {
  const StepRail({super.key, required this.currentStep, this.subtitle = ''});

  final int currentStep;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    const labels = [
      'Participant',
      'Protocol',
      'Setup',
      'Countdown',
      'Record',
      'Summary',
    ];
    final step = currentStep.clamp(0, labels.length - 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                subtitle.isEmpty ? labels[step] : subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            Text(
              'Step ${step + 1} of ${labels.length}',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: (step + 1) / labels.length,
            minHeight: 5,
            backgroundColor: Theme.of(
              context,
            ).colorScheme.surfaceContainerHighest,
          ),
        ),
      ],
    );
  }
}

class SectionPanel extends StatelessWidget {
  const SectionPanel({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.expandChild = true,
  });

  final IconData icon;
  final String title;
  final Widget child;
  final bool expandChild;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (expandChild) Expanded(child: child) else child,
          ],
        ),
      ),
    );
  }
}

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.validator,
    this.suffixText,
    this.onChanged,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final String? suffixText;
  final ValueChanged<String>? onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        keyboardType: keyboardType,
        validator: validator,
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          suffixText: suffixText,
        ),
      ),
    );
  }
}

class FieldGuidePanel extends StatelessWidget {
  const FieldGuidePanel({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Complete these checks with the participant before opening the camera.',
          style: textTheme.bodyLarge,
        ),
        const SizedBox(height: 22),
        const ProtocolRow(
          icon: Icons.record_voice_over_outlined,
          title: 'Consent and questions',
          value:
              'The participant understands the study and can stop at any time.',
        ),
        const ProtocolRow(
          icon: Icons.light_mode_outlined,
          title: 'Lighting and clothing',
          value:
              'The face and hands are clearly visible against the background.',
        ),
        const ProtocolRow(
          icon: Icons.accessibility_new,
          title: 'Camera framing',
          value: 'Keep the face, upper body, and both hands inside the frame.',
        ),
        const ProtocolRow(
          icon: Icons.notifications_off_outlined,
          title: 'Quiet session',
          value: 'Silence interruptions and give the participant room to sign.',
        ),
        const ProtocolRow(
          icon: Icons.lock_outline,
          title: 'Private storage',
          value:
              'Clips remain in app storage and do not appear in the gallery.',
        ),
      ],
    );
  }
}

class ProtocolRow extends StatelessWidget {
  const ProtocolRow({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              size: 21,
              color: Theme.of(context).colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(value, maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class PhraseListPreview extends StatelessWidget {
  const PhraseListPreview({super.key, required this.phrases});

  final List<Phrase> phrases;

  @override
  Widget build(BuildContext context) {
    if (phrases.isEmpty) {
      return const Center(child: Text('No phrases loaded.'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${phrases.length} phrases loaded from assets/phrases.csv',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ListView.separated(
            itemCount: phrases.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final phrase = phrases[index];
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Text(
                  phrase.id,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                title: Text(phrase.text),
                subtitle: Text(
                  '${phrase.category.isEmpty ? 'uncategorized' : phrase.category} · '
                  '${phrase.durationSeconds ?? 'default'} sec',
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class NumberStepper extends StatelessWidget {
  const NumberStepper({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.suffix,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'Decrease',
            onPressed: value <= min ? null : () => onChanged(value - 1),
            icon: const Icon(Icons.remove),
          ),
          SizedBox(
            width: 76,
            child: Center(
              child: Text(
                suffix == null ? '$value' : '$value $suffix',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'Increase',
            onPressed: value >= max ? null : () => onChanged(value + 1),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }
}

class StorageSummary extends StatelessWidget {
  const StorageSummary({
    super.key,
    required this.participantId,
    required this.phraseCount,
    required this.repetitions,
  });

  final String participantId;
  final int phraseCount;
  final int repetitions;

  @override
  Widget build(BuildContext context) {
    final totalClips = phraseCount * repetitions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StatTile(
          icon: Icons.folder_outlined,
          label: 'Video folder',
          value: '/GhSL_Data/Phrases/<phrase>/video takes',
        ),
        StatTile(
          icon: Icons.movie_creation_outlined,
          label: 'Planned clips',
          value: '$totalClips',
        ),
        StatTile(
          icon: Icons.description_outlined,
          label: 'Metadata',
          value: 'database/sessions/${participantId}_session.csv',
        ),
        const SizedBox(height: 8),
        Text(
          'Videos stay in app-private storage so they do not appear in the phone gallery.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}

class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.secondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(value),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ActionTile extends StatelessWidget {
  const ActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.actionIcon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final String value;
  final IconData actionIcon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.secondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(value),
              ],
            ),
          ),
          IconButton.outlined(
            tooltip: tooltip,
            onPressed: onPressed,
            icon: Icon(actionIcon),
          ),
        ],
      ),
    );
  }
}

class SessionLoadingView extends StatelessWidget {
  const SessionLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 520,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Preparing camera and local storage'),
          ],
        ),
      ),
    );
  }
}

class PressableScale extends StatefulWidget {
  const PressableScale({super.key, required this.child, this.scale = 0.97});

  final Widget child;
  final double scale;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    // Listener (not GestureDetector) so the press signal is purely
    // observational and the wrapped button still owns its own tap handling.
    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SectionPanel(
          icon: Icons.error_outline,
          title: 'Session cannot start',
          expandChild: false,
          child: Text(message, style: Theme.of(context).textTheme.bodyLarge),
        ),
      ),
    );
  }
}
