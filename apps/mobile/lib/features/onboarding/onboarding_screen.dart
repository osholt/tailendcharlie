import 'package:flutter/material.dart';

import '../../app/tec_theme.dart';
import '../../controllers/global_ride_heatmap_controller.dart';
import '../../controllers/rider_profile_controller.dart';
import '../../domain/rider_color.dart';
import '../../services/global_ride_heatmap.dart';
import '../map/motorcycle_icon.dart';
import '../map/rider_symbol_picker.dart';
import '../settings/heatmap_consent_prompt.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.riderProfile,
    this.globalRideHeatmap,
  });

  final RiderProfileController riderProfile;
  final GlobalRideHeatmapController? globalRideHeatmap;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _stepCount = 4;
  static const _fallbackDisplayName = 'Rider';

  late final TextEditingController _nameController = TextEditingController(
    text: widget.riderProfile.displayName,
  );
  late MotorcycleIconStyle _motorcycleStyle =
      widget.riderProfile.motorcycleStyle;
  late RiderSymbol _riderSymbol = widget.riderProfile.riderSymbol;
  late RiderColor _riderColor = widget.riderProfile.riderColor;
  int _step = 0;
  bool _educationSkipped = false;
  // Nothing is selected for a rider who has never chosen (#957): a sharing
  // option that is already ticked is a default they did not make. A rider
  // replaying this guide who answered before sees their own answer, so going
  // through it again cannot silently change it.
  late HeatmapContributionConsent? _heatmapChoice =
      widget.globalRideHeatmap?.consentAnswered == true
      ? widget.globalRideHeatmap!.consent
      : null;
  bool _saving = false;

  String get _resolvedDisplayName {
    final trimmed = _nameController.text.trim();
    return trimmed.isEmpty ? _fallbackDisplayName : trimmed;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      automaticallyImplyLeading: false,
      title: const Text(
        'Set up Tail End Charlie',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 18),
          child: Center(
            child: Semantics(
              label: 'Onboarding step ${_step + 1} of $_stepCount',
              child: Text(
                '${_step + 1}/$_stepCount',
                style: const TextStyle(color: TecColors.textMuted),
              ),
            ),
          ),
        ),
      ],
    ),
    body: SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Column(
            children: [
              LinearProgressIndicator(value: (_step + 1) / _stepCount),
              Expanded(
                child: SingleChildScrollView(
                  key: const Key('onboarding-scroll-view'),
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: KeyedSubtree(
                      key: ValueKey(_step),
                      child: _stepContent(context),
                    ),
                  ),
                ),
              ),
              if (_step < _stepCount - 1) _navigationBar(context),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _stepContent(BuildContext context) => switch (_step) {
    0 => _welcome(context),
    1 => _profile(context),
    2 => _heatmapPrivacy(context),
    _ => _finish(context),
  };

  Widget _welcome(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Icon(
        Icons.flag_outlined,
        size: 56,
        color: Theme.of(context).colorScheme.primary,
      ),
      const SizedBox(height: 20),
      Text(
        'Keep the whole ride together',
        style: Theme.of(context).textTheme.displaySmall,
      ),
      const SizedBox(height: 12),
      const Text(
        'Tail End Charlie keeps solo navigation and private group rides '
        'together — no account required, and designed to work even when '
        'signal drops out.',
        style: TextStyle(color: Color(0xFFBCC5D0), height: 1.5, fontSize: 16),
      ),
      const SizedBox(height: 20),
      const _InfoCard(
        icon: Icons.route_outlined,
        title: 'Lead',
        body: 'Creates the private six-digit code and shares the group route.',
      ),
      const SizedBox(height: 10),
      const _InfoCard(
        icon: Icons.two_wheeler,
        title: 'Rider',
        body:
            'Follows the route and sends status, assistance and hazard markers.',
      ),
      const SizedBox(height: 10),
      const _InfoCard(
        icon: Icons.flag_outlined,
        title: 'Tail End Charlie',
        body: 'Closes the group and spots riders who drop back.',
      ),
    ],
  );

  Widget _profile(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'How the group sees you',
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: 10),
      const Text(
        'Your saved name, symbol and colour are prefilled whenever you create or join a ride. Leave the name blank to ride as Rider.',
        style: TextStyle(color: TecColors.textMuted, height: 1.4),
      ),
      const SizedBox(height: 24),
      TextField(
        key: const Key('onboarding-name-field'),
        controller: _nameController,
        maxLength: 24,
        textCapitalization: TextCapitalization.words,
        onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(
          labelText: 'Rider name',
          hintText: 'How the group will recognise you (optional)',
          counterText: '',
        ),
      ),
      const SizedBox(height: 20),
      _profilePreview(),
      const SizedBox(height: 24),
      RiderSymbolPicker(
        displayName: _nameController.text,
        selectedSymbol: _riderSymbol,
        motorcycleStyle: _motorcycleStyle,
        badgeColor: _riderColor.color,
        keyPrefix: 'onboarding-symbol',
        bikeKeyPrefix: 'onboarding-bike',
        onSymbolChanged: (symbol) => setState(() => _riderSymbol = symbol),
        onMotorcycleStyleChanged: (style) =>
            setState(() => _motorcycleStyle = style),
      ),
      const SizedBox(height: 20),
      const Text('Your colour', style: TextStyle(color: TecColors.textMuted)),
      const SizedBox(height: 10),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final color in RiderColor.values)
            Semantics(
              button: true,
              selected: color == _riderColor,
              label: '${color.label} rider colour',
              child: InkWell(
                key: Key('onboarding-colour-${color.name}'),
                customBorder: const CircleBorder(),
                onTap: () => setState(() => _riderColor = color),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: color.color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: color == _riderColor
                          ? riderBadgeStrokeColor(color.color)
                          : Colors.transparent,
                      width: 3,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 14),
      const Text(
        'Lead and Tail End Charlie are marked with a star on the map. '
        'Everyone keeps their own colour.',
        style: TextStyle(color: TecColors.textMuted, fontSize: 12),
      ),
    ],
  );

  Widget _profilePreview() => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          RiderMarkerBadge(
            style: _motorcycleStyle,
            symbol: _riderSymbol,
            displayName: _nameController.text,
            badgeColor: _riderColor.color,
            size: 48,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _resolvedDisplayName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${_riderSymbol.label(_resolvedDisplayName, _motorcycleStyle)} · ${_riderColor.label}',
                  style: const TextStyle(color: TecColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _heatmapPrivacy(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Help build better riding maps',
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: 12),
      const Text(
        'Your personal ride heatmap always stays on this phone. You can also '
        'choose to contribute privacy-reduced road coverage to the global '
        'heatmap, so riders can discover roads the community actually uses.',
        style: TextStyle(color: Color(0xFFBCC5D0), height: 1.5),
      ),
      const SizedBox(height: 12),
      const Text(
        'This is your choice and nothing is selected. If you skip it, '
        'nothing is shared.',
        key: Key('onboarding-heatmap-nothing-selected'),
        style: TextStyle(color: Color(0xFFFFC47A), height: 1.4),
      ),
      const SizedBox(height: 8),
      Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: HeatmapConsentChoices(
            keyPrefix: 'onboarding-heatmap',
            selected: _heatmapChoice,
            onChanged: (value) => setState(() => _heatmapChoice = value),
          ),
        ),
      ),
      const SizedBox(height: 18),
      const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: HeatmapSharingSummary(),
        ),
      ),
      const SizedBox(height: 16),
      const Text(
        'Settings also lets you change the hidden distance, share existing '
        'saved rides in bulk, or stop contributing and remove data linked to '
        'this phone’s heatmap credential.',
        style: TextStyle(color: TecColors.textMuted, height: 1.4),
      ),
    ],
  );

  Widget _finish(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Icon(
        Icons.check_circle_outline,
        size: 64,
        color: Theme.of(context).colorScheme.primary,
      ),
      const SizedBox(height: 24),
      Text(
        'You are ready to ride',
        style: Theme.of(context).textTheme.displaySmall,
      ),
      const SizedBox(height: 12),
      Text(
        '$_resolvedDisplayName, you are set up. Go straight to the map, or start a ride now. You can edit your profile or replay this guide from Settings.',
        style: const TextStyle(color: Color(0xFFBCC5D0), height: 1.5),
      ),
      const SizedBox(height: 28),
      // The primary way out, because it is the one that commits to nothing.
      // #405 and #426 made the map the surface a rider lands on before any
      // decision — "I don't want the start screen at all" — and this screen
      // was still holding the old gate at the end of setup, insisting on a
      // ride before it would let anybody through (#598).
      FilledButton.icon(
        key: const Key('onboarding-free-roam'),
        onPressed: _saving ? null : () => _complete(null),
        icon: const Icon(Icons.map_outlined),
        label: const Text('Take me to the map'),
      ),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        key: const Key('onboarding-create-ride'),
        onPressed: _saving
            ? null
            : () => _complete(OnboardingRideChoice.create),
        icon: const Icon(Icons.add_road),
        label: const Text('Create a ride'),
      ),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        key: const Key('onboarding-join-ride'),
        onPressed: _saving ? null : () => _complete(OnboardingRideChoice.join),
        icon: const Icon(Icons.group_add_outlined),
        label: const Text('Join a ride'),
      ),
      if (_saving) ...[
        const SizedBox(height: 20),
        const Center(child: CircularProgressIndicator()),
      ],
    ],
  );

  Widget _navigationBar(BuildContext context) => Padding(
    // The same margin as the page above it.
    padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_step == 1)
          TextButton(
            key: const Key('skip-onboarding-tour'),
            onPressed: _skipEducation,
            child: const Text('Skip tour'),
          ),
        if (_step == 2)
          TextButton(
            key: const Key('skip-heatmap-choice'),
            onPressed: _skipHeatmapChoice,
            child: const Text('Skip: share nothing'),
          ),
        Row(
          children: [
            if (_step > 0) ...[
              Expanded(
                flex: 2,
                child: OutlinedButton(
                  onPressed: () => setState(() => _step -= 1),
                  child: const Text('Back'),
                ),
              ),
              const SizedBox(width: TecSize.gap),
            ],
            Expanded(
              flex: 3,
              child: FilledButton(
                key: const Key('onboarding-continue'),
                onPressed: _continue,
                child: const Text('Continue'),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  void _continue() {
    setState(() => _step += 1);
  }

  /// Skipping is an answer, and the answer is no (#957). A rider who had
  /// already answered before keeps that answer; only an unanswered rider is
  /// recorded as Never.
  void _skipHeatmapChoice() {
    final heatmap = widget.globalRideHeatmap;
    setState(() {
      _heatmapChoice = heatmap?.consentAnswered == true
          ? heatmap!.consent
          : null;
      _step += 1;
    });
  }

  void _skipEducation() {
    setState(() {
      _educationSkipped = true;
      // The profile tour is skippable without blocking on name validation;
      // the heatmap consent choice is always presented explicitly.
      _step = 2;
    });
  }

  Future<void> _complete(OnboardingRideChoice? choice) async {
    setState(() => _saving = true);
    // Never chosen and never skipped-with-an-answer means never: sharing needs
    // a choice the rider made (#957).
    await widget.globalRideHeatmap?.setConsent(
      _heatmapChoice ?? HeatmapContributionConsent.never,
    );
    await widget.riderProfile.completeOnboarding(
      displayName: _resolvedDisplayName,
      motorcycleStyle: _motorcycleStyle,
      riderSymbol: _riderSymbol,
      riderColor: _riderColor,
      educationSkipped: _educationSkipped,
      rideChoice: choice,
    );
    if (mounted) setState(() => _saving = false);
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                    color: TecColors.textMuted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
