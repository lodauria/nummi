// Data model and money rules (see MECHANICS.md).

import 'package:flutter/material.dart';

import 'l10n/l10n.dart';

enum OpType { expense, income }

/// Special categories the app creates itself (transfer, opening balance, adjustment).
enum SpecialCat { none, transfer, openingBalance, adjustment }

extension SpecialCatX on SpecialCat {
  /// Name in the current language. Special categories are always shown with it, whatever
  /// language they were created in.
  String get label => switch (this) {
        SpecialCat.transfer => appText.specialTransfer,
        SpecialCat.openingBalance => appText.specialOpeningBalance,
        SpecialCat.adjustment => appText.specialAdjustment,
        SpecialCat.none => '',
      };
}

/// The 11 repeat intervals of recurring orders.
enum Frequency { daily, weekly, twoWeeks, threeWeeks, monthly, twoMonths, threeMonths, fourMonths, sixMonths, yearly, twoYears }

extension FrequencyX on Frequency {
  String get label => switch (this) {
        Frequency.daily => appText.frequencyDaily,
        Frequency.weekly => appText.frequencyWeekly,
        Frequency.twoWeeks => appText.frequencyTwoWeeks,
        Frequency.threeWeeks => appText.frequencyThreeWeeks,
        Frequency.monthly => appText.frequencyMonthly,
        Frequency.twoMonths => appText.frequencyTwoMonths,
        Frequency.threeMonths => appText.frequencyThreeMonths,
        Frequency.fourMonths => appText.frequencyFourMonths,
        Frequency.sixMonths => appText.frequencySixMonths,
        Frequency.yearly => appText.frequencyYearly,
        Frequency.twoYears => appText.frequencyTwoYears,
      };

  /// (days, months) step of the interval.
  (int, int) get step => const {
        Frequency.daily: (1, 0),
        Frequency.weekly: (7, 0),
        Frequency.twoWeeks: (14, 0),
        Frequency.threeWeeks: (21, 0),
        Frequency.monthly: (0, 1),
        Frequency.twoMonths: (0, 2),
        Frequency.threeMonths: (0, 3),
        Frequency.fourMonths: (0, 4),
        Frequency.sixMonths: (0, 6),
        Frequency.yearly: (0, 12),
        Frequency.twoYears: (0, 24),
      }[this]!;
}

enum SortBy { dateDesc, dateAsc, amountDesc, amountAsc, titleAz, titleZa, categoryAz, categoryZa }

extension SortByX on SortBy {
  String get label => switch (this) {
        SortBy.dateDesc => appText.sortDateDesc,
        SortBy.dateAsc => appText.sortDateAsc,
        SortBy.amountDesc => appText.sortAmountDesc,
        SortBy.amountAsc => appText.sortAmountAsc,
        SortBy.titleAz => appText.sortTitleAz,
        SortBy.titleZa => appText.sortTitleZa,
        SortBy.categoryAz => appText.sortCategoryAz,
        SortBy.categoryZa => appText.sortCategoryZa,
      };
}

const palette = <int>[
  0xFFE91E63, 0xFF4CAF50, 0xFF3F51B5, 0xFF03A9F4, 0xFF9C27B0, 0xFFFF9800, 0xFFF44336, 0xFFFFEB3B,
  0xFF009688, 0xFF795548, 0xFF607D8B, 0xFF8BC34A, 0xFF00BCD4, 0xFF673AB7, 0xFFFF5722, 0xFFCDDC39,
];

/// The [palette] colour closest to [color] (main categories always use a palette colour).
int nearestPaletteColor(int color) {
  if (palette.contains(color)) return color;
  int dist(int a) {
    final c = Color(a), t = Color(color);
    final dr = c.r - t.r, dg = c.g - t.g, db = c.b - t.b;
    return ((dr * dr + dg * dg + db * db) * 1e6).round();
  }
  return palette.reduce((a, b) => dist(a) <= dist(b) ? a : b);
}

/// Subcategory shades go from -[maxShade] (darkest) to +[maxShade] (lightest); 0 = the main
/// category's own colour.
const maxShade = 4;

/// [base] made lighter (shade > 0) or darker (shade < 0), keeping its hue.
int shadeColor(int base, int shade) {
  if (shade == 0) return base;
  final hsl = HSLColor.fromColor(Color(base));
  final t = shade.clamp(-maxShade, maxShade) / (maxShade + 1);
  final l = hsl.lightness;
  final shaded = t > 0 ? l + (0.95 - l) * t : l + (l - 0.08) * t;
  return hsl.withLightness(shaded.clamp(0.0, 1.0)).toColor().toARGB32();
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime today() => dateOnly(DateTime.now());
String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime parseIso(String s) => dateOnly(DateTime.parse(s));
int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

DateTime addMonths(DateTime date, int months, int anchorDay) {
  final total = date.year * 12 + (date.month - 1) + months;
  final y = total ~/ 12;
  final m = total % 12 + 1;
  return DateTime(y, m, anchorDay.clamp(1, daysInMonth(y, m)));
}

DateTime advance(DateTime date, Frequency f, int anchorDay) {
  final (days, months) = f.step;
  if (months == 0) return DateTime(date.year, date.month, date.day + days);
  return addMonths(date, months, anchorDay);
}

/// A period [start, end] inclusive.
class Period {
  final DateTime start;
  final DateTime end;
  const Period(this.start, this.end);
  bool contains(DateTime d) => !d.isBefore(start) && !d.isAfter(end);

  /// Counted in UTC, where every day lasts 24 hours (no clock changes).
  int get days =>
      DateTime.utc(end.year, end.month, end.day).difference(DateTime.utc(start.year, start.month, start.day)).inDays + 1;

  /// Views stop at the period containing today: the next one may be shown only if this one
  /// ended before [now]. Future operations are listed in "Operazioni programmate" instead.
  bool hasNextUpTo(DateTime now) => end.isBefore(now);

  /// Views start at the period containing the first operation ([first], null = none yet).
  bool hasPreviousFrom(DateTime? first) => first != null && first.isBefore(start);
}

/// The "month" containing [d], starting on [firstDay] (setting "Primo giorno di mese").
Period monthPeriod(DateTime d, int firstDay) {
  final fd = firstDay.clamp(1, 28);
  var start = DateTime(d.year, d.month, fd);
  if (d.isBefore(start)) start = DateTime(d.year, d.month - 1, fd);
  final end = DateTime(start.year, start.month + 1, fd - 1);
  return Period(start, end);
}

class Account {
  int id;
  String name;
  int openingCents;
  DateTime openingDate;
  bool included; // checkbox in the accounts list: counted in totals and lists
  bool closed;
  int color;
  Account({required this.id, required this.name, this.openingCents = 0, required this.openingDate, this.included = true, this.closed = false, this.color = 0xFF009588});
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'opening': openingCents, 'openingDate': isoDate(openingDate), 'included': included, 'closed': closed, 'color': color};
  factory Account.fromJson(Map<String, dynamic> j) => Account(
        id: j['id'],
        name: j['name'],
        openingCents: j['opening'] ?? 0,
        openingDate: parseIso(j['openingDate'] ?? isoDate(today())),
        included: j['included'] ?? true,
        closed: j['closed'] ?? false,
        color: j['color'] ?? 0xFF009588,
      );
}

class Category {
  int id;
  String name;
  int? parent;
  /// Palette colour of a main category. A subcategory shows its parent's colour with [shade]
  /// applied ([Data.categoryColor]); its own [color] just mirrors the parent's.
  int color;
  /// Lighter (> 0) or darker (< 0) variant of the parent's colour; subcategories only.
  int shade;
  OpType defaultType;
  bool favorite;
  /// Archived: kept in lists and reports, but not offered for new operations.
  bool archived;
  SpecialCat special;
  int order;
  DateTime? lastUsed;
  Category({
    required this.id,
    required this.name,
    this.parent,
    required this.color,
    this.shade = 0,
    this.defaultType = OpType.expense,
    this.favorite = false,
    this.archived = false,
    this.special = SpecialCat.none,
    this.order = 0,
    this.lastUsed,
  });
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'parent': parent,
        'color': color,
        'shade': shade,
        'type': defaultType.name,
        'fav': favorite,
        'archived': archived,
        'special': special.name,
        'order': order,
        'lastUsed': lastUsed == null ? null : isoDate(lastUsed!),
      };
  factory Category.fromJson(Map<String, dynamic> j) => Category(
        id: j['id'],
        name: j['name'],
        parent: j['parent'],
        color: j['color'],
        shade: j['shade'] ?? 0,
        defaultType: OpType.values.byName(j['type'] ?? 'expense'),
        favorite: j['fav'] ?? false,
        archived: j['archived'] ?? false,
        special: SpecialCat.values.byName(j['special'] ?? 'none'),
        order: j['order'] ?? 0,
        lastUsed: j['lastUsed'] == null ? null : parseIso(j['lastUsed']),
      );
}

/// An operation ("operazione"): one expense or income.
class Operation {
  int id;
  OpType type;
  int amountCents; // always positive
  int? category;
  String title;
  List<String> tags;
  DateTime date;
  String note;
  int account;
  int? recurring; // generated by this recurring order
  int? transfer; // half of this transfer
  Operation({
    required this.id,
    required this.type,
    required this.amountCents,
    this.category,
    this.title = '',
    List<String>? tags,
    required this.date,
    this.note = '',
    required this.account,
    this.recurring,
    this.transfer,
  }) : tags = tags ?? [];
  int get signed => type == OpType.income ? amountCents : -amountCents;
  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'amount': amountCents,
        'category': category,
        'title': title,
        'tags': tags,
        'date': isoDate(date),
        'note': note,
        'account': account,
        'recurring': recurring,
        'transfer': transfer,
      };
  factory Operation.fromJson(Map<String, dynamic> j) => Operation(
        id: j['id'],
        type: OpType.values.byName(j['type']),
        amountCents: j['amount'],
        category: j['category'],
        title: j['title'] ?? '',
        tags: [for (final t in (j['tags'] ?? [])) t as String],
        date: parseIso(j['date']),
        note: j['note'] ?? '',
        account: j['account'],
        recurring: j['recurring'],
        transfer: j['transfer'],
      );
}

/// A transfer between two accounts ("Trasferimenti"); stored as two linked operations.
class Transfer {
  int id;
  int from;
  int to;
  int amountCents;
  String title;
  DateTime date;
  Transfer({required this.id, required this.from, required this.to, required this.amountCents, this.title = '', required this.date});
  Map<String, dynamic> toJson() => {'id': id, 'from': from, 'to': to, 'amount': amountCents, 'title': title, 'date': isoDate(date)};
  factory Transfer.fromJson(Map<String, dynamic> j) =>
      Transfer(id: j['id'], from: j['from'], to: j['to'], amountCents: j['amount'], title: j['title'] ?? '', date: parseIso(j['date']));
}

class Template {
  int id;
  OpType type;
  int amountCents;
  int? category;
  String title;
  List<String> tags;
  String note;
  int? account;
  Template({required this.id, required this.type, required this.amountCents, this.category, this.title = '', List<String>? tags, this.note = '', this.account})
      : tags = tags ?? [];
  Map<String, dynamic> toJson() =>
      {'id': id, 'type': type.name, 'amount': amountCents, 'category': category, 'title': title, 'tags': tags, 'note': note, 'account': account};
  factory Template.fromJson(Map<String, dynamic> j) => Template(
        id: j['id'],
        type: OpType.values.byName(j['type']),
        amountCents: j['amount'],
        category: j['category'],
        title: j['title'] ?? '',
        tags: [for (final t in (j['tags'] ?? [])) t as String],
        note: j['note'] ?? '',
        account: j['account'],
      );
}

/// A recurring order ("Ordine ricorrente"): its occurrences are created as operations up to
/// the planning horizon; future ones show up as planned operations.
class RecurringOrder {
  int id;
  OpType type;
  int amountCents;
  int? category;
  String title;
  List<String> tags;
  String note;
  int account;
  Frequency frequency;
  DateTime start;
  DateTime? end;
  DateTime nextDate; // next occurrence not yet created
  RecurringOrder({
    required this.id,
    required this.type,
    required this.amountCents,
    this.category,
    this.title = '',
    List<String>? tags,
    this.note = '',
    required this.account,
    required this.frequency,
    required this.start,
    this.end,
    required this.nextDate,
  }) : tags = tags ?? [];
  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'amount': amountCents,
        'category': category,
        'title': title,
        'tags': tags,
        'note': note,
        'account': account,
        'frequency': frequency.name,
        'start': isoDate(start),
        'end': end == null ? null : isoDate(end!),
        'next': isoDate(nextDate),
      };
  factory RecurringOrder.fromJson(Map<String, dynamic> j) => RecurringOrder(
        id: j['id'],
        type: OpType.values.byName(j['type']),
        amountCents: j['amount'],
        category: j['category'],
        title: j['title'] ?? '',
        tags: [for (final t in (j['tags'] ?? [])) t as String],
        note: j['note'] ?? '',
        account: j['account'],
        frequency: Frequency.values.byName(j['frequency']),
        start: parseIso(j['start']),
        end: j['end'] == null ? null : parseIso(j['end']),
        nextDate: parseIso(j['next']),
      );
}

class Settings {
  String currency;
  ThemeMode themeMode;
  int firstDayOfMonth; // "Primo giorno di mese", default 1
  bool excludeTransfersFromStats; // default on
  /// Statistics show each main category once, as an expense or an income by its balance in the
  /// period; off = its expenses and incomes are counted separately. Default on.
  bool netByCategory;
  bool categoryFirstLine; // "Categoria in prima linea"
  bool hideTags;
  bool titleFromCategory; // default title = category name
  bool titleRequired;
  int plannedMonthsAhead; // "Numero massimo di mesi in avanti", default 12
  /// Minutes the app may stay in background (or untouched) before the PIN is asked again;
  /// 0 = as soon as the app is left or the phone is locked.
  int autoLockMinutes;
  int? defaultAccount; // "Indichi come conto corrente"
  bool onboarded;
  Settings({
    this.currency = '€',
    this.themeMode = ThemeMode.system,
    this.firstDayOfMonth = 1,
    this.excludeTransfersFromStats = true,
    this.netByCategory = true,
    this.categoryFirstLine = false,
    this.hideTags = false,
    this.titleFromCategory = false,
    this.titleRequired = false,
    this.plannedMonthsAhead = 12,
    this.autoLockMinutes = 0,
    this.defaultAccount,
    this.onboarded = false,
  });
  Map<String, dynamic> toJson() => {
        'currency': currency,
        'theme': themeMode.name,
        'firstDay': firstDayOfMonth,
        'exclTransfers': excludeTransfersFromStats,
        'netByCategory': netByCategory,
        'catFirst': categoryFirstLine,
        'hideTags': hideTags,
        'titleFromCat': titleFromCategory,
        'titleRequired': titleRequired,
        'plannedMonths': plannedMonthsAhead,
        'lockDelay': autoLockMinutes,
        'defaultAccount': defaultAccount,
        'onboarded': onboarded,
      };
  factory Settings.fromJson(Map<String, dynamic> j) => Settings(
        currency: j['currency'] ?? '€',
        themeMode: ThemeMode.values.byName(j['theme'] ?? 'system'),
        firstDayOfMonth: j['firstDay'] ?? 1,
        excludeTransfersFromStats: j['exclTransfers'] ?? true,
        netByCategory: j['netByCategory'] ?? true,
        categoryFirstLine: j['catFirst'] ?? false,
        hideTags: j['hideTags'] ?? false,
        titleFromCategory: j['titleFromCat'] ?? false,
        titleRequired: j['titleRequired'] ?? false,
        plannedMonthsAhead: j['plannedMonths'] ?? 12,
        autoLockMinutes: j['lockDelay'] ?? 0,
        defaultAccount: j['defaultAccount'],
        onboarded: j['onboarded'] ?? false,
      );
}

/// Filter used by history, export and, shared, by the three tabs ("Cronologia – filtro").
class OpFilter {
  bool expenses = true;
  bool incomes = true;
  int? category;
  int? account;
  DateTime? from;
  DateTime? to;
  int? minCents;
  int? maxCents;
  String tag = '';
  String text = '';
  bool get active => !expenses || !incomes || category != null || account != null || from != null || to != null || minCents != null || maxCents != null || tag.isNotEmpty || text.isNotEmpty;
  void clear() {
    expenses = incomes = true;
    category = account = minCents = maxCents = null;
    from = to = null;
    tag = text = '';
  }
}

class Data {
  int nextId = 1;
  List<Account> accounts = [];
  List<Category> categories = [];
  List<Operation> operations = [];
  List<Transfer> transfers = [];
  List<Template> templates = [];
  List<RecurringOrder> recurring = [];
  Settings settings = Settings();

  /// Limits the statistics ([statOps]); only set on the views made by [filteredBy].
  OpFilter? statFilter;

  Data();

  /// A read-only view of this data whose statistics only count the operations matching [f].
  /// It shares every list with the original: never edit or save it.
  Data filteredBy(OpFilter f) {
    if (!f.active) return this;
    return Data()
      ..nextId = nextId
      ..accounts = accounts
      ..categories = categories
      ..operations = operations
      ..transfers = transfers
      ..templates = templates
      ..recurring = recurring
      ..settings = settings
      ..statFilter = f;
  }

  int newId() => nextId++;

  /// Fresh data: one account and the default category tree, named in the current language.
  factory Data.withDefaults({String? accountName}) {
    final d = Data();
    d.accounts.add(Account(id: d.newId(), name: accountName ?? appText.defaultAccountName, openingDate: today()));
    d.settings.defaultAccount = d.accounts.first.id;
    var order = 0;
    final names = defaultCategoryNames();
    for (var i = 0; i < defaultCategoryTree.length; i++) {
      final (type, color, incomeSubs) = defaultCategoryTree[i];
      final (name, subs) = names[i];
      final id = d.newId();
      d.categories.add(Category(id: id, name: name, color: color, defaultType: type, order: order++));
      for (final (j, s) in subs.indexed) {
        final subType = incomeSubs.contains(j) ? OpType.income : type;
        d.categories.add(Category(id: d.newId(), name: s, parent: id, color: color, defaultType: subType, order: order++));
      }
    }
    // Special categories (SpecialCategoryType): transfer, opening balance, balance adjustment.
    for (final (special, color) in [
      (SpecialCat.transfer, 0xFF3F51B5),
      (SpecialCat.openingBalance, 0xFF607D8B),
      (SpecialCat.adjustment, 0xFF795548),
    ]) {
      d.categories.add(Category(id: d.newId(), name: special.label, color: color, special: special, order: order++));
    }
    return d;
  }

  Map<String, dynamic> toJson() => {
        'version': 2,
        'nextId': nextId,
        'accounts': accounts.map((e) => e.toJson()).toList(),
        'categories': categories.map((e) => e.toJson()).toList(),
        'operations': operations.map((e) => e.toJson()).toList(),
        'transfers': transfers.map((e) => e.toJson()).toList(),
        'templates': templates.map((e) => e.toJson()).toList(),
        'recurring': recurring.map((e) => e.toJson()).toList(),
        'settings': settings.toJson(),
      };

  factory Data.fromJson(Map<String, dynamic> j) {
    final d = Data();
    d.nextId = j['nextId'] ?? 1;
    d.accounts = [for (final e in j['accounts'] ?? []) Account.fromJson(e)];
    d.categories = [for (final e in j['categories'] ?? []) Category.fromJson(e)];
    d.operations = [for (final e in j['operations'] ?? []) Operation.fromJson(e)];
    d.transfers = [for (final e in j['transfers'] ?? []) Transfer.fromJson(e)];
    d.templates = [for (final e in j['templates'] ?? []) Template.fromJson(e)];
    d.recurring = [for (final e in j['recurring'] ?? []) RecurringOrder.fromJson(e)];
    d.settings = Settings.fromJson(j['settings'] ?? {});
    d.normalizeCategoryColors();
    d.sort();
    return d;
  }

  /// Main categories get a palette colour and subcategories mirror their parent's, so every
  /// colour can be chosen again in the category form (older data could hold any colour).
  void normalizeCategoryColors() {
    for (final c in categories) {
      final p = category(c.parent);
      if (p == null) {
        c.color = nearestPaletteColor(c.color);
        c.shade = 0;
      }
    }
    for (final c in categories) {
      final p = category(c.parent);
      if (p != null) {
        c.color = p.color;
        c.shade = c.shade.clamp(-maxShade, maxShade);
      }
    }
  }

  void sort() => operations.sort((a, b) {
        final c = b.date.compareTo(a.date);
        return c != 0 ? c : b.id.compareTo(a.id);
      });

  Account? account(int? id) => id == null ? null : accounts.where((a) => a.id == id).firstOrNull;
  Category? category(int? id) => id == null ? null : categories.where((c) => c.id == id).firstOrNull;
  Category? special(SpecialCat s) => categories.where((c) => c.special == s).firstOrNull;
  String accountName(int? id) => account(id)?.name ?? '—';
  String categoryName(int? id) {
    final c = category(id);
    if (c == null) return appText.uncategorized;
    return c.special == SpecialCat.none ? c.name : c.special.label;
  }

  /// "Parent › Child" for sub-categories.
  String categoryPath(int? id) {
    final c = category(id);
    if (c == null) return appText.uncategorized;
    final p = category(c.parent);
    return p == null ? categoryName(id) : '${p.name} › ${c.name}';
  }

  /// Top-level category of [id] (for grouping and charts).
  int? rootCategory(int? id) {
    final c = category(id);
    if (c == null) return null;
    return c.parent ?? c.id;
  }

  /// Shown colour: a main category's palette colour, or a subcategory's shade of its parent's.
  int categoryColor(int? id) {
    final c = category(id);
    if (c == null) return 0xFF9E9E9E;
    final p = category(c.parent);
    return p == null ? c.color : shadeColor(p.color, c.shade);
  }

  /// Archived, by itself or through its main category: not offered for new operations.
  bool isArchived(Category c) => c.archived || (category(c.parent)?.archived ?? false);

  List<Category> children(int? parent) =>
      categories.where((c) => c.parent == parent && c.special == SpecialCat.none).toList()..sort((a, b) => a.order.compareTo(b.order));

  Set<int> get includedAccounts => accounts.where((a) => a.included).map((a) => a.id).toSet();

  bool isTransferOp(Operation o) => o.transfer != null;

  /// Operations visible in lists and totals: in included accounts.
  Iterable<Operation> visibleOps() {
    final inc = includedAccounts;
    return operations.where((o) => inc.contains(o.account));
  }

  /// Visible operations dated up to [now] (default today): what lists, totals and reports show.
  /// Later ones are only in [plannedOps].
  Iterable<Operation> bookedOps({DateTime? now}) {
    final day = now ?? today();
    return visibleOps().where((o) => !o.date.isAfter(day));
  }

  /// Date of the earliest booked operation, where the period arrows stop going back; null when
  /// there is none.
  DateTime? firstOperationDate({DateTime? now}) {
    DateTime? first;
    for (final o in bookedOps(now: now)) {
      if (first == null || o.date.isBefore(first)) first = o.date;
    }
    return first;
  }

  /// Operations counted in statistics: booked ones matching [statFilter], transfers excluded
  /// when the setting says so.
  Iterable<Operation> statOps({DateTime? now}) {
    final f = statFilter;
    return bookedOps(now: now).where((o) => !(settings.excludeTransfersFromStats && isTransferOp(o)) && (f == null || matchesFilter(f, o)));
  }

  /// Where statistics start: the first booked operation of all, or the start date of
  /// [statFilter] when later.
  DateTime? firstStatDate({DateTime? now}) {
    final first = firstOperationDate(now: now);
    final from = statFilter?.from;
    return first != null && from != null && from.isAfter(first) ? from : first;
  }

  /// Balance of one account on a day (opening amount + every operation up to that day).
  int accountBalance(int accountId, {DateTime? at}) {
    final a = account(accountId);
    if (a == null) return 0;
    final day = at ?? today();
    var b = a.openingDate.isAfter(day) ? 0 : a.openingCents;
    for (final o in operations) {
      if (o.account == accountId && !o.date.isAfter(day)) b += o.signed;
    }
    return b;
  }

  /// "corrente": balance of included accounts today.
  int currentBalance() => accounts.where((a) => a.included).fold(0, (s, a) => s + accountBalance(a.id));


  /// Income − expense per top-level category in a period.
  Map<int?, int> _categoryNets(Period p, DateTime? now) {
    final map = <int?, int>{};
    for (final o in statOps(now: now)) {
      if (!p.contains(o.date)) continue;
      final k = rootCategory(o.category);
      map[k] = (map[k] ?? 0) + o.signed;
    }
    return map;
  }

  /// (income, expense) in a period, statistics rules: the sums of [byCategory].
  (int, int) totals(Period p, {DateTime? now}) {
    var inc = 0, exp = 0;
    if (settings.netByCategory) {
      for (final net in _categoryNets(p, now).values) {
        net > 0 ? inc += net : exp -= net;
      }
      return (inc, exp);
    }
    for (final o in statOps(now: now)) {
      if (p.contains(o.date)) {
        if (o.type == OpType.income) {
          inc += o.amountCents;
        } else {
          exp += o.amountCents;
        }
      }
    }
    return (inc, exp);
  }

  /// Amount per top-level category in a period for one type, largest first. With
  /// [Settings.netByCategory] a category is only on the side of its balance, or on none at zero.
  List<(int?, int)> byCategory(Period p, OpType type, {DateTime? now}) {
    final map = <int?, int>{};
    if (settings.netByCategory) {
      _categoryNets(p, now).forEach((k, net) {
        final amount = type == OpType.income ? net : -net;
        if (amount > 0) map[k] = amount;
      });
    } else {
      for (final o in statOps(now: now)) {
        if (o.type == type && p.contains(o.date)) {
          final k = rootCategory(o.category);
          map[k] = (map[k] ?? 0) + o.amountCents;
        }
      }
    }
    final list = map.entries.map((e) => (e.key, e.value)).toList()..sort((a, b) => b.$2.compareTo(a.$2));
    return list;
  }

  List<String> allTags() {
    final s = <String>{};
    for (final o in operations) {
      s.addAll(o.tags);
    }
    return s.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  bool matchesFilter(OpFilter f, Operation o) {
    if (o.type == OpType.expense && !f.expenses) return false;
    if (o.type == OpType.income && !f.incomes) return false;
    if (f.category != null && o.category != f.category && rootCategory(o.category) != f.category) return false;
    if (f.account != null && o.account != f.account) return false;
    if (f.from != null && o.date.isBefore(f.from!)) return false;
    if (f.to != null && o.date.isAfter(f.to!)) return false;
    if (f.minCents != null && o.amountCents < f.minCents!) return false;
    if (f.maxCents != null && o.amountCents > f.maxCents!) return false;
    if (f.tag.isNotEmpty && !o.tags.any((t) => t.toLowerCase() == f.tag.toLowerCase())) return false;
    final q = f.text.toLowerCase();
    return q.isEmpty || o.title.toLowerCase().contains(q) || o.note.toLowerCase().contains(q) || categoryName(o.category).toLowerCase().contains(q);
  }

  /// Operations matching [f]. With [until], later ones are left out (lists on screen stop at
  /// today); without it every operation is considered (CSV export).
  List<Operation> filtered(OpFilter f, {SortBy sort = SortBy.dateDesc, DateTime? until}) {
    final list = visibleOps().where((o) => !(until != null && o.date.isAfter(until)) && matchesFilter(f, o)).toList();
    int byTitle(Operation a, Operation b) => a.title.toLowerCase().compareTo(b.title.toLowerCase());
    int byCat(Operation a, Operation b) => categoryName(a.category).toLowerCase().compareTo(categoryName(b.category).toLowerCase());
    list.sort(switch (sort) {
      SortBy.dateDesc => (a, b) => b.date.compareTo(a.date) != 0 ? b.date.compareTo(a.date) : b.id.compareTo(a.id),
      SortBy.dateAsc => (a, b) => a.date.compareTo(b.date) != 0 ? a.date.compareTo(b.date) : a.id.compareTo(b.id),
      SortBy.amountDesc => (a, b) => b.amountCents.compareTo(a.amountCents),
      SortBy.amountAsc => (a, b) => a.amountCents.compareTo(b.amountCents),
      SortBy.titleAz => byTitle,
      SortBy.titleZa => (a, b) => byTitle(b, a),
      SortBy.categoryAz => byCat,
      SortBy.categoryZa => (a, b) => byCat(b, a),
    });
    return list;
  }

  /// What the Operazioni tab lists for [p]: operations up to [now] (default today) matching [f],
  /// transfers included.
  List<Operation> listedOps(OpFilter f, Period p, {DateTime? now}) =>
      filtered(f, until: now ?? today()).where((o) => p.contains(o.date)).toList();

  // ------------------------------------------------------------------ editing

  String defaultTitle(int? category) => settings.titleFromCategory ? categoryName(category) : '';

  void touchCategory(int? id) {
    final c = category(id);
    if (c != null) c.lastUsed = today();
  }

  void addTransfer(Transfer t) {
    transfers.add(t);
    _writeTransferOps(t);
  }

  void updateTransfer(Transfer t) {
    operations.removeWhere((o) => o.transfer == t.id);
    _writeTransferOps(t);
  }

  void deleteTransfer(int id) {
    transfers.removeWhere((t) => t.id == id);
    operations.removeWhere((o) => o.transfer == id);
  }

  void _writeTransferOps(Transfer t) {
    final cat = special(SpecialCat.transfer)?.id;
    final title = t.title.isNotEmpty ? t.title : appText.transferTitle(accountName(t.from), accountName(t.to));
    operations.add(Operation(id: newId(), type: OpType.expense, amountCents: t.amountCents, category: cat, title: title, date: t.date, account: t.from, transfer: t.id));
    operations.add(Operation(id: newId(), type: OpType.income, amountCents: t.amountCents, category: cat, title: title, date: t.date, account: t.to, transfer: t.id));
    sort();
  }

  /// "Aggiusta saldo": adds an operation so the account's balance today equals [actualCents].
  Operation? adjustBalance(int accountId, int actualCents, String title) {
    final diff = actualCents - accountBalance(accountId);
    if (diff == 0) return null;
    final o = Operation(
      id: newId(),
      type: diff > 0 ? OpType.income : OpType.expense,
      amountCents: diff.abs(),
      category: special(SpecialCat.adjustment)?.id,
      title: title.isEmpty ? appText.specialAdjustment : title,
      date: today(),
      account: accountId,
    );
    operations.add(o);
    sort();
    return o;
  }

  /// Planned operations ("Operazioni programmate"): single operations dated after today plus the
  /// projected occurrences of recurring orders, up to [Settings.plannedMonthsAhead] months ahead.
  /// Projected ones have negative ids and are not stored.
  List<Operation> plannedOps(DateTime now) {
    final horizon = addMonths(now, settings.plannedMonthsAhead, now.day);
    final inc = includedAccounts;
    final list = operations.where((o) => o.date.isAfter(now) && !o.date.isAfter(horizon) && inc.contains(o.account)).toList();
    var fake = -1;
    for (final r in recurring.where((r) => inc.contains(r.account))) {
      var d = r.nextDate;
      var guard = 0;
      while (!d.isAfter(horizon) && (r.end == null || !d.isAfter(r.end!)) && guard < 800) {
        if (d.isAfter(now)) {
          list.add(Operation(id: fake--, type: r.type, amountCents: r.amountCents, category: r.category, title: r.title, tags: [...r.tags], date: d, note: r.note, account: r.account, recurring: r.id));
        }
        d = advance(d, r.frequency, r.start.day);
        guard++;
      }
    }
    list.sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  /// "previsto": the net of the planned operations (future single ones + recurring occurrences)
  /// from tomorrow to the end of the current month period. Null when there are none (shown as "-").
  int? plannedNetToMonthEnd(DateTime now) {
    final end = monthPeriod(now, settings.firstDayOfMonth).end;
    final ops = plannedOps(now).where((o) => !o.date.isAfter(end)).toList();
    if (ops.isEmpty) return null;
    return ops.fold<int>(0, (s, o) => s + o.signed);
  }

  /// Books every recurring occurrence whose date has come (run at unlock and while the app is open).
  int materializeRecurring(DateTime now) {
    var created = 0;
    for (final r in recurring) {
      var guard = 0;
      while (!r.nextDate.isAfter(now) && (r.end == null || !r.nextDate.isAfter(r.end!)) && guard < 2000) {
        operations.add(Operation(
          id: newId(),
          type: r.type,
          amountCents: r.amountCents,
          category: r.category,
          title: r.title,
          tags: [...r.tags],
          date: r.nextDate,
          note: r.note,
          account: r.account,
          recurring: r.id,
        ));
        r.nextDate = advance(r.nextDate, r.frequency, r.start.day);
        created++;
        guard++;
      }
    }
    if (created > 0) sort();
    return created;
  }

  /// Rebuilds a recurring order's occurrences. [onlyFuture]: keep the ones up to today ("Solo future").
  void regenerateRecurring(RecurringOrder r, {required bool onlyFuture, required DateTime now}) {
    operations.removeWhere((o) => o.recurring == r.id && (!onlyFuture || o.date.isAfter(now)));
    var next = r.start;
    if (onlyFuture) {
      while (!next.isAfter(now)) {
        next = advance(next, r.frequency, r.start.day);
      }
    }
    r.nextDate = next;
    materializeRecurring(now);
  }

  void deleteRecurring(int id, {required bool keepPast, required DateTime now}) {
    recurring.removeWhere((r) => r.id == id);
    operations.removeWhere((o) => o.recurring == id && (!keepPast || o.date.isAfter(now)));
    for (final o in operations.where((o) => o.recurring == id)) {
      o.recurring = null;
    }
  }

  void deleteAccount(int id) {
    accounts.removeWhere((a) => a.id == id);
    final tIds = transfers.where((t) => t.from == id || t.to == id).map((t) => t.id).toSet();
    transfers.removeWhere((t) => tIds.contains(t.id));
    operations.removeWhere((o) => o.account == id || tIds.contains(o.transfer));
    recurring.removeWhere((r) => r.account == id);
    templates.removeWhere((t) => t.account == id);
    if (settings.defaultAccount == id) settings.defaultAccount = accounts.firstOrNull?.id;
  }

  /// How many operations, recurring orders and templates are directly in category [id].
  ({int operations, int recurring, int templates}) categoryUsage(int id) => (
        operations: operations.where((o) => o.category == id).length,
        recurring: recurring.where((r) => r.category == id).length,
        templates: templates.where((t) => t.category == id).length,
      );

  /// Removes a category; children go up one level. Its operations, recurring orders and
  /// templates go to [moveTo], or to "Senza categoria" when it is null or not a valid category.
  void deleteCategory(int id, {int? moveTo}) {
    final c = category(id);
    if (c == null || c.special != SpecialCat.none) return;
    for (final ch in categories.where((x) => x.parent == id)) {
      // lifted to main categories: they take the palette colour they were shades of
      ch
        ..parent = c.parent
        ..color = c.color
        ..shade = 0;
    }
    categories.removeWhere((x) => x.id == id);
    final target = category(moveTo);
    final newId = target?.special == SpecialCat.none ? target?.id : null;
    for (final o in operations.where((o) => o.category == id)) {
      o.category = newId;
    }
    for (final r in recurring.where((r) => r.category == id)) {
      r.category = newId;
    }
    for (final t in templates.where((t) => t.category == id)) {
      t.category = newId;
    }
  }
}

/// The default category tree, in order: type and base colour of each main category (children
/// share the parent's colour), and the positions of the subcategories that are incomes even
/// though the main category is an expense. Names: [defaultCategoryNames].
const defaultCategoryTree = <(OpType, int, Set<int>)>[
  (OpType.expense, 0xFFE91E63, {}), // food
  (OpType.expense, 0xFF03A9F4, {}), // home
  (OpType.expense, 0xFF3F51B5, {}), // transport
  (OpType.expense, 0xFFF44336, {}), // health
  (OpType.expense, 0xFF9C27B0, {}), // personal care
  (OpType.expense, 0xFF4CAF50, {}), // sport
  (OpType.expense, 0xFFFF9800, {}), // clothing
  (OpType.expense, 0xFF607D8B, {}), // technology
  (OpType.expense, 0xFFFFEB3B, {}), // leisure
  (OpType.expense, 0xFF00BCD4, {}), // travel
  (OpType.expense, 0xFF795548, {}), // education
  (OpType.expense, 0xFFFF5722, {}), // family
  (OpType.expense, 0xFF673AB7, {}), // gifts
  (OpType.expense, 0xFF009688, {2, 3}), // banking and investments: interest, dividends
  (OpType.income, 0xFF8BC34A, {}), // work
];

/// Names of [defaultCategoryTree] in the current language: (main category, subcategories).
List<(String, List<String>)> defaultCategoryNames() {
  final l = appText;
  return [
    (l.defaultCategory1, splitList(l.defaultCategory1Subs)),
    (l.defaultCategory2, splitList(l.defaultCategory2Subs)),
    (l.defaultCategory3, splitList(l.defaultCategory3Subs)),
    (l.defaultCategory4, splitList(l.defaultCategory4Subs)),
    (l.defaultCategory5, splitList(l.defaultCategory5Subs)),
    (l.defaultCategory6, splitList(l.defaultCategory6Subs)),
    (l.defaultCategory7, splitList(l.defaultCategory7Subs)),
    (l.defaultCategory8, splitList(l.defaultCategory8Subs)),
    (l.defaultCategory9, splitList(l.defaultCategory9Subs)),
    (l.defaultCategory10, splitList(l.defaultCategory10Subs)),
    (l.defaultCategory11, splitList(l.defaultCategory11Subs)),
    (l.defaultCategory12, splitList(l.defaultCategory12Subs)),
    (l.defaultCategory13, splitList(l.defaultCategory13Subs)),
    (l.defaultCategory14, splitList(l.defaultCategory14Subs)),
    (l.defaultCategory15, splitList(l.defaultCategory15Subs)),
  ];
}

/// Sample data for the demo mode and the screenshot check, in the current language.
Data demoData(DateTime now) {
  final l = appText;
  final d = Data.withDefaults();
  d.settings.onboarded = true;
  final mains = d.children(null);
  // Main category at position [main] of the default tree, or its subcategory at position [sub].
  int? cat(int main, [int? sub]) {
    final p = mains[main];
    if (sub == null) return p.id;
    final subs = d.children(p.id);
    return sub < subs.length ? subs[sub].id : p.id;
  }

  final main = d.accounts.first.id;
  d.accounts.first.openingCents = 120000;
  d.accounts.first.openingDate = DateTime(now.year - 1, 1, 1);
  final card = d.newId();
  d.accounts.add(Account(id: card, name: l.demoCreditCard, openingDate: DateTime(now.year - 1, 1, 1), color: 0xFF3F51B5));
  final savings = d.newId();
  d.accounts.add(Account(id: savings, name: l.demoSavings, openingCents: 500000, openingDate: DateTime(now.year - 1, 1, 1), color: 0xFFFF9800));

  final entries = <(int?, int, int, String, List<String>)>[
    (cat(0, 0), 6240, card, l.demoWeeklyShopping, []),
    (cat(2, 0), 4500, main, l.demoFuel, [l.demoTagCar]),
    (cat(8, 0), 2800, main, l.demoCinema, [l.demoTagLeisure]),
    (cat(1, 3), 8900, main, l.demoPowerBill, [l.demoTagBills]),
    (cat(0, 1), 3870, card, l.demoPizzeria, [l.demoTagLeisure]),
    (cat(6, 1), 5990, card, l.demoRunningShoes, []),
    (cat(3, 2), 2350, main, l.demoPharmacy, []),
    (cat(1), 1990, card, l.demoCleaning, []),
    (cat(0, 0), 5410, card, l.demoSupermarket, []),
    (cat(1, 6), 2990, main, l.demoFiber, [l.demoTagBills]),
  ];
  for (var m = 0; m < 6; m++) {
    final base = addMonths(DateTime(now.year, now.month, 1), -m, 1);
    final last = m == 0 ? now.day : daysInMonth(base.year, base.month);
    DateTime date(int day) => DateTime(base.year, base.month, day.clamp(1, last));
    d.operations.add(Operation(id: d.newId(), type: OpType.income, amountCents: 210000 + (m * 3700) % 9000, category: cat(14, 0), title: l.demoSalary, date: date(1), account: main));
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 75000, category: cat(1, 0), title: l.demoRent, date: date(3), account: main));
    for (var i = 0; i < entries.length; i++) {
      final e = entries[i];
      final day = 2 + (i * 3 + m) % 26;
      if (m == 0 && day > now.day) continue;
      final amount = e.$2 + ((m * 731 + i * 97) % 1500) - 700;
      d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: amount < 500 ? 500 : amount, category: e.$1, title: e.$4, tags: [...e.$5], date: date(day), account: e.$3));
    }
    d.addTransfer(Transfer(id: d.newId(), from: main, to: savings, amountCents: 20000, title: l.demoSetAside, date: date(5)));
  }
  final next = DateTime(now.year, now.month + 1, 3);
  d.recurring.add(RecurringOrder(id: d.newId(), type: OpType.expense, amountCents: 75000, category: cat(1, 0), title: l.demoRent, account: main, frequency: Frequency.monthly, start: next, nextDate: next));
  d.recurring.add(RecurringOrder(id: d.newId(), type: OpType.expense, amountCents: 1299, category: cat(8, 1), title: l.demoStreaming, account: card, frequency: Frequency.monthly, start: DateTime(now.year, now.month + 1, 15), nextDate: DateTime(now.year, now.month + 1, 15)));
  d.materializeRecurring(now);
  d.templates.add(Template(id: d.newId(), type: OpType.expense, amountCents: 150, category: cat(0, 2), title: l.demoCoffee, account: main));
  d.sort();
  return d;
}
