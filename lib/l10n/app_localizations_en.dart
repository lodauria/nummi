// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Nummi';

  @override
  String get cancel => 'Cancel';

  @override
  String get ok => 'OK';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get next => 'Next';

  @override
  String get clear => 'Clear';

  @override
  String get noData => 'No data';

  @override
  String get expense => 'Expense';

  @override
  String get income => 'Income';

  @override
  String get expenses => 'Expenses';

  @override
  String get incomes => 'Income';

  @override
  String get balance => 'Balance';

  @override
  String get account => 'Account';

  @override
  String get category => 'Category';

  @override
  String get date => 'Date';

  @override
  String get name => 'Name';

  @override
  String get color => 'Color';

  @override
  String get tag => 'Tag';

  @override
  String get template => 'Template';

  @override
  String get allMasculine => 'All';

  @override
  String get allFeminine => 'All';

  @override
  String get previous => 'Previous';

  @override
  String get following => 'Next';

  @override
  String get chooseMonth => 'Choose month';

  @override
  String get currentMonth => 'Current month';

  @override
  String get dateFrom => 'From date';

  @override
  String get dateTo => 'To date';

  @override
  String get uncategorized => 'Uncategorized';

  @override
  String get untitled => 'Untitled';

  @override
  String operationsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count operations',
      one: '1 operation',
    );
    return '$_temp0';
  }

  @override
  String accountsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count accounts',
      one: '1 account',
    );
    return '$_temp0';
  }

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'Phone language';

  @override
  String get monthsShort => 'Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec';

  @override
  String get monthsInDate =>
      'January|February|March|April|May|June|July|August|September|October|November|December';

  @override
  String get weekdays =>
      'Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday';

  @override
  String longDate(String weekday, String day, String month, String year) {
    return '$weekday, $month $day, $year';
  }

  @override
  String get frequencyDaily => 'Every day';

  @override
  String get frequencyWeekly => 'Every week';

  @override
  String get frequencyTwoWeeks => 'Every two weeks';

  @override
  String get frequencyThreeWeeks => 'Every three weeks';

  @override
  String get frequencyMonthly => 'Once a month';

  @override
  String get frequencyTwoMonths => 'Every two months';

  @override
  String get frequencyThreeMonths => 'Every three months';

  @override
  String get frequencyFourMonths => 'Every four months';

  @override
  String get frequencySixMonths => 'Every six months';

  @override
  String get frequencyYearly => 'Every year';

  @override
  String get frequencyTwoYears => 'Every two years';

  @override
  String get sortDateDesc => 'Date (newest first)';

  @override
  String get sortDateAsc => 'Date (oldest first)';

  @override
  String get sortAmountDesc => 'Amount (high to low)';

  @override
  String get sortAmountAsc => 'Amount (low to high)';

  @override
  String get sortTitleAz => 'Title A→Z';

  @override
  String get sortTitleZa => 'Title Z→A';

  @override
  String get sortCategoryAz => 'Category A→Z';

  @override
  String get sortCategoryZa => 'Category Z→A';

  @override
  String get defaultAccountName => 'Personal account';

  @override
  String get specialTransfer => 'Transfer';

  @override
  String get specialOpeningBalance => 'Opening balance';

  @override
  String get specialAdjustment => 'Balance adjustment';

  @override
  String transferTitle(String from, String to) {
    return 'From: $from to: $to';
  }

  @override
  String get defaultCategory1 => 'Food';

  @override
  String get defaultCategory1Subs =>
      'Groceries|Restaurants|Bars and cafés|Takeaway';

  @override
  String get defaultCategory2 => 'Home';

  @override
  String get defaultCategory2Subs =>
      'Rent|Mortgage|Condo fees|Electricity|Gas|Water|Internet and landline|Property taxes|Furniture|Maintenance';

  @override
  String get defaultCategory3 => 'Transport';

  @override
  String get defaultCategory3Subs =>
      'Fuel|Public transport|Taxi|Parking and tolls|Insurance|Road tax and inspection|Maintenance';

  @override
  String get defaultCategory4 => 'Health';

  @override
  String get defaultCategory4Subs => 'Doctor visits|Tests and exams|Medicines';

  @override
  String get defaultCategory5 => 'Personal care';

  @override
  String get defaultCategory5Subs =>
      'Hairdresser|Beautician|Cosmetics|Perfumes|Toiletries';

  @override
  String get defaultCategory6 => 'Sport';

  @override
  String get defaultCategory6Subs =>
      'Gym|Classes|Equipment|Sportswear|Races and events';

  @override
  String get defaultCategory7 => 'Clothing';

  @override
  String get defaultCategory7Subs => 'Clothes|Shoes|Bags and accessories';

  @override
  String get defaultCategory8 => 'Technology';

  @override
  String get defaultCategory8Subs =>
      'Mobile plan|Devices and accessories|Apps and cloud';

  @override
  String get defaultCategory9 => 'Leisure';

  @override
  String get defaultCategory9Subs =>
      'Cinema and concerts|Subscriptions|Books|Games';

  @override
  String get defaultCategory10 => 'Travel';

  @override
  String get defaultCategory10Subs => 'Transportation|Accommodation|Activities';

  @override
  String get defaultCategory11 => 'Education';

  @override
  String get defaultCategory11Subs =>
      'University fees|Courses|Textbooks|Exams and certifications';

  @override
  String get defaultCategory12 => 'Family';

  @override
  String get defaultCategory12Subs => 'Children|School|Pets';

  @override
  String get defaultCategory13 => 'Gifts';

  @override
  String get defaultCategory13Subs => 'Friends|Relatives|Donations';

  @override
  String get defaultCategory14 => 'Banking and investments';

  @override
  String get defaultCategory14Subs =>
      'Bank fees|Investment costs|Interest|Dividends and returns';

  @override
  String get defaultCategory15 => 'Work';

  @override
  String get defaultCategory15Subs => 'Salary|Bonus|Reimbursements';

  @override
  String get demoCreditCard => 'Credit card';

  @override
  String get demoSavings => 'Savings';

  @override
  String get demoWeeklyShopping => 'Weekly shopping';

  @override
  String get demoFuel => 'Fuel';

  @override
  String get demoCinema => 'Cinema';

  @override
  String get demoPowerBill => 'Electricity bill';

  @override
  String get demoPizzeria => 'Pizzeria';

  @override
  String get demoRunningShoes => 'Running shoes';

  @override
  String get demoPharmacy => 'Pharmacy';

  @override
  String get demoCleaning => 'Cleaning products';

  @override
  String get demoSupermarket => 'Supermarket';

  @override
  String get demoFiber => 'Fiber internet';

  @override
  String get demoSalary => 'Salary';

  @override
  String get demoRent => 'Rent';

  @override
  String get demoSetAside => 'Set aside';

  @override
  String get demoStreaming => 'Streaming';

  @override
  String get demoCoffee => 'Coffee';

  @override
  String get demoTagCar => 'car';

  @override
  String get demoTagLeisure => 'leisure';

  @override
  String get demoTagBills => 'bills';

  @override
  String tooManyAttempts(String seconds) {
    return 'Too many attempts. Try again in $seconds s.';
  }

  @override
  String wrongPinAttemptsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wrong PIN ($count attempts left before the wait).',
      one: 'Wrong PIN (1 attempt left before the wait).',
    );
    return '$_temp0';
  }

  @override
  String get wrongPin => 'Wrong PIN.';

  @override
  String get fingerprintNotRecognized =>
      'Fingerprint not recognized or cancelled.';

  @override
  String fingerprintUnavailable(String error) {
    return 'Fingerprint not available ($error). Use the PIN.';
  }

  @override
  String get unlockNummi => 'Unlock Nummi';

  @override
  String get fingerprintTouchSensor => 'Touch the fingerprint sensor';

  @override
  String get fingerprintUsePin => 'Use PIN';

  @override
  String get fingerprintRetry => 'Fingerprint not recognized, try again';

  @override
  String get dataKeyMismatch =>
      'The data file doesn\'t match this phone\'s key.';

  @override
  String invalidDataFile(String error) {
    return 'Invalid data file: $error';
  }

  @override
  String recurringBooked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recurring operations booked',
      one: '1 recurring operation booked',
    );
    return '$_temp0';
  }

  @override
  String get lockedForInactivity => 'Locked after inactivity';

  @override
  String saveFailed(String error) {
    return 'Saving failed: $error';
  }

  @override
  String get notAvailableInDemo => 'Not available in demo mode.';

  @override
  String get currentPinWrong => 'The current PIN is not correct.';

  @override
  String get noFingerprintEnrolled =>
      'No fingerprint enrolled on the phone: add one in the Android settings.';

  @override
  String get confirmFingerprintToUse =>
      'Confirm your fingerprint to use it in Nummi';

  @override
  String get corruptTooShort => 'file too short';

  @override
  String get corruptUnknownFormat => 'unknown format';

  @override
  String get corruptNotBackup => 'not a Nummi backup';

  @override
  String get csvHeader =>
      'Operation date;Type;Title;Amount;Note;Category name;Category name;Account name;Tags';

  @override
  String get csvColumns =>
      'date, type (0 = income, 1 = expense), title, amount, note, category, main category, account, tags';

  @override
  String get tabOperations => 'Operations';

  @override
  String get tabOverview => 'Overview';

  @override
  String get tabReports => 'Reports';

  @override
  String get tags => 'Tags';

  @override
  String get monthlyAverage => 'Monthly average';

  @override
  String get vsAverage => 'Compared with the average';

  @override
  String get vsLastYear => 'Compared with last year';

  @override
  String get shareOfTotal => 'Share of total';

  @override
  String get subcategories => 'Subcategories';

  @override
  String withoutSubcategory(String name) {
    return '$name · no subcategory';
  }

  @override
  String get byCategory => 'By category';

  @override
  String get trendLast12 => 'Last 12 months';

  @override
  String get trendByMonth => 'Month by month';

  @override
  String get reportBalance => 'Balance';

  @override
  String balanceSaved(String amount) {
    return 'Saved $amount';
  }

  @override
  String balanceSavedShare(String amount, String percent) {
    return 'Saved $amount · $percent of income';
  }

  @override
  String balanceDeficit(String amount) {
    return 'Deficit $amount';
  }

  @override
  String balanceDeficitShare(String amount, String percent) {
    return 'Deficit $amount · $percent over income';
  }

  @override
  String get cashFlow => 'Cash flow';

  @override
  String get flowSavings => 'Savings';

  @override
  String get flowFromSavings => 'From savings';

  @override
  String get otherCategories => 'Other categories';

  @override
  String get allCategories => 'All categories';

  @override
  String detailsOf(String name) {
    return '$name details';
  }

  @override
  String get legendOpensSubcategories => 'opens subcategories';

  @override
  String get legendOpensDetails => 'opens details';

  @override
  String get expensesByCategory => 'Expenses by category';

  @override
  String get yearByYear => 'Year by year';

  @override
  String get deviationFromAverage => 'Deviation from average';

  @override
  String changeFromYear(String year) {
    return 'Change from $year';
  }

  @override
  String get deviationMonthCaption =>
      'Each category\'s expenses against its monthly average over the last 12 months.';

  @override
  String get deviationYearCaption =>
      'Each category\'s expenses against the year before.';

  @override
  String get filter => 'Filter';

  @override
  String get filterOperations => 'Filter operations';

  @override
  String get exitDemo => 'Exit demo';

  @override
  String get lockNow => 'Lock now';

  @override
  String get newOperation => 'New operation';

  @override
  String get demoBanner => 'Demo mode: sample data, not saved.';

  @override
  String get balanceCurrent => 'current';

  @override
  String get balancePlanned => 'planned by month end';

  @override
  String get demoMode => 'Demo mode';

  @override
  String get encryptedOnPhone => 'Data encrypted on the phone';

  @override
  String accountsIncluded(String included, String total, String balance) {
    return '$included of $total included · $balance';
  }

  @override
  String get menuHome => 'Home';

  @override
  String get accounts => 'Accounts';

  @override
  String get categories => 'Categories';

  @override
  String get templates => 'Templates';

  @override
  String get history => 'History';

  @override
  String get recurringOrders => 'Recurring orders';

  @override
  String get plannedOperations => 'Planned operations';

  @override
  String get transfers => 'Transfers';

  @override
  String get backup => 'Backup';

  @override
  String get importExport => 'Import and export';

  @override
  String get settings => 'Settings';

  @override
  String get about => 'About';

  @override
  String get enterPin => 'Enter the PIN';

  @override
  String get onboardingTitle1 => 'Do you know where\nyour money goes?';

  @override
  String get onboardingText1 =>
      'Record expenses and income in a few seconds, with the built-in calculator.';

  @override
  String get onboardingTitle2 =>
      'Keep an eye on spending\nand stay in the black';

  @override
  String get onboardingText2 =>
      'Accounts, categories, recurring orders and planned operations.';

  @override
  String get onboardingTitle3 => 'Analyze the statistics\nand read the reports';

  @override
  String get onboardingText3 =>
      'Monthly and yearly summaries, charts by category and tag.';

  @override
  String get wrongPasswordOrDamaged => 'Wrong password or damaged file.';

  @override
  String invalidFile(String error) {
    return 'Invalid file: $error';
  }

  @override
  String cannotReadFile(String error) {
    return 'Can\'t read the file: $error';
  }

  @override
  String get getStarted => 'Get started';

  @override
  String get restoreABackup => 'Restore a backup';

  @override
  String get tryWithSampleData => 'Try with sample data';

  @override
  String get initialSettings => 'Initial settings';

  @override
  String get selectCurrency => 'Select your currency';

  @override
  String get mainAccountName => 'Main account name';

  @override
  String get moreAccountsHint =>
      'You can add more accounts (for example the credit card) from the “Accounts” menu.';

  @override
  String createPin(String length) {
    return 'Create a $length-digit PIN';
  }

  @override
  String get repeatPin => 'Repeat the PIN';

  @override
  String backupReadCreatePin(String operations, String accounts) {
    return 'Backup read: $operations in $accounts. Now create the PIN to open the app on this phone.';
  }

  @override
  String get pinIntro =>
      'You\'ll need it to open the app. It protects and encrypts your data.';

  @override
  String get pinTooEasy => 'PIN too easy: avoid repeated or sequential digits.';

  @override
  String get pinsDontMatch => 'The PINs don\'t match. Try again.';

  @override
  String get unlockWithFingerprintQuestion => 'Unlock with your fingerprint?';

  @override
  String get pinAlwaysWorks => 'You can always use the PIN too.';

  @override
  String get confirmFingerprintForNummi => 'Confirm your fingerprint for Nummi';

  @override
  String get useFingerprint => 'Use fingerprint';

  @override
  String get pinOnly => 'PIN only';

  @override
  String get noOperationsMatchFilter => 'No operations match the filter.';

  @override
  String get welcomeAddOperation =>
      'Welcome!\nTap the + button to add an operation.';

  @override
  String get filterActive => 'Filter active';

  @override
  String get month => 'Month';

  @override
  String get year => 'Year';

  @override
  String get invalidAmount => 'Invalid amount';

  @override
  String get amountNegative => 'The amount can\'t be negative';

  @override
  String get createAccountFirst => 'Create an account first.';

  @override
  String get noTemplatesShort =>
      'No templates. Tick “Save as template” in an operation.';

  @override
  String get amountZero => 'The amount can\'t be 0.';

  @override
  String get titleEmpty => 'The title can\'t be empty.';

  @override
  String get editingRecurringTitle => 'You\'re editing a recurring order';

  @override
  String get editingRecurringBody =>
      'Apply the changes to all the operations already booked or only to the next ones?';

  @override
  String get applyToFutureOnly => 'Only future';

  @override
  String get futureOperationNotice =>
      'Operation with a future date: you’ll find it in “Planned operations” until that day.';

  @override
  String get operationAdded => 'Operation added';

  @override
  String get operationSaved => 'Operation saved';

  @override
  String get titleOrCategoryRequired => 'Enter at least a title or a category.';

  @override
  String get templateCreated => 'Template created';

  @override
  String get deleteRecurringTitle => 'Delete the recurring order?';

  @override
  String get deleteRecurringBody =>
      'Also delete the operations already booked?';

  @override
  String get deleteAll => 'Delete all';

  @override
  String get keepBooked => 'Keep booked ones';

  @override
  String get deleteOperationTitle => 'Delete the operation?';

  @override
  String get cannotBeUndone => 'This can\'t be undone.';

  @override
  String get newTemplate => 'New template';

  @override
  String get newRecurringOrder => 'New recurring order';

  @override
  String get recurringOrderCreated => 'Recurring order created';

  @override
  String get recurringOrder => 'Recurring order';

  @override
  String get editOperation => 'Edit operation';

  @override
  String get selectCategory => 'Select category';

  @override
  String get enterTitle => 'Enter title';

  @override
  String get addTags => 'Add tags';

  @override
  String get startDate => 'Start date';

  @override
  String get enterNote => 'Enter note';

  @override
  String get saveAsTemplate => 'Save as template';

  @override
  String get frequency => 'Frequency';

  @override
  String get endDate => 'End date';

  @override
  String get noEndDate => 'No end date';

  @override
  String get noEndDateInline => 'no end date';

  @override
  String get templateZeroAmountHint =>
      'If the amount changes every time leave it at 0: you’ll enter it when you use the template.';

  @override
  String get twoAccountsNeeded =>
      'You need at least two accounts for a transfer.';

  @override
  String get chooseDifferentAccounts => 'Choose two different accounts.';

  @override
  String get newTransfer => 'New transfer';

  @override
  String get editTransfer => 'Edit transfer';

  @override
  String get deleteTransferTitle => 'Delete the transfer?';

  @override
  String get deleteTransferBody => 'Both linked operations will be removed.';

  @override
  String get fromAccount => 'From account';

  @override
  String get toAccount => 'To account';

  @override
  String get searchCategory => 'Search category';

  @override
  String categoryGeneral(String name) {
    return '$name (general)';
  }

  @override
  String get orderOwn => 'Order';

  @override
  String get orderAz => 'A-Z';

  @override
  String get favorites => 'Favorites';

  @override
  String get recent => 'Recent';

  @override
  String get favoritesHint => 'Tap the star of a category to have it here.';

  @override
  String get enterName => 'Enter a name.';

  @override
  String get categoryExists => 'A category with this name already exists.';

  @override
  String get newCategory => 'New category';

  @override
  String get editCategory => 'Edit category';

  @override
  String get mainCategory => 'Main category';

  @override
  String get noneMainCategory => 'None (main category)';

  @override
  String get defaultOperationType => 'Default type of operations';

  @override
  String get deleteCategoryTitle => 'Delete the category?';

  @override
  String get deleteCategoryUnused => 'No operation uses it.';

  @override
  String get deleteCategoryChildren =>
      'Its subcategories become main categories and keep their operations.';

  @override
  String get deleteCategoryUncategorize => 'Mark as “uncategorized”';

  @override
  String get deleteCategoryMove => 'Move to another category';

  @override
  String recurringOrdersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recurring orders',
      one: '1 recurring order',
    );
    return '$_temp0';
  }

  @override
  String templatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count templates',
      one: '1 template',
    );
    return '$_temp0';
  }

  @override
  String get archived => 'Archived';

  @override
  String get archiveCategory => 'Archived';

  @override
  String get archiveCategoryHint =>
      'Not offered for new operations; it stays in reports and in the operations already recorded.';

  @override
  String get archivedWithMain => 'Archived together with its main category.';

  @override
  String get categoryShade => 'Shade of the main category\'s colour';

  @override
  String get shadeDarker => 'Darker';

  @override
  String get shadeLighter => 'Lighter';

  @override
  String get shadeSame => 'Same as the main category';

  @override
  String get addAccount => 'Add account';

  @override
  String get accountsHint =>
      'Tick the accounts to include in lists, totals and reports.';

  @override
  String get accountClosed => 'closed';

  @override
  String get setDefaultAccount => 'Set as default account';

  @override
  String get reopen => 'Reopen';

  @override
  String get close => 'Close';

  @override
  String get adjustBalance => 'Adjust balance';

  @override
  String get keepOneAccount => 'At least one account must remain.';

  @override
  String get deleteAccountTitle => 'Delete the account?';

  @override
  String deleteAccountBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Its $count operations and the linked transfers and recurring orders will be deleted too.',
      one: 'Its operation and the linked transfers and recurring orders will be deleted too.',
      zero: 'The linked transfers and recurring orders will be deleted too.',
    );
    return '$_temp0';
  }

  @override
  String get negativeBalanceTitle => 'Negative balance?';

  @override
  String get negativeBalanceBody =>
      'Is the actual balance you entered negative?';

  @override
  String get yesNegative => 'Yes, negative';

  @override
  String adjustBalanceBody(String recorded, String actual, String difference) {
    return 'Recorded balance: $recorded\nActual balance: $actual\nAn operation of $difference will be added.';
  }

  @override
  String get adjust => 'Adjust';

  @override
  String get newAccount => 'New account';

  @override
  String get editAccount => 'Edit account';

  @override
  String get openingAmount => 'Opening amount';

  @override
  String get negative => 'Negative';

  @override
  String get openingDate => 'Opening date';

  @override
  String get currentBalance => 'Current balance';

  @override
  String get noTemplatesLong =>
      'No templates.\nTap + to create one, or tick “Save as template” when you add an operation.';

  @override
  String get deleteTemplateTitle => 'Delete the template?';

  @override
  String get deleteTemplateBody => 'Operations already created don\'t change.';

  @override
  String noPlannedOperations(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: 'No operations planned in the next $months months.',
      one: 'No operations planned in the next month.',
    );
    return '$_temp0';
  }

  @override
  String get allCategorized => 'All operations have a category.';

  @override
  String plannedHorizon(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: 'Next $months months',
      one: 'Next month',
    );
    return '$_temp0';
  }

  @override
  String get sort => 'Sort';

  @override
  String get historyFilter => 'History – filter';

  @override
  String get textFilter => 'Text (title, note, category)';

  @override
  String get criteria => 'Criteria';

  @override
  String get amountFrom => 'Amount from';

  @override
  String get amountTo => 'Amount to';

  @override
  String get noRecurringOrders =>
      'No recurring orders.\nTap + to create one, or tick “Recurring order” when you add an operation.';

  @override
  String get recurringEnded => 'Ended';

  @override
  String nextRun(String date) {
    return 'Next run: $date';
  }

  @override
  String get noTransfers => 'No transfers between accounts.';

  @override
  String saveFileTitle(String name) {
    return 'Save $name';
  }

  @override
  String savedFile(String name) {
    return 'Saved: $name';
  }

  @override
  String operationFailed(String error) {
    return 'Operation failed: $error';
  }

  @override
  String get backupPassword => 'Backup password';

  @override
  String get backupPasswordHint =>
      'The backup is encrypted: without this password nobody can read it, not even you. Keep it safe.';

  @override
  String get password => 'Password';

  @override
  String get repeatPassword => 'Repeat the password';

  @override
  String passwordMinLength(String length) {
    return 'At least $length characters.';
  }

  @override
  String get passwordsDontMatch => 'The passwords don\'t match.';

  @override
  String get restoreBackupQuestion => 'Restore the backup?';

  @override
  String get restoreBackupReplaces =>
      'The current data will be replaced by the backup\'s.';

  @override
  String get restore => 'Restore';

  @override
  String get backupRestored => 'Backup restored';

  @override
  String get createBackup => 'Create backup';

  @override
  String get createBackupText =>
      'A complete, encrypted copy of your data, protected by a password you choose.';

  @override
  String get saveToFolder => 'Save to a folder';

  @override
  String get createAndSend => 'Create and send';

  @override
  String get restoreBackup => 'Restore backup';

  @override
  String get restoreBackupText =>
      'Choose a Nummi backup file (.nummi). Backups (.mfb) made before the name change work too. The current data will be replaced.';

  @override
  String get chooseFile => 'Choose file';

  @override
  String get backupNotInDemo => 'Backup is not available in demo mode.';

  @override
  String get exportCsvQuestion => 'Export to CSV?';

  @override
  String get exportCsvWarning =>
      'The CSV file is NOT encrypted: whoever receives it can read the operations. Share it only with people you trust.';

  @override
  String get export => 'Export';

  @override
  String get import => 'Import';

  @override
  String get allIncludedAccounts => 'All included accounts';

  @override
  String exportInfo(String operations, String columns) {
    return '$operations · columns separated by “;”: $columns. Transfers and opening balances are not exported.';
  }

  @override
  String get exportToFolder => 'Export to a folder';

  @override
  String get exportAndSend => 'Export and send';

  @override
  String importInfo(String columns) {
    return 'Import a CSV file exported by this app or with the same layout. Columns separated by “;”: $columns. Missing categories, main categories and accounts are created; rows already present are skipped. Transfers and opening balances are not in the file: add them by hand or set the accounts’ opening balance.';
  }

  @override
  String get chooseCsvFile => 'Choose CSV file';

  @override
  String get preview => 'Preview';

  @override
  String validRows(String count) {
    return 'Valid rows: $count';
  }

  @override
  String invalidRows(String count) {
    return 'Invalid rows: $count';
  }

  @override
  String duplicateRows(String count) {
    return 'Already present (skipped): $count';
  }

  @override
  String importedOperations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $count operations',
      one: 'Imported 1 operation',
    );
    return '$_temp0';
  }

  @override
  String get currentPin => 'Current PIN';

  @override
  String newPin(String length) {
    return 'New $length-digit PIN';
  }

  @override
  String get repeatNewPin => 'Repeat the new PIN';

  @override
  String get pinUpdated => 'PIN updated';

  @override
  String get disablePinQuestion => 'Turn off the PIN?';

  @override
  String get disablePinWarning =>
      'The app will open without asking anything: anyone with your unlocked phone will be able to see your data. The data stays encrypted in the phone memory anyway.';

  @override
  String get turnOff => 'Turn off';

  @override
  String get pinTurnedOff => 'PIN turned off';

  @override
  String get pinTurnedOn => 'PIN turned on';

  @override
  String get general => 'General';

  @override
  String get currency => 'Currency';

  @override
  String get firstDayOfMonth => 'First day of the month';

  @override
  String get firstDayOfMonthHint => 'Useful if you get paid mid-month';

  @override
  String get theme => 'Theme';

  @override
  String get mainScreen => 'Main screen';

  @override
  String get categoryFirstLine => 'Category on the first line';

  @override
  String get hideTags => 'Hide tags';

  @override
  String get excludeTransfers => 'Exclude transfers from statistics';

  @override
  String get netByCategory => 'Group expenses and incomes by category';

  @override
  String get netByCategoryHint =>
      'Overview and Report show each category once, with its balance for the period';

  @override
  String get titleFromCategory => 'Title = category name if empty';

  @override
  String get titleRequired => 'Title required';

  @override
  String get monthsAhead => 'Months ahead to show';

  @override
  String get security => 'Security';

  @override
  String get requirePin => 'Require the PIN';

  @override
  String get pinOnText =>
      'On: the PIN (or fingerprint) is needed to open the app';

  @override
  String get pinOffText =>
      'Off: anyone with the unlocked phone can open the app';

  @override
  String get changePin => 'Change PIN';

  @override
  String get fingerprintUnlock => 'Fingerprint unlock';

  @override
  String get turnOnPinFirst => 'Turn on the PIN first';

  @override
  String get pinStillValid => 'The PIN always works too';

  @override
  String get noFingerprintSettingsHint =>
      'No fingerprint enrolled on the phone: add one in Android Settings › Security, then come back here';

  @override
  String get askPinAgain => 'Ask for the PIN again';

  @override
  String get askPinAgainHint =>
      'When you leave the app, lock the phone or don\'t use it';

  @override
  String get immediately => 'Immediately';

  @override
  String afterMinutes(String minutes) {
    return 'After $minutes min';
  }

  @override
  String get securityInfo =>
      'Data is encrypted (XChaCha20-Poly1305) with a key kept by the phone (Android Keystore). The PIN is not stored: only an Argon2id hash of it is kept. After 5 wrong PINs the app waits 30 s, then longer and longer. No ads. The app goes online only if you connect Google Drive, and only to save and restore backups, encrypted with your backup password, on your Google Drive.';

  @override
  String version(String version) {
    return 'Version $version';
  }

  @override
  String get aboutText =>
      'Personal finance app that works like a classic expense manager: operations, accounts, categories with subcategories, templates, recurring orders, planned operations, transfers, reports, backup and CSV. Everything stays on the phone, encrypted, with optional encrypted backups on your Google Drive.';

  @override
  String get googleDrive => 'Google Drive';

  @override
  String get driveBackupText =>
      'Keep encrypted copies of your data in a \"Nummi\" folder on your Google Drive. Nummi can only see the files it creates there.';

  @override
  String get connectDrive => 'Connect Google Drive';

  @override
  String get disconnectDrive => 'Disconnect';

  @override
  String get disconnectDriveQuestion => 'Disconnect Google Drive?';

  @override
  String get disconnectDriveText =>
      'Automatic backups stop. The backups already on Drive stay there.';

  @override
  String driveConnectedAs(String email) {
    return 'Connected as $email';
  }

  @override
  String get driveNotConnected => 'Not connected';

  @override
  String get automaticBackup => 'Automatic backup';

  @override
  String get automaticBackupHint =>
      'When you leave the app, if your data changed';

  @override
  String get driveAutoOff => 'Automatic backup off';

  @override
  String get backupFrequency => 'Frequency';

  @override
  String get freqEveryChange => 'At every change';

  @override
  String get freqDaily => 'Daily';

  @override
  String get freqWeekly => 'Weekly';

  @override
  String get freqMonthly => 'Monthly';

  @override
  String get backUpNow => 'Back up now';

  @override
  String lastBackupAt(String when) {
    return 'Last backup: $when';
  }

  @override
  String get noDriveBackupYet => 'No backup on Drive yet';

  @override
  String get driveNoConnection => 'no internet connection';

  @override
  String driveError(String error) {
    return 'Google Drive: $error';
  }

  @override
  String driveLastAttemptFailed(String error) {
    return 'Last attempt failed: $error. Nummi tries again next time.';
  }

  @override
  String get driveReconnect =>
      'Google refused the access: connect Google Drive again';

  @override
  String get reconnectDrive => 'Reconnect';

  @override
  String get restoreFromDrive => 'Restore from Google Drive';

  @override
  String get chooseDriveBackup => 'Choose a backup';

  @override
  String get noDriveBackups => 'No backups in the Nummi folder on Drive';

  @override
  String sizeKb(String size) {
    return '$size KB';
  }

  @override
  String get changeBackupPassword => 'Change backup password';

  @override
  String get backupPasswordChanged => 'The next backups use the new password';

  @override
  String get driveBackupDone => 'Backup saved to Google Drive';

  @override
  String get driveBackupSettings => 'Google Drive backup';

  @override
  String get enableDriveAfterRestoreQuestion => 'Turn on automatic backup?';

  @override
  String get enableDriveAfterRestoreText =>
      'Nummi will keep backing up to this Google Drive with the password you just used.';

  @override
  String get turnOn => 'Turn on';

  @override
  String get driveBusy => 'A backup is already in progress';

  @override
  String get driveRevokeFailed =>
      'Disconnected on this phone. To remove Nummi\'s access completely, open your Google account › Security › Third-party access.';

  @override
  String get driveAutoNotEnabled =>
      'Automatic backup could not be turned on: turn it on from Backup';
}
