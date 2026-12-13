import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show SmtpEncryption;

import '../data/models.dart';
import '../generated/i18n/app_localizations.dart';
import '../l10n.dart';
import '../theme/kuebiko_theme.dart';

/// The checks of the server, so that mistakes show up before sending.
class Check {
  const Check(this.l);

  Check.of(BuildContext context) : l = context.l10n;

  final AppLocalizations l;

  String? required(String? value) => value == null || value.trim().isEmpty ? l.fieldRequired : null;

  String? email(String? value) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value?.trim() ?? '') ? null : l.emailInvalid;

  String? optionalEmail(String? value) => value == null || value.trim().isEmpty ? null : email(value);

  String? password(String? value) {
    final text = value ?? '';
    final good =
        text.length >= 8 &&
        text.contains(RegExp(r'\p{Ll}', unicode: true)) &&
        text.contains(RegExp(r'\p{Lu}', unicode: true)) &&
        text.contains(RegExp(r'\d')) &&
        text.contains(RegExp(r'[^\p{L}\p{N}\s]', unicode: true));
    return good ? null : l.passwordRules;
  }

  String? newPassword(String? value) => value == null || value.isEmpty ? null : password(value);

  String? port(String? value) {
    final port = int.tryParse(value ?? '');
    return port != null && port > 0 && port < 65536 ? null : l.portInvalid;
  }

  String? url(String? value) {
    final uri = Uri.tryParse(value?.trim() ?? '');
    return uri != null && uri.host.isNotEmpty && (uri.scheme == 'http' || uri.scheme == 'https') ? null : l.urlInvalid;
  }
}

/// A text field that writes into the object behind it with [onChanged].
class AppField extends StatefulWidget {
  const AppField({
    super.key,
    required this.label,
    required this.onChanged,
    this.initial = '',
    this.hint,
    this.help,
    this.secret = false,
    this.validator,
    this.keyboard,
    this.autofill,
    this.onSubmitted,
  });

  final String label;
  final String initial;
  final ValueChanged<String> onChanged;
  final String? hint;
  final String? help;

  /// Hidden, with a button to show it.
  final bool secret;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboard;
  final String? autofill;
  final VoidCallback? onSubmitted;

  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  late bool _hidden = widget.secret;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: widget.initial,
      obscureText: _hidden,
      autocorrect: !widget.secret,
      enableSuggestions: !widget.secret,
      keyboardType: widget.keyboard,
      inputFormatters: [if (widget.keyboard == TextInputType.number) FilteringTextInputFormatter.digitsOnly],
      autofillHints: widget.autofill == null ? null : [widget.autofill!],
      autovalidateMode: AutovalidateMode.onUnfocus,
      validator: widget.validator,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted == null ? null : (_) => widget.onSubmitted!(),
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        helperText: widget.help,
        helperMaxLines: 3,
        errorMaxLines: 3,
        suffixIcon: !widget.secret
            ? null
            : IconButton(
                tooltip: _hidden ? context.l10n.show : context.l10n.hide,
                icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _hidden = !_hidden),
              ),
      ),
    );
  }
}

/// A choice from a list, looking like [AppField].
class AppChoice<T> extends StatelessWidget {
  const AppChoice({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.help,
  });

  final String label;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;
  final String? help;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label, helperText: help, helperMaxLines: 3),
    items: [for (final MapEntry(:key, :value) in options.entries) DropdownMenuItem(value: key, child: Text(value))],
    onChanged: (value) => onChanged(value as T),
  );
}

/// Fields below each other, or in pairs where there is room.
class FieldColumn extends StatelessWidget {
  const FieldColumn({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, child) in children.indexed) ...[if (i > 0) const SizedBox(height: 16), child],
    ],
  );
}

class FieldPair extends StatelessWidget {
  const FieldPair(this.first, this.second, {super.key, this.flex = const (1, 1)});

  final Widget first;
  final Widget second;
  final (int, int) flex;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => box.maxWidth < 420
        ? FieldColumn(children: [first, second])
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: flex.$1, child: first),
              const SizedBox(width: 12),
              Expanded(flex: flex.$2, child: second),
            ],
          ),
  );
}

/// A remark with an icon; [error] for things that went wrong.
class Note extends StatelessWidget {
  const Note(this.text, {super.key, this.icon = Icons.info_outline, this.error = false});

  final String text;
  final IconData icon;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = error ? scheme.error : KuebikoColors.of(context).accentText;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: error ? scheme.error : KuebikoColors.of(context).hairline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.45))),
        ],
      ),
    );
  }
}

/// Database or Redis, in the setup and in the settings. A connection from the environment of the
/// server is only shown: the server rejects changes to it.
class ConnectionFields extends StatelessWidget {
  const ConnectionFields({super.key, required this.connection, required this.isRedis});

  final Connection connection;
  final bool isRedis;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final check = Check(l);
    final c = connection;
    if (c.fromEnvironment) {
      // before the setup the server only tells that there is a connection
      return Note(
        c.host.isEmpty ? l.connectionFixedSetup : l.connectionFixed('${c.host}:${c.port}'),
        icon: Icons.check_circle_outline,
      );
    }
    return FieldColumn(
      children: [
        FieldPair(
          flex: const (3, 1),
          AppField(
            label: l.server,
            initial: c.host,
            hint: isRedis ? 'redis.example.org' : 'db.example.org',
            validator: check.required,
            onChanged: (v) => c.host = v.trim(),
          ),
          AppField(
            label: l.port,
            initial: '${c.port}',
            keyboard: TextInputType.number,
            validator: check.port,
            onChanged: (v) => c.port = int.tryParse(v) ?? c.port,
          ),
        ),
        if (isRedis)
          FieldPair(
            AppField(
              label: l.optional(l.password),
              initial: c.password,
              secret: true,
              onChanged: (v) => c.password = v,
            ),
            AppField(
              label: l.databaseNumber,
              initial: c.database,
              keyboard: TextInputType.number,
              validator: check.required,
              onChanged: (v) => c.database = v,
            ),
          )
        else ...[
          AppField(
            label: l.databaseName,
            initial: c.database,
            validator: check.required,
            onChanged: (v) => c.database = v.trim(),
          ),
          FieldPair(
            AppField(
              label: l.user,
              initial: c.username,
              validator: check.required,
              onChanged: (v) => c.username = v.trim(),
            ),
            AppField(label: l.password, initial: c.password, secret: true, onChanged: (v) => c.password = v),
          ),
        ],
      ],
    );
  }
}

/// SMTP, in the setup and in the settings.
class MailFields extends StatelessWidget {
  const MailFields({super.key, required this.mail});

  final MailSettings mail;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final check = Check(l);
    return FieldColumn(
      children: [
        FieldPair(
          flex: const (3, 1),
          AppField(
            label: l.smtpServer,
            initial: mail.host,
            hint: 'mail.example.org',
            validator: check.required,
            onChanged: (v) => mail.host = v.trim(),
          ),
          AppField(
            label: l.port,
            initial: '${mail.port}',
            keyboard: TextInputType.number,
            validator: check.port,
            onChanged: (v) => mail.port = int.tryParse(v) ?? mail.port,
          ),
        ),
        AppChoice(
          label: l.encryption,
          value: mail.encryption,
          options: {
            SmtpEncryption.starttls: 'STARTTLS',
            SmtpEncryption.tls: 'TLS',
            SmtpEncryption.ssl: 'SSL',
            SmtpEncryption.none: l.none,
          },
          onChanged: (v) => mail.encryption = v,
        ),
        FieldPair(
          AppField(label: l.optional(l.user), initial: mail.username, onChanged: (v) => mail.username = v.trim()),
          AppField(
            label: l.optional(l.password),
            initial: mail.password,
            secret: true,
            onChanged: (v) => mail.password = v,
          ),
        ),
        AppField(
          label: l.optional(l.sender),
          initial: mail.from,
          hint: 'kuebiko@example.org',
          validator: check.optionalEmail,
          onChanged: (v) => mail.from = v.trim(),
        ),
      ],
    );
  }
}
