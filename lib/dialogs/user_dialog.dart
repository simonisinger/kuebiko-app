import 'package:flutter/material.dart';
import 'package:kuebiko_client/kuebiko_client.dart' show User;

import '../data/app_state.dart';
import '../l10n.dart';
import '../widget/feedback.dart';
import '../widget/form_parts.dart';

/// Creates a user or changes one. Pops `true` if something changed.
class UserDialog extends StatefulWidget {
  const UserDialog({super.key, this.user, this.isLastAdmin = false});

  final User? user;

  /// The server keeps at least one admin.
  final bool isLastAdmin;

  @override
  State<UserDialog> createState() => _UserDialogState();
}

class _UserDialogState extends State<UserDialog> {
  final _form = GlobalKey<FormState>();
  late String _name = widget.user?.name ?? '';
  late String _email = widget.user?.email ?? '';
  late bool _admin = widget.user?.isAdmin ?? false;
  String _password = '';

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final state = AppScope.read(context);
    final user = widget.user;
    final saved = await attempt(
      context,
      () => user == null
          ? state.createUser(name: _name, email: _email, password: _password, admin: _admin)
          : state.updateUser(user, name: _name, email: _email, password: _password, admin: _admin),
      done: context.l10n.saved,
    );
    if (saved && mounted) Navigator.pop(context, true);
  }

  Future<void> _delete(User user) async {
    final l = context.l10n;
    final sure = await confirm(
      context,
      title: l.deleteTitle(user.name),
      text: l.deleteUserText,
      action: l.deleteUser,
    );
    if (!sure || !mounted) return;
    if (await attempt(context, user.adminDelete, done: l.deleted(user.name)) && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final check = Check(l);
    final user = widget.user;

    return AlertDialog(
      title: Text(user == null ? l.createAccount : l.editNamed(user.name)),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(top: 6),
          child: Form(
            key: _form,
            child: FieldColumn(
              children: [
                AppField(
                  label: l.name,
                  initial: _name,
                  validator: check.required,
                  onChanged: (v) => _name = v.trim(),
                ),
                AppField(
                  label: l.email,
                  initial: _email,
                  keyboard: TextInputType.emailAddress,
                  validator: check.email,
                  onChanged: (v) => _email = v.trim(),
                ),
                AppField(
                  label: user == null ? l.password : l.optional(l.newPassword),
                  secret: true,
                  validator: user == null ? check.password : check.newPassword,
                  onChanged: (v) => _password = v,
                ),
                AppField(
                  label: user == null ? l.repeatPassword : l.newPasswordConfirmation,
                  secret: true,
                  validator: (v) => (v ?? '') == _password ? null : l.passwordNotEqual,
                  onChanged: (_) {},
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.admin),
                  subtitle: Text(widget.isLastAdmin ? l.lastAdminHint : l.adminHint),
                  value: _admin,
                  onChanged: widget.isLastAdmin ? null : (v) => setState(() => _admin = v),
                ),
                if (user != null && !widget.isLastAdmin)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                      onPressed: () => _delete(user),
                      icon: const Icon(Icons.delete_outline),
                      label: Text(l.deleteUser),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        BusyButton(onPressed: _save, label: user == null ? l.create : l.save),
      ],
    );
  }
}
