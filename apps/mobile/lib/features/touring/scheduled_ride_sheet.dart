import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/tec_theme.dart';
import '../../domain/distance_unit.dart';
import '../../domain/geo_point.dart';
import '../../services/ride_invitation_link.dart';
import '../../services/scheduled_ride_invite.dart';
import '../settings/settings_group.dart';

/// Optional share seam for the WhatsApp / SMS invite text card.
typedef ScheduledRideTextSharer = Future<void> Function(String text);

/// Optional export seam for the RFC 5545 `.ics` calendar payload.
typedef ScheduledRideIcsExporter =
    Future<void> Function(String icsContent, String fileName);

/// Obsidian sheet for scheduling a future group ride and sharing a WhatsApp/SMS
/// invite card or RFC 5545 `.ics` calendar invite.
class ScheduledRideSheet extends StatefulWidget {
  const ScheduledRideSheet({
    super.key,
    this.distanceUnit = DistanceUnit.kilometres,
    this.initialTitle,
    this.initialRouteName,
    this.initialDistanceMeters,
    this.initialRideCode,
    this.initialJoinUrl,
    this.initialMeetingPointName,
    this.initialMeetingPoint,
    this.initialPrepNote,
    this.initialStartTime,
    this.joinUrlBase = 'https://tailendcharlie.app/join.html',
    this.onShareText,
    this.onExportIcs,
  });

  final DistanceUnit distanceUnit;
  final String? initialTitle;
  final String? initialRouteName;
  final double? initialDistanceMeters;
  final String? initialRideCode;
  final String? initialJoinUrl;
  final String? initialMeetingPointName;
  final GeoPoint? initialMeetingPoint;
  final String? initialPrepNote;
  final DateTime? initialStartTime;
  final String joinUrlBase;
  final ScheduledRideTextSharer? onShareText;
  final ScheduledRideIcsExporter? onExportIcs;

  static Future<void> show(
    BuildContext context, {
    DistanceUnit distanceUnit = DistanceUnit.kilometres,
    String? initialTitle,
    String? initialRouteName,
    double? initialDistanceMeters,
    String? initialRideCode,
    String? initialJoinUrl,
    String? initialMeetingPointName,
    GeoPoint? initialMeetingPoint,
    String? initialPrepNote,
    DateTime? initialStartTime,
    String joinUrlBase = 'https://tailendcharlie.app/join.html',
    ScheduledRideTextSharer? onShareText,
    ScheduledRideIcsExporter? onExportIcs,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: TecColors.surface1,
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.9,
      child: ScheduledRideSheet(
        distanceUnit: distanceUnit,
        initialTitle: initialTitle,
        initialRouteName: initialRouteName,
        initialDistanceMeters: initialDistanceMeters,
        initialRideCode: initialRideCode,
        initialJoinUrl: initialJoinUrl,
        initialMeetingPointName: initialMeetingPointName,
        initialMeetingPoint: initialMeetingPoint,
        initialPrepNote: initialPrepNote,
        initialStartTime: initialStartTime,
        joinUrlBase: joinUrlBase,
        onShareText: onShareText,
        onExportIcs: onExportIcs,
      ),
    ),
  );

  @override
  State<ScheduledRideSheet> createState() => _ScheduledRideSheetState();
}

class _ScheduledRideSheetState extends State<ScheduledRideSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _meetingPointController;
  late final TextEditingController _routeNameController;
  late final TextEditingController _distanceController;
  late final TextEditingController _rideCodeController;
  late final TextEditingController _prepNoteController;
  late final String _initialMeetingPointName;
  late DateTime _startDateTime;
  bool _meetingPointEdited = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle ?? '');
    _initialMeetingPointName = (widget.initialMeetingPointName ?? '').trim();
    _meetingPointController = TextEditingController(
      text: widget.initialMeetingPointName ?? '',
    );
    _routeNameController = TextEditingController(
      text: widget.initialRouteName ?? '',
    );
    final initialMeters = widget.initialDistanceMeters;
    final initialDistanceText = initialMeters != null && initialMeters > 0
        ? (widget.distanceUnit == DistanceUnit.miles
                  ? initialMeters / 1609.344
                  : initialMeters / 1000.0)
              .toStringAsFixed(1)
        : '';
    _distanceController = TextEditingController(text: initialDistanceText);
    final initialDigits = (widget.initialRideCode ?? '').replaceAll(
      RegExp(r'[^0-9]'),
      '',
    );
    _rideCodeController = TextEditingController(
      text: initialDigits.length <= 6
          ? initialDigits
          : initialDigits.substring(0, 6),
    );
    _prepNoteController = TextEditingController(
      text: widget.initialPrepNote ?? '',
    );

    final base =
        widget.initialStartTime?.toLocal() ??
        DateTime.now().add(const Duration(days: 1));
    _startDateTime = DateTime(
      base.year,
      base.month,
      base.day,
      widget.initialStartTime != null ? base.hour : 9,
      widget.initialStartTime != null ? base.minute : 0,
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _meetingPointController.dispose();
    _routeNameController.dispose();
    _distanceController.dispose();
    _rideCodeController.dispose();
    _prepNoteController.dispose();
    super.dispose();
  }

  GeoPoint? get _effectiveMeetingPoint {
    if (widget.initialMeetingPoint == null || _meetingPointEdited) {
      return null;
    }
    return widget.initialMeetingPoint;
  }

  String? _effectiveJoinUrl(String rideCode) {
    final initialUrl = widget.initialJoinUrl?.trim();
    if (initialUrl == null || initialUrl.isEmpty) return null;
    final parsed = rideInvitationFromLink(initialUrl);
    if (parsed == null) return null;
    if (rideCode.isNotEmpty && parsed.rideCode != rideCode) return null;
    return initialUrl;
  }

  ScheduledRideInvite _buildInvite() {
    final title = _titleController.text.trim().isEmpty
        ? 'Group Ride'
        : _titleController.text.trim();
    final meetingPointName = _meetingPointController.text.trim().isEmpty
        ? 'Meeting point TBC'
        : _meetingPointController.text.trim();
    final routeName = _routeNameController.text.trim();
    final rideCode = _rideCodeController.text.trim();
    final rawDistance = double.tryParse(_distanceController.text.trim());
    final distanceMeters = rawDistance == null || rawDistance <= 0
        ? null
        : widget.distanceUnit == DistanceUnit.miles
        ? rawDistance * 1609.344
        : rawDistance * 1000.0;
    final prepNote = _prepNoteController.text.trim();

    return ScheduledRideInvite(
      title: title,
      startTimeUtc: _startDateTime.toUtc(),
      meetingPointName: meetingPointName,
      meetingPoint: _effectiveMeetingPoint,
      rideCode: rideCode,
      routeName: routeName,
      distanceMeters: distanceMeters,
      joinUrl: _effectiveJoinUrl(rideCode),
      prepNote: prepNote.isEmpty ? null : prepNote,
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDateTime,
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime(2035, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _startDateTime = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _startDateTime.hour,
        _startDateTime.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _startDateTime.hour,
        minute: _startDateTime.minute,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _startDateTime = DateTime(
        _startDateTime.year,
        _startDateTime.month,
        _startDateTime.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  Future<void> _shareInviteText() async {
    final invite = _buildInvite();
    final message = invite.toShareMessage(widget.distanceUnit);
    if (widget.onShareText case final sharer?) {
      await sharer(message);
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text('Invite text ready to share.')),
        );
      }
      return;
    }

    try {
      await SharePlus.instance.share(
        ShareParams(text: message, subject: invite.title),
      );
    } on Object {
      await Clipboard.setData(ClipboardData(text: message));
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Invite text copied to clipboard.')),
      );
    }
  }

  Future<void> _exportIcs() async {
    final invite = _buildInvite();
    final ics = invite.toIcsCalendar();
    final safeSlug = invite.title
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final fileName =
        'tail-end-charlie-${safeSlug.isEmpty ? 'ride' : safeSlug}.ics';

    if (widget.onExportIcs case final exporter?) {
      await exporter(ics, fileName);
      if (mounted) {
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text('Exported $fileName.')));
      }
      return;
    }

    try {
      await SharePlus.instance.share(
        ShareParams(
          subject: '${invite.title} (.ics)',
          files: [
            XFile.fromData(
              Uint8List.fromList(utf8.encode(ics)),
              mimeType: 'text/calendar',
              name: fileName,
            ),
          ],
          fileNameOverrides: [fileName],
        ),
      );
    } on Object {
      await Clipboard.setData(ClipboardData(text: ics));
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text('Calendar invite (.ics) copied to clipboard.'),
        ),
      );
    }
  }

  static String _two(int value) => value.toString().padLeft(2, '0');

  String get _dateLabel =>
      '${_startDateTime.year}-${_two(_startDateTime.month)}-${_two(_startDateTime.day)}';

  String get _timeLabel =>
      '${_two(_startDateTime.hour)}:${_two(_startDateTime.minute)}';

  Widget _buildHeader(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Schedule a group ride',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 4),
      const Text(
        'Send a WhatsApp/SMS invite card and calendar file before ride day.',
        style: TextStyle(color: TecColors.textMuted),
      ),
    ],
  );

  Widget _buildActionButtons() => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(
        height: TecSize.control,
        child: FilledButton.icon(
          key: const Key('scheduled-ride-share-text'),
          onPressed: () => unawaited(_shareInviteText()),
          icon: const Icon(Icons.ios_share),
          label: const Text('Share invite text'),
        ),
      ),
      const SizedBox(height: TecSize.gap),
      SizedBox(
        height: TecSize.control,
        child: OutlinedButton.icon(
          key: const Key('scheduled-ride-export-ics'),
          onPressed: () => unawaited(_exportIcs()),
          icon: const Icon(Icons.event_available_outlined),
          label: const Text('Export calendar (.ics)'),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final viewportHeight = MediaQuery.sizeOf(context).height;
    final useInlineActions = bottomInset > 0 || viewportHeight < 500;
    final unit = widget.distanceUnit == DistanceUnit.miles ? 'mi' : 'km';
    final invite = _buildInvite();
    final previewText = invite.toShareMessage(widget.distanceUnit);

    return SafeArea(
      top: false,
      child: Column(
        key: const Key('scheduled-ride-sheet'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!useInlineActions)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: _buildHeader(context),
            ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                20,
                4,
                20,
                useInlineActions ? 20 + bottomInset : 16,
              ),
              children: [
                if (useInlineActions) ...[
                  _buildHeader(context),
                  const SizedBox(height: 12),
                ],
                SettingsGroup(
                  title: 'Ride details',
                  surfaceColor: TecColors.surface2,
                  children: [
                    TextField(
                      key: const Key('scheduled-ride-title-field'),
                      controller: _titleController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Ride title',
                        hintText: 'e.g. Sunday Cotswolds Loop',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('scheduled-ride-date-button'),
                            onPressed: _pickDate,
                            icon: const Icon(
                              Icons.calendar_today_outlined,
                              size: 18,
                            ),
                            label: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(_dateLabel, maxLines: 1),
                            ),
                          ),
                        ),
                        const SizedBox(width: TecSize.gap),
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('scheduled-ride-time-button'),
                            onPressed: _pickTime,
                            icon: const Icon(Icons.schedule, size: 18),
                            label: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(_timeLabel, maxLines: 1),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      key: const Key('scheduled-ride-meeting-point-field'),
                      controller: _meetingPointController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Meeting point',
                        hintText: 'e.g. Loomies Café',
                      ),
                      onChanged: (value) => setState(() {
                        final trimmed = value.trim();
                        _meetingPointEdited =
                            widget.initialMeetingPointName == null ||
                            trimmed != _initialMeetingPointName;
                      }),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      key: const Key('scheduled-ride-route-name-field'),
                      controller: _routeNameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Route name (optional)',
                        hintText: 'e.g. New Forest & Meon Valley',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            key: const Key('scheduled-ride-distance-field'),
                            controller: _distanceController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Distance ($unit, optional)',
                              hintText: 'e.g. 120',
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: TecSize.gap),
                        Expanded(
                          child: TextField(
                            key: const Key('scheduled-ride-code-field'),
                            controller: _rideCodeController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(6),
                            ],
                            maxLength: 6,
                            decoration: const InputDecoration(
                              labelText: 'Ride code (optional)',
                              hintText: '6-digit code',
                              counterText: '',
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      key: const Key('scheduled-ride-prep-note-field'),
                      controller: _prepNoteController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Fuel-up / prep note (optional)',
                        hintText: 'Full tanks before departure',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ],
                ),
                const SettingsGroupTitle('WhatsApp / SMS preview'),
                Container(
                  key: const Key('scheduled-ride-preview-card'),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: TecColors.surface2,
                    borderRadius: BorderRadius.circular(TecRadius.card),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.chat_bubble_outline,
                            size: 16,
                            color: TecColors.ok,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Shareable invite card',
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(color: TecColors.ok),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SelectableText(
                        previewText,
                        key: const Key('scheduled-ride-preview-text'),
                        style: const TextStyle(
                          color: TecColors.text,
                          height: 1.45,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                if (useInlineActions) ...[
                  const SizedBox(height: 16),
                  _buildActionButtons(),
                ],
              ],
            ),
          ),
          if (!useInlineActions)
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: const BoxDecoration(
                color: TecColors.surface1,
                border: Border(top: BorderSide(color: TecColors.hairline)),
              ),
              child: _buildActionButtons(),
            ),
        ],
      ),
    );
  }
}
