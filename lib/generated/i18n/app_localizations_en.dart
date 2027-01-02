// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get serverSelection => 'Server selection';

  @override
  String get libraries => 'Libraries';

  @override
  String get noLibraries => 'This server has no libraries';

  @override
  String get addServer => 'Add Server';

  @override
  String get createLibrary => 'Create library';

  @override
  String get libraryName => 'Library name';

  @override
  String get selectFiles => 'Select files';

  @override
  String get orDropFiles => 'or drop them here';

  @override
  String get systemTheme => 'System';

  @override
  String get upload => 'Upload';

  @override
  String get read => 'Read';

  @override
  String get home => 'Home';

  @override
  String get download => 'Download';

  @override
  String get downloading => 'Downloading';

  @override
  String get readAgain => 'Read again';

  @override
  String get suggestions => 'Suggestions';

  @override
  String get fontSize => 'Font size';

  @override
  String get fontFamily => 'Font family';

  @override
  String selectedFontFamily(Object fontFamily) {
    return 'Selected font family: $fontFamily';
  }

  @override
  String get settings => 'Settings';

  @override
  String get preview => 'Preview';

  @override
  String get previewText => 'This is a preview';

  @override
  String get clearRenderCache => 'Clear render cache';

  @override
  String get reader => 'Reader';

  @override
  String get licenses => 'Licenses';

  @override
  String get localServer => 'Local';

  @override
  String get name => 'Name';

  @override
  String get createClient => 'Create client';

  @override
  String get deleteOnServer => 'Delete on server';

  @override
  String get cancel => 'Cancel';

  @override
  String get email => 'Email';

  @override
  String get users => 'Users';

  @override
  String get save => 'Save';

  @override
  String get newPassword => 'New password';

  @override
  String get newPasswordConfirmation => 'Confirm new password';

  @override
  String get emailInvalid => 'Email is invalid';

  @override
  String get passwordNotEqual => 'The passwords do not match';

  @override
  String get currentPassword => 'Current password';

  @override
  String get admin => 'Admin';

  @override
  String get user => 'User';

  @override
  String get serverSettings => 'Server settings';

  @override
  String get createAccount => 'Create account';

  @override
  String get renderCacheCleared => 'Render cache cleared';

  @override
  String get password => 'Password';

  @override
  String get invalidCredentials => 'Invalid credentials';

  @override
  String get loginExpired =>
      'The sign-in is no longer valid. Remove the account in the server selection and sign in again.';

  @override
  String get tooManyLogins => 'Too many sign-in attempts. Try again later.';

  @override
  String get series => 'Series';

  @override
  String get parts => 'Parts';

  @override
  String get about => 'About';

  @override
  String get account => 'Account';

  @override
  String accountOf(String name) {
    return 'Account: $name';
  }

  @override
  String actionsFor(String name) {
    return 'Actions for $name';
  }

  @override
  String addedIn(String library) {
    return 'Recently added in $library';
  }

  @override
  String get adminHint => 'May manage libraries, users and settings.';

  @override
  String get adminsOnly => 'Only for admins';

  @override
  String get adminsOnlyText =>
      'Ask an admin if you want to change something here.';

  @override
  String get ageRating => 'Age rating';

  @override
  String get all => 'All';

  @override
  String get alreadyConnected => 'Already connected';

  @override
  String get anilistName => 'AniList name';

  @override
  String get anilistToken => 'AniList token';

  @override
  String get anilistTokenHint =>
      'For metadata from AniList. Works without a token, too.';

  @override
  String get anisearchToken => 'aniSearch token';

  @override
  String get anisearchTokenHint =>
      'For series details from aniSearch: more requests. Works without a token, too.';

  @override
  String get anisearchTokenRefused =>
      'aniSearch refused the token. Until a new one is entered, Kuebiko asks without a token.';

  @override
  String get appearance => 'Appearance';

  @override
  String get ascending => 'Ascending';

  @override
  String get author => 'Author';

  @override
  String get back => 'Back';

  @override
  String get backToLogin => 'Back to login';

  @override
  String bookCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count books',
      one: '1 book',
    );
    return '$_temp0';
  }

  @override
  String get changePassword => 'Change password';

  @override
  String chapter(int number) {
    return 'Chapter $number';
  }

  @override
  String get chapters => 'Chapters';

  @override
  String get clientName => 'Name in the list';

  @override
  String get clientNameHint => 'How it is called in the server selection.';

  @override
  String get close => 'Close';

  @override
  String get closeBook => 'Close book';

  @override
  String get commaSeparated => 'separated by commas';

  @override
  String connectionFixed(String address) {
    return 'Connected to $address. The connection was set when the server was started and cannot be changed here.';
  }

  @override
  String get connectionFixedSetup =>
      'The server is already connected. There is nothing to do here.';

  @override
  String get connections => 'Database and Redis';

  @override
  String get connectionsHint => 'Connections of the server';

  @override
  String get connectionsIntro => 'Here Kuebiko keeps books, users and tasks.';

  @override
  String get connectionsNote =>
      'New connections are tested first. If a test fails, everything stays as it is.';

  @override
  String get connectionsSaved => 'Connections tested and saved.';

  @override
  String get continueReading => 'Continue reading';

  @override
  String get convert => 'Convert';

  @override
  String convertDone(String name, String format) {
    return '“$name” is now available as $format.';
  }

  @override
  String convertStarted(String name, String format) {
    return '“$name” is being converted to $format.';
  }

  @override
  String convertTo(String format) {
    return 'Convert to $format';
  }

  @override
  String get create => 'Create';

  @override
  String get createFolder => 'Create folder';

  @override
  String get currentPasswordHint => 'Needed for every change.';

  @override
  String get dark => 'Dark';

  @override
  String get darkDesign => 'Dark design';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get databaseMysql => 'Database (MySQL)';

  @override
  String get databaseName => 'Name of the database';

  @override
  String get databaseNumber => 'Database number';

  @override
  String get dateHint => 'YYYY-MM-DD';

  @override
  String get dateInvalid => 'Please enter it as YYYY-MM-DD.';

  @override
  String days(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get delete => 'Delete';

  @override
  String get deleteLocalText =>
      'The book only exists on this device and is gone afterwards, including your progress.';

  @override
  String get deleteSeries => 'Delete series';

  @override
  String get deleteSeriesText =>
      'The series has no books. It is deleted for everyone.';

  @override
  String get deleteServerText =>
      'The file is deleted on the server for everyone, including their progress.';

  @override
  String deleteTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get deleteUser => 'Delete user';

  @override
  String get deleteUserText =>
      'The account and its reading progress are deleted. The books stay.';

  @override
  String deleted(String name) {
    return '“$name” was deleted.';
  }

  @override
  String get descending => 'Descending';

  @override
  String get description => 'Description';

  @override
  String get deviceLoggedOut => 'The device is logged out.';

  @override
  String get deviceName => 'Name of this device';

  @override
  String get deviceNameHint =>
      'So you recognize it in the list of your devices.';

  @override
  String get devices => 'Logged in devices';

  @override
  String get devicesHint => 'See and log out devices';

  @override
  String downloadAs(String format) {
    return 'Download as $format';
  }

  @override
  String downloadDone(String name) {
    return '“$name” was downloaded.';
  }

  @override
  String downloadStarted(String name) {
    return '“$name” is being downloaded.';
  }

  @override
  String get dragToMove => 'Drag to move';

  @override
  String get edit => 'Edit';

  @override
  String get editMetadata => 'Edit metadata';

  @override
  String editNamed(String name) {
    return 'Edit $name';
  }

  @override
  String get emailHint => 'You log in with it.';

  @override
  String get emptyLibraryText => 'Add books with the plus at the top.';

  @override
  String get emptySeriesText => 'Choose a series to see its books.';

  @override
  String get emptyText => 'As soon as there are books, they appear here.';

  @override
  String get emptyTitle => 'No books yet';

  @override
  String get emptyUploadText =>
      'Open a library and add books with the plus at the top.';

  @override
  String get encryption => 'Encryption';

  @override
  String get errorAppOutdated =>
      'This app is too old for the server. Please update it.';

  @override
  String get errorConversion => 'The conversion failed.';

  @override
  String get errorForbidden =>
      'You are not allowed to do this, or the password is wrong.';

  @override
  String get errorMaintenance => 'The server is not ready. Try again later.';

  @override
  String get errorNotFound => 'The server does not have this anymore.';

  @override
  String get errorOffline =>
      'The server cannot be reached. Check the address and your connection.';

  @override
  String errorServer(String code) {
    return 'The server reports error $code.';
  }

  @override
  String get errorServerOutdated => 'The server is too old for this app.';

  @override
  String errorUnknown(String error) {
    return 'That did not work: $error';
  }

  @override
  String get errorUnreadable => 'This file cannot be read as a book.';

  @override
  String get errorUnsupported => 'This provider does not support that.';

  @override
  String get everyDay => 'Once a day';

  @override
  String get everyHour => 'Every hour';

  @override
  String everyMinutes(int count) {
    return 'Every $count minutes';
  }

  @override
  String fieldLocked(String field) {
    return '$field: locked';
  }

  @override
  String get fieldRequired => 'This field is required.';

  @override
  String fieldUnlocked(String field) {
    return '$field: not locked';
  }

  @override
  String get finished => 'Finished';

  @override
  String get folderOnServer => 'Folder on the server';

  @override
  String get folderRequired => 'Please choose a folder.';

  @override
  String folderUsedBy(String library) {
    return 'Belongs to $library';
  }

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get formats => 'Formats';

  @override
  String get general => 'General';

  @override
  String get generalHint => 'Address, search for new files, conversions';

  @override
  String get genres => 'Genres';

  @override
  String get given => 'Given';

  @override
  String get googleBooksKey => 'Google Books key';

  @override
  String get hide => 'Hide';

  @override
  String get history => 'History';

  @override
  String inLibrary(String library) {
    return 'In $library';
  }

  @override
  String get jobDone => 'Done';

  @override
  String get jobExpired => 'Expired';

  @override
  String get jobFailed => 'Failed';

  @override
  String get jobImport => 'Import';

  @override
  String get jobMetadata => 'Renew metadata';

  @override
  String get jobScan => 'Scan library';

  @override
  String get jobUpload => 'Upload';

  @override
  String get jobWaiting => 'Waiting';

  @override
  String get keepConversions => 'Keep converted files';

  @override
  String get keepOffline => 'Keep on this device';

  @override
  String get keepOriginal => 'Keep the original file';

  @override
  String get keepOriginalHint =>
      'The uploaded file stays after it was converted to EPUB.';

  @override
  String get kuebikoServer => 'Kuebiko server';

  @override
  String get language => 'Language';

  @override
  String get larger => 'Larger';

  @override
  String get lastAdminHint =>
      'This is the only admin, so it cannot be switched off.';

  @override
  String get licensesHint => 'Software used in this app';

  @override
  String get light => 'Light';

  @override
  String get lightDesign => 'Light design';

  @override
  String get lineSpacing => 'Line spacing';

  @override
  String get localHint =>
      'Books that are only on this device, without a server.';

  @override
  String get lockHint =>
      'Fields with a closed lock are not changed by the server anymore.';

  @override
  String loggedInSince(String date) {
    return 'Logged in since $date';
  }

  @override
  String get login => 'Log in';

  @override
  String get logout => 'Log out';

  @override
  String get mail => 'E-mails';

  @override
  String get mailHint => 'SMTP server for password mails';

  @override
  String get mailNote =>
      'Without an SMTP server, “Forgot password?” does not work.';

  @override
  String get management => 'Management';

  @override
  String matchThreshold(int percent) {
    return 'Certain from $percent % match';
  }

  @override
  String get menu => 'Menu';

  @override
  String menuOf(String name) {
    return 'Menu of $name';
  }

  @override
  String get metadata => 'Metadata';

  @override
  String get metadataHint => 'Providers, uncertain matches';

  @override
  String moreFrom(String name) {
    return 'More from $name';
  }

  @override
  String get nameUsed => 'This name is already used.';

  @override
  String get newFolder => 'New folder';

  @override
  String get newFolderName => 'Name of the new folder';

  @override
  String get newPasswordHint => 'Leave empty to keep the old one.';

  @override
  String get next => 'Next';

  @override
  String get nextPage => 'Next page';

  @override
  String get noFolders => 'There are no folders yet.';

  @override
  String get noSeries => 'No series';

  @override
  String get noSeriesText =>
      'Assign books to a series when editing them, then they appear here.';

  @override
  String get noSeriesTitle => 'No series yet';

  @override
  String get noServersText =>
      'Add a server or one of the other sources to start.';

  @override
  String get noTasks => 'Nothing to do at the moment.';

  @override
  String get none => 'None';

  @override
  String get notFoundText => 'It may have been deleted in the meantime.';

  @override
  String get notFoundTitle => 'This page does not exist';

  @override
  String get notGiven => 'Not given';

  @override
  String get nothingFound => 'Nothing found';

  @override
  String nothingFoundText(String query) {
    return 'There is no book for “$query”. Try a part of the title or the last name.';
  }

  @override
  String get numberInvalid => 'Please enter a number, for example 2 or 2.5.';

  @override
  String get off => 'Off';

  @override
  String get openingBook => 'The book is being opened';

  @override
  String optional(String field) {
    return '$field (optional)';
  }

  @override
  String pageOf(int page, int count) {
    return 'Page $page of $count';
  }

  @override
  String get paper => 'Paper';

  @override
  String get readingMode => 'Reading';

  @override
  String get turnPages => 'Turn pages';

  @override
  String get scrollText => 'Scroll';

  @override
  String get paperCream => 'Cream';

  @override
  String get paperDark => 'Dark';

  @override
  String get paperWhite => 'White';

  @override
  String passwordMailSent(String email) {
    return 'If there is an account for $email, an e-mail with a new password is on its way. Also look into the spam folder.';
  }

  @override
  String get passwordRules =>
      'At least 8 characters with upper and lower case letters, a digit and a symbol.';

  @override
  String get pdfKeep => 'Keep as PDF';

  @override
  String get pdfKeepHint => 'The file is not converted.';

  @override
  String get pdfManga => 'Manga or comic';

  @override
  String get pdfMangaHint => 'Every page is a picture.';

  @override
  String get pdfNovel => 'Novel';

  @override
  String get pdfNovelHint => 'The text is taken out of the pages.';

  @override
  String get pdfQuestion => 'What kind of PDF is this?';

  @override
  String percentRead(int percent) {
    return '$percent % read';
  }

  @override
  String get pin => 'Pin';

  @override
  String get pinHint => 'Pin libraries on the page “Libraries”.';

  @override
  String get pinned => 'Pinned';

  @override
  String get pinnedHint =>
      'Pinned libraries are in the menu and, with their new books, on the start page.';

  @override
  String get port => 'Port';

  @override
  String get portInvalid => 'Number from 1 to 65535';

  @override
  String get preparing => 'Being converted to EPUB';

  @override
  String get previousPage => 'Previous page';

  @override
  String get profile => 'Profile and password';

  @override
  String get providerOrder => 'Order of the providers';

  @override
  String get providerOrderHint =>
      'The first one is asked first. Drag the handle to move one.';

  @override
  String get publicAddress => 'Public address';

  @override
  String get publicAddressHint => 'Used in e-mails, for example.';

  @override
  String get publicAddressSetupHint =>
      'Your devices reach the server at this address.';

  @override
  String get publisher => 'Publisher';

  @override
  String get readerHint => 'Font and font size';

  @override
  String get recentlyAdded => 'Recently added';

  @override
  String get recentlyReleased => 'Recently released';

  @override
  String get reject => 'Reject';

  @override
  String get releaseDate => 'Released on';

  @override
  String get released => 'Released';

  @override
  String releasedIn(String library) {
    return 'Recently released in $library';
  }

  @override
  String get remove => 'Remove';

  @override
  String get removeClientText =>
      'This device is logged out. Your books and your progress stay on the server.';

  @override
  String removeClientTitle(String name) {
    return 'Remove “$name”?';
  }

  @override
  String get removeFromDevice => 'Remove from this device';

  @override
  String get removeLibrary => 'Remove library';

  @override
  String get removeLibraryText =>
      'The books disappear from Kuebiko, including the progress of all users. The files on the server are kept.';

  @override
  String removeLibraryTitle(String name) {
    return 'Remove “$name”?';
  }

  @override
  String get removeLocalClientText =>
      'All its books are deleted from this device. There is no other copy.';

  @override
  String get removeLocalLibraryText =>
      'Its books are deleted from this device. There is no other copy.';

  @override
  String removeNamed(String name) {
    return 'Remove $name';
  }

  @override
  String removedFromDevice(String name) {
    return '“$name” is not on this device anymore.';
  }

  @override
  String get renewMetadata => 'Renew metadata';

  @override
  String renewMetadataStarted(String name) {
    return 'The metadata of “$name” is being renewed.';
  }

  @override
  String renewMetadataText(String library) {
    return 'The server reads the metadata of all books in “$library” again. Fields with a closed lock stay, all others may change.';
  }

  @override
  String get renewMetadataTitle => 'Renew metadata?';

  @override
  String get repeatPassword => 'Repeat password';

  @override
  String get requestPassword => 'Request a new password';

  @override
  String get reviewMatches => 'Review uncertain matches';

  @override
  String get reviewMatchesHint =>
      'They wait under “Tasks” instead of being used.';

  @override
  String get saved => 'Saved.';

  @override
  String get seriesSources => 'More sources for series details';

  @override
  String get seriesSourcesHint =>
      'Rating, authors, characters, pictures and similar series. Asked from top to bottom: if a source has nothing, the next one is. Sources that are off are skipped.';

  @override
  String get scanAgain => 'Scan again';

  @override
  String get scanInterval => 'Look for new files in the libraries';

  @override
  String get scanNever => 'Never automatically';

  @override
  String scanStarted(String library) {
    return '“$library” is being scanned.';
  }

  @override
  String get searchFont => 'Search for a font';

  @override
  String get searchFontHint => 'From Google Fonts, for example Literata';

  @override
  String searchFor(String query) {
    return 'Search for “$query”';
  }

  @override
  String get searchHint => 'Search title or author';

  @override
  String get searchText => 'Enter a title or an author at the top.';

  @override
  String get searchTitle => 'What are you looking for?';

  @override
  String get sendMails => 'Send e-mails';

  @override
  String get sendMailsHint =>
      'Kuebiko needs an SMTP server for “Forgot password?”.';

  @override
  String get sender => 'Sender';

  @override
  String seriesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count series',
      one: '1 series',
    );
    return '$_temp0';
  }

  @override
  String seriesIn(String library) {
    return 'Series in $library';
  }

  @override
  String get seriesSingle => 'Series';

  @override
  String get server => 'Server';

  @override
  String get serverAddress => 'Address of the server';

  @override
  String get settingUp => 'Being set up …';

  @override
  String get setupAccount => 'Your account';

  @override
  String get setupAccountIntro => 'The first account may manage everything.';

  @override
  String get setupDone => 'Kuebiko is ready. Log in with your account.';

  @override
  String get setupKuebiko => 'Set up Kuebiko';

  @override
  String get setupNote =>
      'Kuebiko tests the connections first. If a test fails, nothing is saved.';

  @override
  String get setupOverview => 'Overview';

  @override
  String get setupOverviewIntro => 'Is everything right? Then we can start.';

  @override
  String get setupServerIntro =>
      'You can change everything on this page later in the settings.';

  @override
  String setupStep(int step, int count) {
    return 'Set up Kuebiko: step $step of $count';
  }

  @override
  String get setupToken => 'Setup token';

  @override
  String get setupTokenIntro => 'So that only you can set up the server.';

  @override
  String get setupTokenText =>
      'The server printed a token when it was started for the first time. You find it with one of these commands:';

  @override
  String get show => 'Show';

  @override
  String get smaller => 'Smaller';

  @override
  String get smtpServer => 'SMTP server';

  @override
  String get sortAdded => 'Added';

  @override
  String get sortAuthor => 'Author';

  @override
  String get sortName => 'Name';

  @override
  String get sortNumber => 'Volume number';

  @override
  String get sortReleased => 'Released';

  @override
  String sortedBy(String order) {
    return 'Sorted by $order';
  }

  @override
  String get tags => 'Tags';

  @override
  String get tasks => 'Tasks';

  @override
  String get thisDevice => 'This device';

  @override
  String get title => 'Title';

  @override
  String get toHome => 'To the home page';

  @override
  String get toReview => 'To review';

  @override
  String get toReviewHint => 'Kuebiko was not sure about these files.';

  @override
  String get tryAgain => 'Try again';

  @override
  String get type => 'Type';

  @override
  String get typeComic => 'Comic';

  @override
  String get typeLightNovel => 'Light novel';

  @override
  String get typeManga => 'Manga';

  @override
  String get typeOther => 'Other';

  @override
  String get unpin => 'Remove from the menu';

  @override
  String unpinNamed(String name) {
    return 'Unpin $name';
  }

  @override
  String get upNext => 'Up next';

  @override
  String get uploadFormats => 'EPUB, PDF or CBZ';

  @override
  String uploadLarge(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files are',
      one: 'One file is',
    );
    return '$_temp0 very large (up to $size). The browser holds a file in memory while uploading it, so the tab may freeze or crash. If the upload stays at 0 %, reload the page and upload smaller files.';
  }

  @override
  String uploadStarted(int count, String library) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files are',
      one: '1 file is',
    );
    return '$_temp0 being added to “$library”.';
  }

  @override
  String uploadTo(String library) {
    return 'Upload to “$library”';
  }

  @override
  String get urlInvalid => 'Please enter it with http:// or https://.';

  @override
  String get useMatch => 'Use match';

  @override
  String volumeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count volumes',
      one: '1 volume',
    );
    return '$_temp0';
  }

  @override
  String get volumeSingle => 'Volume';

  @override
  String get volumes => 'Volumes';

  @override
  String volumesOf(int have, int total) {
    return '$have of $total';
  }

  @override
  String get score => 'Score';

  @override
  String rankNumber(int rank) {
    return 'Rank $rank';
  }

  @override
  String get seriesStatus => 'Status';

  @override
  String get statusReleasing => 'releasing';

  @override
  String get statusFinished => 'finished';

  @override
  String get statusHiatus => 'on hiatus';

  @override
  String get statusCancelled => 'cancelled';

  @override
  String get statusUpcoming => 'announced';

  @override
  String get staffTitle => 'Writers and artists';

  @override
  String get charactersTitle => 'Characters';

  @override
  String get reviewsTitle => 'Reviews';

  @override
  String reviewBy(String author) {
    return 'by $author';
  }

  @override
  String reviewHelpful(int rating, int amount) {
    return '$rating of $amount found this helpful';
  }

  @override
  String get wholeReview => 'Whole review at AniList';

  @override
  String get moreReviews => 'More reviews';

  @override
  String get similarSeries => 'Similar series';

  @override
  String get notOnServer => 'Not on this server';

  @override
  String descriptionFrom(String source) {
    return 'Description from $source';
  }

  @override
  String dataFrom(String sources) {
    return 'Data from $sources';
  }

  @override
  String get sourceIds => 'Match sources';

  @override
  String get sourceIdsHint =>
      'Kuebiko keeps an id set here and loads the data again. An empty field removes the match.';

  @override
  String get sourceIdLocked => 'Set by hand';

  @override
  String get sourceIdAutomatic => 'Found automatically';

  @override
  String get idInvalid => 'A number only';

  @override
  String openAt(String host) {
    return 'Open at $host';
  }

  @override
  String get libraryAccess => 'Sees these libraries';

  @override
  String get libraryAccessHint =>
      'Admins see all and may upload everywhere. A new library is seen only by those it is released to here. \"Upload\" also allows replacing existing books.';

  @override
  String get pinForHome => 'Pin libraries to see their new books here.';

  @override
  String get mayUpload => 'Upload';

  @override
  String mayUploadTo(String library) {
    return 'May upload into $library';
  }

  @override
  String get endOfVolume => 'End of the volume';

  @override
  String get readOn => 'Read on';

  @override
  String get toSeries => 'To the series';

  @override
  String get toBook => 'To the book';

  @override
  String get backToLastPage => 'Back to the last page';

  @override
  String volumeMissing(String number) {
    return 'Volume $number is not there';
  }

  @override
  String get lastVolume => 'That was the last volume of this series.';

  @override
  String get letterBar => 'Letters to jump to';

  @override
  String get authors => 'Authors';

  @override
  String authorsOf(String library) {
    return 'Authors in $library';
  }

  @override
  String get unknownAuthor => 'Unknown';

  @override
  String get noAuthorsTitle => 'No authors yet';

  @override
  String get noAuthorsText =>
      'As soon as there are books with metadata, their authors are listed here.';

  @override
  String get fetchDetails => 'Fetch series data';

  @override
  String get fetchDetailsHint =>
      'Matches, details, pictures and suggestions from AniList, MangaBaka and aniSearch. Google Books and Open Library apply to all libraries.';

  @override
  String get adultContent => 'Adult content';

  @override
  String get adultContentHint =>
      'Also use matches and suggestions marked as 18+.';

  @override
  String get genresAndTags => 'Genres & tags';

  @override
  String get noTerms => 'None yet.';

  @override
  String get unassigned => 'Unassigned';

  @override
  String get chooseTerms =>
      'Choose genres or tags. With several, only titles that have all of them appear.';

  @override
  String titleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titles',
      one: '1 title',
    );
    return '$_temp0';
  }

  @override
  String get onThisServer => 'On this server';

  @override
  String get moreSeries => 'More series';

  @override
  String get noMoreSeries =>
      'AniList knows no more series of this author, or they are not loaded yet.';

  @override
  String deleteSeriesWithBooks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'The series and its $count volumes are deleted on the server for everyone, with files, covers and reading progress.',
      one:
          'The series and its volume are deleted on the server for everyone, with file, cover and reading progress.',
    );
    return '$_temp0';
  }

  @override
  String get youMightLike => 'You might also like';

  @override
  String get follow => 'Follow';

  @override
  String get following => 'Following';

  @override
  String get unfollow => 'Unfollow';

  @override
  String get followNewVolumes => 'New volumes on the server';

  @override
  String get followReleases => 'New releases in shops';

  @override
  String get followedSeries => 'Followed series';

  @override
  String get followedSeriesHint =>
      'You hear about these series. What exactly, you choose on the page of a series.';

  @override
  String get noFollowedSeries =>
      'You follow no series yet. Tap “Follow” on the page of a series or start reading a volume.';

  @override
  String get followOnRead => 'Follow on reading';

  @override
  String get followOnReadHint => 'Starting to read a volume follows its series';

  @override
  String get notifications => 'Notifications';

  @override
  String get noNotifications => 'No notifications';

  @override
  String newVolumeOf(String series, String title) {
    return '$series: new volume $title';
  }

  @override
  String newVolumesOf(String series, int count, String title) {
    return '$series: $count new volumes, latest $title';
  }

  @override
  String get markAllRead => 'Mark all as read';

  @override
  String get deleteAllNotifications => 'Delete all';

  @override
  String get deleteNotification => 'Delete';

  @override
  String get emailNotifications => 'Notifications by e-mail';

  @override
  String get emailNotificationsHint =>
      'New volumes summed up in one mail, with a link to unsubscribe';

  @override
  String get emailNotificationsNoMail =>
      'The server cannot send mail. An admin sets up the mail server.';

  @override
  String releaseOut(String series, int number) {
    return '$series: volume $number is out in shops';
  }

  @override
  String releaseAnnounced(String series, int number, String date) {
    return '$series: volume $number comes out $date';
  }

  @override
  String get releasesInShops => 'New in shops';

  @override
  String volumeNumber(int number) {
    return 'Volume $number';
  }

  @override
  String bookChapter(String number) {
    return 'Chapter $number';
  }

  @override
  String bookVolume(String number) {
    return 'Volume $number';
  }

  @override
  String releaseOutOn(String date) {
    return 'out $date';
  }

  @override
  String releaseComesOut(String date) {
    return 'comes out $date';
  }

  @override
  String get releaseAnnouncedShort => 'announced';

  @override
  String get releaseOnServer => 'already on the server';

  @override
  String get announcements => 'Announcements';

  @override
  String get announcementsHint =>
      'Also tell volumes that are announced but not out yet';

  @override
  String get reloadSeriesMetadata => 'Reload metadata';

  @override
  String seriesMetadataQueued(String series) {
    return '$series: data from AniList, MangaBaka and aniSearch is loaded again';
  }

  @override
  String get missingVolumes => 'Not on the server';

  @override
  String get bookwalkerAttribution =>
      'Data from BookWalker: M12 Media LLC, CC BY-NC-SA 4.0';

  @override
  String get twoFactor => 'Two-factor login';

  @override
  String get twoFactorHint => 'A code from an app in addition to the password';

  @override
  String get twoFactorOffHint =>
      'With an app like Google Authenticator, Aegis or 1Password a code that changes every 30 seconds comes with the password.';

  @override
  String get twoFactorOnHint =>
      'When you log in, Kuebiko asks for a code from your app after the password. Devices already logged in stay logged in.';

  @override
  String get twoFactorSetUp => 'Set up';

  @override
  String get twoFactorScan =>
      'Scan the QR code with your app or type the key in. Then enter the code the app shows.';

  @override
  String get twoFactorSecret => 'Key';

  @override
  String get twoFactorCode => 'Code';

  @override
  String get twoFactorConfirm => 'Confirm and switch on';

  @override
  String get twoFactorDisable => 'Switch off';

  @override
  String get twoFactorOff => 'Two-factor login is off';

  @override
  String get recoveryCodes => 'Recovery codes';

  @override
  String get recoveryCodesHint =>
      'Keep these codes safe. Each one replaces the code of the app once, should you lose it. They are shown only now.';

  @override
  String get recoveryCodesSaved => 'Saved';

  @override
  String recoveryCodesLeft(int count) {
    return '$count recovery codes left';
  }

  @override
  String get newRecoveryCodes => 'New recovery codes';

  @override
  String get confirmWithPassword => 'Confirm with your password';

  @override
  String get wrongPassword => 'Wrong password';

  @override
  String get copy => 'Copy';

  @override
  String get twoFactorAsk => 'Enter the code from your app or a recovery code.';

  @override
  String get twoFactorWrong =>
      'The code is wrong or was used already. Try the next code.';

  @override
  String get twoFactorLocked =>
      'Too many wrong codes. Try again in a quarter of an hour.';

  @override
  String get twoFactorReset => 'Reset two-factor';

  @override
  String twoFactorResetText(String name) {
    return '$name can then log in with the password only and set up the second factor again.';
  }

  @override
  String twoFactorResetDone(String name) {
    return 'Two-factor of $name reset';
  }

  @override
  String get passkeys => 'Passkeys and security keys';

  @override
  String get passkeysHint =>
      'A YubiKey, Windows Hello, Face ID or a passkey in the password manager signs you in without a password and replaces the code at the password login.';

  @override
  String get passkeyAdd => 'Add passkey';

  @override
  String get passkeyName => 'Name of the key';

  @override
  String get passkeyNameHint => 'For example “YubiKey” or “phone”.';

  @override
  String get passkeyAdded => 'Passkey added';

  @override
  String get passkeyRemove => 'Remove passkey';

  @override
  String passkeyRemoveText(String name) {
    return '“$name” cannot sign you in afterwards.';
  }

  @override
  String passkeyUsed(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Last used $dateString';
  }

  @override
  String get passkeysUnsupported =>
      'Passkeys work only in the web app for now, in a current browser.';

  @override
  String get authenticatorApp => 'Authenticator app';

  @override
  String get loginWithPasskey => 'Sign in with a passkey';

  @override
  String get usePasskey => 'Use a security key';

  @override
  String get passkeyUnknown =>
      'This passkey belongs to no account on this server.';

  @override
  String get anilistAccount => 'AniList account';

  @override
  String get anilistLinkHint =>
      'Link your account to show your reading progress at AniList.';

  @override
  String get anilistNotSetUp =>
      'Not set up yet: an administrator enters the application at AniList in the metadata settings.';

  @override
  String get anilistWaiting =>
      'Waiting for you to allow Kuebiko at AniList in the browser.';

  @override
  String anilistLinked(String name) {
    return 'Linked as $name.';
  }

  @override
  String anilistExpired(String name) {
    return 'The link to $name ran out. Link again.';
  }

  @override
  String get anilistLink => 'Link';

  @override
  String get anilistLinkAgain => 'Link again';

  @override
  String get anilistUnlink => 'Unlink';

  @override
  String oauthClientId(String provider) {
    return '$provider client ID';
  }

  @override
  String oauthClientSecret(String provider) {
    return '$provider client secret';
  }

  @override
  String get anilistRedirectUri => 'Redirect address';

  @override
  String get anilistApplicationHint =>
      'The application at AniList lets users link their account. Create it under Settings, Developer, and enter this redirect address there.';

  @override
  String get anilistSync => 'Send reading progress to AniList';

  @override
  String get anilistSyncHint =>
      'Finished volumes are set at AniList in the background. What AniList has more is never taken back.';

  @override
  String get anilistSyncOff => 'Nothing is sent to AniList.';

  @override
  String anilistSyncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count series wait to be sent.',
      one: '1 series waits to be sent.',
    );
    return '$_temp0';
  }

  @override
  String anilistSyncFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count series could not be sent. Linking again tries them once more.',
      one: '1 series could not be sent. Linking again tries it once more.',
    );
    return '$_temp0';
  }

  @override
  String get anisearchAccount => 'aniSearch account';

  @override
  String get anisearchLinkHint =>
      'Link your account so your reading progress can be matched with aniSearch.';

  @override
  String get anisearchNotSetUp =>
      'Not set up yet: an administrator enters the application at aniSearch in the metadata settings.';

  @override
  String get anisearchWaiting =>
      'Waiting for you to allow Kuebiko at aniSearch in the browser.';

  @override
  String anisearchLinked(String name) {
    return 'Linked as $name.';
  }

  @override
  String anisearchExpired(String name) {
    return 'The link to $name ran out. Link again.';
  }

  @override
  String get anisearchTooManyLinks =>
      'aniSearch allows three links in five minutes. Try again in a few minutes.';

  @override
  String get anisearchApplicationHint =>
      'The application at aniSearch lets users link their account. Create it in the Apps tab of your aniSearch account and enter this redirect address there (aniSearch knows only one).';

  @override
  String get anisearchSend => 'Send reading progress to aniSearch';

  @override
  String get anisearchSendHint =>
      'Finished volumes are set at aniSearch in the background. Rating, notes and visibility are never touched; new entries are private.';

  @override
  String get anisearchSendOff => 'Nothing is sent to aniSearch.';

  @override
  String get anisearchTake => 'Take over what aniSearch has read';

  @override
  String get anisearchTakeHint =>
      'Volumes you read at aniSearch are marked as read here, once an hour.';

  @override
  String get anisearchTakeOff =>
      'What you read at aniSearch is not taken over.';

  @override
  String anisearchTakeResult(String result) {
    return 'Last time: $result';
  }

  @override
  String anisearchSyncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count series wait to be sent.',
      one: '1 series waits to be sent.',
    );
    return '$_temp0';
  }

  @override
  String anisearchSyncFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count series could not be sent. Linking again tries them once more.',
      one: '1 series could not be sent. Linking again tries it once more.',
    );
    return '$_temp0';
  }

  @override
  String get mangabakaAccount => 'MangaBaka account';

  @override
  String get mangabakaLinkHint =>
      'Link your account so your reading progress can be matched with MangaBaka.';

  @override
  String get mangabakaNotSetUp =>
      'Not set up yet: an administrator enters the application at MangaBaka in the metadata settings.';

  @override
  String get mangabakaWaiting =>
      'Waiting for you to allow Kuebiko at MangaBaka in the browser.';

  @override
  String mangabakaLinked(String name) {
    return 'Linked as $name.';
  }

  @override
  String get mangabakaLinkedToken =>
      'Linked with a personal token. Link again so Kuebiko renews the sign-in itself.';

  @override
  String get mangabakaExpiresSoon =>
      'The personal token runs out within a month. Link again, then Kuebiko renews the sign-in itself.';

  @override
  String get mangabakaExpired =>
      'The link ran out or MangaBaka refused it. Link again.';

  @override
  String get mangabakaTooManyLinks =>
      'Too many links in a short time. Try again in a few minutes.';

  @override
  String get mangabakaApplicationHint =>
      'The application at MangaBaka lets users link their account. Create it as a “Web” application and enter exactly this redirect URL there.';

  @override
  String get mangabakaSend => 'Send reading progress to MangaBaka';

  @override
  String get mangabakaSendHint =>
      'Finished volumes are set at MangaBaka in the background. Rating, note and privacy are never touched; new entries are private. Needs the MangaBaka id of the series.';

  @override
  String get mangabakaSendOff => 'Nothing is sent to MangaBaka.';

  @override
  String get mangabakaTake => 'Take over what MangaBaka has read';

  @override
  String get mangabakaTakeHint =>
      'Volumes you read at MangaBaka are marked as read here, once an hour.';

  @override
  String get mangabakaTakeOff =>
      'What you read at MangaBaka is not taken over.';

  @override
  String mangabakaTakeResult(String result) {
    return 'Last time: $result';
  }

  @override
  String mangabakaSyncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count series wait to be sent.',
      one: '1 series waits to be sent.',
    );
    return '$_temp0';
  }

  @override
  String mangabakaSyncFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count series could not be sent. Linking again tries them once more.',
      one: '1 series could not be sent. Linking again tries it once more.',
    );
    return '$_temp0';
  }

  @override
  String get redirectUrl => 'Redirect URL';

  @override
  String get redirectUrlCopied => 'Redirect URL copied';

  @override
  String get markRead => 'Mark as read';

  @override
  String get markUnread => 'Mark as unread';

  @override
  String volumeRange(String from, String to) {
    return 'Volumes $from–$to';
  }

  @override
  String newVolumes(int count) {
    return '$count new volumes';
  }
}
