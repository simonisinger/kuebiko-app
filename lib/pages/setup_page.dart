import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../generated/i18n/app_localizations.dart';
import '../l10n.dart';
import '../theme/kuebiko_theme.dart';
import '../widget/feedback.dart';
import '../widget/form_parts.dart';
import 'settings_pages.dart' show scanIntervals;

enum _Step { token, connections, admin, server, finish }

(String title, String intro) _describe(AppLocalizations l, _Step step) => switch (step) {
  _Step.token => (l.setupToken, l.setupTokenIntro),
  _Step.connections => (l.connections, l.connectionsIntro),
  _Step.admin => (l.setupAccount, l.setupAccountIntro),
  _Step.server => (l.server, l.setupServerIntro),
  _Step.finish => (l.setupOverview, l.setupOverviewIntro),
};

/// First setup of a server (POST /v1/setup), only in the web app and only locally. Everything is
/// sent at the end in one request; the server tests the connections before it stores them.
class SetupPage extends StatefulWidget {
  const SetupPage({super.key});

  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  final _form = GlobalKey<FormState>();
  final _mail = MailSettings();
  _Step _step = _Step.token;
  String _token = '';
  String _name = '';
  String _email = '';
  String _password = '';
  bool _useMail = false;
  bool _running = false;
  String _anilistToken = '';
  int _interval = 900;
  late String _url = AppScope.read(context).origin.origin;
  late final Connection _mysql = _connection('mysql', Connection.mysql());
  late final Connection _redis = _connection('redis', Connection.redis());

  /// What the server was started with is not asked for, it would be rejected.
  Connection _connection(String kind, Connection empty) =>
      AppScope.read(context).setupConnections[kind] == 'environment'
      ? Connection(port: empty.port, fromEnvironment: true)
      : empty;

  void _next() {
    if (!_form.currentState!.validate()) return;
    if (_step == _Step.finish) {
      _finish();
    } else {
      setState(() => _step = _Step.values[_step.index + 1]);
    }
  }

  Future<void> _finish() async {
    final state = AppScope.read(context);
    setState(() => _running = true);
    await attempt(
      context,
      () => state.setup(
        token: _token,
        name: _name,
        email: _email,
        password: _password,
        url: Uri.parse(_url),
        scanInterval: _interval,
        mysql: _mysql,
        redis: _redis,
        anilistToken: _anilistToken,
        mail: _useMail ? _mail : null,
      ),
      done: context.l10n.setupDone,
    );
    if (mounted) setState(() => _running = false);
  }

  List<Widget> _fields() {
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    final check = Check(l);
    String describe(Connection c) => c.fromEnvironment ? l.alreadyConnected : '${c.host}:${c.port}';
    switch (_step) {
      case _Step.token:
        return [
          Text(l.setupTokenText, style: const TextStyle(height: 1.5)),
          const _Command('Docker Compose', 'docker compose logs init'),
          const _Command('Kubernetes', 'kubectl logs job/kuebiko-init'),
          AppField(
            label: l.setupToken,
            initial: _token,
            validator: check.required,
            onChanged: (v) => _token = v.trim(),
            onSubmitted: _next,
          ),
        ];
      case _Step.connections:
        return [
          Text(l.databaseMysql, style: text.titleLarge),
          ConnectionFields(connection: _mysql, isRedis: false),
          const SizedBox(height: 4),
          Text('Redis', style: text.titleLarge),
          ConnectionFields(connection: _redis, isRedis: true),
        ];
      case _Step.admin:
        return [
          AppField(label: l.name, initial: _name, validator: check.required, onChanged: (v) => _name = v.trim()),
          AppField(
            label: l.email,
            initial: _email,
            help: l.emailHint,
            keyboard: TextInputType.emailAddress,
            validator: check.email,
            onChanged: (v) => _email = v.trim(),
          ),
          AppField(
            label: l.password,
            initial: _password,
            secret: true,
            help: l.passwordRules,
            validator: check.password,
            onChanged: (v) => _password = v,
          ),
          AppField(
            label: l.repeatPassword,
            initial: _password,
            secret: true,
            validator: (v) => v == _password ? null : l.passwordNotEqual,
            onChanged: (_) {},
          ),
        ];
      case _Step.server:
        return [
          AppField(
            label: l.publicAddress,
            initial: _url,
            help: l.publicAddressSetupHint,
            keyboard: TextInputType.url,
            validator: check.url,
            onChanged: (v) => _url = v.trim(),
          ),
          AppChoice(
            label: l.scanInterval,
            value: _interval,
            options: scanIntervals(l, 900),
            onChanged: (v) => _interval = v,
          ),
          AppField(
            label: l.optional(l.anilistToken),
            initial: _anilistToken,
            secret: true,
            help: l.anilistTokenHint,
            onChanged: (v) => _anilistToken = v.trim(),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.sendMails),
            subtitle: Text(l.sendMailsHint),
            value: _useMail,
            onChanged: (v) => setState(() => _useMail = v),
          ),
          if (_useMail) MailFields(mail: _mail),
        ];
      case _Step.finish:
        return [
          _Summary(l.databaseMysql, describe(_mysql)),
          _Summary('Redis', describe(_redis)),
          _Summary(l.account, '$_name, $_email'),
          _Summary(l.publicAddress, _url),
          _Summary(l.scanInterval, scanIntervals(l, _interval)[_interval]!),
          _Summary(l.anilistToken, _anilistToken.isEmpty ? l.notGiven : l.given),
          _Summary(l.mail, _useMail ? _mail.host : l.off),
          Note(l.setupNote),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final (title, intro) = _describe(l, _step);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final text = Theme.of(context).textTheme;
    final last = _step == _Step.finish;

    final buttons = Wrap(
      alignment: _step.index > 0 ? WrapAlignment.spaceBetween : WrapAlignment.end,
      spacing: 12,
      runSpacing: 8,
      children: [
        if (_step.index > 0)
          TextButton.icon(
            onPressed: _running ? null : () => setState(() => _step = _Step.values[_step.index - 1]),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: Text(l.back),
          ),
        FilledButton(
          onPressed: _running ? null : _next,
          child: Text(
            _running
                ? l.settingUp
                : last
                ? l.setupKuebiko
                : l.next,
          ),
        ),
      ],
    );

    final form = Form(
      key: _form,
      child: SingleChildScrollView(
        key: ValueKey(_step),
        padding: EdgeInsets.symmetric(horizontal: wide ? 56 : 20, vertical: wide ? 56 : 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: text.headlineMedium),
              const SizedBox(height: 6),
              Text(intro, style: text.bodyMedium),
              const SizedBox(height: 28),
              FieldColumn(children: _fields()),
              const SizedBox(height: 32),
              if (_running) ...[const LinearProgressIndicator(), const SizedBox(height: 16)],
              buttons,
            ],
          ),
        ),
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: wide
            ? Row(
                children: [
                  SizedBox(width: 320, child: _StepList(current: _step)),
                  Expanded(
                    child: Align(alignment: Alignment.topLeft, child: form),
                  ),
                ],
              )
            : Column(
                children: [
                  _StepBar(current: _step),
                  Expanded(child: form),
                ],
              ),
      ),
    );
  }
}

class _StepList extends StatelessWidget {
  const _StepList({required this.current});

  final _Step current;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: KuebikoColors.of(context).sidebar,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(32, 56, 24, 32),
        children: [
          Text(
            context.l10n.setupKuebiko,
            style: const TextStyle(
              fontFamily: 'Roboto Condensed',
              fontWeight: FontWeight.w700,
              fontSize: 26,
              color: Brand.background,
            ),
          ),
          const SizedBox(height: 32),
          for (final step in _Step.values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  _StepMark(step: step, current: current),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      _describe(context.l10n, step).$1,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: step == current ? FontWeight.w700 : FontWeight.w400,
                        color: step.index <= current.index ? Brand.background : Brand.shadow2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StepMark extends StatelessWidget {
  const _StepMark({required this.step, required this.current});

  final _Step step;
  final _Step current;

  @override
  Widget build(BuildContext context) {
    final done = step.index < current.index;
    final active = step == current;
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active
            ? Brand.background
            : done
            ? Brand.highlight
            : Colors.transparent,
        border: Border.all(color: active || done ? Colors.transparent : Brand.shadow2),
      ),
      child: done
          ? const Icon(Icons.check, size: 18, color: Brand.background)
          : Text(
              '${step.index + 1}',
              style: TextStyle(fontWeight: FontWeight.w700, color: active ? Brand.font : Brand.shadow2),
            ),
    );
  }
}

/// The steps on a phone.
class _StepBar extends StatelessWidget {
  const _StepBar({required this.current});

  final _Step current;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: KuebikoColors.of(context).sidebar,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.setupStep(current.index + 1, _Step.values.length),
            style: const TextStyle(color: Brand.background, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final step in _Step.values)
                Expanded(
                  child: Container(
                    height: 4,
                    margin: EdgeInsets.only(right: step == _Step.finish ? 0 : 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      color: step.index <= current.index ? Brand.background : Brand.shadow,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Command extends StatelessWidget {
  const _Command(this.label, this.command);

  final String label;
  final String command;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.bodySmall),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Brand.font, borderRadius: BorderRadius.circular(8)),
          child: SelectableText(
            command,
            style: const TextStyle(
              fontFamily: 'Consolas',
              fontFamilyFallback: ['Menlo', 'monospace', 'Roboto'],
              color: Brand.background,
            ),
          ),
        ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 2, child: Text(label, style: text.bodySmall)),
        const SizedBox(width: 12),
        Expanded(flex: 3, child: Text(value, style: text.titleSmall)),
      ],
    );
  }
}
