import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/imported_route.dart';
import '../../services/gpx_exporter.dart';

typedef ClubGpxSharer =
    Future<void> Function(String gpxXml, String fileName, ImportedRoute route);

/// Share the same file from the library, route options or a touring day.
Future<void> shareClubGpxFile(
  BuildContext context, {
  required ImportedRoute route,
  ClubGpxSharer? onShareClubGpx,
}) async {
  try {
    const exporter = GpxExporter();
    final xml = exporter.exportClubGpx(route);
    final fileName = exporter.clubFileName(route);
    if (onShareClubGpx != null) {
      await onShareClubGpx(xml, fileName, route);
      return;
    }
    final box = context.findRenderObject();
    await SharePlus.instance.share(
      ShareParams(
        title: 'Club GPX · ${route.name}',
        subject: 'Tail End Charlie · ${route.name}',
        files: [
          XFile.fromData(
            utf8.encode(xml),
            mimeType: 'application/gpx+xml',
            name: fileName,
          ),
        ],
        fileNameOverrides: [fileName],
        sharePositionOrigin: box is RenderBox && box.hasSize
            ? box.localToGlobal(Offset.zero) & box.size
            : null,
      ),
    );
  } on Object {
    if (!context.mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(
        content: Text('Could not share this GPX file. Try again.'),
      ),
    );
  }
}
