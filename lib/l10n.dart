import 'package:flutter/widgets.dart';

import 'generated/i18n/app_localizations.dart';

extension Localized on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}
