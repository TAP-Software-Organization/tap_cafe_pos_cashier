import 'package:flutter/material.dart';

import 'dish_photo_placeholder.dart';

/// Where a dish photo was asked for and none came back.
///
/// This drew an empty `Container()` — the slot sat blank, and a photo that
/// failed to load looked exactly like a slot that was never meant to hold
/// one. It now shows the app's mark, like every other photo slot.
class PlaceholderImage extends StatelessWidget {
  const PlaceholderImage({super.key});

  @override
  Widget build(BuildContext context) => const Center(child: ZakazetMark());
}
