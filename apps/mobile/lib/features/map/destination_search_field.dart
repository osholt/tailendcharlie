import 'package:flutter/material.dart';

import '../../app/tec_theme.dart';

/// The way to a destination, in the one place a rider looks for it.
///
/// Free roam and a created-but-unstarted ride are the same map with different
/// capabilities, and they used to ask for a destination in different places:
/// free roam through a search field standing on the map, a created ride through
/// an `add_road` icon button in the app bar. Same intent, two affordances, two
/// positions — so a rider who had just used one had to find the other (#579).
///
/// The two do **not** do the same thing, and deliberately still do not. Free
/// roam's search creates or plans a ride around a destination; the ride's adds
/// a destination to the route already loaded. What they now share is where they
/// are and what they look like, so the difference is in the outcome rather than
/// in having to hunt for the control.
///
/// One widget rather than two matching ones, because two matching ones drift.
class DestinationSearchField extends StatelessWidget {
  const DestinationSearchField({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: TecColors.surface3,
    borderRadius: BorderRadius.circular(TecRadius.control),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: const SizedBox(
        height: TecSize.control,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(Icons.search_rounded, size: 26, color: TecColors.text),
              SizedBox(width: 12),
              // Words as well as the glass. A bare magnifying glass is the
              // failure #306 was raised over.
              Flexible(
                child: Text(
                  'Where to?',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: TecColors.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
