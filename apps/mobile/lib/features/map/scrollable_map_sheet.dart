import 'package:flutter/material.dart';

import 'sheet_close_button.dart';

/// Keeps the title and close button reachable even when the content fills
/// the screen at a large text size.
class ScrollableMapSheet extends StatelessWidget {
  const ScrollableMapSheet({
    super.key,
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 16, end: 4),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                    maxLines: MediaQuery.sizeOf(context).height < 440 ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SheetCloseButton(),
            ],
          ),
        ),
        Flexible(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            shrinkWrap: true,
            children: children,
          ),
        ),
      ],
    ),
  );
}
