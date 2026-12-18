// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get serverSelection => 'Serverauswahl';

  @override
  String get libraries => 'Bibliotheken';

  @override
  String get noLibraries => 'Dieser Server hat keine Bibliotheken';

  @override
  String get addServer => 'Server hinzufügen';

  @override
  String get createLibrary => 'Bibliothek erstellen';

  @override
  String get libraryName => 'Bibliotheksname';

  @override
  String get selectFiles => 'Dateien auswählen';

  @override
  String get orDropFiles => 'oder hierher ziehen';

  @override
  String get upload => 'Hochladen';

  @override
  String get read => 'Lesen';

  @override
  String get home => 'Startseite';

  @override
  String get download => 'Herunterladen';

  @override
  String get downloading => 'Lädt herunter';

  @override
  String get readAgain => 'Nochmal lesen';

  @override
  String get suggestions => 'Vorschläge';

  @override
  String get fontSize => 'Schriftgröße';

  @override
  String get fontFamily => 'Schriftart';

  @override
  String selectedFontFamily(Object fontFamily) {
    return 'Ausgewählte Schriftart: $fontFamily';
  }

  @override
  String get settings => 'Einstellungen';

  @override
  String get preview => 'Vorschau';

  @override
  String get previewText => 'Das ist eine Vorschau';

  @override
  String get clearRenderCache => 'Rendercache leeren';

  @override
  String get reader => 'Reader';

  @override
  String get licenses => 'Lizenzen';

  @override
  String get localServer => 'Lokal';

  @override
  String get name => 'Name';

  @override
  String get createClient => 'Client erstellen';

  @override
  String get deleteOnServer => 'Auf dem Server löschen';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get email => 'E-Mail';

  @override
  String get users => 'Benutzer';

  @override
  String get save => 'Speichern';

  @override
  String get newPassword => 'Neues Passwort';

  @override
  String get newPasswordConfirmation => 'Neues Passwort bestätigen';

  @override
  String get emailInvalid => 'Die eingegebene E-Mail ist ungültig';

  @override
  String get passwordNotEqual =>
      'Die eingegebenen Passwörter stimmen nicht überein';

  @override
  String get currentPassword => 'Aktuelles Passwort';

  @override
  String get admin => 'Admin';

  @override
  String get user => 'Benutzer';

  @override
  String get serverSettings => 'Server Einstellungen';

  @override
  String get createAccount => 'Konto erstellen';

  @override
  String get renderCacheCleared => 'Rendercache geleert';

  @override
  String get password => 'Passwort';

  @override
  String get invalidCredentials => 'Falsche Anmeldedaten';

  @override
  String get series => 'Serien';

  @override
  String get parts => 'Teile';

  @override
  String get about => 'Über';

  @override
  String get account => 'Konto';

  @override
  String accountOf(String name) {
    return 'Konto: $name';
  }

  @override
  String actionsFor(String name) {
    return 'Aktionen für $name';
  }

  @override
  String addedIn(String library) {
    return 'Neu hinzugefügt in $library';
  }

  @override
  String get adminHint =>
      'Darf Bibliotheken, Benutzer und Einstellungen verwalten.';

  @override
  String get adminsOnly => 'Nur für Admins';

  @override
  String get adminsOnlyText =>
      'Frag einen Admin, wenn du hier etwas ändern möchtest.';

  @override
  String get ageRating => 'Altersfreigabe';

  @override
  String get all => 'Alle';

  @override
  String get alreadyConnected => 'Bereits verbunden';

  @override
  String get anilistName => 'AniList-Name';

  @override
  String get anilistToken => 'AniList-Token';

  @override
  String get anilistTokenHint =>
      'Für Metadaten von AniList. Es geht auch ohne Token.';

  @override
  String get appearance => 'Darstellung';

  @override
  String get ascending => 'Aufsteigend';

  @override
  String get author => 'Autor';

  @override
  String get back => 'Zurück';

  @override
  String get backToLogin => 'Zurück zur Anmeldung';

  @override
  String bookCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Bücher',
      one: '1 Buch',
    );
    return '$_temp0';
  }

  @override
  String get changePassword => 'Passwort ändern';

  @override
  String chapter(int number) {
    return 'Kapitel $number';
  }

  @override
  String get chapters => 'Kapitel';

  @override
  String get clientName => 'Name in der Auswahl';

  @override
  String get clientNameHint => 'So heißt der Eintrag in der Serverauswahl.';

  @override
  String get close => 'Schließen';

  @override
  String get closeBook => 'Buch schließen';

  @override
  String get commaSeparated => 'mit Komma getrennt';

  @override
  String connectionFixed(String address) {
    return 'Verbunden mit $address. Die Verbindung ist beim Start des Servers festgelegt und lässt sich hier nicht ändern.';
  }

  @override
  String get connectionFixedSetup =>
      'Der Server ist bereits verbunden. Hier ist nichts zu tun.';

  @override
  String get connections => 'Datenbank und Redis';

  @override
  String get connectionsHint => 'Verbindungen des Servers';

  @override
  String get connectionsIntro =>
      'Hier speichert Kuebiko Bücher, Nutzer und Aufgaben.';

  @override
  String get connectionsNote =>
      'Neue Verbindungen werden zuerst getestet. Schlägt der Test fehl, bleibt alles beim Alten.';

  @override
  String get connectionsSaved => 'Verbindungen getestet und gespeichert.';

  @override
  String get continueReading => 'Weiterlesen';

  @override
  String get convert => 'Konvertieren';

  @override
  String convertDone(String name, String format) {
    return '„$name“ gibt es jetzt als $format.';
  }

  @override
  String convertStarted(String name, String format) {
    return '„$name“ wird nach $format konvertiert.';
  }

  @override
  String convertTo(String format) {
    return 'Nach $format konvertieren';
  }

  @override
  String get create => 'Anlegen';

  @override
  String get createFolder => 'Ordner anlegen';

  @override
  String get currentPasswordHint => 'Wird bei jeder Änderung gebraucht.';

  @override
  String get dark => 'Dunkel';

  @override
  String get darkDesign => 'Dunkles Design';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get databaseMysql => 'Datenbank (MySQL)';

  @override
  String get databaseName => 'Name der Datenbank';

  @override
  String get databaseNumber => 'Datenbank-Nummer';

  @override
  String get dateHint => 'JJJJ-MM-TT';

  @override
  String get dateInvalid => 'Bitte als JJJJ-MM-TT eingeben.';

  @override
  String days(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String get delete => 'Löschen';

  @override
  String get deleteLocalText =>
      'Das Buch gibt es nur auf diesem Gerät. Es ist danach weg, samt deinem Lesefortschritt.';

  @override
  String get deleteSeries => 'Serie löschen';

  @override
  String get deleteSeriesText =>
      'Die Serie hat keine Bücher. Sie wird für alle gelöscht.';

  @override
  String get deleteServerText =>
      'Die Datei wird auf dem Server für alle gelöscht, samt Lesefortschritt.';

  @override
  String deleteTitle(String name) {
    return '„$name“ löschen?';
  }

  @override
  String get deleteUser => 'Benutzer löschen';

  @override
  String get deleteUserText =>
      'Das Konto und sein Lesefortschritt werden gelöscht. Die Bücher bleiben.';

  @override
  String deleted(String name) {
    return '„$name“ wurde gelöscht.';
  }

  @override
  String get descending => 'Absteigend';

  @override
  String get description => 'Beschreibung';

  @override
  String get deviceLoggedOut => 'Das Gerät ist abgemeldet.';

  @override
  String get deviceName => 'Name dieses Geräts';

  @override
  String get deviceNameHint => 'So erkennst du es in der Liste deiner Geräte.';

  @override
  String get devices => 'Angemeldete Geräte';

  @override
  String get devicesHint => 'Geräte ansehen und abmelden';

  @override
  String downloadAs(String format) {
    return 'Als $format herunterladen';
  }

  @override
  String downloadDone(String name) {
    return '„$name“ wurde heruntergeladen.';
  }

  @override
  String downloadStarted(String name) {
    return '„$name“ wird heruntergeladen.';
  }

  @override
  String get dragToMove => 'Zum Verschieben ziehen';

  @override
  String get edit => 'Bearbeiten';

  @override
  String get editMetadata => 'Metadaten bearbeiten';

  @override
  String editNamed(String name) {
    return '$name bearbeiten';
  }

  @override
  String get emailHint => 'Damit meldest du dich an.';

  @override
  String get emptyLibraryText => 'Füge oben über das Plus Bücher hinzu.';

  @override
  String get emptySeriesText => 'Wähle eine Serie, um ihre Bücher zu sehen.';

  @override
  String get emptyText => 'Sobald es Bücher gibt, erscheinen sie hier.';

  @override
  String get emptyTitle => 'Noch keine Bücher';

  @override
  String get emptyUploadText =>
      'Öffne eine Bibliothek und füge oben über das Plus Bücher hinzu.';

  @override
  String get encryption => 'Verschlüsselung';

  @override
  String get errorAppOutdated =>
      'Diese App ist zu alt für den Server. Bitte aktualisiere sie.';

  @override
  String get errorConversion => 'Das Konvertieren ist fehlgeschlagen.';

  @override
  String get errorForbidden =>
      'Das ist dir nicht erlaubt, oder das Passwort stimmt nicht.';

  @override
  String get errorMaintenance =>
      'Der Server ist nicht bereit. Versuche es später noch einmal.';

  @override
  String get errorNotFound => 'Das gibt es auf dem Server nicht mehr.';

  @override
  String get errorOffline =>
      'Der Server ist nicht erreichbar. Prüfe die Adresse und deine Verbindung.';

  @override
  String errorServer(String code) {
    return 'Der Server meldet Fehler $code.';
  }

  @override
  String get errorServerOutdated => 'Der Server ist zu alt für diese App.';

  @override
  String errorUnknown(String error) {
    return 'Das hat nicht geklappt: $error';
  }

  @override
  String get errorUnreadable => 'Diese Datei lässt sich nicht als Buch lesen.';

  @override
  String get errorUnsupported => 'Das unterstützt dieser Anbieter nicht.';

  @override
  String get everyDay => 'Einmal am Tag';

  @override
  String get everyHour => 'Jede Stunde';

  @override
  String everyMinutes(int count) {
    return 'Alle $count Minuten';
  }

  @override
  String fieldLocked(String field) {
    return '$field: gesperrt';
  }

  @override
  String get fieldRequired => 'Dieses Feld wird gebraucht.';

  @override
  String fieldUnlocked(String field) {
    return '$field: nicht gesperrt';
  }

  @override
  String get finished => 'Ausgelesen';

  @override
  String get folderOnServer => 'Ordner auf dem Server';

  @override
  String get folderRequired => 'Bitte einen Ordner auswählen.';

  @override
  String folderUsedBy(String library) {
    return 'Gehört zu $library';
  }

  @override
  String get forgotPassword => 'Passwort vergessen?';

  @override
  String get formats => 'Formate';

  @override
  String get general => 'Allgemein';

  @override
  String get generalHint =>
      'Adresse, Suche nach neuen Dateien, Konvertierungen';

  @override
  String get genres => 'Genres';

  @override
  String get given => 'Angegeben';

  @override
  String get googleBooksKey => 'Google-Books-Schlüssel';

  @override
  String get hide => 'Verbergen';

  @override
  String get history => 'Verlauf';

  @override
  String inLibrary(String library) {
    return 'In $library';
  }

  @override
  String get jobDone => 'Fertig';

  @override
  String get jobExpired => 'Abgelaufen';

  @override
  String get jobFailed => 'Fehlgeschlagen';

  @override
  String get jobImport => 'Import';

  @override
  String get jobMetadata => 'Metadaten erneuern';

  @override
  String get jobScan => 'Bibliothek scannen';

  @override
  String get jobUpload => 'Hochladen';

  @override
  String get jobWaiting => 'Wartet';

  @override
  String get keepConversions => 'Konvertierte Dateien aufheben';

  @override
  String get keepOffline => 'Auf dem Gerät behalten';

  @override
  String get keepOriginal => 'Originaldatei behalten';

  @override
  String get keepOriginalHint =>
      'Nach dem Umwandeln in EPUB bleibt die hochgeladene Datei erhalten.';

  @override
  String get kuebikoServer => 'Kuebiko-Server';

  @override
  String get language => 'Sprache';

  @override
  String get larger => 'Größer';

  @override
  String get lastAdminHint =>
      'Das ist der einzige Admin, deshalb lässt sich das nicht abschalten.';

  @override
  String get licensesHint => 'In dieser App verwendete Software';

  @override
  String get light => 'Hell';

  @override
  String get lightDesign => 'Helles Design';

  @override
  String get lineSpacing => 'Zeilenabstand';

  @override
  String get localHint =>
      'Bücher, die nur auf diesem Gerät liegen, ohne Server.';

  @override
  String get lockHint =>
      'Felder mit geschlossenem Schloss ändert der Server nicht mehr.';

  @override
  String loggedInSince(String date) {
    return 'Angemeldet seit $date';
  }

  @override
  String get login => 'Anmelden';

  @override
  String get logout => 'Abmelden';

  @override
  String get mail => 'E-Mail-Versand';

  @override
  String get mailHint => 'SMTP-Server für Passwort-E-Mails';

  @override
  String get mailNote =>
      'Ohne SMTP-Server funktioniert „Passwort vergessen?“ nicht.';

  @override
  String get management => 'Verwaltung';

  @override
  String matchThreshold(int percent) {
    return 'Sicher ab $percent % Übereinstimmung';
  }

  @override
  String get menu => 'Menü';

  @override
  String menuOf(String name) {
    return 'Menü zu $name';
  }

  @override
  String get metadata => 'Metadaten';

  @override
  String get metadataHint => 'Anbieter, unsichere Treffer';

  @override
  String moreFrom(String name) {
    return 'Mehr aus $name';
  }

  @override
  String get nameUsed => 'Diesen Namen gibt es schon.';

  @override
  String get newFolder => 'Neuer Ordner';

  @override
  String get newFolderName => 'Name des neuen Ordners';

  @override
  String get newPasswordHint => 'Leer lassen, um das alte zu behalten.';

  @override
  String get next => 'Weiter';

  @override
  String get nextPage => 'Nächste Seite';

  @override
  String get noFolders => 'Es gibt noch keine Ordner.';

  @override
  String get noSeries => 'Keine Serie';

  @override
  String get noSeriesText =>
      'Ordne Bücher beim Bearbeiten einer Serie zu, dann erscheinen sie hier.';

  @override
  String get noSeriesTitle => 'Noch keine Serien';

  @override
  String get noServersText =>
      'Füge einen Server oder eine andere Quelle hinzu, um loszulegen.';

  @override
  String get noTasks => 'Im Moment gibt es nichts zu tun.';

  @override
  String get none => 'Keine';

  @override
  String get notFoundText =>
      'Vielleicht wurde der Eintrag inzwischen gelöscht.';

  @override
  String get notFoundTitle => 'Diese Seite gibt es nicht';

  @override
  String get notGiven => 'Nicht angegeben';

  @override
  String get nothingFound => 'Nichts gefunden';

  @override
  String nothingFoundText(String query) {
    return 'Zu „$query“ gibt es kein Buch. Versuche es mit einem Teil des Titels oder dem Nachnamen.';
  }

  @override
  String get numberInvalid =>
      'Bitte eine Zahl eingeben, zum Beispiel 2 oder 2,5.';

  @override
  String get off => 'Aus';

  @override
  String get openingBook => 'Das Buch wird geöffnet';

  @override
  String optional(String field) {
    return '$field (optional)';
  }

  @override
  String pageOf(int page, int count) {
    return 'Seite $page von $count';
  }

  @override
  String get paper => 'Papier';

  @override
  String get readingMode => 'Lesen';

  @override
  String get turnPages => 'Blättern';

  @override
  String get scrollText => 'Scrollen';

  @override
  String get paperCream => 'Creme';

  @override
  String get paperDark => 'Dunkel';

  @override
  String get paperWhite => 'Weiß';

  @override
  String passwordMailSent(String email) {
    return 'Wenn es ein Konto mit $email gibt, kommt gleich eine E-Mail mit einem neuen Passwort. Schau auch im Spam-Ordner nach.';
  }

  @override
  String get passwordRules =>
      'Mindestens 8 Zeichen mit Groß- und Kleinbuchstaben, Zahl und Sonderzeichen.';

  @override
  String get pdfKeep => 'Als PDF behalten';

  @override
  String get pdfKeepHint => 'Die Datei wird nicht umgewandelt.';

  @override
  String get pdfManga => 'Manga oder Comic';

  @override
  String get pdfMangaHint => 'Jede Seite ist ein Bild.';

  @override
  String get pdfNovel => 'Roman';

  @override
  String get pdfNovelHint => 'Der Text wird aus den Seiten übernommen.';

  @override
  String get pdfQuestion => 'Was für ein PDF ist das?';

  @override
  String percentRead(int percent) {
    return '$percent % gelesen';
  }

  @override
  String get pin => 'Ans Menü anheften';

  @override
  String get pinHint => 'Hefte Bibliotheken auf der Seite „Bibliotheken“ an.';

  @override
  String get pinned => 'Angeheftet';

  @override
  String get pinnedHint => 'Angeheftete Bibliotheken stehen im Menü.';

  @override
  String get port => 'Port';

  @override
  String get portInvalid => 'Zahl von 1 bis 65535';

  @override
  String get preparing => 'Wird in EPUB umgewandelt';

  @override
  String get previousPage => 'Vorige Seite';

  @override
  String get profile => 'Profil und Passwort';

  @override
  String get providerOrder => 'Reihenfolge der Anbieter';

  @override
  String get providerOrderHint =>
      'Der oberste wird zuerst gefragt. Zum Verschieben am Griff ziehen.';

  @override
  String get publicAddress => 'Öffentliche Adresse';

  @override
  String get publicAddressHint => 'Steht zum Beispiel in E-Mails.';

  @override
  String get publicAddressSetupHint =>
      'Unter dieser Adresse erreichen deine Geräte den Server.';

  @override
  String get publisher => 'Verlag';

  @override
  String get readerHint => 'Schriftart und Schriftgröße';

  @override
  String get recentlyAdded => 'Neu hinzugefügt';

  @override
  String get recentlyReleased => 'Neu erschienen';

  @override
  String get reject => 'Ablehnen';

  @override
  String get releaseDate => 'Erschienen am';

  @override
  String get released => 'Erschienen';

  @override
  String releasedIn(String library) {
    return 'Neu erschienen in $library';
  }

  @override
  String get remove => 'Entfernen';

  @override
  String get removeClientText =>
      'Dieses Gerät wird abgemeldet. Deine Bücher und dein Lesefortschritt bleiben auf dem Server.';

  @override
  String removeClientTitle(String name) {
    return '„$name“ entfernen?';
  }

  @override
  String get removeFromDevice => 'Vom Gerät entfernen';

  @override
  String get removeLibrary => 'Bibliothek entfernen';

  @override
  String get removeLibraryText =>
      'Die Bücher verschwinden aus Kuebiko, samt Lesefortschritt aller Nutzer. Die Dateien auf dem Server bleiben erhalten.';

  @override
  String removeLibraryTitle(String name) {
    return '„$name“ entfernen?';
  }

  @override
  String get removeLocalClientText =>
      'Alle Bücher darin werden von diesem Gerät gelöscht. Eine andere Kopie gibt es nicht.';

  @override
  String get removeLocalLibraryText =>
      'Ihre Bücher werden von diesem Gerät gelöscht. Eine andere Kopie gibt es nicht.';

  @override
  String removeNamed(String name) {
    return '$name entfernen';
  }

  @override
  String removedFromDevice(String name) {
    return '„$name“ liegt nicht mehr auf diesem Gerät.';
  }

  @override
  String get renewMetadata => 'Metadaten erneuern';

  @override
  String renewMetadataStarted(String name) {
    return 'Die Metadaten von „$name“ werden erneuert.';
  }

  @override
  String renewMetadataText(String library) {
    return 'Der Server liest die Metadaten aller Bücher in „$library“ neu ein. Felder mit geschlossenem Schloss bleiben, alle anderen können sich ändern.';
  }

  @override
  String get renewMetadataTitle => 'Metadaten erneuern?';

  @override
  String get repeatPassword => 'Passwort wiederholen';

  @override
  String get requestPassword => 'Neues Passwort anfordern';

  @override
  String get reviewMatches => 'Unsichere Treffer prüfen';

  @override
  String get reviewMatchesHint =>
      'Sie warten unter „Aufgaben“, statt übernommen zu werden.';

  @override
  String get saved => 'Gespeichert.';

  @override
  String get scanAgain => 'Neu scannen';

  @override
  String get scanInterval => 'Bibliotheken nach neuen Dateien durchsuchen';

  @override
  String get scanNever => 'Nie automatisch';

  @override
  String scanStarted(String library) {
    return '„$library“ wird neu gescannt.';
  }

  @override
  String get searchFont => 'Schriftart suchen';

  @override
  String get searchFontHint => 'Aus Google Fonts, zum Beispiel Literata';

  @override
  String searchFor(String query) {
    return 'Suche nach „$query“';
  }

  @override
  String get searchHint => 'Titel oder Autor suchen';

  @override
  String get searchText => 'Gib oben einen Titel oder Autor ein.';

  @override
  String get searchTitle => 'Wonach suchst du?';

  @override
  String get sendMails => 'E-Mails versenden';

  @override
  String get sendMailsHint =>
      'Für „Passwort vergessen?“ braucht Kuebiko einen SMTP-Server.';

  @override
  String get sender => 'Absender';

  @override
  String seriesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Serien',
      one: '1 Serie',
    );
    return '$_temp0';
  }

  @override
  String seriesIn(String library) {
    return 'Serien in $library';
  }

  @override
  String get seriesSingle => 'Serie';

  @override
  String get server => 'Server';

  @override
  String get serverAddress => 'Adresse des Servers';

  @override
  String get settingUp => 'Wird eingerichtet …';

  @override
  String get setupAccount => 'Dein Konto';

  @override
  String get setupAccountIntro => 'Das erste Konto darf alles verwalten.';

  @override
  String get setupDone =>
      'Kuebiko ist eingerichtet. Melde dich mit deinem Konto an.';

  @override
  String get setupKuebiko => 'Kuebiko einrichten';

  @override
  String get setupNote =>
      'Kuebiko testet zuerst die Verbindungen. Schlägt ein Test fehl, wird nichts gespeichert.';

  @override
  String get setupOverview => 'Überblick';

  @override
  String get setupOverviewIntro => 'Stimmt alles? Dann kann es losgehen.';

  @override
  String get setupServerIntro =>
      'Alles auf dieser Seite kannst du später in den Einstellungen ändern.';

  @override
  String setupStep(int step, int count) {
    return 'Kuebiko einrichten: Schritt $step von $count';
  }

  @override
  String get setupToken => 'Setup-Token';

  @override
  String get setupTokenIntro => 'Damit nur du den Server einrichten kannst.';

  @override
  String get setupTokenText =>
      'Der Server hat beim ersten Start ein Token ausgegeben. Du findest es mit einem dieser Befehle:';

  @override
  String get show => 'Anzeigen';

  @override
  String get smaller => 'Kleiner';

  @override
  String get smtpServer => 'SMTP-Server';

  @override
  String get sortAdded => 'Hinzugefügt';

  @override
  String get sortAuthor => 'Autor';

  @override
  String get sortName => 'Name';

  @override
  String get sortNumber => 'Bandnummer';

  @override
  String get sortReleased => 'Erschienen';

  @override
  String sortedBy(String order) {
    return 'Sortiert nach $order';
  }

  @override
  String get tags => 'Schlagwörter';

  @override
  String get tasks => 'Aufgaben';

  @override
  String get thisDevice => 'Dieses Gerät';

  @override
  String get title => 'Titel';

  @override
  String get toHome => 'Zur Startseite';

  @override
  String get toReview => 'Zu prüfen';

  @override
  String get toReviewHint =>
      'Bei diesen Dateien war sich Kuebiko nicht sicher.';

  @override
  String get tryAgain => 'Erneut versuchen';

  @override
  String get type => 'Typ';

  @override
  String get typeComic => 'Comic';

  @override
  String get typeLightNovel => 'Light Novel';

  @override
  String get typeManga => 'Manga';

  @override
  String get typeOther => 'Sonstiges';

  @override
  String get unpin => 'Aus dem Menü lösen';

  @override
  String unpinNamed(String name) {
    return '$name lösen';
  }

  @override
  String get upNext => 'Als Nächstes';

  @override
  String get uploadFormats => 'EPUB, PDF oder CBZ';

  @override
  String uploadLarge(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien sind',
      one: 'Eine Datei ist',
    );
    return '$_temp0 sehr groß (bis zu $size). Der Browser hält eine Datei beim Hochladen komplett im Arbeitsspeicher, der Tab kann dadurch hängen oder abstürzen. Bleibt der Upload bei 0 %, die Seite neu laden und kleinere Dateien hochladen.';
  }

  @override
  String uploadStarted(int count, String library) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien werden',
      one: '1 Datei wird',
    );
    return '$_temp0 zu „$library“ hinzugefügt.';
  }

  @override
  String uploadTo(String library) {
    return 'In „$library“ hochladen';
  }

  @override
  String get urlInvalid => 'Bitte mit http:// oder https:// eingeben.';

  @override
  String get useMatch => 'Treffer übernehmen';

  @override
  String volumeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Bände',
      one: '1 Band',
    );
    return '$_temp0';
  }

  @override
  String get volumeSingle => 'Band';
}
