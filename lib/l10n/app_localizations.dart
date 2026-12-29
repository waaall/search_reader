import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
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

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// No description provided for @unreadableFile.
  ///
  /// In en, this message translates to:
  /// **'Cannot access file: {name}'**
  String unreadableFile(String name);

  /// No description provided for @batchImportProgress.
  ///
  /// In en, this message translates to:
  /// **'Importing · processed {done}/{total}'**
  String batchImportProgress(int done, int total);

  /// No description provided for @batchDeleteProgress.
  ///
  /// In en, this message translates to:
  /// **'Deleting · processed {done}/{total}'**
  String batchDeleteProgress(int done, int total);

  /// No description provided for @batchImportResult.
  ///
  /// In en, this message translates to:
  /// **'Imported: {ok} · Skipped: {skipped} · Failed: {failed}'**
  String batchImportResult(int ok, int skipped, int failed);

  /// No description provided for @batchDeleteResult.
  ///
  /// In en, this message translates to:
  /// **'Deleted: {ok} · Failed: {failed}'**
  String batchDeleteResult(int ok, int failed);

  /// No description provided for @batchRefreshing.
  ///
  /// In en, this message translates to:
  /// **'Refreshing library…'**
  String get batchRefreshing;

  /// No description provided for @batchRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not refresh the library.'**
  String get batchRefreshFailed;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Search Reader'**
  String get appTitle;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get commonClear;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonRetrying.
  ///
  /// In en, this message translates to:
  /// **'Retrying…'**
  String get commonRetrying;

  /// No description provided for @commonSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get commonSettings;

  /// No description provided for @commonSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get commonSearch;

  /// No description provided for @commonDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get commonDetails;

  /// No description provided for @loadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load: {error}'**
  String loadFailed(Object error);

  /// No description provided for @appStartupFailed.
  ///
  /// In en, this message translates to:
  /// **'App failed to start'**
  String get appStartupFailed;

  /// No description provided for @databaseInitializationFailed.
  ///
  /// In en, this message translates to:
  /// **'Database initialization failed, so the app cannot be opened right now.'**
  String get databaseInitializationFailed;

  /// No description provided for @recoveryInProgress.
  ///
  /// In en, this message translates to:
  /// **'Recovering app data; search may be incomplete for now.'**
  String get recoveryInProgress;

  /// No description provided for @recoverySearchIndexProgress.
  ///
  /// In en, this message translates to:
  /// **'Rebuilding search index: {completed}/{total}'**
  String recoverySearchIndexProgress(int completed, int total);

  /// No description provided for @recoverySearchIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Indexing failed for {count} chapters; search results may be incomplete.'**
  String recoverySearchIncomplete(int count);

  /// No description provided for @recoverySearchMayBeIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Some search indexes are still incomplete; search results may be incomplete.'**
  String get recoverySearchMayBeIncomplete;

  /// No description provided for @recoveryIncomplete.
  ///
  /// In en, this message translates to:
  /// **'App data recovery did not finish cleanly; some features may be incomplete.'**
  String get recoveryIncomplete;

  /// No description provided for @recoveryFailed.
  ///
  /// In en, this message translates to:
  /// **'App data recovery failed; search results may be incomplete.'**
  String get recoveryFailed;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @defaultCoverStyle.
  ///
  /// In en, this message translates to:
  /// **'Default cover style'**
  String get defaultCoverStyle;

  /// No description provided for @changeCover.
  ///
  /// In en, this message translates to:
  /// **'Change cover'**
  String get changeCover;

  /// No description provided for @coverLandscape.
  ///
  /// In en, this message translates to:
  /// **'Landscape'**
  String get coverLandscape;

  /// No description provided for @coverModern.
  ///
  /// In en, this message translates to:
  /// **'Minimal'**
  String get coverModern;

  /// No description provided for @coverHardback.
  ///
  /// In en, this message translates to:
  /// **'Hardcover'**
  String get coverHardback;

  /// No description provided for @useLibraryCover.
  ///
  /// In en, this message translates to:
  /// **'Use library default'**
  String get useLibraryCover;

  /// No description provided for @coverSampleTitle.
  ///
  /// In en, this message translates to:
  /// **'Hills'**
  String get coverSampleTitle;

  /// No description provided for @paperTurn.
  ///
  /// In en, this message translates to:
  /// **'Paper page turn'**
  String get paperTurn;

  /// No description provided for @settingSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save this setting. Please try again.'**
  String get settingSaveFailed;

  /// No description provided for @systemSettingsSection.
  ///
  /// In en, this message translates to:
  /// **'System settings'**
  String get systemSettingsSection;

  /// No description provided for @displayLanguage.
  ///
  /// In en, this message translates to:
  /// **'Display language'**
  String get displayLanguage;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow system'**
  String get languageSystem;

  /// No description provided for @languageSimplifiedChinese.
  ///
  /// In en, this message translates to:
  /// **'Simplified Chinese'**
  String get languageSimplifiedChinese;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @readingSettingsSection.
  ///
  /// In en, this message translates to:
  /// **'Reading settings'**
  String get readingSettingsSection;

  /// No description provided for @fontSizeSection.
  ///
  /// In en, this message translates to:
  /// **'Font size'**
  String get fontSizeSection;

  /// No description provided for @fontSizeSmall.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get fontSizeSmall;

  /// No description provided for @fontSizeMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get fontSizeMedium;

  /// No description provided for @fontSizeLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get fontSizeLarge;

  /// No description provided for @fontSizeExtraLarge.
  ///
  /// In en, this message translates to:
  /// **'Extra large'**
  String get fontSizeExtraLarge;

  /// No description provided for @lineHeightSection.
  ///
  /// In en, this message translates to:
  /// **'Line spacing'**
  String get lineHeightSection;

  /// No description provided for @lineHeightCompact.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get lineHeightCompact;

  /// No description provided for @lineHeightNormal.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get lineHeightNormal;

  /// No description provided for @lineHeightRelaxed.
  ///
  /// In en, this message translates to:
  /// **'Relaxed'**
  String get lineHeightRelaxed;

  /// No description provided for @readerThemeSection.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get readerThemeSection;

  /// No description provided for @readerThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get readerThemeLight;

  /// No description provided for @readerThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get readerThemeDark;

  /// No description provided for @readerThemeSepia.
  ///
  /// In en, this message translates to:
  /// **'Sepia'**
  String get readerThemeSepia;

  /// No description provided for @readingModeSection.
  ///
  /// In en, this message translates to:
  /// **'Reading mode'**
  String get readingModeSection;

  /// No description provided for @readingModePaginated.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get readingModePaginated;

  /// No description provided for @readingModeScroll.
  ///
  /// In en, this message translates to:
  /// **'Scroll'**
  String get readingModeScroll;

  /// No description provided for @settingsPreviewText.
  ///
  /// In en, this message translates to:
  /// **'Moonlight lay like a thin frost over the eaves. She closed the book and listened to the wind moving through the bamboo, a sound that carried her back to Jiangnan years ago.'**
  String get settingsPreviewText;

  /// No description provided for @libraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get libraryTitle;

  /// No description provided for @continueReading.
  ///
  /// In en, this message translates to:
  /// **'Continue reading'**
  String get continueReading;

  /// No description provided for @otherBooks.
  ///
  /// In en, this message translates to:
  /// **'Other books'**
  String get otherBooks;

  /// No description provided for @allBooks.
  ///
  /// In en, this message translates to:
  /// **'All books'**
  String get allBooks;

  /// No description provided for @selectBooks.
  ///
  /// In en, this message translates to:
  /// **'Select books'**
  String get selectBooks;

  /// No description provided for @emptyLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Start your library'**
  String get emptyLibraryTitle;

  /// No description provided for @loadLibraryFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load library: {error}'**
  String loadLibraryFailed(Object error);

  /// No description provided for @importBooks.
  ///
  /// In en, this message translates to:
  /// **'Import books'**
  String get importBooks;

  /// No description provided for @importFirstBook.
  ///
  /// In en, this message translates to:
  /// **'Import your first book'**
  String get importFirstBook;

  /// No description provided for @exitSelection.
  ///
  /// In en, this message translates to:
  /// **'Exit selection'**
  String get exitSelection;

  /// No description provided for @selectedBooks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No books selected} =1{1 book selected} other{{count} books selected}}'**
  String selectedBooks(int count);

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// No description provided for @batchDelete.
  ///
  /// In en, this message translates to:
  /// **'Batch delete'**
  String get batchDelete;

  /// No description provided for @confirmBatchDelete.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete the selected book and its reading progress?} other{Delete the selected {count} books and their reading progress?}}'**
  String confirmBatchDelete(int count);

  /// No description provided for @emptyLibraryHint.
  ///
  /// In en, this message translates to:
  /// **'Import local TXT or EPUB files to read offline.'**
  String get emptyLibraryHint;

  /// No description provided for @unread.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get unread;

  /// No description provided for @lastReadAt.
  ///
  /// In en, this message translates to:
  /// **'Last read {time}'**
  String lastReadAt(String time);

  /// No description provided for @deleteBook.
  ///
  /// In en, this message translates to:
  /// **'Delete book'**
  String get deleteBook;

  /// No description provided for @confirmDeleteBook.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{title}\" and its reading progress?'**
  String confirmDeleteBook(String title);

  /// No description provided for @fileTooLarge.
  ///
  /// In en, this message translates to:
  /// **'{fileName} exceeds the size limit.'**
  String fileTooLarge(String fileName);

  /// No description provided for @unsupportedFileFormats.
  ///
  /// In en, this message translates to:
  /// **'Unsupported file format. Only txt and epub are supported:\n{files}'**
  String unsupportedFileFormats(String files);

  /// No description provided for @partialDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Some books could not be deleted:\n{details}'**
  String partialDeleteFailed(String details);

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'Import failed: {details}'**
  String importFailed(String details);

  /// No description provided for @importUnsupportedFormat.
  ///
  /// In en, this message translates to:
  /// **'Unsupported file format: {extension}'**
  String importUnsupportedFormat(String extension);

  /// No description provided for @importCannotDecode.
  ///
  /// In en, this message translates to:
  /// **'Unable to detect the text encoding.'**
  String get importCannotDecode;

  /// No description provided for @importUnexpectedFailure.
  ///
  /// In en, this message translates to:
  /// **'Import failed unexpectedly.'**
  String get importUnexpectedFailure;

  /// No description provided for @importDetailPrefix.
  ///
  /// In en, this message translates to:
  /// **'Details: {details}'**
  String importDetailPrefix(String details);

  /// No description provided for @importPhaseCopying.
  ///
  /// In en, this message translates to:
  /// **'Copying file'**
  String get importPhaseCopying;

  /// No description provided for @importPhaseParsing.
  ///
  /// In en, this message translates to:
  /// **'Parsing chapters'**
  String get importPhaseParsing;

  /// No description provided for @importPhaseIndexing.
  ///
  /// In en, this message translates to:
  /// **'Building index'**
  String get importPhaseIndexing;

  /// No description provided for @importPhaseDone.
  ///
  /// In en, this message translates to:
  /// **'Import complete'**
  String get importPhaseDone;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search all book content'**
  String get searchHint;

  /// No description provided for @searchFailed.
  ///
  /// In en, this message translates to:
  /// **'Search failed: {error}'**
  String searchFailed(Object error);

  /// No description provided for @searchPartiallyUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not read {count} chapters. Results may be incomplete.'**
  String searchPartiallyUnavailable(int count);

  /// No description provided for @searchBookMatchesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not load all matching books. Book filters and chapter counts may be incomplete.'**
  String get searchBookMatchesUnavailable;

  /// No description provided for @searchEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Enter at least 2 characters to search across your books.'**
  String get searchEmptyHint;

  /// No description provided for @searchMinimumLength.
  ///
  /// In en, this message translates to:
  /// **'Enter at least 2 characters to search.'**
  String get searchMinimumLength;

  /// No description provided for @searchResultCount.
  ///
  /// In en, this message translates to:
  /// **'{count} results'**
  String searchResultCount(int count);

  /// No description provided for @searchFilteredResultCount.
  ///
  /// In en, this message translates to:
  /// **'{visible} in this book · {total} loaded'**
  String searchFilteredResultCount(int visible, int total);

  /// No description provided for @searchResultLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Showing the first {limit}'**
  String searchResultLimitReached(int limit);

  /// No description provided for @searchAllBooks.
  ///
  /// In en, this message translates to:
  /// **'All books'**
  String get searchAllBooks;

  /// No description provided for @searchBookChapterCount.
  ///
  /// In en, this message translates to:
  /// **'{title} · {count, plural, one{1 matching chapter} other{{count} matching chapters}}'**
  String searchBookChapterCount(String title, int count);

  /// No description provided for @noSearchResults.
  ///
  /// In en, this message translates to:
  /// **'No matching results'**
  String get noSearchResults;

  /// No description provided for @bookmarksTitle.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get bookmarksTitle;

  /// No description provided for @loadBookmarksFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load bookmarks: {error}'**
  String loadBookmarksFailed(Object error);

  /// No description provided for @deleteBookmark.
  ///
  /// In en, this message translates to:
  /// **'Delete bookmark'**
  String get deleteBookmark;

  /// No description provided for @confirmDeleteBookmark.
  ///
  /// In en, this message translates to:
  /// **'Delete this bookmark?'**
  String get confirmDeleteBookmark;

  /// No description provided for @emptyBookmarksHint.
  ///
  /// In en, this message translates to:
  /// **'No bookmarks yet\nTap the bottom Bookmark button while reading to add one.'**
  String get emptyBookmarksHint;

  /// No description provided for @bookmarkAdded.
  ///
  /// In en, this message translates to:
  /// **'Bookmark added'**
  String get bookmarkAdded;

  /// No description provided for @addBookmark.
  ///
  /// In en, this message translates to:
  /// **'Add bookmark'**
  String get addBookmark;

  /// No description provided for @bookmarkNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get bookmarkNoteHint;

  /// No description provided for @contentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Contents'**
  String get contentsTitle;

  /// No description provided for @currentChapterPosition.
  ///
  /// In en, this message translates to:
  /// **'Chapter {current} of {total}'**
  String currentChapterPosition(int current, int total);

  /// No description provided for @chapterSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search chapter titles'**
  String get chapterSearchHint;

  /// No description provided for @chapterSearchResultCount.
  ///
  /// In en, this message translates to:
  /// **'{count} matches'**
  String chapterSearchResultCount(int count);

  /// No description provided for @noChapterSearchResults.
  ///
  /// In en, this message translates to:
  /// **'No matching chapters'**
  String get noChapterSearchResults;

  /// No description provided for @chapterCount.
  ///
  /// In en, this message translates to:
  /// **'{count} chapters'**
  String chapterCount(int count);

  /// No description provided for @contentsAndBookmarks.
  ///
  /// In en, this message translates to:
  /// **'Contents & bookmarks'**
  String get contentsAndBookmarks;

  /// No description provided for @unknownChapter.
  ///
  /// In en, this message translates to:
  /// **'Unknown chapter'**
  String get unknownChapter;

  /// No description provided for @openBookFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to open: {error}'**
  String openBookFailed(Object error);

  /// No description provided for @settingsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load settings: {error}'**
  String settingsLoadFailed(Object error);

  /// No description provided for @previousChapter.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previousChapter;

  /// No description provided for @nextChapter.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextChapter;

  /// No description provided for @searchMatchPosition.
  ///
  /// In en, this message translates to:
  /// **'{current}/{total}'**
  String searchMatchPosition(int current, int total);

  /// No description provided for @previousSearchMatch.
  ///
  /// In en, this message translates to:
  /// **'Previous search result'**
  String get previousSearchMatch;

  /// No description provided for @nextSearchMatch.
  ///
  /// In en, this message translates to:
  /// **'Next search result'**
  String get nextSearchMatch;

  /// No description provided for @closeSearchNavigation.
  ///
  /// In en, this message translates to:
  /// **'Close search navigation'**
  String get closeSearchNavigation;

  /// No description provided for @continueToNextChapter.
  ///
  /// In en, this message translates to:
  /// **'Keep scrolling for the next chapter'**
  String get continueToNextChapter;

  /// No description provided for @endOfBook.
  ///
  /// In en, this message translates to:
  /// **'End of book'**
  String get endOfBook;

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get justNow;

  /// No description provided for @minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{1 minute ago} other{{minutes} minutes ago}}'**
  String minutesAgo(int minutes);

  /// No description provided for @hoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{1 hour ago} other{{hours} hours ago}}'**
  String hoursAgo(int hours);

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day ago} other{{days} days ago}}'**
  String daysAgo(int days);

  /// No description provided for @characterCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 character} other{{count} characters}}'**
  String characterCount(int count);

  /// No description provided for @characterCountTenThousand.
  ///
  /// In en, this message translates to:
  /// **'{value}0K characters'**
  String characterCountTenThousand(String value);

  /// No description provided for @importDecodingWarning.
  ///
  /// In en, this message translates to:
  /// **'These books were imported successfully, but damaged source encoding sequences were replaced with �. Please check the affected text:\n{books}'**
  String importDecodingWarning(String books);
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
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
