import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/tec_theme.dart';
import '../../controllers/distance_unit_controller.dart';
import '../../controllers/rider_profile_controller.dart';
import '../../domain/bike_profile.dart';
import '../../domain/distance_unit.dart';
import '../../domain/rider_color.dart';
import '../../l10n/l10n_extensions.dart';
import '../../services/bike_profile_store.dart';
import '../../services/group_tank_range.dart';
import '../map/motorcycle_icon.dart';
import '../map/rider_symbol_picker.dart';

class RiderProfileSheet extends StatefulWidget {
  const RiderProfileSheet({
    super.key,
    required this.riderProfile,
    required this.currentRideActive,
  });

  final RiderProfileController riderProfile;
  final bool currentRideActive;

  static Future<void> show(
    BuildContext context,
    RiderProfileController riderProfile, {
    bool currentRideActive = false,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => RiderProfileSheet(
      riderProfile: riderProfile,
      currentRideActive: currentRideActive,
    ),
  );

  @override
  State<RiderProfileSheet> createState() => _RiderProfileSheetState();
}

class _RiderProfileSheetState extends State<RiderProfileSheet> {
  late final TextEditingController _nameController = TextEditingController(
    text: widget.riderProfile.displayName,
  );
  late MotorcycleIconStyle _style = widget.riderProfile.motorcycleStyle;
  late RiderSymbol _symbol = widget.riderProfile.riderSymbol;
  late RiderColor _color = widget.riderProfile.riderColor;
  final _customRangeController = TextEditingController();
  final _reserveController = TextEditingController();
  String? _nameError;
  bool _saving = false;
  DistanceUnit _unit = DistanceUnit.miles;
  double? _typicalRangeDisplay;
  bool _tankRangeLoaded = false;
  final _tankRangeKey = GlobalKey();
  final _noiseKey = GlobalKey();
  final _noiseController = TextEditingController();
  BikeProfileStore? _bikeStore;
  bool _bikeLoadFailed = false;
  BikeDisplacementClass _bikeClass = BikeDisplacementClass.standard;
  BikeEmissionBadge _badge = BikeEmissionBadge.unspecified;
  RoadSuitabilityPreference _roads = RoadSuitabilityPreference.twistyBRoads;
  bool _mainUrbanRoads = false;

  static const _mileChips = <double>[100, 130, 160, 200, 250];
  static const _kmPerMile = 1.609344;

  @override
  void initState() {
    super.initState();
    unawaited(_loadTankRange());
    unawaited(_loadBike());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _noiseController.dispose();
    _customRangeController.dispose();
    _reserveController.dispose();
    super.dispose();
  }

  Future<void> _loadBike() async {
    try {
      final store = await BikeProfileStore.load();
      if (!mounted) return;
      final profile = store.profile;
      setState(() {
        _bikeStore = store;
        _bikeClass = profile.displacementClass;
        _badge = profile.emissionBadge;
        _noiseController.text = profile.stationaryNoiseDb?.toString() ?? '';
        _roads = profile.roadSuitability;
        _mainUrbanRoads = profile.stayOnMainUrbanRoads;
      });
    } on Object {
      if (mounted) setState(() => _bikeLoadFailed = true);
    }
  }

  String? get _noiseError {
    final text = _noiseController.text.trim();
    return text.isEmpty || BikeProfile.validNoise(int.tryParse(text))
        ? null
        : 'Enter a value from 60 to 130 dB.';
  }

  Future<void> _loadTankRange() async {
    try {
      final locale = WidgetsBinding.instance.platformDispatcher.locale;
      final units = await DistanceUnitController.load(locale: locale);
      final profile = await BikeFuelRangeProfile.load();
      if (!mounted) {
        units.dispose();
        return;
      }
      setState(() {
        _unit = units.value;
        _tankRangeLoaded = true;
        if (profile != null) {
          _typicalRangeDisplay = _fromKm(profile.typicalRangeKm);
          _customRangeController.text = _formatRange(_typicalRangeDisplay!);
          _reserveController.text = _formatRange(
            _fromKm(profile.reserveWarningKm),
          );
        }
      });
      units.dispose();
    } on Object {
      if (mounted) setState(() => _tankRangeLoaded = true);
    }
  }

  List<double> get _rangeChips => _unit == DistanceUnit.miles
      ? _mileChips
      : [for (final miles in _mileChips) (miles * _kmPerMile).roundToDouble()];

  String get _unitSuffix => _unit == DistanceUnit.miles ? 'mi' : 'km';

  double _fromKm(double kilometres) =>
      _unit == DistanceUnit.miles ? kilometres / _kmPerMile : kilometres;

  double _toKm(double display) =>
      _unit == DistanceUnit.miles ? display * _kmPerMile : display;

  String _formatRange(double value) {
    final rounded = value.roundToDouble();
    return (value - rounded).abs() < 0.05
        ? rounded.round().toString()
        : value.toStringAsFixed(1);
  }

  double? _parse(TextEditingController controller) {
    final value = double.tryParse(controller.text.trim());
    return value != null && value.isFinite ? value : null;
  }

  String? get _rangeError {
    if (_customRangeController.text.trim().isEmpty) return null;
    final range = _parse(_customRangeController);
    return range == null || range <= 0 ? 'Enter a range above 0.' : null;
  }

  /// A reserve as big as the tank would warn from the moment it is filled.
  String? get _reserveError {
    if (_reserveController.text.trim().isEmpty) return null;
    final range = _parse(_customRangeController) ?? _typicalRangeDisplay;
    if (range == null || range <= 0) return null;
    final reserve = _parse(_reserveController);
    if (reserve == null) return 'Enter the reserve as a number.';
    return reserve < range
        ? null
        : 'Reserve must be less than your ${_formatRange(range)} $_unitSuffix '
              'range.';
  }

  bool get _tankRangeValid => _rangeError == null && _reserveError == null;

  Future<void> _persistTankRange() async {
    if (!_tankRangeValid) return;
    final typical = _typicalRangeDisplay;
    if (typical == null || !typical.isFinite || typical <= 0) {
      await BikeFuelRangeProfile.clear();
      return;
    }
    final reserveText = _reserveController.text.trim();
    final reserveDisplay = double.tryParse(reserveText);
    final reserveKm =
        reserveDisplay != null && reserveDisplay.isFinite && reserveDisplay >= 0
        ? _toKm(reserveDisplay)
        : _toKm(typical) * 0.15;
    await BikeFuelRangeProfile(
      typicalRangeKm: _toKm(typical),
      reserveWarningKm: reserveKm,
    ).save();
  }

  Future<void> _selectRangeChip(double value) async {
    setState(() {
      _typicalRangeDisplay = value;
      _customRangeController.text = _formatRange(value);
      if (_reserveController.text.trim().isEmpty) {
        _reserveController.text = _formatRange(value * 0.15);
      }
    });
    await _persistTankRange();
  }

  Future<void> _applyCustomRange() async {
    final parsed = double.tryParse(_customRangeController.text.trim());
    if (parsed == null || !parsed.isFinite || parsed <= 0) {
      setState(() {});
      return;
    }
    setState(() {
      _typicalRangeDisplay = parsed;
      if (_reserveController.text.trim().isEmpty) {
        _reserveController.text = _formatRange(parsed * 0.15);
      }
    });
    await _persistTankRange();
  }

  Future<void> _applyReserve() async {
    setState(() {});
    if (_typicalRangeDisplay == null) return;
    await _persistTankRange();
  }

  Future<void> _clearTankRange() async {
    setState(() {
      _typicalRangeDisplay = null;
      _customRangeController.clear();
      _reserveController.clear();
    });
    await BikeFuelRangeProfile.clear();
  }

  @override
  Widget build(BuildContext context) => AnimatedPadding(
    duration: const Duration(milliseconds: 180),
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 10, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Your rider profile',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                IconButton(
                  key: const Key('close-rider-profile'),
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Flexible(child: _form()),
        ],
      ),
    ),
  );

  Widget _form() => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(22, 0, 22, 28),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.currentRideActive
              ? 'Changes are saved for your next ride. Your current ride keeps the identity you joined with so the roster stays consistent.'
              : 'This identity is prefilled for your next ride.',
          style: const TextStyle(color: TecColors.textMuted, height: 1.4),
        ),
        const SizedBox(height: 20),
        TextField(
          key: const Key('profile-name-field'),
          controller: _nameController,
          maxLength: 24,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) => setState(() => _nameError = null),
          decoration: InputDecoration(
            labelText: 'Rider name',
            counterText: '',
            errorText: _nameError,
          ),
        ),
        const SizedBox(height: 18),
        RiderSymbolPicker(
          displayName: _nameController.text,
          selectedSymbol: _symbol,
          motorcycleStyle: _style,
          badgeColor: _color.color,
          keyPrefix: 'profile-symbol',
          bikeKeyPrefix: 'profile-bike',
          onSymbolChanged: (symbol) => setState(() => _symbol = symbol),
          onMotorcycleStyleChanged: (style) => setState(() => _style = style),
        ),
        const SizedBox(height: 18),
        const Text('Your colour', style: TextStyle(color: TecColors.textMuted)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final color in RiderColor.values)
              Semantics(
                button: true,
                selected: color == _color,
                label: '${color.label} rider colour',
                child: InkWell(
                  key: Key('profile-colour-${color.name}'),
                  customBorder: const CircleBorder(),
                  onTap: () => setState(() => _color = color),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: color.color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: color == _color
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
        const SizedBox(height: 24),
        _motorcycleSection(),
        const SizedBox(height: 24),
        _BikeFuelRangeSection(
          key: _tankRangeKey,
          loaded: _tankRangeLoaded,
          unitSuffix: _unitSuffix,
          chips: _rangeChips,
          selectedRange: _typicalRangeDisplay,
          customController: _customRangeController,
          reserveController: _reserveController,
          onChipSelected: (value) => unawaited(_selectRangeChip(value)),
          onCustomSubmitted: () => unawaited(_applyCustomRange()),
          onReserveSubmitted: () => unawaited(_applyReserve()),
          onClear: () => unawaited(_clearTankRange()),
          rangeError: _rangeError,
          reserveError: _reserveError,
          onEdited: () => setState(() {}),
        ),
        const SizedBox(height: 24),
        FilledButton(
          key: const Key('save-rider-profile'),
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox.square(
                  dimension: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save profile'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          key: const Key('replay-onboarding'),
          onPressed: _saving ? null : _replayOnboarding,
          icon: const Icon(Icons.replay_outlined),
          label: Text(
            widget.currentRideActive
                ? 'Replay guide after this ride'
                : 'Replay setup guide',
          ),
        ),
      ],
    ),
  );

  Widget _selector<T extends Enum>({
    required String label,
    required T value,
    required List<T> options,
    required String Function(T) describe,
    required ValueChanged<T> onChanged,
  }) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      itemHeight: null,
      dropdownColor: TecColors.surface3,
      decoration: InputDecoration(
        labelText: label,
        constraints: const BoxConstraints(minHeight: TecSize.control),
      ),
      items: [
        for (final option in options)
          DropdownMenuItem(
            value: option,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(describe(option)),
            ),
          ),
      ],
      selectedItemBuilder: (context) => [
        for (final option in options)
          Text(describe(option), maxLines: 1, overflow: TextOverflow.ellipsis),
      ],
      onChanged: _saving
          ? null
          : (next) {
              if (next != null) setState(() => onChanged(next));
            },
    ),
  );

  Widget _motorcycleSection() => Material(
    color: TecColors.surface2,
    borderRadius: BorderRadius.circular(TecRadius.control),
    child: Padding(
      padding: const EdgeInsets.all(TecSize.margin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Your motorcycle',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (_bikeLoadFailed)
            const Text(
              'Motorcycle settings unavailable.',
              style: TextStyle(color: TecColors.caution),
            )
          else if (_bikeStore == null)
            const LinearProgressIndicator()
          else ...[
            _selector(
              label: 'Engine / license class',
              value: _bikeClass,
              options: BikeDisplacementClass.values,
              describe: (value) => value.label,
              onChanged: (value) => _bikeClass = value,
            ),
            _selector(
              label: 'Emissions / city-zone badge',
              value: _badge,
              options: BikeEmissionBadge.values,
              describe: (value) => value.label,
              onChanged: (value) => _badge = value,
            ),
            const SizedBox(height: 16),
            TextField(
              key: _noiseKey,
              controller: _noiseController,
              enabled: !_saving,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Stationary noise U.1 (dB)',
                helperText: 'Optional — flags Tirol 95 dB zones',
                helperMaxLines: 2,
                errorText: _noiseError,
                errorMaxLines: 2,
              ),
              onChanged: (_) => setState(() {}),
            ),
            _selector(
              label: context.l10n.roadQualityPreference,
              value: _roads,
              options: RoadSuitabilityPreference.values,
              describe: (value) => value.label,
              onChanged: (value) => _roads = value,
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.l10n.stayOnMainUrbanRoads),
              subtitle: Text(context.l10n.stayOnMainUrbanRoadsSubtitle),
              value: _mainUrbanRoads,
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _mainUrbanRoads = value),
            ),
          ],
        ],
      ),
    ),
  );

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Enter the name your group will recognise.');
      return;
    }
    if (_noiseError != null) {
      await Scrollable.ensureVisible(
        _noiseKey.currentContext!,
        alignment: 0.5,
        duration: const Duration(milliseconds: 180),
      );
      return;
    }
    if (_tankRangeLoaded && !_tankRangeValid) {
      setState(() {});
      final section = _tankRangeKey.currentContext;
      if (section != null) {
        await Scrollable.ensureVisible(
          section,
          alignment: 1,
          duration: const Duration(milliseconds: 180),
        );
      }
      return;
    }
    setState(() => _saving = true);
    try {
      await _bikeStore?.save(
        BikeProfile(
          displacementClass: _bikeClass,
          emissionBadge: _badge,
          stationaryNoiseDb: int.tryParse(_noiseController.text.trim()),
          roadSuitability: _roads,
          stayOnMainUrbanRoads: _mainUrbanRoads,
        ),
      );
    } on Object {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save your motorcycle. Try again.'),
        ),
      );
      return;
    }
    if (!mounted) return;
    await widget.riderProfile.save(
      displayName: name,
      motorcycleStyle: _style,
      riderSymbol: _symbol,
      riderColor: _color,
    );
    if (_tankRangeLoaded) {
      await _applyCustomRange();
      await _persistTankRange();
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _replayOnboarding() async {
    await widget.riderProfile.replayOnboarding();
    if (mounted) Navigator.of(context).pop();
  }
}

class _BikeFuelRangeSection extends StatelessWidget {
  const _BikeFuelRangeSection({
    super.key,
    required this.loaded,
    required this.unitSuffix,
    required this.chips,
    required this.selectedRange,
    required this.customController,
    required this.reserveController,
    required this.onChipSelected,
    required this.onCustomSubmitted,
    required this.onReserveSubmitted,
    required this.onClear,
    required this.rangeError,
    required this.reserveError,
    required this.onEdited,
  });

  final bool loaded;
  final String unitSuffix;
  final List<double> chips;
  final double? selectedRange;
  final TextEditingController customController;
  final TextEditingController reserveController;
  final ValueChanged<double> onChipSelected;
  final VoidCallback onCustomSubmitted;
  final VoidCallback onReserveSubmitted;
  final VoidCallback onClear;
  final String? rangeError;
  final String? reserveError;
  final VoidCallback onEdited;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      key: const Key('rider-profile-tank-range-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.bikeFuelRangeTitle,
          style: const TextStyle(
            color: TecColors.text,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Optional. Your typical range is shared with your group during live location sharing. Your reserve stays on this phone.',
          style: TextStyle(color: TecColors.textMuted, height: 1.4),
        ),
        const SizedBox(height: 12),
        if (!loaded)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: LinearProgressIndicator(),
          )
        else ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final chip in chips)
                ChoiceChip(
                  key: Key('rider-profile-tank-range-chip-${chip.round()}'),
                  label: Text(
                    chip == chips.last
                        ? '${chip.round()}+ $unitSuffix'
                        : '${chip.round()} $unitSuffix',
                  ),
                  selected:
                      selectedRange != null &&
                      (selectedRange! - chip).abs() < 0.6,
                  onSelected: (_) => onChipSelected(chip),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('rider-profile-tank-range-custom'),
            controller: customController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
            decoration: InputDecoration(
              labelText: l10n.customTypicalRange(unitSuffix),
              errorText: rangeError,
            ),
            onChanged: (_) => onEdited(),
            onSubmitted: (_) => onCustomSubmitted(),
            onEditingComplete: onCustomSubmitted,
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('rider-profile-tank-reserve-field'),
            controller: reserveController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
            decoration: InputDecoration(
              labelText: l10n.reserveWarningThreshold(unitSuffix),
              helperText: 'Warn when this much range remains. Defaults to 15%.',
              errorText: reserveError,
              errorMaxLines: 2,
            ),
            onChanged: (_) => onEdited(),
            onSubmitted: (_) => onReserveSubmitted(),
            onEditingComplete: onReserveSubmitted,
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            key: const Key('rider-profile-tank-range-clear'),
            onPressed: onClear,
            child: Text(l10n.clearTankRange),
          ),
        ],
      ],
    );
  }
}
