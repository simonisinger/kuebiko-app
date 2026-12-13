import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show Client, InvalidKeyException, KuebikoClient;

import '../data/app_state.dart';
import '../l10n.dart';
import '../services/client.dart';
import '../theme/kuebiko_theme.dart';
import '../vendors/j-novel-club/exceptions/invalid_credentials.dart';
import '../vendors/j-novel-club/exceptions/missing_credentials.dart';
import '../vendors/j-novel-club/http_client.dart';
import '../vendors/j-novel-club/model/client.dart';
import '../vendors/local/model/client.dart';
import '../vendors/tiger-translations/model/client.dart';
import '../widget/cover.dart';
import '../widget/feedback.dart';
import '../widget/form_parts.dart';

/// The frame of the pages before the login: a wall of covers next to a form.
class AuthFrame extends StatelessWidget {
  const AuthFrame({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final form = Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!wide) ...[
                Text('Kuebiko', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 28),
              ],
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 24),
              ...children,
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
                  const Expanded(flex: 5, child: _CoverWall()),
                  Expanded(flex: 4, child: form),
                ],
              )
            : form,
      ),
    );
  }
}

/// Decoration only: nothing is known about books before the login.
class _CoverWall extends StatelessWidget {
  const _CoverWall();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ClipRect(
        child: ColoredBox(
          color: Brand.font,
          child: LayoutBuilder(
            builder: (context, box) {
              const gap = 16.0;
              final width = (box.maxWidth - gap * 2) / 3.4;
              final rows = (box.maxHeight * 1.4 / (width * 1.5 + gap)).ceil() + 1;
              return Stack(
                fit: StackFit.expand,
                children: [
                  OverflowBox(
                    maxWidth: double.infinity,
                    maxHeight: double.infinity,
                    child: Transform.rotate(
                      angle: -.12,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var row = 0; row < rows; row++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: gap),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (var column = 0; column < 5; column++)
                                    Padding(
                                      padding: const EdgeInsets.only(right: gap),
                                      child: SizedBox(
                                        width: width,
                                        child: _DrawnCover(row * 11 + column * 7),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  ColoredBox(color: Brand.font.withValues(alpha: .35)),
                  const Positioned(
                    left: 36,
                    bottom: 32,
                    child: Text(
                      'Kuebiko',
                      style: TextStyle(
                        fontFamily: 'Roboto Condensed',
                        fontWeight: FontWeight.w700,
                        fontSize: 48,
                        color: Brand.background,
                        shadows: [Shadow(color: Brand.font, blurRadius: 24)],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DrawnCover extends StatelessWidget {
  const _DrawnCover(this.seed);

  final int seed;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: Cover.aspectRatio,
    child: ClipRRect(borderRadius: BorderRadius.circular(6), child: CoverPattern(seed: seed % 23, volume: seed % 5)),
  );
}

/// In the browser the app already comes from its server; the apps ask for it.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  String _server = '';
  String _email = '';
  String _password = '';
  String _name = '';
  String _device = '';

  Future<void> _login() async {
    if (!_form.currentState!.validate()) return;
    final state = AppScope.read(context);
    final router = GoRouter.of(context);
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final web = state.web;
    final server = web ? Uri.parse(state.origin.origin) : Uri.parse(_server);
    final done = await attempt(
      context,
      () => state.login(
        server: server,
        email: _email,
        password: _password,
        name: web || _name.isEmpty ? server.host : _name,
        device: _device,
      ),
      describe: (error) => error is InvalidKeyException ? l.invalidCredentials : describeError(l, error),
    );
    if (!done) return;
    messenger.clearSnackBars();
    TextInput.finishAutofillContext();
    router.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l = context.l10n;
    final check = Check(l);
    return AuthFrame(
      title: l.login,
      children: [
        Form(
          key: _form,
          child: AutofillGroup(
            child: FieldColumn(
              children: [
                if (!state.web) ...[
                  AppField(
                    label: l.serverAddress,
                    hint: 'https://kuebiko.example.org',
                    keyboard: TextInputType.url,
                    validator: check.url,
                    onChanged: (v) => _server = v.trim(),
                  ),
                ],
                AppField(
                  label: l.email,
                  keyboard: TextInputType.emailAddress,
                  autofill: AutofillHints.username,
                  validator: check.email,
                  onChanged: (v) => _email = v.trim(),
                ),
                AppField(
                  label: l.password,
                  secret: true,
                  autofill: AutofillHints.password,
                  validator: check.required,
                  onChanged: (v) => _password = v,
                  onSubmitted: _login,
                ),
                // a browser always reports its own name
                if (!state.web) ...[
                  AppField(
                    label: l.optional(l.clientName),
                    help: l.clientNameHint,
                    validator: (v) => state.clients.containsKey(v?.trim()) ? l.nameUsed : null,
                    onChanged: (v) => _name = v.trim(),
                  ),
                  AppField(label: l.optional(l.deviceName), help: l.deviceNameHint, onChanged: (v) => _device = v.trim()),
                ],
                BusyButton(onPressed: _login, label: l.login),
                TextButton(onPressed: () => context.push('/password-forget'), child: Text(l.forgotPassword)),
                if (!state.web)
                  TextButton(
                    onPressed: () => context.canPop() ? context.pop() : context.go('/servers'),
                    child: Text(l.serverSelection),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The answer does not tell whether the address is known.
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _form = GlobalKey<FormState>();
  String _server = '';
  String _email = '';
  bool _sent = false;

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    final state = AppScope.read(context);
    final sent = await attempt(
      context,
      () => state.forgotPassword(state.web ? null : Uri.parse(_server), _email),
    );
    if (sent && mounted) setState(() => _sent = true);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l = context.l10n;
    final check = Check(l);
    return AuthFrame(
      title: l.forgotPassword,
      children: [
        if (_sent)
          Note(l.passwordMailSent(_email), icon: Icons.mark_email_read_outlined)
        else
          Form(
            key: _form,
            child: FieldColumn(
              children: [
                if (!state.web)
                  AppField(
                    label: l.serverAddress,
                    hint: 'https://kuebiko.example.org',
                    keyboard: TextInputType.url,
                    validator: check.url,
                    onChanged: (v) => _server = v.trim(),
                  ),
                AppField(
                  label: l.email,
                  keyboard: TextInputType.emailAddress,
                  autofill: AutofillHints.email,
                  validator: check.email,
                  onChanged: (v) => _email = v.trim(),
                ),
                BusyButton(onPressed: _send, label: l.requestPassword),
              ],
            ),
          ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/login'),
          child: Text(l.backToLogin),
        ),
      ],
    );
  }
}

enum AccountProvider { local, jNovelClub, tigerTranslations }

/// A client besides a Kuebiko server: books on this device or one of the publishers.
class AddProviderPage extends StatefulWidget {
  const AddProviderPage({super.key, required this.provider});

  final AccountProvider provider;

  @override
  State<AddProviderPage> createState() => _AddProviderPageState();
}

class _AddProviderPageState extends State<AddProviderPage> {
  final _form = GlobalKey<FormState>();
  String _name = '';
  String _email = '';
  String _password = '';

  Future<void> _add() async {
    if (!_form.currentState!.validate()) return;
    final state = AppScope.read(context);
    final router = GoRouter.of(context);
    final l = context.l10n;
    final done = await attempt(
      context,
      () async {
        switch (widget.provider) {
          case AccountProvider.local:
            await ClientService.service.addLocalClient(_name);
          case AccountProvider.tigerTranslations:
            await ClientService.service.addTigerTranslationsClient(_name);
          case AccountProvider.jNovelClub:
            await JNovelClubHttpClient.login(_email, _password, _name);
        }
        await state.added(_name);
      },
      describe: (error) =>
          error is InvalidCredentialsException || error is MissingCredentialsException
          ? l.invalidCredentials
          : describeError(l, error),
    );
    if (done) router.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l = context.l10n;
    final check = Check(l);
    return AuthFrame(
      title: switch (widget.provider) {
        AccountProvider.local => l.localServer,
        AccountProvider.jNovelClub => 'J-Novel Club',
        AccountProvider.tigerTranslations => 'Tiger Translations',
      },
      children: [
        Form(
          key: _form,
          child: AutofillGroup(
            child: FieldColumn(
              children: [
                if (widget.provider == AccountProvider.local) Note(l.localHint),
                AppField(
                  label: l.name,
                  help: l.clientNameHint,
                  validator: (v) => check.required(v) ?? (state.clients.containsKey(v!.trim()) ? l.nameUsed : null),
                  onChanged: (v) => _name = v.trim(),
                  onSubmitted: widget.provider == AccountProvider.jNovelClub ? null : _add,
                ),
                if (widget.provider == AccountProvider.jNovelClub) ...[
                  AppField(
                    label: l.email,
                    keyboard: TextInputType.emailAddress,
                    autofill: AutofillHints.email,
                    validator: check.email,
                    onChanged: (v) => _email = v.trim(),
                  ),
                  AppField(
                    label: l.password,
                    secret: true,
                    autofill: AutofillHints.password,
                    validator: check.required,
                    onChanged: (v) => _password = v,
                    onSubmitted: _add,
                  ),
                ],
                BusyButton(onPressed: _add, label: l.createClient),
                TextButton(
                  onPressed: () => context.canPop() ? context.pop() : context.go('/servers'),
                  child: Text(l.back),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// All servers and providers of this device. One is open at a time.
class ServersPage extends StatelessWidget {
  const ServersPage({super.key});

  static IconData _icon(Client client) => switch (client) {
    KuebikoClient() => Icons.dns_outlined,
    LocalClient() => Icons.smartphone,
    _ => Icons.auto_stories_outlined,
  };

  static String _kind(BuildContext context, Client client) => switch (client) {
    KuebikoClient() => client.getConfig().baseUrl.host,
    LocalClient() => context.l10n.localServer,
    JNovelClubClient() => 'J-Novel Club',
    TigerTranslationsClient() => 'Tiger Translations',
    _ => '',
  };

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l = context.l10n;
    final text = Theme.of(context).textTheme;

    Widget add(IconData icon, String label, String target) => ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Icon(icon),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(target),
    );

    return AuthFrame(
      title: l.serverSelection,
      children: [
        for (final MapEntry(key: name, value: client) in state.clients.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: Theme.of(context).colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(10),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: Icon(_icon(client)),
                title: Text(name),
                subtitle: Text(_kind(context, client)),
                selected: name == state.clientName,
                trailing: IconButton(
                  tooltip: l.removeNamed(name),
                  icon: const Icon(Icons.close),
                  onPressed: () async {
                    final sure = await confirm(
                      context,
                      title: l.removeClientTitle(name),
                      text: client is LocalClient ? l.removeLocalClientText : l.removeClientText,
                      action: l.remove,
                    );
                    if (sure && context.mounted) await attempt(context, () => state.remove(name));
                  },
                ),
                onTap: () {
                  context.go('/');
                  state.select(name);
                },
              ),
            ),
          ),
        if (state.clients.isEmpty) Text(l.noServersText, style: text.bodyMedium),
        const SizedBox(height: 18),
        Text(l.addServer, style: text.titleLarge),
        add(Icons.dns_outlined, l.kuebikoServer, '/login'),
        add(Icons.smartphone, l.localServer, '/servers/add/local'),
        add(Icons.auto_stories_outlined, 'J-Novel Club', '/servers/add/jNovelClub'),
        add(Icons.auto_stories_outlined, 'Tiger Translations', '/servers/add/tigerTranslations'),
      ],
    );
  }
}
