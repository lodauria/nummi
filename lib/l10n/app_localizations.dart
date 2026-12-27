import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_it.dart';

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
    Locale('it'),
  ];

  /// App name.
  ///
  /// In en, this message translates to:
  /// **'Nummi'**
  String get appTitle;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @noData.
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get noData;

  /// Operation type, singular.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get expense;

  /// Operation type, singular.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get income;

  /// Plural / section title.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get expenses;

  /// Plural / section title.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get incomes;

  /// No description provided for @balance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balance;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @color.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get color;

  /// No description provided for @tag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get tag;

  /// No description provided for @template.
  ///
  /// In en, this message translates to:
  /// **'Template'**
  String get template;

  /// "All" for accounts (masculine plural in Italian).
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allMasculine;

  /// "All" for categories / operations (feminine plural in Italian).
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allFeminine;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// Tooltip of the arrow to the next period.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get following;

  /// No description provided for @chooseMonth.
  ///
  /// In en, this message translates to:
  /// **'Choose month'**
  String get chooseMonth;

  /// No description provided for @currentMonth.
  ///
  /// In en, this message translates to:
  /// **'Current month'**
  String get currentMonth;

  /// No description provided for @dateFrom.
  ///
  /// In en, this message translates to:
  /// **'From date'**
  String get dateFrom;

  /// No description provided for @dateTo.
  ///
  /// In en, this message translates to:
  /// **'To date'**
  String get dateTo;

  /// No description provided for @uncategorized.
  ///
  /// In en, this message translates to:
  /// **'Uncategorized'**
  String get uncategorized;

  /// No description provided for @untitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get untitled;

  /// No description provided for @operationsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 operation} other{{count} operations}}'**
  String operationsCount(int count);

  /// No description provided for @accountsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 account} other{{count} accounts}}'**
  String accountsCount(int count);

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'Phone language'**
  String get languageSystem;

  /// 12 short month names separated by |.
  ///
  /// In en, this message translates to:
  /// **'Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec'**
  String get monthsShort;

  /// 12 month names separated by |, as used inside a full date (see longDate).
  ///
  /// In en, this message translates to:
  /// **'January|February|March|April|May|June|July|August|September|October|November|December'**
  String get monthsInDate;

  /// 7 weekday names separated by |, Monday first.
  ///
  /// In en, this message translates to:
  /// **'Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday'**
  String get weekdays;

  /// Day header of the operation lists, e.g. "Thursday, November 13, 2026".
  ///
  /// In en, this message translates to:
  /// **'{weekday}, {month} {day}, {year}'**
  String longDate(String weekday, String day, String month, String year);

  /// No description provided for @frequencyDaily.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get frequencyDaily;

  /// No description provided for @frequencyWeekly.
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get frequencyWeekly;

  /// No description provided for @frequencyTwoWeeks.
  ///
  /// In en, this message translates to:
  /// **'Every two weeks'**
  String get frequencyTwoWeeks;

  /// No description provided for @frequencyThreeWeeks.
  ///
  /// In en, this message translates to:
  /// **'Every three weeks'**
  String get frequencyThreeWeeks;

  /// No description provided for @frequencyMonthly.
  ///
  /// In en, this message translates to:
  /// **'Once a month'**
  String get frequencyMonthly;

  /// No description provided for @frequencyTwoMonths.
  ///
  /// In en, this message translates to:
  /// **'Every two months'**
  String get frequencyTwoMonths;

  /// No description provided for @frequencyThreeMonths.
  ///
  /// In en, this message translates to:
  /// **'Every three months'**
  String get frequencyThreeMonths;

  /// No description provided for @frequencyFourMonths.
  ///
  /// In en, this message translates to:
  /// **'Every four months'**
  String get frequencyFourMonths;

  /// No description provided for @frequencySixMonths.
  ///
  /// In en, this message translates to:
  /// **'Every six months'**
  String get frequencySixMonths;

  /// No description provided for @frequencyYearly.
  ///
  /// In en, this message translates to:
  /// **'Every year'**
  String get frequencyYearly;

  /// No description provided for @frequencyTwoYears.
  ///
  /// In en, this message translates to:
  /// **'Every two years'**
  String get frequencyTwoYears;

  /// No description provided for @sortDateDesc.
  ///
  /// In en, this message translates to:
  /// **'Date (newest first)'**
  String get sortDateDesc;

  /// No description provided for @sortDateAsc.
  ///
  /// In en, this message translates to:
  /// **'Date (oldest first)'**
  String get sortDateAsc;

  /// No description provided for @sortAmountDesc.
  ///
  /// In en, this message translates to:
  /// **'Amount (high to low)'**
  String get sortAmountDesc;

  /// No description provided for @sortAmountAsc.
  ///
  /// In en, this message translates to:
  /// **'Amount (low to high)'**
  String get sortAmountAsc;

  /// No description provided for @sortTitleAz.
  ///
  /// In en, this message translates to:
  /// **'Title A→Z'**
  String get sortTitleAz;

  /// No description provided for @sortTitleZa.
  ///
  /// In en, this message translates to:
  /// **'Title Z→A'**
  String get sortTitleZa;

  /// No description provided for @sortCategoryAz.
  ///
  /// In en, this message translates to:
  /// **'Category A→Z'**
  String get sortCategoryAz;

  /// No description provided for @sortCategoryZa.
  ///
  /// In en, this message translates to:
  /// **'Category Z→A'**
  String get sortCategoryZa;

  /// Name of the account created at first run.
  ///
  /// In en, this message translates to:
  /// **'Personal account'**
  String get defaultAccountName;

  /// Built-in category of transfers between accounts.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get specialTransfer;

  /// Built-in category.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get specialOpeningBalance;

  /// Built-in category, and title of the operation added by "Adjust balance".
  ///
  /// In en, this message translates to:
  /// **'Balance adjustment'**
  String get specialAdjustment;

  /// Title of a transfer without its own title.
  ///
  /// In en, this message translates to:
  /// **'From: {from} to: {to}'**
  String transferTitle(String from, String to);

  /// Default category 1, created at first run.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get defaultCategory1;

  /// Subcategories of default category 1, separated by |. Keep the same order in every language.
  ///
  /// In en, this message translates to:
  /// **'Groceries|Restaurants|Bars and cafés|Takeaway'**
  String get defaultCategory1Subs;

  /// Default category 2, created at first run.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get defaultCategory2;

  /// Subcategories of default category 2, separated by |. Keep the same order in every language.
  ///
  /// In en, this message translates to:
  /// **'Rent|Mortgage|Condo fees|Electricity|Gas|Water|Internet and landline|Property taxes|Furniture|Maintenance'**
  String get defaultCategory2Subs;

  /// Default category 3, created at first run.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get defaultCategory3;

  /// Subcategories of default category 3, separated by |. Keep the same order in every language.
  ///
  /// In en, this message translates to:
  /// **'Fuel|Public transport|Taxi|Parking and tolls|Insurance|Road tax and inspection|Maintenance'**
  String get defaultCategory3Subs;

  /// Default category 4, created at first run.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get defaultCategory4;

  /// Subcategories of default category 4, separated by |. Keep the same order in every language.
  ///
  /// In en, this message translates to:
  /// **'Doctor visits|Tests and exams|Medicines'**
  String get defaultCategory4Subs;

  /// Default category 5, created at first run.
  ///
  /// In en, this message translates to:
  /// **'Personal care'**
  String get defaultCategory5;

  /// Subcategories of default category 5, separated by |. Keep the same order in every language.
  ///
  /// In en, this message translates to:
  /// **'Hairdresser|Beautician|Cosmetics|Perfumes|Toiletries'**
  String get defaultCategory5Subs;

  /// Default category 6, created at first run.
  ///
  /// In en, this message translates to:
  /// **'Sport'**
  String get defaultCategory6;

  /// Subcategories of default category 6, separated by |. Keep the same order in every language.
  ///
  /// In en, this message translates to:
  /// **'Gym|Classes|Equipment|Sportswear|Races and events'**
  String get defaultCategory6Subs;

  /// Default category 7, created at first run.
  ///
  /// In en, this message translates to:
  /// **'Clothing'**
  String get defaultCategory7;

  /// Subcategories of default category 7, separated by |. Keep the same order in every language.
  ///
  /// In en, this message translates to:
  /// **'Clothes|Shoes|Bags and accessories'**
  String get defaultCategory7Subs;

  /// Default category 8, created at first run.
  ///
  /// In en, this message translates to:
  /// **'Technology'**
  String get defaultCategory8;

  /// Subcategories of default category 8, separated by |. Keep the same order in every language.
  ///
  /// In en, this message translates to:
  /// **'Mobile plan|Devices and accessories|Apps and cloud'**
  String get defaultCategory8Subs;

  /// Default category 9, created at first run.
  ///
  /// In en, this message translates to:
  /// **'Leisure'**
  String get defaultCategory9;

  /// Subcategories of default category 9, separated by |. Keep the same order in every language.
  ///
  /// In en, this message translates to:
  /// **'Cinema and concerts|Subscriptions|Books|Games'**
  String get defaultCategory9Subs;

  /// Default category 10, created at first run.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get defaultCategory10;

  /// Subcategories of default category 10, separated by |. Keep the same order in every language.
  ///
  /// In en, this message translates to:
  /// **'Transportation|Accommodation|Activities'**
  String get defaultCategory10Subs;

  /// Default category 11, created at first run.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get defaultCategory11;

  /// Subcategories of default category 11, separated by |. Keep the same order in every language.
  ///
  /// In en, this message translates to:
  /// **'University fees|Courses|Textbooks|Exams and certifications'**
  String get defaultCategory11Subs;

  /// Default category 12, created at first run.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get defaultCategory12;

  /// Subcategories of default category 12, separated by |. Keep the same order in every language.
  ///
  /// In en, this message translates to:
  /// **'Children|School|Pets'**
  String get defaultCategory12Subs;

  /// Default category 13, created at first run.
  ///
  /// In en, this message translates to:
  /// **'Gifts'**
  String get defaultCategory13;

  /// Subcategories of default category 13, separated by |. Keep the same order in every language.
  ///
  /// In en, this message translates to:
  /// **'Friends|Relatives|Donations'**
  String get defaultCategory13Subs;

  /// Default category 14, created at first run.
  ///
  /// In en, this message translates to:
  /// **'Banking and investments'**
  String get defaultCategory14;

  /// Subcategories of default category 14, separated by |. Keep the same order in every language.
  ///
  /// In en, this message translates to:
  /// **'Bank fees|Investment costs|Interest|Dividends and returns'**
  String get defaultCategory14Subs;

  /// Default category 15, created at first run.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get defaultCategory15;

  /// Subcategories of default category 15, separated by |. Keep the same order in every language.
  ///
  /// In en, this message translates to:
  /// **'Salary|Bonus|Reimbursements'**
  String get defaultCategory15Subs;

  /// No description provided for @demoCreditCard.
  ///
  /// In en, this message translates to:
  /// **'Credit card'**
  String get demoCreditCard;

  /// No description provided for @demoSavings.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get demoSavings;

  /// No description provided for @demoWeeklyShopping.
  ///
  /// In en, this message translates to:
  /// **'Weekly shopping'**
  String get demoWeeklyShopping;

  /// No description provided for @demoFuel.
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get demoFuel;

  /// No description provided for @demoCinema.
  ///
  /// In en, this message translates to:
  /// **'Cinema'**
  String get demoCinema;

  /// No description provided for @demoPowerBill.
  ///
  /// In en, this message translates to:
  /// **'Electricity bill'**
  String get demoPowerBill;

  /// No description provided for @demoPizzeria.
  ///
  /// In en, this message translates to:
  /// **'Pizzeria'**
  String get demoPizzeria;

  /// No description provided for @demoRunningShoes.
  ///
  /// In en, this message translates to:
  /// **'Running shoes'**
  String get demoRunningShoes;

  /// No description provided for @demoPharmacy.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy'**
  String get demoPharmacy;

  /// No description provided for @demoCleaning.
  ///
  /// In en, this message translates to:
  /// **'Cleaning products'**
  String get demoCleaning;

  /// No description provided for @demoSupermarket.
  ///
  /// In en, this message translates to:
  /// **'Supermarket'**
  String get demoSupermarket;

  /// No description provided for @demoFiber.
  ///
  /// In en, this message translates to:
  /// **'Fiber internet'**
  String get demoFiber;

  /// No description provided for @demoSalary.
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get demoSalary;

  /// No description provided for @demoRent.
  ///
  /// In en, this message translates to:
  /// **'Rent'**
  String get demoRent;

  /// No description provided for @demoSetAside.
  ///
  /// In en, this message translates to:
  /// **'Set aside'**
  String get demoSetAside;

  /// No description provided for @demoStreaming.
  ///
  /// In en, this message translates to:
  /// **'Streaming'**
  String get demoStreaming;

  /// No description provided for @demoCoffee.
  ///
  /// In en, this message translates to:
  /// **'Coffee'**
  String get demoCoffee;

  /// Sample tag (one word, lower case).
  ///
  /// In en, this message translates to:
  /// **'car'**
  String get demoTagCar;

  /// Sample tag (one word, lower case).
  ///
  /// In en, this message translates to:
  /// **'leisure'**
  String get demoTagLeisure;

  /// Sample tag (one word, lower case).
  ///
  /// In en, this message translates to:
  /// **'bills'**
  String get demoTagBills;

  /// No description provided for @tooManyAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again in {seconds} s.'**
  String tooManyAttempts(String seconds);

  /// No description provided for @wrongPinAttemptsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Wrong PIN (1 attempt left before the wait).} other{Wrong PIN ({count} attempts left before the wait).}}'**
  String wrongPinAttemptsLeft(int count);

  /// No description provided for @wrongPin.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN.'**
  String get wrongPin;

  /// No description provided for @fingerprintNotRecognized.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint not recognized or cancelled.'**
  String get fingerprintNotRecognized;

  /// No description provided for @fingerprintUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint not available ({error}). Use the PIN.'**
  String fingerprintUnavailable(String error);

  /// Title of the fingerprint prompt at unlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock Nummi'**
  String get unlockNummi;

  /// Fingerprint prompt.
  ///
  /// In en, this message translates to:
  /// **'Touch the fingerprint sensor'**
  String get fingerprintTouchSensor;

  /// Fingerprint prompt button.
  ///
  /// In en, this message translates to:
  /// **'Use PIN'**
  String get fingerprintUsePin;

  /// Fingerprint prompt.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint not recognized, try again'**
  String get fingerprintRetry;

  /// No description provided for @dataKeyMismatch.
  ///
  /// In en, this message translates to:
  /// **'The data file doesn\'t match this phone\'s key.'**
  String get dataKeyMismatch;

  /// No description provided for @invalidDataFile.
  ///
  /// In en, this message translates to:
  /// **'Invalid data file: {error}'**
  String invalidDataFile(String error);

  /// No description provided for @recurringBooked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 recurring operation booked} other{{count} recurring operations booked}}'**
  String recurringBooked(int count);

  /// No description provided for @lockedForInactivity.
  ///
  /// In en, this message translates to:
  /// **'Locked after inactivity'**
  String get lockedForInactivity;

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'Saving failed: {error}'**
  String saveFailed(String error);

  /// No description provided for @notAvailableInDemo.
  ///
  /// In en, this message translates to:
  /// **'Not available in demo mode.'**
  String get notAvailableInDemo;

  /// No description provided for @currentPinWrong.
  ///
  /// In en, this message translates to:
  /// **'The current PIN is not correct.'**
  String get currentPinWrong;

  /// No description provided for @noFingerprintEnrolled.
  ///
  /// In en, this message translates to:
  /// **'No fingerprint enrolled on the phone: add one in the Android settings.'**
  String get noFingerprintEnrolled;

  /// No description provided for @confirmFingerprintToUse.
  ///
  /// In en, this message translates to:
  /// **'Confirm your fingerprint to use it in Nummi'**
  String get confirmFingerprintToUse;

  /// Detail of an invalid file.
  ///
  /// In en, this message translates to:
  /// **'file too short'**
  String get corruptTooShort;

  /// Detail of an invalid file.
  ///
  /// In en, this message translates to:
  /// **'unknown format'**
  String get corruptUnknownFormat;

  /// Detail of an invalid file.
  ///
  /// In en, this message translates to:
  /// **'not a Nummi backup'**
  String get corruptNotBackup;

  /// First line of exported CSV files: 9 column names separated by ";" (the category name is repeated on purpose: category, then main category).
  ///
  /// In en, this message translates to:
  /// **'Operation date;Type;Title;Amount;Note;Category name;Category name;Account name;Tags'**
  String get csvHeader;

  /// No description provided for @csvColumns.
  ///
  /// In en, this message translates to:
  /// **'date, type (0 = income, 1 = expense), title, amount, note, category, main category, account, tags'**
  String get csvColumns;

  /// No description provided for @tabOperations.
  ///
  /// In en, this message translates to:
  /// **'Operations'**
  String get tabOperations;

  /// No description provided for @tabOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get tabOverview;

  /// No description provided for @tabReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get tabReports;

  /// No description provided for @tags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tags;

  /// No description provided for @monthlyAverage.
  ///
  /// In en, this message translates to:
  /// **'Monthly average'**
  String get monthlyAverage;

  /// No description provided for @vsAverage.
  ///
  /// In en, this message translates to:
  /// **'Compared with the average'**
  String get vsAverage;

  /// No description provided for @vsLastYear.
  ///
  /// In en, this message translates to:
  /// **'Compared with last year'**
  String get vsLastYear;

  /// No description provided for @shareOfTotal.
  ///
  /// In en, this message translates to:
  /// **'Share of total'**
  String get shareOfTotal;

  /// No description provided for @subcategories.
  ///
  /// In en, this message translates to:
  /// **'Subcategories'**
  String get subcategories;

  /// No description provided for @withoutSubcategory.
  ///
  /// In en, this message translates to:
  /// **'{name} · no subcategory'**
  String withoutSubcategory(String name);

  /// No description provided for @byCategory.
  ///
  /// In en, this message translates to:
  /// **'By category'**
  String get byCategory;

  /// No description provided for @trendLast12.
  ///
  /// In en, this message translates to:
  /// **'Last 12 months'**
  String get trendLast12;

  /// No description provided for @trendByMonth.
  ///
  /// In en, this message translates to:
  /// **'Month by month'**
  String get trendByMonth;

  /// No description provided for @reportBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get reportBalance;

  /// No description provided for @balanceSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved {amount}'**
  String balanceSaved(String amount);

  /// No description provided for @balanceSavedShare.
  ///
  /// In en, this message translates to:
  /// **'Saved {amount} · {percent} of income'**
  String balanceSavedShare(String amount, String percent);

  /// No description provided for @balanceDeficit.
  ///
  /// In en, this message translates to:
  /// **'Deficit {amount}'**
  String balanceDeficit(String amount);

  /// No description provided for @balanceDeficitShare.
  ///
  /// In en, this message translates to:
  /// **'Deficit {amount} · {percent} over income'**
  String balanceDeficitShare(String amount, String percent);

  /// No description provided for @cashFlow.
  ///
  /// In en, this message translates to:
  /// **'Cash flow'**
  String get cashFlow;

  /// No description provided for @flowSavings.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get flowSavings;

  /// No description provided for @flowFromSavings.
  ///
  /// In en, this message translates to:
  /// **'From savings'**
  String get flowFromSavings;

  /// No description provided for @otherCategories.
  ///
  /// In en, this message translates to:
  /// **'Other categories'**
  String get otherCategories;

  /// No description provided for @allCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get allCategories;

  /// No description provided for @detailsOf.
  ///
  /// In en, this message translates to:
  /// **'{name} details'**
  String detailsOf(String name);

  /// No description provided for @legendOpensSubcategories.
  ///
  /// In en, this message translates to:
  /// **'opens subcategories'**
  String get legendOpensSubcategories;

  /// No description provided for @legendOpensDetails.
  ///
  /// In en, this message translates to:
  /// **'opens details'**
  String get legendOpensDetails;

  /// No description provided for @expensesByCategory.
  ///
  /// In en, this message translates to:
  /// **'Expenses by category'**
  String get expensesByCategory;

  /// No description provided for @yearByYear.
  ///
  /// In en, this message translates to:
  /// **'Year by year'**
  String get yearByYear;

  /// No description provided for @deviationFromAverage.
  ///
  /// In en, this message translates to:
  /// **'Deviation from average'**
  String get deviationFromAverage;

  /// No description provided for @changeFromYear.
  ///
  /// In en, this message translates to:
  /// **'Change from {year}'**
  String changeFromYear(String year);

  /// No description provided for @deviationMonthCaption.
  ///
  /// In en, this message translates to:
  /// **'Each category\'s expenses against its monthly average over the last 12 months.'**
  String get deviationMonthCaption;

  /// No description provided for @deviationYearCaption.
  ///
  /// In en, this message translates to:
  /// **'Each category\'s expenses against the year before.'**
  String get deviationYearCaption;

  /// No description provided for @filter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// No description provided for @filterOperations.
  ///
  /// In en, this message translates to:
  /// **'Filter operations'**
  String get filterOperations;

  /// No description provided for @exitDemo.
  ///
  /// In en, this message translates to:
  /// **'Exit demo'**
  String get exitDemo;

  /// No description provided for @lockNow.
  ///
  /// In en, this message translates to:
  /// **'Lock now'**
  String get lockNow;

  /// No description provided for @newOperation.
  ///
  /// In en, this message translates to:
  /// **'New operation'**
  String get newOperation;

  /// No description provided for @demoBanner.
  ///
  /// In en, this message translates to:
  /// **'Demo mode: sample data, not saved.'**
  String get demoBanner;

  /// Label of the current balance in the bottom strip.
  ///
  /// In en, this message translates to:
  /// **'current'**
  String get balanceCurrent;

  /// Label of the net of planned operations to the end of the month.
  ///
  /// In en, this message translates to:
  /// **'planned by month end'**
  String get balancePlanned;

  /// No description provided for @demoMode.
  ///
  /// In en, this message translates to:
  /// **'Demo mode'**
  String get demoMode;

  /// No description provided for @encryptedOnPhone.
  ///
  /// In en, this message translates to:
  /// **'Data encrypted on the phone'**
  String get encryptedOnPhone;

  /// No description provided for @accountsIncluded.
  ///
  /// In en, this message translates to:
  /// **'{included} of {total} included · {balance}'**
  String accountsIncluded(String included, String total, String balance);

  /// No description provided for @menuHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get menuHome;

  /// No description provided for @accounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get accounts;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// No description provided for @templates.
  ///
  /// In en, this message translates to:
  /// **'Templates'**
  String get templates;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @recurringOrders.
  ///
  /// In en, this message translates to:
  /// **'Recurring orders'**
  String get recurringOrders;

  /// No description provided for @plannedOperations.
  ///
  /// In en, this message translates to:
  /// **'Planned operations'**
  String get plannedOperations;

  /// No description provided for @transfers.
  ///
  /// In en, this message translates to:
  /// **'Transfers'**
  String get transfers;

  /// No description provided for @backup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backup;

  /// No description provided for @importExport.
  ///
  /// In en, this message translates to:
  /// **'Import and export'**
  String get importExport;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @enterPin.
  ///
  /// In en, this message translates to:
  /// **'Enter the PIN'**
  String get enterPin;

  /// No description provided for @onboardingTitle1.
  ///
  /// In en, this message translates to:
  /// **'Do you know where\nyour money goes?'**
  String get onboardingTitle1;

  /// No description provided for @onboardingText1.
  ///
  /// In en, this message translates to:
  /// **'Record expenses and income in a few seconds, with the built-in calculator.'**
  String get onboardingText1;

  /// No description provided for @onboardingTitle2.
  ///
  /// In en, this message translates to:
  /// **'Keep an eye on spending\nand stay in the black'**
  String get onboardingTitle2;

  /// No description provided for @onboardingText2.
  ///
  /// In en, this message translates to:
  /// **'Accounts, categories, recurring orders and planned operations.'**
  String get onboardingText2;

  /// No description provided for @onboardingTitle3.
  ///
  /// In en, this message translates to:
  /// **'Analyze the statistics\nand read the reports'**
  String get onboardingTitle3;

  /// No description provided for @onboardingText3.
  ///
  /// In en, this message translates to:
  /// **'Monthly and yearly summaries, charts by category and tag.'**
  String get onboardingText3;

  /// No description provided for @wrongPasswordOrDamaged.
  ///
  /// In en, this message translates to:
  /// **'Wrong password or damaged file.'**
  String get wrongPasswordOrDamaged;

  /// No description provided for @invalidFile.
  ///
  /// In en, this message translates to:
  /// **'Invalid file: {error}'**
  String invalidFile(String error);

  /// No description provided for @cannotReadFile.
  ///
  /// In en, this message translates to:
  /// **'Can\'t read the file: {error}'**
  String cannotReadFile(String error);

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get getStarted;

  /// No description provided for @restoreABackup.
  ///
  /// In en, this message translates to:
  /// **'Restore a backup'**
  String get restoreABackup;

  /// No description provided for @tryWithSampleData.
  ///
  /// In en, this message translates to:
  /// **'Try with sample data'**
  String get tryWithSampleData;

  /// No description provided for @initialSettings.
  ///
  /// In en, this message translates to:
  /// **'Initial settings'**
  String get initialSettings;

  /// No description provided for @selectCurrency.
  ///
  /// In en, this message translates to:
  /// **'Select your currency'**
  String get selectCurrency;

  /// No description provided for @mainAccountName.
  ///
  /// In en, this message translates to:
  /// **'Main account name'**
  String get mainAccountName;

  /// No description provided for @moreAccountsHint.
  ///
  /// In en, this message translates to:
  /// **'You can add more accounts (for example the credit card) from the “Accounts” menu.'**
  String get moreAccountsHint;

  /// No description provided for @createPin.
  ///
  /// In en, this message translates to:
  /// **'Create a {length}-digit PIN'**
  String createPin(String length);

  /// No description provided for @repeatPin.
  ///
  /// In en, this message translates to:
  /// **'Repeat the PIN'**
  String get repeatPin;

  /// {operations} and {accounts} come from operationsCount and accountsCount.
  ///
  /// In en, this message translates to:
  /// **'Backup read: {operations} in {accounts}. Now create the PIN to open the app on this phone.'**
  String backupReadCreatePin(String operations, String accounts);

  /// No description provided for @pinIntro.
  ///
  /// In en, this message translates to:
  /// **'You\'ll need it to open the app. It protects and encrypts your data.'**
  String get pinIntro;

  /// No description provided for @pinTooEasy.
  ///
  /// In en, this message translates to:
  /// **'PIN too easy: avoid repeated or sequential digits.'**
  String get pinTooEasy;

  /// No description provided for @pinsDontMatch.
  ///
  /// In en, this message translates to:
  /// **'The PINs don\'t match. Try again.'**
  String get pinsDontMatch;

  /// No description provided for @unlockWithFingerprintQuestion.
  ///
  /// In en, this message translates to:
  /// **'Unlock with your fingerprint?'**
  String get unlockWithFingerprintQuestion;

  /// No description provided for @pinAlwaysWorks.
  ///
  /// In en, this message translates to:
  /// **'You can always use the PIN too.'**
  String get pinAlwaysWorks;

  /// No description provided for @confirmFingerprintForNummi.
  ///
  /// In en, this message translates to:
  /// **'Confirm your fingerprint for Nummi'**
  String get confirmFingerprintForNummi;

  /// No description provided for @useFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Use fingerprint'**
  String get useFingerprint;

  /// No description provided for @pinOnly.
  ///
  /// In en, this message translates to:
  /// **'PIN only'**
  String get pinOnly;

  /// No description provided for @noOperationsMatchFilter.
  ///
  /// In en, this message translates to:
  /// **'No operations match the filter.'**
  String get noOperationsMatchFilter;

  /// No description provided for @welcomeAddOperation.
  ///
  /// In en, this message translates to:
  /// **'Welcome!\nTap the + button to add an operation.'**
  String get welcomeAddOperation;

  /// No description provided for @filterActive.
  ///
  /// In en, this message translates to:
  /// **'Filter active'**
  String get filterActive;

  /// No description provided for @month.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get month;

  /// No description provided for @year.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get year;

  /// No description provided for @invalidAmount.
  ///
  /// In en, this message translates to:
  /// **'Invalid amount'**
  String get invalidAmount;

  /// No description provided for @amountNegative.
  ///
  /// In en, this message translates to:
  /// **'The amount can\'t be negative'**
  String get amountNegative;

  /// No description provided for @createAccountFirst.
  ///
  /// In en, this message translates to:
  /// **'Create an account first.'**
  String get createAccountFirst;

  /// No description provided for @noTemplatesShort.
  ///
  /// In en, this message translates to:
  /// **'No templates. Tick “Save as template” in an operation.'**
  String get noTemplatesShort;

  /// No description provided for @amountZero.
  ///
  /// In en, this message translates to:
  /// **'The amount can\'t be 0.'**
  String get amountZero;

  /// No description provided for @titleEmpty.
  ///
  /// In en, this message translates to:
  /// **'The title can\'t be empty.'**
  String get titleEmpty;

  /// No description provided for @editingRecurringTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re editing a recurring order'**
  String get editingRecurringTitle;

  /// No description provided for @editingRecurringBody.
  ///
  /// In en, this message translates to:
  /// **'Apply the changes to all the operations already booked or only to the next ones?'**
  String get editingRecurringBody;

  /// No description provided for @applyToFutureOnly.
  ///
  /// In en, this message translates to:
  /// **'Only future'**
  String get applyToFutureOnly;

  /// No description provided for @futureOperationNotice.
  ///
  /// In en, this message translates to:
  /// **'Operation with a future date: you’ll find it in “Planned operations” until that day.'**
  String get futureOperationNotice;

  /// No description provided for @operationAdded.
  ///
  /// In en, this message translates to:
  /// **'Operation added'**
  String get operationAdded;

  /// No description provided for @operationSaved.
  ///
  /// In en, this message translates to:
  /// **'Operation saved'**
  String get operationSaved;

  /// No description provided for @titleOrCategoryRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter at least a title or a category.'**
  String get titleOrCategoryRequired;

  /// No description provided for @templateCreated.
  ///
  /// In en, this message translates to:
  /// **'Template created'**
  String get templateCreated;

  /// No description provided for @deleteRecurringTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the recurring order?'**
  String get deleteRecurringTitle;

  /// No description provided for @deleteRecurringBody.
  ///
  /// In en, this message translates to:
  /// **'Also delete the operations already booked?'**
  String get deleteRecurringBody;

  /// No description provided for @deleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all'**
  String get deleteAll;

  /// No description provided for @keepBooked.
  ///
  /// In en, this message translates to:
  /// **'Keep booked ones'**
  String get keepBooked;

  /// No description provided for @deleteOperationTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the operation?'**
  String get deleteOperationTitle;

  /// No description provided for @cannotBeUndone.
  ///
  /// In en, this message translates to:
  /// **'This can\'t be undone.'**
  String get cannotBeUndone;

  /// No description provided for @newTemplate.
  ///
  /// In en, this message translates to:
  /// **'New template'**
  String get newTemplate;

  /// No description provided for @newRecurringOrder.
  ///
  /// In en, this message translates to:
  /// **'New recurring order'**
  String get newRecurringOrder;

  /// No description provided for @recurringOrderCreated.
  ///
  /// In en, this message translates to:
  /// **'Recurring order created'**
  String get recurringOrderCreated;

  /// No description provided for @recurringOrder.
  ///
  /// In en, this message translates to:
  /// **'Recurring order'**
  String get recurringOrder;

  /// No description provided for @editOperation.
  ///
  /// In en, this message translates to:
  /// **'Edit operation'**
  String get editOperation;

  /// No description provided for @selectCategory.
  ///
  /// In en, this message translates to:
  /// **'Select category'**
  String get selectCategory;

  /// No description provided for @enterTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter title'**
  String get enterTitle;

  /// No description provided for @addTags.
  ///
  /// In en, this message translates to:
  /// **'Add tags'**
  String get addTags;

  /// No description provided for @startDate.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get startDate;

  /// No description provided for @enterNote.
  ///
  /// In en, this message translates to:
  /// **'Enter note'**
  String get enterNote;

  /// No description provided for @saveAsTemplate.
  ///
  /// In en, this message translates to:
  /// **'Save as template'**
  String get saveAsTemplate;

  /// No description provided for @frequency.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get frequency;

  /// No description provided for @endDate.
  ///
  /// In en, this message translates to:
  /// **'End date'**
  String get endDate;

  /// No description provided for @noEndDate.
  ///
  /// In en, this message translates to:
  /// **'No end date'**
  String get noEndDate;

  /// Same as noEndDate, inside a sentence.
  ///
  /// In en, this message translates to:
  /// **'no end date'**
  String get noEndDateInline;

  /// No description provided for @templateZeroAmountHint.
  ///
  /// In en, this message translates to:
  /// **'If the amount changes every time leave it at 0: you’ll enter it when you use the template.'**
  String get templateZeroAmountHint;

  /// No description provided for @twoAccountsNeeded.
  ///
  /// In en, this message translates to:
  /// **'You need at least two accounts for a transfer.'**
  String get twoAccountsNeeded;

  /// No description provided for @chooseDifferentAccounts.
  ///
  /// In en, this message translates to:
  /// **'Choose two different accounts.'**
  String get chooseDifferentAccounts;

  /// No description provided for @newTransfer.
  ///
  /// In en, this message translates to:
  /// **'New transfer'**
  String get newTransfer;

  /// No description provided for @editTransfer.
  ///
  /// In en, this message translates to:
  /// **'Edit transfer'**
  String get editTransfer;

  /// No description provided for @deleteTransferTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the transfer?'**
  String get deleteTransferTitle;

  /// No description provided for @deleteTransferBody.
  ///
  /// In en, this message translates to:
  /// **'Both linked operations will be removed.'**
  String get deleteTransferBody;

  /// No description provided for @fromAccount.
  ///
  /// In en, this message translates to:
  /// **'From account'**
  String get fromAccount;

  /// No description provided for @toAccount.
  ///
  /// In en, this message translates to:
  /// **'To account'**
  String get toAccount;

  /// No description provided for @searchCategory.
  ///
  /// In en, this message translates to:
  /// **'Search category'**
  String get searchCategory;

  /// Picks a main category without a subcategory, as the first row of its open subcategories
  ///
  /// In en, this message translates to:
  /// **'{name} (general)'**
  String categoryGeneral(String name);

  /// Tooltip: categories in their own order.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get orderOwn;

  /// No description provided for @orderAz.
  ///
  /// In en, this message translates to:
  /// **'A-Z'**
  String get orderAz;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @recent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get recent;

  /// No description provided for @favoritesHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the star of a category to have it here.'**
  String get favoritesHint;

  /// No description provided for @enterName.
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get enterName;

  /// No description provided for @categoryExists.
  ///
  /// In en, this message translates to:
  /// **'A category with this name already exists.'**
  String get categoryExists;

  /// No description provided for @newCategory.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get newCategory;

  /// No description provided for @editCategory.
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get editCategory;

  /// No description provided for @mainCategory.
  ///
  /// In en, this message translates to:
  /// **'Main category'**
  String get mainCategory;

  /// No description provided for @noneMainCategory.
  ///
  /// In en, this message translates to:
  /// **'None (main category)'**
  String get noneMainCategory;

  /// No description provided for @defaultOperationType.
  ///
  /// In en, this message translates to:
  /// **'Default type of operations'**
  String get defaultOperationType;

  /// No description provided for @deleteCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the category?'**
  String get deleteCategoryTitle;

  /// No description provided for @deleteCategoryUnused.
  ///
  /// In en, this message translates to:
  /// **'No operation uses it.'**
  String get deleteCategoryUnused;

  /// No description provided for @deleteCategoryChildren.
  ///
  /// In en, this message translates to:
  /// **'Its subcategories become main categories and keep their operations.'**
  String get deleteCategoryChildren;

  /// No description provided for @deleteCategoryUncategorize.
  ///
  /// In en, this message translates to:
  /// **'Mark as “uncategorized”'**
  String get deleteCategoryUncategorize;

  /// No description provided for @deleteCategoryMove.
  ///
  /// In en, this message translates to:
  /// **'Move to another category'**
  String get deleteCategoryMove;

  /// No description provided for @recurringOrdersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 recurring order} other{{count} recurring orders}}'**
  String recurringOrdersCount(int count);

  /// No description provided for @templatesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 template} other{{count} templates}}'**
  String templatesCount(int count);

  /// No description provided for @archived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archived;

  /// No description provided for @archiveCategory.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archiveCategory;

  /// No description provided for @archiveCategoryHint.
  ///
  /// In en, this message translates to:
  /// **'Not offered for new operations; it stays in reports and in the operations already recorded.'**
  String get archiveCategoryHint;

  /// No description provided for @archivedWithMain.
  ///
  /// In en, this message translates to:
  /// **'Archived together with its main category.'**
  String get archivedWithMain;

  /// No description provided for @categoryShade.
  ///
  /// In en, this message translates to:
  /// **'Shade of the main category\'s colour'**
  String get categoryShade;

  /// No description provided for @shadeDarker.
  ///
  /// In en, this message translates to:
  /// **'Darker'**
  String get shadeDarker;

  /// No description provided for @shadeLighter.
  ///
  /// In en, this message translates to:
  /// **'Lighter'**
  String get shadeLighter;

  /// No description provided for @shadeSame.
  ///
  /// In en, this message translates to:
  /// **'Same as the main category'**
  String get shadeSame;

  /// No description provided for @addAccount.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get addAccount;

  /// No description provided for @accountsHint.
  ///
  /// In en, this message translates to:
  /// **'Tick the accounts to include in lists, totals and reports.'**
  String get accountsHint;

  /// No description provided for @accountClosed.
  ///
  /// In en, this message translates to:
  /// **'closed'**
  String get accountClosed;

  /// No description provided for @setDefaultAccount.
  ///
  /// In en, this message translates to:
  /// **'Set as default account'**
  String get setDefaultAccount;

  /// No description provided for @reopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get reopen;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @adjustBalance.
  ///
  /// In en, this message translates to:
  /// **'Adjust balance'**
  String get adjustBalance;

  /// No description provided for @keepOneAccount.
  ///
  /// In en, this message translates to:
  /// **'At least one account must remain.'**
  String get keepOneAccount;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the account?'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{The linked transfers and recurring orders will be deleted too.} =1{Its operation and the linked transfers and recurring orders will be deleted too.} other{Its {count} operations and the linked transfers and recurring orders will be deleted too.}}'**
  String deleteAccountBody(int count);

  /// No description provided for @negativeBalanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Negative balance?'**
  String get negativeBalanceTitle;

  /// No description provided for @negativeBalanceBody.
  ///
  /// In en, this message translates to:
  /// **'Is the actual balance you entered negative?'**
  String get negativeBalanceBody;

  /// No description provided for @yesNegative.
  ///
  /// In en, this message translates to:
  /// **'Yes, negative'**
  String get yesNegative;

  /// No description provided for @adjustBalanceBody.
  ///
  /// In en, this message translates to:
  /// **'Recorded balance: {recorded}\nActual balance: {actual}\nAn operation of {difference} will be added.'**
  String adjustBalanceBody(String recorded, String actual, String difference);

  /// No description provided for @adjust.
  ///
  /// In en, this message translates to:
  /// **'Adjust'**
  String get adjust;

  /// No description provided for @newAccount.
  ///
  /// In en, this message translates to:
  /// **'New account'**
  String get newAccount;

  /// No description provided for @editAccount.
  ///
  /// In en, this message translates to:
  /// **'Edit account'**
  String get editAccount;

  /// No description provided for @openingAmount.
  ///
  /// In en, this message translates to:
  /// **'Opening amount'**
  String get openingAmount;

  /// No description provided for @negative.
  ///
  /// In en, this message translates to:
  /// **'Negative'**
  String get negative;

  /// No description provided for @openingDate.
  ///
  /// In en, this message translates to:
  /// **'Opening date'**
  String get openingDate;

  /// No description provided for @currentBalance.
  ///
  /// In en, this message translates to:
  /// **'Current balance'**
  String get currentBalance;

  /// No description provided for @noTemplatesLong.
  ///
  /// In en, this message translates to:
  /// **'No templates.\nTap + to create one, or tick “Save as template” when you add an operation.'**
  String get noTemplatesLong;

  /// No description provided for @deleteTemplateTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the template?'**
  String get deleteTemplateTitle;

  /// No description provided for @deleteTemplateBody.
  ///
  /// In en, this message translates to:
  /// **'Operations already created don\'t change.'**
  String get deleteTemplateBody;

  /// No description provided for @noPlannedOperations.
  ///
  /// In en, this message translates to:
  /// **'{months, plural, =1{No operations planned in the next month.} other{No operations planned in the next {months} months.}}'**
  String noPlannedOperations(int months);

  /// No description provided for @allCategorized.
  ///
  /// In en, this message translates to:
  /// **'All operations have a category.'**
  String get allCategorized;

  /// No description provided for @plannedHorizon.
  ///
  /// In en, this message translates to:
  /// **'{months, plural, =1{Next month} other{Next {months} months}}'**
  String plannedHorizon(int months);

  /// No description provided for @sort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sort;

  /// No description provided for @historyFilter.
  ///
  /// In en, this message translates to:
  /// **'History – filter'**
  String get historyFilter;

  /// No description provided for @textFilter.
  ///
  /// In en, this message translates to:
  /// **'Text (title, note, category)'**
  String get textFilter;

  /// No description provided for @criteria.
  ///
  /// In en, this message translates to:
  /// **'Criteria'**
  String get criteria;

  /// No description provided for @amountFrom.
  ///
  /// In en, this message translates to:
  /// **'Amount from'**
  String get amountFrom;

  /// No description provided for @amountTo.
  ///
  /// In en, this message translates to:
  /// **'Amount to'**
  String get amountTo;

  /// No description provided for @noRecurringOrders.
  ///
  /// In en, this message translates to:
  /// **'No recurring orders.\nTap + to create one, or tick “Recurring order” when you add an operation.'**
  String get noRecurringOrders;

  /// No description provided for @recurringEnded.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get recurringEnded;

  /// No description provided for @nextRun.
  ///
  /// In en, this message translates to:
  /// **'Next run: {date}'**
  String nextRun(String date);

  /// No description provided for @noTransfers.
  ///
  /// In en, this message translates to:
  /// **'No transfers between accounts.'**
  String get noTransfers;

  /// No description provided for @saveFileTitle.
  ///
  /// In en, this message translates to:
  /// **'Save {name}'**
  String saveFileTitle(String name);

  /// No description provided for @savedFile.
  ///
  /// In en, this message translates to:
  /// **'Saved: {name}'**
  String savedFile(String name);

  /// No description provided for @operationFailed.
  ///
  /// In en, this message translates to:
  /// **'Operation failed: {error}'**
  String operationFailed(String error);

  /// No description provided for @backupPassword.
  ///
  /// In en, this message translates to:
  /// **'Backup password'**
  String get backupPassword;

  /// No description provided for @backupPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'The backup is encrypted: without this password nobody can read it, not even you. Keep it safe.'**
  String get backupPasswordHint;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @repeatPassword.
  ///
  /// In en, this message translates to:
  /// **'Repeat the password'**
  String get repeatPassword;

  /// No description provided for @passwordMinLength.
  ///
  /// In en, this message translates to:
  /// **'At least {length} characters.'**
  String passwordMinLength(String length);

  /// No description provided for @passwordsDontMatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords don\'t match.'**
  String get passwordsDontMatch;

  /// No description provided for @restoreBackupQuestion.
  ///
  /// In en, this message translates to:
  /// **'Restore the backup?'**
  String get restoreBackupQuestion;

  /// No description provided for @restoreBackupReplaces.
  ///
  /// In en, this message translates to:
  /// **'The current data will be replaced by the backup\'s.'**
  String get restoreBackupReplaces;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @backupRestored.
  ///
  /// In en, this message translates to:
  /// **'Backup restored'**
  String get backupRestored;

  /// No description provided for @createBackup.
  ///
  /// In en, this message translates to:
  /// **'Create backup'**
  String get createBackup;

  /// No description provided for @createBackupText.
  ///
  /// In en, this message translates to:
  /// **'A complete, encrypted copy of your data, protected by a password you choose.'**
  String get createBackupText;

  /// No description provided for @saveToFolder.
  ///
  /// In en, this message translates to:
  /// **'Save to a folder'**
  String get saveToFolder;

  /// No description provided for @createAndSend.
  ///
  /// In en, this message translates to:
  /// **'Create and send'**
  String get createAndSend;

  /// No description provided for @restoreBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore backup'**
  String get restoreBackup;

  /// No description provided for @restoreBackupText.
  ///
  /// In en, this message translates to:
  /// **'Choose a Nummi backup file (.nummi). Backups (.mfb) made before the name change work too. The current data will be replaced.'**
  String get restoreBackupText;

  /// No description provided for @chooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose file'**
  String get chooseFile;

  /// No description provided for @backupNotInDemo.
  ///
  /// In en, this message translates to:
  /// **'Backup is not available in demo mode.'**
  String get backupNotInDemo;

  /// No description provided for @exportCsvQuestion.
  ///
  /// In en, this message translates to:
  /// **'Export to CSV?'**
  String get exportCsvQuestion;

  /// No description provided for @exportCsvWarning.
  ///
  /// In en, this message translates to:
  /// **'The CSV file is NOT encrypted: whoever receives it can read the operations. Share it only with people you trust.'**
  String get exportCsvWarning;

  /// No description provided for @export.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get export;

  /// No description provided for @import.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get import;

  /// No description provided for @allIncludedAccounts.
  ///
  /// In en, this message translates to:
  /// **'All included accounts'**
  String get allIncludedAccounts;

  /// {operations} comes from operationsCount, {columns} from csvColumns.
  ///
  /// In en, this message translates to:
  /// **'{operations} · columns separated by “;”: {columns}. Transfers and opening balances are not exported.'**
  String exportInfo(String operations, String columns);

  /// No description provided for @exportToFolder.
  ///
  /// In en, this message translates to:
  /// **'Export to a folder'**
  String get exportToFolder;

  /// No description provided for @exportAndSend.
  ///
  /// In en, this message translates to:
  /// **'Export and send'**
  String get exportAndSend;

  /// No description provided for @importInfo.
  ///
  /// In en, this message translates to:
  /// **'Import a CSV file exported by this app or with the same layout. Columns separated by “;”: {columns}. Missing categories, main categories and accounts are created; rows already present are skipped. Transfers and opening balances are not in the file: add them by hand or set the accounts’ opening balance.'**
  String importInfo(String columns);

  /// No description provided for @chooseCsvFile.
  ///
  /// In en, this message translates to:
  /// **'Choose CSV file'**
  String get chooseCsvFile;

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// No description provided for @validRows.
  ///
  /// In en, this message translates to:
  /// **'Valid rows: {count}'**
  String validRows(String count);

  /// No description provided for @invalidRows.
  ///
  /// In en, this message translates to:
  /// **'Invalid rows: {count}'**
  String invalidRows(String count);

  /// No description provided for @duplicateRows.
  ///
  /// In en, this message translates to:
  /// **'Already present (skipped): {count}'**
  String duplicateRows(String count);

  /// No description provided for @importedOperations.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 operation} other{Imported {count} operations}}'**
  String importedOperations(int count);

  /// No description provided for @currentPin.
  ///
  /// In en, this message translates to:
  /// **'Current PIN'**
  String get currentPin;

  /// No description provided for @newPin.
  ///
  /// In en, this message translates to:
  /// **'New {length}-digit PIN'**
  String newPin(String length);

  /// No description provided for @repeatNewPin.
  ///
  /// In en, this message translates to:
  /// **'Repeat the new PIN'**
  String get repeatNewPin;

  /// No description provided for @pinUpdated.
  ///
  /// In en, this message translates to:
  /// **'PIN updated'**
  String get pinUpdated;

  /// No description provided for @disablePinQuestion.
  ///
  /// In en, this message translates to:
  /// **'Turn off the PIN?'**
  String get disablePinQuestion;

  /// No description provided for @disablePinWarning.
  ///
  /// In en, this message translates to:
  /// **'The app will open without asking anything: anyone with your unlocked phone will be able to see your data. The data stays encrypted in the phone memory anyway.'**
  String get disablePinWarning;

  /// No description provided for @turnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get turnOff;

  /// No description provided for @pinTurnedOff.
  ///
  /// In en, this message translates to:
  /// **'PIN turned off'**
  String get pinTurnedOff;

  /// No description provided for @pinTurnedOn.
  ///
  /// In en, this message translates to:
  /// **'PIN turned on'**
  String get pinTurnedOn;

  /// No description provided for @general.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get general;

  /// No description provided for @currency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currency;

  /// No description provided for @firstDayOfMonth.
  ///
  /// In en, this message translates to:
  /// **'First day of the month'**
  String get firstDayOfMonth;

  /// No description provided for @firstDayOfMonthHint.
  ///
  /// In en, this message translates to:
  /// **'Useful if you get paid mid-month'**
  String get firstDayOfMonthHint;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @mainScreen.
  ///
  /// In en, this message translates to:
  /// **'Main screen'**
  String get mainScreen;

  /// No description provided for @categoryFirstLine.
  ///
  /// In en, this message translates to:
  /// **'Category on the first line'**
  String get categoryFirstLine;

  /// No description provided for @hideTags.
  ///
  /// In en, this message translates to:
  /// **'Hide tags'**
  String get hideTags;

  /// No description provided for @excludeTransfers.
  ///
  /// In en, this message translates to:
  /// **'Exclude transfers from statistics'**
  String get excludeTransfers;

  /// No description provided for @netByCategory.
  ///
  /// In en, this message translates to:
  /// **'Group expenses and incomes by category'**
  String get netByCategory;

  /// No description provided for @netByCategoryHint.
  ///
  /// In en, this message translates to:
  /// **'Overview and Report show each category once, with its balance for the period'**
  String get netByCategoryHint;

  /// No description provided for @titleFromCategory.
  ///
  /// In en, this message translates to:
  /// **'Title = category name if empty'**
  String get titleFromCategory;

  /// No description provided for @titleRequired.
  ///
  /// In en, this message translates to:
  /// **'Title required'**
  String get titleRequired;

  /// No description provided for @monthsAhead.
  ///
  /// In en, this message translates to:
  /// **'Months ahead to show'**
  String get monthsAhead;

  /// No description provided for @security.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get security;

  /// No description provided for @requirePin.
  ///
  /// In en, this message translates to:
  /// **'Require the PIN'**
  String get requirePin;

  /// No description provided for @pinOnText.
  ///
  /// In en, this message translates to:
  /// **'On: the PIN (or fingerprint) is needed to open the app'**
  String get pinOnText;

  /// No description provided for @pinOffText.
  ///
  /// In en, this message translates to:
  /// **'Off: anyone with the unlocked phone can open the app'**
  String get pinOffText;

  /// No description provided for @changePin.
  ///
  /// In en, this message translates to:
  /// **'Change PIN'**
  String get changePin;

  /// No description provided for @fingerprintUnlock.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint unlock'**
  String get fingerprintUnlock;

  /// No description provided for @turnOnPinFirst.
  ///
  /// In en, this message translates to:
  /// **'Turn on the PIN first'**
  String get turnOnPinFirst;

  /// No description provided for @pinStillValid.
  ///
  /// In en, this message translates to:
  /// **'The PIN always works too'**
  String get pinStillValid;

  /// No description provided for @noFingerprintSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'No fingerprint enrolled on the phone: add one in Android Settings › Security, then come back here'**
  String get noFingerprintSettingsHint;

  /// No description provided for @askPinAgain.
  ///
  /// In en, this message translates to:
  /// **'Ask for the PIN again'**
  String get askPinAgain;

  /// No description provided for @askPinAgainHint.
  ///
  /// In en, this message translates to:
  /// **'When you leave the app, lock the phone or don\'t use it'**
  String get askPinAgainHint;

  /// No description provided for @immediately.
  ///
  /// In en, this message translates to:
  /// **'Immediately'**
  String get immediately;

  /// No description provided for @afterMinutes.
  ///
  /// In en, this message translates to:
  /// **'After {minutes} min'**
  String afterMinutes(String minutes);

  /// No description provided for @securityInfo.
  ///
  /// In en, this message translates to:
  /// **'Data is encrypted (XChaCha20-Poly1305) with a key kept by the phone (Android Keystore). The PIN is not stored: only an Argon2id hash of it is kept. After 5 wrong PINs the app waits 30 s, then longer and longer. No ads. The app goes online only if you connect Google Drive, and only to save and restore backups, encrypted with your backup password, on your Google Drive.'**
  String get securityInfo;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String version(String version);

  /// No description provided for @aboutText.
  ///
  /// In en, this message translates to:
  /// **'Personal finance app that works like a classic expense manager: operations, accounts, categories with subcategories, templates, recurring orders, planned operations, transfers, reports, backup and CSV. Everything stays on the phone, encrypted, with optional encrypted backups on your Google Drive.'**
  String get aboutText;

  /// No description provided for @googleDrive.
  ///
  /// In en, this message translates to:
  /// **'Google Drive'**
  String get googleDrive;

  /// No description provided for @driveBackupText.
  ///
  /// In en, this message translates to:
  /// **'Keep encrypted copies of your data in a \"Nummi\" folder on your Google Drive. Nummi can only see the files it creates there.'**
  String get driveBackupText;

  /// No description provided for @connectDrive.
  ///
  /// In en, this message translates to:
  /// **'Connect Google Drive'**
  String get connectDrive;

  /// No description provided for @disconnectDrive.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get disconnectDrive;

  /// No description provided for @disconnectDriveQuestion.
  ///
  /// In en, this message translates to:
  /// **'Disconnect Google Drive?'**
  String get disconnectDriveQuestion;

  /// No description provided for @disconnectDriveText.
  ///
  /// In en, this message translates to:
  /// **'Automatic backups stop. The backups already on Drive stay there.'**
  String get disconnectDriveText;

  /// No description provided for @driveConnectedAs.
  ///
  /// In en, this message translates to:
  /// **'Connected as {email}'**
  String driveConnectedAs(String email);

  /// No description provided for @driveNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get driveNotConnected;

  /// No description provided for @automaticBackup.
  ///
  /// In en, this message translates to:
  /// **'Automatic backup'**
  String get automaticBackup;

  /// No description provided for @automaticBackupHint.
  ///
  /// In en, this message translates to:
  /// **'When you leave the app, if your data changed'**
  String get automaticBackupHint;

  /// No description provided for @driveAutoOff.
  ///
  /// In en, this message translates to:
  /// **'Automatic backup off'**
  String get driveAutoOff;

  /// No description provided for @backupFrequency.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get backupFrequency;

  /// No description provided for @freqEveryChange.
  ///
  /// In en, this message translates to:
  /// **'At every change'**
  String get freqEveryChange;

  /// No description provided for @freqDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get freqDaily;

  /// No description provided for @freqWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get freqWeekly;

  /// No description provided for @freqMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get freqMonthly;

  /// No description provided for @backUpNow.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get backUpNow;

  /// No description provided for @lastBackupAt.
  ///
  /// In en, this message translates to:
  /// **'Last backup: {when}'**
  String lastBackupAt(String when);

  /// No description provided for @noDriveBackupYet.
  ///
  /// In en, this message translates to:
  /// **'No backup on Drive yet'**
  String get noDriveBackupYet;

  /// No description provided for @driveNoConnection.
  ///
  /// In en, this message translates to:
  /// **'no internet connection'**
  String get driveNoConnection;

  /// No description provided for @driveError.
  ///
  /// In en, this message translates to:
  /// **'Google Drive: {error}'**
  String driveError(String error);

  /// No description provided for @driveLastAttemptFailed.
  ///
  /// In en, this message translates to:
  /// **'Last attempt failed: {error}. Nummi tries again next time.'**
  String driveLastAttemptFailed(String error);

  /// No description provided for @driveReconnect.
  ///
  /// In en, this message translates to:
  /// **'Google refused the access: connect Google Drive again'**
  String get driveReconnect;

  /// No description provided for @reconnectDrive.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get reconnectDrive;

  /// No description provided for @restoreFromDrive.
  ///
  /// In en, this message translates to:
  /// **'Restore from Google Drive'**
  String get restoreFromDrive;

  /// No description provided for @chooseDriveBackup.
  ///
  /// In en, this message translates to:
  /// **'Choose a backup'**
  String get chooseDriveBackup;

  /// No description provided for @noDriveBackups.
  ///
  /// In en, this message translates to:
  /// **'No backups in the Nummi folder on Drive'**
  String get noDriveBackups;

  /// No description provided for @sizeKb.
  ///
  /// In en, this message translates to:
  /// **'{size} KB'**
  String sizeKb(String size);

  /// No description provided for @changeBackupPassword.
  ///
  /// In en, this message translates to:
  /// **'Change backup password'**
  String get changeBackupPassword;

  /// No description provided for @backupPasswordChanged.
  ///
  /// In en, this message translates to:
  /// **'The next backups use the new password'**
  String get backupPasswordChanged;

  /// No description provided for @driveBackupDone.
  ///
  /// In en, this message translates to:
  /// **'Backup saved to Google Drive'**
  String get driveBackupDone;

  /// No description provided for @driveBackupSettings.
  ///
  /// In en, this message translates to:
  /// **'Google Drive backup'**
  String get driveBackupSettings;

  /// No description provided for @enableDriveAfterRestoreQuestion.
  ///
  /// In en, this message translates to:
  /// **'Turn on automatic backup?'**
  String get enableDriveAfterRestoreQuestion;

  /// No description provided for @enableDriveAfterRestoreText.
  ///
  /// In en, this message translates to:
  /// **'Nummi will keep backing up to this Google Drive with the password you just used.'**
  String get enableDriveAfterRestoreText;

  /// No description provided for @turnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get turnOn;

  /// No description provided for @driveBusy.
  ///
  /// In en, this message translates to:
  /// **'A backup is already in progress'**
  String get driveBusy;

  /// No description provided for @driveRevokeFailed.
  ///
  /// In en, this message translates to:
  /// **'Disconnected on this phone. To remove Nummi\'s access completely, open your Google account › Security › Third-party access.'**
  String get driveRevokeFailed;

  /// No description provided for @driveAutoNotEnabled.
  ///
  /// In en, this message translates to:
  /// **'Automatic backup could not be turned on: turn it on from Backup'**
  String get driveAutoNotEnabled;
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
      <String>['en', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
