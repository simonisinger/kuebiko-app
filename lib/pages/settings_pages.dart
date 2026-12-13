import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show MetadataProvider, ServerSettings;

import '../cache/storage.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import '../generated/i18n/app_localizations.dart';
import '../l10n.dart';
import '../services/reader/reader_cache.dart';
import '../widget/feedback.dart';
import '../widget/form_parts.dart';
import 'admin_pages.dart';

/// `scan_interval` in seconds. A value set elsewhere is added to the list.
Map<int, String> scanIntervals(AppLocalizations l, int current) => {
  0: l.scanNever,
  300: l.everyMinutes(5),
  900: l.everyMinutes(15),
  3600: l.everyHour,
  86400: l.everyDay,
  if (!const {0, 300, 900, 3600, 86400}.contains(current)) current: l.everyMinutes((current / 60).round()),
};

/// Own settings on top, those of the server below for admins.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l = context.l10n;

    Widget heading(String label) => Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 6),
      child: Text(label, style: Theme.of(context).textTheme.titleLarge),
    );
    Widget link(IconData icon, String title, String subtitle, VoidCallback onTap) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );

    return AdminPage(
      title: l.settings,
      children: [
        heading(l.appearance),
        const SizedBox(height: 6),
        SegmentedButton<ThemeMode>(
          segments: [
            ButtonSegment(value: ThemeMode.light, icon: const Icon(Icons.light_mode_outlined), label: Text(l.light)),
            ButtonSegment(value: ThemeMode.dark, icon: const Icon(Icons.dark_mode_outlined), label: Text(l.dark)),
          ],
          selected: {state.themeMode},
          onSelectionChanged: (mode) => state.setThemeMode(mode.first),
        ),
        const SizedBox(height: 10),
        link(Icons.menu_book_outlined, l.reader, l.readerHint, () => context.push('/settings/reader')),
        if (state.server != null) ...[
          heading(l.account),
          link(
            Icons.person_outline,
            l.profile,
            state.user?.email ?? '',
            () => context.push('/settings/profile'),
          ),
          link(Icons.devices_outlined, l.devices, l.devicesHint, () => context.push('/settings/devices')),
        ],
        if (state.isAdmin) ...[
          heading(l.serverSettings),
          link(Icons.tune, l.general, l.generalHint, () => context.push('/settings/general')),
          link(Icons.auto_awesome_outlined, l.metadata, l.metadataHint, () => context.push('/settings/metadata')),
          link(Icons.mail_outline, l.mail, l.mailHint, () => context.push('/settings/mail')),
          link(Icons.storage_outlined, l.connections, l.connectionsHint, () => context.push('/settings/connections')),
        ],
        heading(l.about),
        link(Icons.description_outlined, l.licenses, l.licensesHint, () => showLicensePage(context: context)),
      ],
    );
  }
}

/// A form below the settings with a button to save.
class SettingsForm extends StatefulWidget {
  const SettingsForm({super.key, required this.title, required this.children, required this.onSave, this.saved});

  final String title;
  final List<Widget> children;
  final Future<void> Function() onSave;
  final String? saved;

  @override
  State<SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends State<SettingsForm> {
  final _form = GlobalKey<FormState>();

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await attempt(context, widget.onSave, done: widget.saved ?? context.l10n.saved);
  }

  @override
  Widget build(BuildContext context) => AdminPage(
    title: widget.title,
    backTo: ('/settings', context.l10n.settings),
    maxWidth: 600,
    children: [
      Form(
        key: _form,
        child: FieldColumn(
          children: [
            ...widget.children,
            Align(
              alignment: Alignment.centerLeft,
              child: BusyButton(onPressed: _save, label: context.l10n.save),
            ),
          ],
        ),
      ),
    ],
  );
}

/// Fonts and the cache of the page layout.
class ReaderSettingsPage extends StatefulWidget {
  const ReaderSettingsPage({super.key});

  @override
  State<ReaderSettingsPage> createState() => _ReaderSettingsPageState();
}

class _ReaderSettingsPageState extends State<ReaderSettingsPage> {
  List<String> _found = [];

  void _search(String text) => setState(() {
    final needle = text.trim().toLowerCase();
    _found = needle.length < 2
        ? []
        : GoogleFonts.asMap().keys.where((font) => font.toLowerCase().contains(needle)).take(30).toList();
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    void size(double value) => setState(() => settings.fontSize = value.clamp(8, 40).toDouble());

    return AdminPage(
      title: l.reader,
      backTo: ('/settings', l.settings),
      maxWidth: 600,
      children: [
        Text(l.fontSize, style: text.titleLarge),
        Row(
          children: [
            IconButton(
              tooltip: l.smaller,
              icon: const Icon(Icons.text_decrease),
              onPressed: () => size(settings.fontSize - 1),
            ),
            Expanded(
              child: Slider(
                value: settings.fontSize.clamp(8, 40),
                min: 8,
                max: 40,
                label: settings.fontSize.toStringAsFixed(1),
                onChanged: size,
              ),
            ),
            IconButton(
              tooltip: l.larger,
              icon: const Icon(Icons.text_increase),
              onPressed: () => size(settings.fontSize + 1),
            ),
            SizedBox(width: 44, child: Text(settings.fontSize.toStringAsFixed(1), textAlign: TextAlign.end)),
          ],
        ),
        const SizedBox(height: 20),
        Text(l.fontFamily, style: text.titleLarge),
        const SizedBox(height: 4),
        Text(l.selectedFontFamily(settings.fontFamily), style: text.bodyMedium),
        const SizedBox(height: 12),
        TextField(
          onChanged: _search,
          decoration: InputDecoration(
            labelText: l.searchFont,
            helperText: l.searchFontHint,
            prefixIcon: const Icon(Icons.search),
          ),
        ),
        for (final font in _found)
          ListTile(
            title: Text(font),
            trailing: font == settings.fontFamily ? const Icon(Icons.check) : null,
            onTap: () => setState(() {
              GoogleFonts.getFont(font); // loads it
              settings.fontFamily = font;
            }),
          ),
        const SizedBox(height: 24),
        Text(l.preview, style: text.titleLarge),
        const SizedBox(height: 8),
        Text(
          l.previewText,
          style: text.bodyMedium?.copyWith(fontSize: settings.fontSize, fontFamily: settings.fontFamily, height: 1.5),
        ),
        const SizedBox(height: 28),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton(
            onPressed: () =>
                attempt(context, GetIt.instance.get<ReaderCacheService>().clear, done: l.renderCacheCleared),
            child: Text(l.clearRenderCache),
          ),
        ),
      ],
    );
  }
}

/// Every change needs the current password.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String? _name;
  String? _email;
  String? _anilist;
  String _newPassword = '';
  String _password = '';

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final l = context.l10n;
    final check = Check(l);
    final user = state.user;
    if (user == null) return const Center(child: CircularProgressIndicator());
    return SettingsForm(
      title: l.profile,
      onSave: () => state.saveProfile(
        name: _name ?? user.name,
        email: _email ?? user.email,
        anilist: _anilist ?? user.anilistName ?? '',
        newPassword: _newPassword,
        password: _password,
      ),
      children: [
        AppField(label: l.name, initial: user.name, validator: check.required, onChanged: (v) => _name = v.trim()),
        AppField(
          label: l.email,
          initial: user.email,
          keyboard: TextInputType.emailAddress,
          validator: check.email,
          onChanged: (v) => _email = v.trim(),
        ),
        AppField(
          label: l.optional(l.anilistName),
          initial: user.anilistName ?? '',
          onChanged: (v) => _anilist = v.trim(),
        ),
        Text(l.changePassword, style: Theme.of(context).textTheme.titleLarge),
        AppField(
          label: l.newPassword,
          secret: true,
          help: l.newPasswordHint,
          validator: check.newPassword,
          onChanged: (v) => _newPassword = v,
        ),
        AppField(
          label: l.newPasswordConfirmation,
          secret: true,
          validator: (v) => (v ?? '') == _newPassword ? null : l.passwordNotEqual,
          onChanged: (_) {},
        ),
        const Divider(),
        AppField(
          label: l.currentPassword,
          secret: true,
          help: l.currentPasswordHint,
          validator: check.required,
          onChanged: (v) => _password = v,
        ),
      ],
    );
  }
}

class DevicesPage extends StatelessWidget {
  const DevicesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    final l = context.l10n;
    final material = MaterialLocalizations.of(context);
    return Loaded(
      load: state.devices,
      builder: (context, devices, reload) => AdminPage(
        title: l.devices,
        backTo: ('/settings', l.settings),
        children: [
          for (final device in devices) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.devices_outlined),
              title: Text(device.client),
              subtitle: Text(
                [
                  if (state.isThisDevice(device)) l.thisDevice,
                  if (device.created != null) l.loggedInSince(material.formatMediumDate(device.created!.toLocal())),
                ].join(' · '),
              ),
              trailing: state.isThisDevice(device)
                  ? null
                  : TextButton(
                      onPressed: () async {
                        if (await attempt(context, () => state.logoutDevice(device), done: l.deviceLoggedOut)) reload();
                      },
                      child: Text(l.logout),
                    ),
            ),
            const Divider(),
          ],
        ],
      ),
    );
  }
}

/// Loads the settings of the server for one of the forms below.
class _ServerForm extends StatelessWidget {
  const _ServerForm({required this.builder});

  final Widget Function(ServerSettings settings) builder;

  @override
  Widget build(BuildContext context) => Loaded(
    load: AppScope.read(context).serverSettings,
    builder: (context, settings, _) => builder(settings),
  );
}

class GeneralSettingsPage extends StatelessWidget {
  const GeneralSettingsPage({super.key});

  @override
  Widget build(BuildContext context) => _ServerForm(builder: (settings) => _GeneralForm(settings));
}

class _GeneralForm extends StatefulWidget {
  const _GeneralForm(this.settings);

  final ServerSettings settings;

  @override
  State<_GeneralForm> createState() => _GeneralFormState();
}

class _GeneralFormState extends State<_GeneralForm> {
  late String _url = '${widget.settings.url ?? ''}';
  late int _interval = widget.settings.scanInterval ?? 0;
  late int _ttl = widget.settings.conversionTtl ?? 604800;
  late bool _keep = widget.settings.keepOriginal ?? true;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    final l = context.l10n;
    const day = 86400;
    return SettingsForm(
      title: l.general,
      onSave: () => state.server!.getSettings().update(
        url: Uri.parse(_url),
        scanInterval: _interval,
        conversionTtl: _ttl,
        keepOriginal: _keep,
      ),
      children: [
        AppField(
          label: l.publicAddress,
          initial: _url,
          help: l.publicAddressHint,
          keyboard: TextInputType.url,
          validator: Check(l).url,
          onChanged: (v) => _url = v.trim(),
        ),
        AppChoice(
          label: l.scanInterval,
          value: _interval,
          options: scanIntervals(l, widget.settings.scanInterval ?? 0),
          onChanged: (v) => _interval = v,
        ),
        AppChoice(
          label: l.keepConversions,
          value: _ttl,
          options: {for (final days in {1, 7, 30, 90, (_ttl / day).ceil()}) days * day == _ttl ? _ttl : days * day: l.days(days)},
          onChanged: (v) => _ttl = v,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.keepOriginal),
          subtitle: Text(l.keepOriginalHint),
          value: _keep,
          onChanged: (v) => setState(() => _keep = v),
        ),
      ],
    );
  }
}

class MetadataSettingsPage extends StatelessWidget {
  const MetadataSettingsPage({super.key});

  @override
  Widget build(BuildContext context) => _ServerForm(builder: (settings) => _MetadataForm(settings));
}

class _MetadataForm extends StatefulWidget {
  const _MetadataForm(this.settings);

  final ServerSettings settings;

  @override
  State<_MetadataForm> createState() => _MetadataFormState();
}

class _MetadataFormState extends State<_MetadataForm> {
  late final List<MetadataProvider> _providers = [...widget.settings.providerOrder ?? MetadataProvider.values];
  late bool _review = widget.settings.metadataReview ?? true;
  late double _threshold = (widget.settings.matchThreshold ?? .85).clamp(.5, 1);
  late String _anilist = widget.settings.anilistToken ?? '';
  late String _google = widget.settings.googleBooksKey ?? '';

  static const _names = {
    MetadataProvider.anilist: 'AniList',
    MetadataProvider.googleBooks: 'Google Books',
    MetadataProvider.openlibrary: 'OpenLibrary',
  };

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    return SettingsForm(
      title: l.metadata,
      onSave: () => state.server!.getSettings().update(
        providerOrder: _providers,
        metadataReview: _review,
        matchThreshold: _threshold,
        anilistToken: _anilist,
        googleBooksKey: _google,
      ),
      children: [
        Text(l.providerOrder, style: text.titleLarge),
        Text(l.providerOrderHint, style: text.bodySmall),
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorderItem: (from, to) => setState(() => _providers.insert(to, _providers.removeAt(from))),
          children: [
            for (final (index, provider) in _providers.indexed)
              Material(
                key: ValueKey(provider),
                color: Colors.transparent,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Text('${index + 1}', style: text.titleLarge),
                  title: Text(_names[provider]!),
                  trailing: ReorderableDragStartListener(
                    index: index,
                    child: Tooltip(
                      message: l.dragToMove,
                      child: const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.drag_indicator)),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const Divider(),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.reviewMatches),
          subtitle: Text(l.reviewMatchesHint),
          value: _review,
          onChanged: (v) => setState(() => _review = v),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.matchThreshold((_threshold * 100).round()), style: text.titleSmall),
            Slider(
              value: _threshold,
              min: .5,
              max: 1,
              divisions: 10,
              label: '${(_threshold * 100).round()} %',
              onChanged: (v) => setState(() => _threshold = v),
            ),
          ],
        ),
        AppField(
          label: l.optional(l.anilistToken),
          initial: _anilist,
          secret: true,
          onChanged: (v) => _anilist = v.trim(),
        ),
        AppField(
          label: l.optional(l.googleBooksKey),
          initial: _google,
          secret: true,
          onChanged: (v) => _google = v.trim(),
        ),
      ],
    );
  }
}

class MailSettingsPage extends StatelessWidget {
  const MailSettingsPage({super.key});

  @override
  Widget build(BuildContext context) => _ServerForm(builder: (settings) => _MailForm(settings));
}

class _MailForm extends StatefulWidget {
  const _MailForm(this.settings);

  final ServerSettings settings;

  @override
  State<_MailForm> createState() => _MailFormState();
}

class _MailFormState extends State<_MailForm> {
  late final MailSettings _mail = widget.settings.smtp == null
      ? MailSettings()
      : MailSettings.of(widget.settings.smtp!);

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    final l = context.l10n;
    return SettingsForm(
      title: l.mail,
      onSave: () => state.server!.getSettings().update(smtpConfig: _mail.toConfig()),
      children: [Note(l.mailNote), MailFields(mail: _mail)],
    );
  }
}

class ConnectionsPage extends StatelessWidget {
  const ConnectionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    return Loaded(
      load: state.connections,
      builder: (context, connections, _) {
        final fields = [
          Text(l.databaseMysql, style: text.titleLarge),
          ConnectionFields(connection: connections.mysql, isRedis: false),
          Text('Redis', style: text.titleLarge),
          ConnectionFields(connection: connections.redis, isRedis: true),
        ];
        if (connections.mysql.fromEnvironment && connections.redis.fromEnvironment) {
          return AdminPage(
            title: l.connections,
            backTo: ('/settings', l.settings),
            maxWidth: 600,
            children: [FieldColumn(children: fields)],
          );
        }
        return SettingsForm(
          title: l.connections,
          saved: l.connectionsSaved,
          onSave: () => state.server!.getSettings().update(
            mysqlConfig: connections.mysql.toMysql(),
            redisConfig: connections.redis.toRedis(),
          ),
          children: [...fields, Note(l.connectionsNote)],
        );
      },
    );
  }
}
