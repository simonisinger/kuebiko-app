import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../l10n.dart';
import '../theme/kuebiko_theme.dart';

/// Puts a library into the side menu or takes it out.
class PinButton extends StatelessWidget {
  const PinButton({super.key, required this.library});

  final Library library;

  @override
  Widget build(BuildContext context) {
    final pinned = AppScope.of(context).isPinned(library);
    final colors = KuebikoColors.of(context);
    return IconButton(
      tooltip: pinned ? context.l10n.unpin : context.l10n.pin,
      isSelected: pinned,
      color: pinned ? colors.accentText : colors.muted,
      icon: Icon(pinned ? Icons.push_pin : Icons.push_pin_outlined),
      onPressed: () => AppScope.read(context).togglePin(library),
    );
  }
}
