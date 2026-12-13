import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kuebiko_client/kuebiko_client.dart' as api;

import '../data/app_state.dart';
import '../exceptions/io/ebook_read.dart';
import '../generated/i18n/app_localizations.dart';
import '../l10n.dart';

/// What went wrong, for the user. The messages of the server are shown as they are.
String describeError(AppLocalizations l, Object error) => switch (error) {
  api.ValidationException(:final message?) || api.ConflictException(:final message?) => message,
  api.InvalidKeyException() || api.MissingKeyException() => l.errorForbidden,
  api.FileNotFoundException() => l.errorNotFound,
  api.ServerMaintenanceModeException() => l.errorMaintenance,
  api.ClientUpgradeNeededException() => l.errorAppOutdated,
  api.ServerUpgradeNeededException() => l.errorServerOutdated,
  ConversionFailed(:final reason) => reason == null ? l.errorConversion : '${l.errorConversion} $reason',
  EbookReadException() => l.errorUnreadable,
  UnimplementedError() => l.errorUnsupported,
  DioException(response: null) => l.errorOffline,
  DioException(:final response?) => l.errorServer('${response.statusCode}'),
  _ => l.errorUnknown('$error'),
};

void say(BuildContext context, String text, {bool tasks = false}) => _Messages(context).show(text, tasks: tasks);

/// Runs [action] and says how it went. Returns whether it worked.
Future<bool> attempt(
  BuildContext context,
  Future<void> Function() action, {
  String? done,
  bool tasks = false,
  String Function(Object error)? describe,
}) async {
  // the page may be gone when the answer comes
  final messages = _Messages(context);
  try {
    await action();
    if (done != null) messages.show(done, tasks: tasks);
    return true;
  } catch (error) {
    messages.show(describe?.call(error) ?? describeError(messages.l10n, error));
    return false;
  }
}

class _Messages {
  _Messages(BuildContext context)
    : l10n = context.l10n,
      _messenger = ScaffoldMessenger.of(context),
      _router = GoRouter.maybeOf(context);

  final AppLocalizations l10n;
  final ScaffoldMessengerState _messenger;
  final GoRouter? _router;

  void show(String text, {bool tasks = false}) {
    if (!_messenger.mounted) return;
    _messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          persist: false,
          action: tasks ? SnackBarAction(label: l10n.tasks, onPressed: () => _router?.go('/tasks')) : null,
        ),
      );
  }
}

/// A button that waits for its action and cannot be pressed twice.
class BusyButton extends StatefulWidget {
  const BusyButton({super.key, required this.label, required this.onPressed});

  final String label;
  final Future<void> Function()? onPressed;

  @override
  State<BusyButton> createState() => _BusyButtonState();
}

class _BusyButtonState extends State<BusyButton> {
  bool _busy = false;

  Future<void> _press() async {
    setState(() => _busy = true);
    try {
      await widget.onPressed!();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: _busy || widget.onPressed == null ? null : _press,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (_busy) ...[
          const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: 10),
        ],
        Flexible(child: Text(widget.label)),
      ],
    ),
  );
}

/// Asks before something that cannot be taken back or takes long.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String text,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(action)),
        ],
      ),
    ) ??
    false;

/// Shows what [load] returns, a spinner until then, and the error with a button to try again.
class Loaded<T> extends StatefulWidget {
  const Loaded({super.key, required this.load, required this.builder});

  final Future<T> Function() load;
  final Widget Function(BuildContext context, T value, VoidCallback reload) builder;

  @override
  State<Loaded<T>> createState() => _LoadedState<T>();
}

class _LoadedState<T> extends State<Loaded<T>> {
  late Future<T> _future = widget.load();

  void _reload() => setState(() {
    _future = widget.load();
  });

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: _future,
    builder: (context, snapshot) {
      if (snapshot.hasError) return ErrorPanel(error: snapshot.error!, onRetry: _reload);
      if (!snapshot.hasData) {
        return const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        );
      }
      return widget.builder(context, snapshot.data as T, _reload);
    },
  );
}

class ErrorPanel extends StatelessWidget {
  const ErrorPanel({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_outlined, size: 36, color: Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(describeError(context.l10n, error), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: Text(context.l10n.tryAgain)),
          ],
        ),
      ),
    ),
  );
}
