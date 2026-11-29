import 'package:flutter/material.dart';
import 'package:kuebiko_web_client/generated/i18n/app_localizations.dart';

import '../../pages/client_selection.dart';
import '../../services/client.dart';
import '../../widget/base_scaffold.dart';

class TigerTranslationsLoginPage extends StatelessWidget {
  TigerTranslationsLoginPage({super.key});
  static const String route = '/login/tiger-translations';

  final TextEditingController _localName = TextEditingController();

  @override
  Widget build(BuildContext context) {
    AppLocalizations localizations = AppLocalizations.of(context)!;
    return BaseScaffold(
      Column(
        children: [
          TextField(
            controller: _localName,
            decoration: InputDecoration(
              hintText: localizations.name,
              labelText: localizations.name
            ),
          ),
          SizedBox(
            height: 16,
          ),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () async {
                try {
                  await ClientService.service.addTigerTranslationsClient(_localName.text);
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(e.toString()))
                    );
                  }
                  return;
                }
                if (context.mounted) {
                  Navigator.of(context).popAndPushNamed(ClientSelectionPage.route);
                }
              },
              child: Text(localizations.createClient),
            ),
          )
        ],
      )
    );
  }
}
