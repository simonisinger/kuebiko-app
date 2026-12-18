import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'i18n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @serverSelection.
  ///
  /// In en, this message translates to:
  /// **'Server selection'**
  String get serverSelection;

  /// No description provided for @libraries.
  ///
  /// In en, this message translates to:
  /// **'Libraries'**
  String get libraries;

  /// No description provided for @noLibraries.
  ///
  /// In en, this message translates to:
  /// **'This server has no libraries'**
  String get noLibraries;

  /// No description provided for @addServer.
  ///
  /// In en, this message translates to:
  /// **'Add Server'**
  String get addServer;

  /// No description provided for @createLibrary.
  ///
  /// In en, this message translates to:
  /// **'Create library'**
  String get createLibrary;

  /// No description provided for @libraryName.
  ///
  /// In en, this message translates to:
  /// **'Library name'**
  String get libraryName;

  /// No description provided for @selectFiles.
  ///
  /// In en, this message translates to:
  /// **'Select files'**
  String get selectFiles;

  /// No description provided for @orDropFiles.
  ///
  /// In en, this message translates to:
  /// **'or drop them here'**
  String get orDropFiles;

  /// No description provided for @upload.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get upload;

  /// No description provided for @read.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get read;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @downloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading'**
  String get downloading;

  /// No description provided for @readAgain.
  ///
  /// In en, this message translates to:
  /// **'Read again'**
  String get readAgain;

  /// No description provided for @suggestions.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get suggestions;

  /// No description provided for @fontSize.
  ///
  /// In en, this message translates to:
  /// **'Font size'**
  String get fontSize;

  /// No description provided for @fontFamily.
  ///
  /// In en, this message translates to:
  /// **'Font family'**
  String get fontFamily;

  /// No description provided for @selectedFontFamily.
  ///
  /// In en, this message translates to:
  /// **'Selected font family: {fontFamily}'**
  String selectedFontFamily(Object fontFamily);

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// No description provided for @previewText.
  ///
  /// In en, this message translates to:
  /// **'This is a preview'**
  String get previewText;

  /// No description provided for @clearRenderCache.
  ///
  /// In en, this message translates to:
  /// **'Clear render cache'**
  String get clearRenderCache;

  /// No description provided for @reader.
  ///
  /// In en, this message translates to:
  /// **'Reader'**
  String get reader;

  /// No description provided for @licenses.
  ///
  /// In en, this message translates to:
  /// **'Licenses'**
  String get licenses;

  /// No description provided for @localServer.
  ///
  /// In en, this message translates to:
  /// **'Local'**
  String get localServer;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @createClient.
  ///
  /// In en, this message translates to:
  /// **'Create client'**
  String get createClient;

  /// No description provided for @deleteOnServer.
  ///
  /// In en, this message translates to:
  /// **'Delete on server'**
  String get deleteOnServer;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @users.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get users;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @newPasswordConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get newPasswordConfirmation;

  /// No description provided for @emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Email is invalid'**
  String get emailInvalid;

  /// No description provided for @passwordNotEqual.
  ///
  /// In en, this message translates to:
  /// **'The passwords do not match'**
  String get passwordNotEqual;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @admin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get admin;

  /// No description provided for @user.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get user;

  /// No description provided for @serverSettings.
  ///
  /// In en, this message translates to:
  /// **'Server settings'**
  String get serverSettings;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @renderCacheCleared.
  ///
  /// In en, this message translates to:
  /// **'Render cache cleared'**
  String get renderCacheCleared;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @invalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Invalid credentials'**
  String get invalidCredentials;

  /// No description provided for @series.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get series;

  /// No description provided for @parts.
  ///
  /// In en, this message translates to:
  /// **'Parts'**
  String get parts;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @accountOf.
  ///
  /// In en, this message translates to:
  /// **'Account: {name}'**
  String accountOf(String name);

  /// No description provided for @actionsFor.
  ///
  /// In en, this message translates to:
  /// **'Actions for {name}'**
  String actionsFor(String name);

  /// No description provided for @addedIn.
  ///
  /// In en, this message translates to:
  /// **'Recently added in {library}'**
  String addedIn(String library);

  /// No description provided for @adminHint.
  ///
  /// In en, this message translates to:
  /// **'May manage libraries, users and settings.'**
  String get adminHint;

  /// No description provided for @adminsOnly.
  ///
  /// In en, this message translates to:
  /// **'Only for admins'**
  String get adminsOnly;

  /// No description provided for @adminsOnlyText.
  ///
  /// In en, this message translates to:
  /// **'Ask an admin if you want to change something here.'**
  String get adminsOnlyText;

  /// No description provided for @ageRating.
  ///
  /// In en, this message translates to:
  /// **'Age rating'**
  String get ageRating;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @alreadyConnected.
  ///
  /// In en, this message translates to:
  /// **'Already connected'**
  String get alreadyConnected;

  /// No description provided for @anilistName.
  ///
  /// In en, this message translates to:
  /// **'AniList name'**
  String get anilistName;

  /// No description provided for @anilistToken.
  ///
  /// In en, this message translates to:
  /// **'AniList token'**
  String get anilistToken;

  /// No description provided for @anilistTokenHint.
  ///
  /// In en, this message translates to:
  /// **'For metadata from AniList. Works without a token, too.'**
  String get anilistTokenHint;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @ascending.
  ///
  /// In en, this message translates to:
  /// **'Ascending'**
  String get ascending;

  /// No description provided for @author.
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get author;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @backToLogin.
  ///
  /// In en, this message translates to:
  /// **'Back to login'**
  String get backToLogin;

  /// No description provided for @bookCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 book} other{{count} books}}'**
  String bookCount(int count);

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @chapter.
  ///
  /// In en, this message translates to:
  /// **'Chapter {number}'**
  String chapter(int number);

  /// No description provided for @chapters.
  ///
  /// In en, this message translates to:
  /// **'Chapters'**
  String get chapters;

  /// No description provided for @clientName.
  ///
  /// In en, this message translates to:
  /// **'Name in the list'**
  String get clientName;

  /// No description provided for @clientNameHint.
  ///
  /// In en, this message translates to:
  /// **'How it is called in the server selection.'**
  String get clientNameHint;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @closeBook.
  ///
  /// In en, this message translates to:
  /// **'Close book'**
  String get closeBook;

  /// No description provided for @commaSeparated.
  ///
  /// In en, this message translates to:
  /// **'separated by commas'**
  String get commaSeparated;

  /// No description provided for @connectionFixed.
  ///
  /// In en, this message translates to:
  /// **'Connected to {address}. The connection was set when the server was started and cannot be changed here.'**
  String connectionFixed(String address);

  /// No description provided for @connectionFixedSetup.
  ///
  /// In en, this message translates to:
  /// **'The server is already connected. There is nothing to do here.'**
  String get connectionFixedSetup;

  /// No description provided for @connections.
  ///
  /// In en, this message translates to:
  /// **'Database and Redis'**
  String get connections;

  /// No description provided for @connectionsHint.
  ///
  /// In en, this message translates to:
  /// **'Connections of the server'**
  String get connectionsHint;

  /// No description provided for @connectionsIntro.
  ///
  /// In en, this message translates to:
  /// **'Here Kuebiko keeps books, users and tasks.'**
  String get connectionsIntro;

  /// No description provided for @connectionsNote.
  ///
  /// In en, this message translates to:
  /// **'New connections are tested first. If a test fails, everything stays as it is.'**
  String get connectionsNote;

  /// No description provided for @connectionsSaved.
  ///
  /// In en, this message translates to:
  /// **'Connections tested and saved.'**
  String get connectionsSaved;

  /// No description provided for @continueReading.
  ///
  /// In en, this message translates to:
  /// **'Continue reading'**
  String get continueReading;

  /// No description provided for @convert.
  ///
  /// In en, this message translates to:
  /// **'Convert'**
  String get convert;

  /// No description provided for @convertDone.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is now available as {format}.'**
  String convertDone(String name, String format);

  /// No description provided for @convertStarted.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is being converted to {format}.'**
  String convertStarted(String name, String format);

  /// No description provided for @convertTo.
  ///
  /// In en, this message translates to:
  /// **'Convert to {format}'**
  String convertTo(String format);

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @createFolder.
  ///
  /// In en, this message translates to:
  /// **'Create folder'**
  String get createFolder;

  /// No description provided for @currentPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Needed for every change.'**
  String get currentPasswordHint;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @darkDesign.
  ///
  /// In en, this message translates to:
  /// **'Dark design'**
  String get darkDesign;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @databaseMysql.
  ///
  /// In en, this message translates to:
  /// **'Database (MySQL)'**
  String get databaseMysql;

  /// No description provided for @databaseName.
  ///
  /// In en, this message translates to:
  /// **'Name of the database'**
  String get databaseName;

  /// No description provided for @databaseNumber.
  ///
  /// In en, this message translates to:
  /// **'Database number'**
  String get databaseNumber;

  /// No description provided for @dateHint.
  ///
  /// In en, this message translates to:
  /// **'YYYY-MM-DD'**
  String get dateHint;

  /// No description provided for @dateInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter it as YYYY-MM-DD.'**
  String get dateInvalid;

  /// No description provided for @days.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String days(int count);

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleteLocalText.
  ///
  /// In en, this message translates to:
  /// **'The book only exists on this device and is gone afterwards, including your progress.'**
  String get deleteLocalText;

  /// No description provided for @deleteSeries.
  ///
  /// In en, this message translates to:
  /// **'Delete series'**
  String get deleteSeries;

  /// No description provided for @deleteSeriesText.
  ///
  /// In en, this message translates to:
  /// **'The series has no books. It is deleted for everyone.'**
  String get deleteSeriesText;

  /// No description provided for @deleteServerText.
  ///
  /// In en, this message translates to:
  /// **'The file is deleted on the server for everyone, including their progress.'**
  String get deleteServerText;

  /// No description provided for @deleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String deleteTitle(String name);

  /// No description provided for @deleteUser.
  ///
  /// In en, this message translates to:
  /// **'Delete user'**
  String get deleteUser;

  /// No description provided for @deleteUserText.
  ///
  /// In en, this message translates to:
  /// **'The account and its reading progress are deleted. The books stay.'**
  String get deleteUserText;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'“{name}” was deleted.'**
  String deleted(String name);

  /// No description provided for @descending.
  ///
  /// In en, this message translates to:
  /// **'Descending'**
  String get descending;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @deviceLoggedOut.
  ///
  /// In en, this message translates to:
  /// **'The device is logged out.'**
  String get deviceLoggedOut;

  /// No description provided for @deviceName.
  ///
  /// In en, this message translates to:
  /// **'Name of this device'**
  String get deviceName;

  /// No description provided for @deviceNameHint.
  ///
  /// In en, this message translates to:
  /// **'So you recognize it in the list of your devices.'**
  String get deviceNameHint;

  /// No description provided for @devices.
  ///
  /// In en, this message translates to:
  /// **'Logged in devices'**
  String get devices;

  /// No description provided for @devicesHint.
  ///
  /// In en, this message translates to:
  /// **'See and log out devices'**
  String get devicesHint;

  /// No description provided for @downloadAs.
  ///
  /// In en, this message translates to:
  /// **'Download as {format}'**
  String downloadAs(String format);

  /// No description provided for @downloadDone.
  ///
  /// In en, this message translates to:
  /// **'“{name}” was downloaded.'**
  String downloadDone(String name);

  /// No description provided for @downloadStarted.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is being downloaded.'**
  String downloadStarted(String name);

  /// No description provided for @dragToMove.
  ///
  /// In en, this message translates to:
  /// **'Drag to move'**
  String get dragToMove;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @editMetadata.
  ///
  /// In en, this message translates to:
  /// **'Edit metadata'**
  String get editMetadata;

  /// No description provided for @editNamed.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String editNamed(String name);

  /// No description provided for @emailHint.
  ///
  /// In en, this message translates to:
  /// **'You log in with it.'**
  String get emailHint;

  /// No description provided for @emptyLibraryText.
  ///
  /// In en, this message translates to:
  /// **'Add books with the plus at the top.'**
  String get emptyLibraryText;

  /// No description provided for @emptySeriesText.
  ///
  /// In en, this message translates to:
  /// **'Choose a series to see its books.'**
  String get emptySeriesText;

  /// No description provided for @emptyText.
  ///
  /// In en, this message translates to:
  /// **'As soon as there are books, they appear here.'**
  String get emptyText;

  /// No description provided for @emptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No books yet'**
  String get emptyTitle;

  /// No description provided for @emptyUploadText.
  ///
  /// In en, this message translates to:
  /// **'Open a library and add books with the plus at the top.'**
  String get emptyUploadText;

  /// No description provided for @encryption.
  ///
  /// In en, this message translates to:
  /// **'Encryption'**
  String get encryption;

  /// No description provided for @errorAppOutdated.
  ///
  /// In en, this message translates to:
  /// **'This app is too old for the server. Please update it.'**
  String get errorAppOutdated;

  /// No description provided for @errorConversion.
  ///
  /// In en, this message translates to:
  /// **'The conversion failed.'**
  String get errorConversion;

  /// No description provided for @errorForbidden.
  ///
  /// In en, this message translates to:
  /// **'You are not allowed to do this, or the password is wrong.'**
  String get errorForbidden;

  /// No description provided for @errorMaintenance.
  ///
  /// In en, this message translates to:
  /// **'The server is not ready. Try again later.'**
  String get errorMaintenance;

  /// No description provided for @errorNotFound.
  ///
  /// In en, this message translates to:
  /// **'The server does not have this anymore.'**
  String get errorNotFound;

  /// No description provided for @errorOffline.
  ///
  /// In en, this message translates to:
  /// **'The server cannot be reached. Check the address and your connection.'**
  String get errorOffline;

  /// No description provided for @errorServer.
  ///
  /// In en, this message translates to:
  /// **'The server reports error {code}.'**
  String errorServer(String code);

  /// No description provided for @errorServerOutdated.
  ///
  /// In en, this message translates to:
  /// **'The server is too old for this app.'**
  String get errorServerOutdated;

  /// No description provided for @errorUnknown.
  ///
  /// In en, this message translates to:
  /// **'That did not work: {error}'**
  String errorUnknown(String error);

  /// No description provided for @errorUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This file cannot be read as a book.'**
  String get errorUnreadable;

  /// No description provided for @errorUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This provider does not support that.'**
  String get errorUnsupported;

  /// No description provided for @everyDay.
  ///
  /// In en, this message translates to:
  /// **'Once a day'**
  String get everyDay;

  /// No description provided for @everyHour.
  ///
  /// In en, this message translates to:
  /// **'Every hour'**
  String get everyHour;

  /// No description provided for @everyMinutes.
  ///
  /// In en, this message translates to:
  /// **'Every {count} minutes'**
  String everyMinutes(int count);

  /// No description provided for @fieldLocked.
  ///
  /// In en, this message translates to:
  /// **'{field}: locked'**
  String fieldLocked(String field);

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get fieldRequired;

  /// No description provided for @fieldUnlocked.
  ///
  /// In en, this message translates to:
  /// **'{field}: not locked'**
  String fieldUnlocked(String field);

  /// No description provided for @finished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get finished;

  /// No description provided for @folderOnServer.
  ///
  /// In en, this message translates to:
  /// **'Folder on the server'**
  String get folderOnServer;

  /// No description provided for @folderRequired.
  ///
  /// In en, this message translates to:
  /// **'Please choose a folder.'**
  String get folderRequired;

  /// No description provided for @folderUsedBy.
  ///
  /// In en, this message translates to:
  /// **'Belongs to {library}'**
  String folderUsedBy(String library);

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @formats.
  ///
  /// In en, this message translates to:
  /// **'Formats'**
  String get formats;

  /// No description provided for @general.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get general;

  /// No description provided for @generalHint.
  ///
  /// In en, this message translates to:
  /// **'Address, search for new files, conversions'**
  String get generalHint;

  /// No description provided for @genres.
  ///
  /// In en, this message translates to:
  /// **'Genres'**
  String get genres;

  /// No description provided for @given.
  ///
  /// In en, this message translates to:
  /// **'Given'**
  String get given;

  /// No description provided for @googleBooksKey.
  ///
  /// In en, this message translates to:
  /// **'Google Books key'**
  String get googleBooksKey;

  /// No description provided for @hide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get hide;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @inLibrary.
  ///
  /// In en, this message translates to:
  /// **'In {library}'**
  String inLibrary(String library);

  /// No description provided for @jobDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get jobDone;

  /// No description provided for @jobExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get jobExpired;

  /// No description provided for @jobFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get jobFailed;

  /// No description provided for @jobImport.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get jobImport;

  /// No description provided for @jobMetadata.
  ///
  /// In en, this message translates to:
  /// **'Renew metadata'**
  String get jobMetadata;

  /// No description provided for @jobScan.
  ///
  /// In en, this message translates to:
  /// **'Scan library'**
  String get jobScan;

  /// No description provided for @jobUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get jobUpload;

  /// No description provided for @jobWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get jobWaiting;

  /// No description provided for @keepConversions.
  ///
  /// In en, this message translates to:
  /// **'Keep converted files'**
  String get keepConversions;

  /// No description provided for @keepOffline.
  ///
  /// In en, this message translates to:
  /// **'Keep on this device'**
  String get keepOffline;

  /// No description provided for @keepOriginal.
  ///
  /// In en, this message translates to:
  /// **'Keep the original file'**
  String get keepOriginal;

  /// No description provided for @keepOriginalHint.
  ///
  /// In en, this message translates to:
  /// **'The uploaded file stays after it was converted to EPUB.'**
  String get keepOriginalHint;

  /// No description provided for @kuebikoServer.
  ///
  /// In en, this message translates to:
  /// **'Kuebiko server'**
  String get kuebikoServer;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @larger.
  ///
  /// In en, this message translates to:
  /// **'Larger'**
  String get larger;

  /// No description provided for @lastAdminHint.
  ///
  /// In en, this message translates to:
  /// **'This is the only admin, so it cannot be switched off.'**
  String get lastAdminHint;

  /// No description provided for @licensesHint.
  ///
  /// In en, this message translates to:
  /// **'Software used in this app'**
  String get licensesHint;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @lightDesign.
  ///
  /// In en, this message translates to:
  /// **'Light design'**
  String get lightDesign;

  /// No description provided for @lineSpacing.
  ///
  /// In en, this message translates to:
  /// **'Line spacing'**
  String get lineSpacing;

  /// No description provided for @localHint.
  ///
  /// In en, this message translates to:
  /// **'Books that are only on this device, without a server.'**
  String get localHint;

  /// No description provided for @lockHint.
  ///
  /// In en, this message translates to:
  /// **'Fields with a closed lock are not changed by the server anymore.'**
  String get lockHint;

  /// No description provided for @loggedInSince.
  ///
  /// In en, this message translates to:
  /// **'Logged in since {date}'**
  String loggedInSince(String date);

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get login;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @mail.
  ///
  /// In en, this message translates to:
  /// **'E-mails'**
  String get mail;

  /// No description provided for @mailHint.
  ///
  /// In en, this message translates to:
  /// **'SMTP server for password mails'**
  String get mailHint;

  /// No description provided for @mailNote.
  ///
  /// In en, this message translates to:
  /// **'Without an SMTP server, “Forgot password?” does not work.'**
  String get mailNote;

  /// No description provided for @management.
  ///
  /// In en, this message translates to:
  /// **'Management'**
  String get management;

  /// No description provided for @matchThreshold.
  ///
  /// In en, this message translates to:
  /// **'Certain from {percent} % match'**
  String matchThreshold(int percent);

  /// No description provided for @menu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menu;

  /// No description provided for @menuOf.
  ///
  /// In en, this message translates to:
  /// **'Menu of {name}'**
  String menuOf(String name);

  /// No description provided for @metadata.
  ///
  /// In en, this message translates to:
  /// **'Metadata'**
  String get metadata;

  /// No description provided for @metadataHint.
  ///
  /// In en, this message translates to:
  /// **'Providers, uncertain matches'**
  String get metadataHint;

  /// No description provided for @moreFrom.
  ///
  /// In en, this message translates to:
  /// **'More from {name}'**
  String moreFrom(String name);

  /// No description provided for @nameUsed.
  ///
  /// In en, this message translates to:
  /// **'This name is already used.'**
  String get nameUsed;

  /// No description provided for @newFolder.
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get newFolder;

  /// No description provided for @newFolderName.
  ///
  /// In en, this message translates to:
  /// **'Name of the new folder'**
  String get newFolderName;

  /// No description provided for @newPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to keep the old one.'**
  String get newPasswordHint;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @nextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get nextPage;

  /// No description provided for @noFolders.
  ///
  /// In en, this message translates to:
  /// **'There are no folders yet.'**
  String get noFolders;

  /// No description provided for @noSeries.
  ///
  /// In en, this message translates to:
  /// **'No series'**
  String get noSeries;

  /// No description provided for @noSeriesText.
  ///
  /// In en, this message translates to:
  /// **'Assign books to a series when editing them, then they appear here.'**
  String get noSeriesText;

  /// No description provided for @noSeriesTitle.
  ///
  /// In en, this message translates to:
  /// **'No series yet'**
  String get noSeriesTitle;

  /// No description provided for @noServersText.
  ///
  /// In en, this message translates to:
  /// **'Add a server or one of the other sources to start.'**
  String get noServersText;

  /// No description provided for @noTasks.
  ///
  /// In en, this message translates to:
  /// **'Nothing to do at the moment.'**
  String get noTasks;

  /// No description provided for @none.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get none;

  /// No description provided for @notFoundText.
  ///
  /// In en, this message translates to:
  /// **'It may have been deleted in the meantime.'**
  String get notFoundText;

  /// No description provided for @notFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'This page does not exist'**
  String get notFoundTitle;

  /// No description provided for @notGiven.
  ///
  /// In en, this message translates to:
  /// **'Not given'**
  String get notGiven;

  /// No description provided for @nothingFound.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get nothingFound;

  /// No description provided for @nothingFoundText.
  ///
  /// In en, this message translates to:
  /// **'There is no book for “{query}”. Try a part of the title or the last name.'**
  String nothingFoundText(String query);

  /// No description provided for @numberInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter a number, for example 2 or 2.5.'**
  String get numberInvalid;

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get off;

  /// No description provided for @openingBook.
  ///
  /// In en, this message translates to:
  /// **'The book is being opened'**
  String get openingBook;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'{field} (optional)'**
  String optional(String field);

  /// No description provided for @pageOf.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {count}'**
  String pageOf(int page, int count);

  /// No description provided for @paper.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get paper;

  /// No description provided for @readingMode.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get readingMode;

  /// No description provided for @turnPages.
  ///
  /// In en, this message translates to:
  /// **'Turn pages'**
  String get turnPages;

  /// No description provided for @scrollText.
  ///
  /// In en, this message translates to:
  /// **'Scroll'**
  String get scrollText;

  /// No description provided for @paperCream.
  ///
  /// In en, this message translates to:
  /// **'Cream'**
  String get paperCream;

  /// No description provided for @paperDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get paperDark;

  /// No description provided for @paperWhite.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get paperWhite;

  /// No description provided for @passwordMailSent.
  ///
  /// In en, this message translates to:
  /// **'If there is an account for {email}, an e-mail with a new password is on its way. Also look into the spam folder.'**
  String passwordMailSent(String email);

  /// No description provided for @passwordRules.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters with upper and lower case letters, a digit and a symbol.'**
  String get passwordRules;

  /// No description provided for @pdfKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep as PDF'**
  String get pdfKeep;

  /// No description provided for @pdfKeepHint.
  ///
  /// In en, this message translates to:
  /// **'The file is not converted.'**
  String get pdfKeepHint;

  /// No description provided for @pdfManga.
  ///
  /// In en, this message translates to:
  /// **'Manga or comic'**
  String get pdfManga;

  /// No description provided for @pdfMangaHint.
  ///
  /// In en, this message translates to:
  /// **'Every page is a picture.'**
  String get pdfMangaHint;

  /// No description provided for @pdfNovel.
  ///
  /// In en, this message translates to:
  /// **'Novel'**
  String get pdfNovel;

  /// No description provided for @pdfNovelHint.
  ///
  /// In en, this message translates to:
  /// **'The text is taken out of the pages.'**
  String get pdfNovelHint;

  /// No description provided for @pdfQuestion.
  ///
  /// In en, this message translates to:
  /// **'What kind of PDF is this?'**
  String get pdfQuestion;

  /// No description provided for @percentRead.
  ///
  /// In en, this message translates to:
  /// **'{percent} % read'**
  String percentRead(int percent);

  /// No description provided for @pin.
  ///
  /// In en, this message translates to:
  /// **'Pin to the menu'**
  String get pin;

  /// No description provided for @pinHint.
  ///
  /// In en, this message translates to:
  /// **'Pin libraries on the page “Libraries”.'**
  String get pinHint;

  /// No description provided for @pinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get pinned;

  /// No description provided for @pinnedHint.
  ///
  /// In en, this message translates to:
  /// **'Pinned libraries are in the menu.'**
  String get pinnedHint;

  /// No description provided for @port.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get port;

  /// No description provided for @portInvalid.
  ///
  /// In en, this message translates to:
  /// **'Number from 1 to 65535'**
  String get portInvalid;

  /// No description provided for @preparing.
  ///
  /// In en, this message translates to:
  /// **'Being converted to EPUB'**
  String get preparing;

  /// No description provided for @previousPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get previousPage;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile and password'**
  String get profile;

  /// No description provided for @providerOrder.
  ///
  /// In en, this message translates to:
  /// **'Order of the providers'**
  String get providerOrder;

  /// No description provided for @providerOrderHint.
  ///
  /// In en, this message translates to:
  /// **'The first one is asked first. Drag the handle to move one.'**
  String get providerOrderHint;

  /// No description provided for @publicAddress.
  ///
  /// In en, this message translates to:
  /// **'Public address'**
  String get publicAddress;

  /// No description provided for @publicAddressHint.
  ///
  /// In en, this message translates to:
  /// **'Used in e-mails, for example.'**
  String get publicAddressHint;

  /// No description provided for @publicAddressSetupHint.
  ///
  /// In en, this message translates to:
  /// **'Your devices reach the server at this address.'**
  String get publicAddressSetupHint;

  /// No description provided for @publisher.
  ///
  /// In en, this message translates to:
  /// **'Publisher'**
  String get publisher;

  /// No description provided for @readerHint.
  ///
  /// In en, this message translates to:
  /// **'Font and font size'**
  String get readerHint;

  /// No description provided for @recentlyAdded.
  ///
  /// In en, this message translates to:
  /// **'Recently added'**
  String get recentlyAdded;

  /// No description provided for @recentlyReleased.
  ///
  /// In en, this message translates to:
  /// **'Recently released'**
  String get recentlyReleased;

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// No description provided for @releaseDate.
  ///
  /// In en, this message translates to:
  /// **'Released on'**
  String get releaseDate;

  /// No description provided for @released.
  ///
  /// In en, this message translates to:
  /// **'Released'**
  String get released;

  /// No description provided for @releasedIn.
  ///
  /// In en, this message translates to:
  /// **'Recently released in {library}'**
  String releasedIn(String library);

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @removeClientText.
  ///
  /// In en, this message translates to:
  /// **'This device is logged out. Your books and your progress stay on the server.'**
  String get removeClientText;

  /// No description provided for @removeClientTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove “{name}”?'**
  String removeClientTitle(String name);

  /// No description provided for @removeFromDevice.
  ///
  /// In en, this message translates to:
  /// **'Remove from this device'**
  String get removeFromDevice;

  /// No description provided for @removeLibrary.
  ///
  /// In en, this message translates to:
  /// **'Remove library'**
  String get removeLibrary;

  /// No description provided for @removeLibraryText.
  ///
  /// In en, this message translates to:
  /// **'The books disappear from Kuebiko, including the progress of all users. The files on the server are kept.'**
  String get removeLibraryText;

  /// No description provided for @removeLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove “{name}”?'**
  String removeLibraryTitle(String name);

  /// No description provided for @removeLocalClientText.
  ///
  /// In en, this message translates to:
  /// **'All its books are deleted from this device. There is no other copy.'**
  String get removeLocalClientText;

  /// No description provided for @removeLocalLibraryText.
  ///
  /// In en, this message translates to:
  /// **'Its books are deleted from this device. There is no other copy.'**
  String get removeLocalLibraryText;

  /// No description provided for @removeNamed.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String removeNamed(String name);

  /// No description provided for @removedFromDevice.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is not on this device anymore.'**
  String removedFromDevice(String name);

  /// No description provided for @renewMetadata.
  ///
  /// In en, this message translates to:
  /// **'Renew metadata'**
  String get renewMetadata;

  /// No description provided for @renewMetadataStarted.
  ///
  /// In en, this message translates to:
  /// **'The metadata of “{name}” is being renewed.'**
  String renewMetadataStarted(String name);

  /// No description provided for @renewMetadataText.
  ///
  /// In en, this message translates to:
  /// **'The server reads the metadata of all books in “{library}” again. Fields with a closed lock stay, all others may change.'**
  String renewMetadataText(String library);

  /// No description provided for @renewMetadataTitle.
  ///
  /// In en, this message translates to:
  /// **'Renew metadata?'**
  String get renewMetadataTitle;

  /// No description provided for @repeatPassword.
  ///
  /// In en, this message translates to:
  /// **'Repeat password'**
  String get repeatPassword;

  /// No description provided for @requestPassword.
  ///
  /// In en, this message translates to:
  /// **'Request a new password'**
  String get requestPassword;

  /// No description provided for @reviewMatches.
  ///
  /// In en, this message translates to:
  /// **'Review uncertain matches'**
  String get reviewMatches;

  /// No description provided for @reviewMatchesHint.
  ///
  /// In en, this message translates to:
  /// **'They wait under “Tasks” instead of being used.'**
  String get reviewMatchesHint;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get saved;

  /// No description provided for @scanAgain.
  ///
  /// In en, this message translates to:
  /// **'Scan again'**
  String get scanAgain;

  /// No description provided for @scanInterval.
  ///
  /// In en, this message translates to:
  /// **'Look for new files in the libraries'**
  String get scanInterval;

  /// No description provided for @scanNever.
  ///
  /// In en, this message translates to:
  /// **'Never automatically'**
  String get scanNever;

  /// No description provided for @scanStarted.
  ///
  /// In en, this message translates to:
  /// **'“{library}” is being scanned.'**
  String scanStarted(String library);

  /// No description provided for @searchFont.
  ///
  /// In en, this message translates to:
  /// **'Search for a font'**
  String get searchFont;

  /// No description provided for @searchFontHint.
  ///
  /// In en, this message translates to:
  /// **'From Google Fonts, for example Literata'**
  String get searchFontHint;

  /// No description provided for @searchFor.
  ///
  /// In en, this message translates to:
  /// **'Search for “{query}”'**
  String searchFor(String query);

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search title or author'**
  String get searchHint;

  /// No description provided for @searchText.
  ///
  /// In en, this message translates to:
  /// **'Enter a title or an author at the top.'**
  String get searchText;

  /// No description provided for @searchTitle.
  ///
  /// In en, this message translates to:
  /// **'What are you looking for?'**
  String get searchTitle;

  /// No description provided for @sendMails.
  ///
  /// In en, this message translates to:
  /// **'Send e-mails'**
  String get sendMails;

  /// No description provided for @sendMailsHint.
  ///
  /// In en, this message translates to:
  /// **'Kuebiko needs an SMTP server for “Forgot password?”.'**
  String get sendMailsHint;

  /// No description provided for @sender.
  ///
  /// In en, this message translates to:
  /// **'Sender'**
  String get sender;

  /// No description provided for @seriesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 series} other{{count} series}}'**
  String seriesCount(int count);

  /// No description provided for @seriesIn.
  ///
  /// In en, this message translates to:
  /// **'Series in {library}'**
  String seriesIn(String library);

  /// No description provided for @seriesSingle.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get seriesSingle;

  /// No description provided for @server.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get server;

  /// No description provided for @serverAddress.
  ///
  /// In en, this message translates to:
  /// **'Address of the server'**
  String get serverAddress;

  /// No description provided for @settingUp.
  ///
  /// In en, this message translates to:
  /// **'Being set up …'**
  String get settingUp;

  /// No description provided for @setupAccount.
  ///
  /// In en, this message translates to:
  /// **'Your account'**
  String get setupAccount;

  /// No description provided for @setupAccountIntro.
  ///
  /// In en, this message translates to:
  /// **'The first account may manage everything.'**
  String get setupAccountIntro;

  /// No description provided for @setupDone.
  ///
  /// In en, this message translates to:
  /// **'Kuebiko is ready. Log in with your account.'**
  String get setupDone;

  /// No description provided for @setupKuebiko.
  ///
  /// In en, this message translates to:
  /// **'Set up Kuebiko'**
  String get setupKuebiko;

  /// No description provided for @setupNote.
  ///
  /// In en, this message translates to:
  /// **'Kuebiko tests the connections first. If a test fails, nothing is saved.'**
  String get setupNote;

  /// No description provided for @setupOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get setupOverview;

  /// No description provided for @setupOverviewIntro.
  ///
  /// In en, this message translates to:
  /// **'Is everything right? Then we can start.'**
  String get setupOverviewIntro;

  /// No description provided for @setupServerIntro.
  ///
  /// In en, this message translates to:
  /// **'You can change everything on this page later in the settings.'**
  String get setupServerIntro;

  /// No description provided for @setupStep.
  ///
  /// In en, this message translates to:
  /// **'Set up Kuebiko: step {step} of {count}'**
  String setupStep(int step, int count);

  /// No description provided for @setupToken.
  ///
  /// In en, this message translates to:
  /// **'Setup token'**
  String get setupToken;

  /// No description provided for @setupTokenIntro.
  ///
  /// In en, this message translates to:
  /// **'So that only you can set up the server.'**
  String get setupTokenIntro;

  /// No description provided for @setupTokenText.
  ///
  /// In en, this message translates to:
  /// **'The server printed a token when it was started for the first time. You find it with one of these commands:'**
  String get setupTokenText;

  /// No description provided for @show.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get show;

  /// No description provided for @smaller.
  ///
  /// In en, this message translates to:
  /// **'Smaller'**
  String get smaller;

  /// No description provided for @smtpServer.
  ///
  /// In en, this message translates to:
  /// **'SMTP server'**
  String get smtpServer;

  /// No description provided for @sortAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get sortAdded;

  /// No description provided for @sortAuthor.
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get sortAuthor;

  /// No description provided for @sortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get sortName;

  /// No description provided for @sortNumber.
  ///
  /// In en, this message translates to:
  /// **'Volume number'**
  String get sortNumber;

  /// No description provided for @sortReleased.
  ///
  /// In en, this message translates to:
  /// **'Released'**
  String get sortReleased;

  /// No description provided for @sortedBy.
  ///
  /// In en, this message translates to:
  /// **'Sorted by {order}'**
  String sortedBy(String order);

  /// No description provided for @tags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tags;

  /// No description provided for @tasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tasks;

  /// No description provided for @thisDevice.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get thisDevice;

  /// No description provided for @title.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get title;

  /// No description provided for @toHome.
  ///
  /// In en, this message translates to:
  /// **'To the home page'**
  String get toHome;

  /// No description provided for @toReview.
  ///
  /// In en, this message translates to:
  /// **'To review'**
  String get toReview;

  /// No description provided for @toReviewHint.
  ///
  /// In en, this message translates to:
  /// **'Kuebiko was not sure about these files.'**
  String get toReviewHint;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @type.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get type;

  /// No description provided for @typeComic.
  ///
  /// In en, this message translates to:
  /// **'Comic'**
  String get typeComic;

  /// No description provided for @typeLightNovel.
  ///
  /// In en, this message translates to:
  /// **'Light novel'**
  String get typeLightNovel;

  /// No description provided for @typeManga.
  ///
  /// In en, this message translates to:
  /// **'Manga'**
  String get typeManga;

  /// No description provided for @typeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get typeOther;

  /// No description provided for @unpin.
  ///
  /// In en, this message translates to:
  /// **'Remove from the menu'**
  String get unpin;

  /// No description provided for @unpinNamed.
  ///
  /// In en, this message translates to:
  /// **'Unpin {name}'**
  String unpinNamed(String name);

  /// No description provided for @upNext.
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get upNext;

  /// No description provided for @uploadFormats.
  ///
  /// In en, this message translates to:
  /// **'EPUB, PDF or CBZ'**
  String get uploadFormats;

  /// No description provided for @uploadLarge.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One file is} other{{count} files are}} very large (up to {size}). The browser holds a file in memory while uploading it, so the tab may freeze or crash. If the upload stays at 0 %, reload the page and upload smaller files.'**
  String uploadLarge(int count, String size);

  /// No description provided for @uploadStarted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file is} other{{count} files are}} being added to “{library}”.'**
  String uploadStarted(int count, String library);

  /// No description provided for @uploadTo.
  ///
  /// In en, this message translates to:
  /// **'Upload to “{library}”'**
  String uploadTo(String library);

  /// No description provided for @urlInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter it with http:// or https://.'**
  String get urlInvalid;

  /// No description provided for @useMatch.
  ///
  /// In en, this message translates to:
  /// **'Use match'**
  String get useMatch;

  /// No description provided for @volumeCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 volume} other{{count} volumes}}'**
  String volumeCount(int count);

  /// No description provided for @volumeSingle.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get volumeSingle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
