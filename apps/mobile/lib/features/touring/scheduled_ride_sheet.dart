import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/tec_theme.dart';
import '../../domain/distance_unit.dart';
import '../../domain/geo_point.dart';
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
    this.initialMeetingPointName,
    this.initialMeetingPoint,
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
  final String? initialMeetingPointName;
  final GeoPoint? initialMeetingPoint;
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
    String? initialMeetingPointName,
    GeoPoint? initialMeetingPoint,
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
        initialMeetingPointName: initialMeetingPointName,
        initialMeetingPoint: initialMeetingPoint,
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
  late DateTime _startDateTime;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.initialTitle ?? 'Sunday Group Ride',
    );
    _meetingPointController = TextEditingController(
      text: widget.initialMeetingPointName ?? 'Loomies Café',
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
    _rideCodeController = TextEditingController(
      text: widget.initialRideCode ?? '',
    );

    final base =
        widget.initialStartTime?.toUtc() ??
        DateTime.now().toUtc().add(const Duration(days: 1));
    _startDateTime = DateTime.utc(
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
    super.dispose();
  }

  ScheduledRideInvite _buildInvite() {
    final title = _titleController.text.trim().isEmpty
        ? 'Group Ride'
        : _titleController.text.trim();
    final meetingPointName = _meetingPointController.text.trim().isEmpty
        ? 'Meeting point TBC'
        : _meetingPointController.text.trim();
    final routeName = _routeNameController.text.trim().isEmpty
        ? title
        : _routeNameController.text.trim();
    final rideCode = _rideCodeController.text.trim().isEmpty
        ? 'TBC'
        : _rideCodeController.text.trim().toUpperCase();
    final rawDistance = double.tryParse(_distanceController.text.trim());
    final distanceMeters = rawDistance == null || rawDistance < 0
        ? 0.0
        : widget.distanceUnit == DistanceUnit.miles
        ? rawDistance * 1609.344
        : rawDistance * 1000.0;
    final joinUrl = rideCode == 'TBC'
        ? widget.joinUrlBase
        : '${widget.joinUrlBase}#$rideCode';

    return ScheduledRideInvite(
      title: title,
      startTimeUtc: _startDateTime.toUtc(),
      meetingPointName: meetingPointName,
      meetingPoint:
          widget.initialMeetingPoint ??
          const GeoPoint(latitude: 51.0282, longitude: -1.1194),
      rideCode: rideCode,
      routeName: routeName,
      distanceMeters: distanceMeters,
      joinUrl: joinUrl,
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDateTime,
      firstDate: DateTime.utc(2024, 1, 1),
      lastDate: DateTime.utc(2035, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _startDateTime = DateTime.utc(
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
      _startDateTime = DateTime.utc(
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
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text('Exported $fileName.')),
        );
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
      '${_two(_startDateTime.hour)}:${_two(_startDateTime.minute)} UTC';

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final unit = widget.distanceUnit == DistanceUnit.miles ? 'mi' : 'km';
    final invite = _buildInvite();
    final previewText = invite.toShareMessage(widget.distanceUnit);

    return Column(
      key: const Key('scheduled-ride-sheet'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Schedule a group ride',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              const Text(
                'Send a WhatsApp/SMS invite card and calendar file before ride '
                'day.',
                style: TextStyle(color: TecColors.textMuted),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            children: [
              SettingsGroup(
                title: 'Ride details',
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
                        child: SizedBox(
                          height: TecSize.control,
                          child: OutlinedButton.icon(
                            key: const Key('scheduled-ride-date-button'),
                            onPressed: _pickDate,
                            icon: const Icon(
                              Icons.calendar_today_outlined,
                              size: 18,
                            ),
                            label: Text(_dateLabel),
                          ),
                        ),
                      ),
                      const SizedBox(width: TecSize.gap),
                      Expanded(
                        child: SizedBox(
                          height: TecSize.control,
                          child: OutlinedButton.icon(
                            key: const Key('scheduled-ride-time-button'),
                            onPressed: _pickTime,
                            icon: const Icon(Icons.schedule, size: 18),
                            label: Text(_timeLabel),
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
                    onChanged: (_) => setState(() {}),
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
                          textCapitalization: TextCapitalization.characters,
                          maxLength: 12,
                          decoration: const InputDecoration(
                            labelText: 'Ride code (optional)',
                            hintText: 'e.g. 123456',
                            counterText: '',
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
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
                  border: Border.all(color: TecColors.hairline),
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
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottomInset),
          decoration: const BoxDecoration(
            color: TecColors.surface1,
            border: Border(top: BorderSide(color: TecColors.hairline)),
          ),
          child: Column(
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
          ),
        ),
      ],
    );
  }
}
