// Operation form, transfer form and category picker.

import 'package:flutter/material.dart';

import '../calculator.dart';
import '../format.dart';
import '../l10n/l10n.dart';
import '../model.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'manage.dart';

Future<void> openOperationForm(BuildContext context, AppState s, {Operation? existing, Template? template, bool newTemplate = false, bool newRecurring = false}) {
  if (s.data.accounts.where((a) => !a.closed).isEmpty) {
    s.notify(appText.createAccountFirst, error: true);
    return Future.value();
  }
  return Navigator.of(context).push(MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => OperationForm(state: s, existing: existing, template: template, newTemplate: newTemplate, newRecurring: newRecurring),
  ));
}

/// The operation form without date and recurrence, saving a template ("+" in Template).
Future<void> openTemplateForm(BuildContext context, AppState s) => openOperationForm(context, s, newTemplate: true);

/// The operation form with the recurrence already on, saving a recurring order ("+" in Ordini
/// ricorrenti).
Future<void> openNewRecurringForm(BuildContext context, AppState s) => openOperationForm(context, s, newRecurring: true);

/// Opens the right editor for a row: transfer, projected recurring occurrence, or operation.
Future<void> openOperation(BuildContext context, AppState s, Operation o) {
  if (o.transfer != null) {
    final t = s.data.transfers.where((t) => t.id == o.transfer).firstOrNull;
    if (t != null) return openTransferForm(context, s, existing: t);
  }
  if (o.id < 0 && o.recurring != null) {
    final r = s.data.recurring.where((r) => r.id == o.recurring).firstOrNull;
    if (r != null) return openRecurringForm(context, s, r);
  }
  return openOperationForm(context, s, existing: o);
}

Future<void> openRecurringForm(BuildContext context, AppState s, RecurringOrder r) => Navigator.of(context).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => OperationForm(state: s, recurringOrder: r),
    ));

class _Row extends StatelessWidget {
  final IconData icon;
  final Widget child;
  const _Row(this.icon, this.child);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Icon(icon, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(width: 16),
          Expanded(child: child),
        ]),
      );
}

class OperationForm extends StatefulWidget {
  final AppState state;
  final Operation? existing;
  final Template? template;
  final RecurringOrder? recurringOrder; // editing a recurring order
  final bool newTemplate; // creating a template instead of an operation
  final bool newRecurring; // creating a recurring order: the recurrence is always on
  const OperationForm({super.key, required this.state, this.existing, this.template, this.recurringOrder, this.newTemplate = false, this.newRecurring = false});
  @override
  State<OperationForm> createState() => _OperationFormState();
}

class _OperationFormState extends State<OperationForm> {
  Data get d => widget.state.data;
  late int amount;
  late OpType type;
  int? category;
  final title = TextEditingController();
  final note = TextEditingController();
  final tagInput = TextEditingController();
  List<String> tags = [];
  late DateTime date;
  late int account;
  bool saveTemplate = false;
  bool repeat = false;
  Frequency frequency = Frequency.monthly;
  DateTime? endDate;
  String? error;

  bool get isNew => widget.existing == null && widget.recurringOrder == null;
  bool get isTemplate => widget.newTemplate;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final r = widget.recurringOrder;
    final t = widget.template;
    final defAcc = d.account(d.settings.defaultAccount)?.id ?? d.accounts.firstWhere((a) => !a.closed).id;
    if (r != null) {
      amount = r.amountCents;
      type = r.type;
      category = r.category;
      title.text = r.title;
      note.text = r.note;
      tags = [...r.tags];
      date = r.start;
      account = r.account;
      repeat = true;
      frequency = r.frequency;
      endDate = r.end;
    } else if (e != null) {
      amount = e.amountCents;
      type = e.type;
      category = e.category;
      title.text = e.title;
      note.text = e.note;
      tags = [...e.tags];
      date = e.date;
      account = e.account;
    } else {
      amount = t?.amountCents ?? 0;
      type = t?.type ?? OpType.expense;
      category = t?.category;
      title.text = t?.title ?? '';
      note.text = t?.note ?? '';
      tags = [...?t?.tags];
      date = today();
      account = d.account(t?.account)?.id ?? defAcc;
      repeat = widget.newRecurring;
      // No amount yet (new operation, or a template whose amount changes every time): ask for it.
      if (t == null || t.amountCents == 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _editAmount());
      }
    }
  }

  @override
  void dispose() {
    title.dispose();
    note.dispose();
    tagInput.dispose();
    super.dispose();
  }

  Future<void> _editAmount() async {
    final v = await showCalculator(context, initialCents: amount, currency: d.settings.currency);
    if (v != null) setState(() => amount = v);
  }

  Future<void> _pickCategory() async {
    final c = await pickCategory(context, widget.state, preferred: type);
    if (c == null) return;
    setState(() {
      // "title = category" setting: fill the title, unless the person typed their own
      final t = title.text.trim();
      if (d.settings.titleFromCategory && (t.isEmpty || (category != null && t == d.categoryName(category)))) {
        title.text = d.categoryName(c.id);
      }
      category = c.id;
      type = c.defaultType;
    });
  }

  void _addTag(String raw) {
    for (final t in raw.split(RegExp(r'[\s,#]+')).where((t) => t.isNotEmpty)) {
      if (!tags.any((x) => x.toLowerCase() == t.toLowerCase())) tags.add(t);
    }
    tagInput.clear();
    setState(() {});
  }

  Future<void> _useTemplate() async {
    final t = await showModalBottomSheet<Template>(
      context: context,
      showDragHandle: true,
      builder: (c) => d.templates.isEmpty
          ? EmptyState(text: c.l10n.noTemplatesShort)
          : ListView(shrinkWrap: true, children: [
              for (final t in d.templates)
                ListTile(
                  leading: categoryAvatar(d, t.category),
                  title: Text(t.title.isEmpty ? d.categoryName(t.category) : t.title),
                  subtitle: Text(d.categoryPath(t.category)),
                  trailing: Text(fmtMoney(t.amountCents, d.settings.currency), style: TextStyle(color: amountColor(t.type), fontWeight: FontWeight.w600)),
                  onTap: () => Navigator.pop(c, t),
                ),
            ]),
    );
    if (t == null) return;
    setState(() {
      amount = t.amountCents;
      type = t.type;
      category = t.category;
      title.text = t.title;
      note.text = t.note;
      tags = [...t.tags];
      account = d.account(t.account)?.id ?? account;
    });
    if (t.amountCents == 0) _editAmount();
  }

  Future<void> _save() async {
    final l = context.l10n;
    if (tagInput.text.trim().isNotEmpty) _addTag(tagInput.text);
    if (isTemplate) return _saveTemplate();
    if (amount == 0) return setState(() => error = l.amountZero);
    var t = title.text.trim();
    if (t.isEmpty && d.settings.titleRequired) return setState(() => error = l.titleEmpty);
    if (t.isEmpty && d.settings.titleFromCategory && category != null) t = d.categoryName(category);
    final now = today();
    final s = widget.state;

    final r = widget.recurringOrder;
    if (r != null) {
      final choice = await choiceDialog(context, l.editingRecurringTitle, l.editingRecurringBody, l.allFeminine, l.applyToFutureOnly);
      if (choice == null) return;
      r
        ..type = type
        ..amountCents = amount
        ..category = category
        ..title = t
        ..note = note.text.trim()
        ..tags = [...tags]
        ..account = account
        ..frequency = frequency
        ..start = date
        ..end = endDate;
      d.regenerateRecurring(r, onlyFuture: choice == 1, now: now);
      await s.save();
      if (mounted) Navigator.pop(context);
      return;
    }

    if (isNew && repeat) {
      final order = RecurringOrder(
        id: d.newId(),
        type: type,
        amountCents: amount,
        category: category,
        title: t,
        tags: [...tags],
        note: note.text.trim(),
        account: account,
        frequency: frequency,
        start: date,
        end: endDate,
        nextDate: date,
      );
      d.recurring.add(order);
      d.materializeRecurring(now);
    } else if (widget.existing != null) {
      widget.existing!
        ..type = type
        ..amountCents = amount
        ..category = category
        ..title = t
        ..note = note.text.trim()
        ..tags = [...tags]
        ..date = date
        ..account = account;
    } else {
      d.operations.add(Operation(id: d.newId(), type: type, amountCents: amount, category: category, title: t, tags: [...tags], date: date, note: note.text.trim(), account: account));
    }
    if (saveTemplate) {
      d.templates.add(Template(id: d.newId(), type: type, amountCents: amount, category: category, title: t, tags: [...tags], note: note.text.trim(), account: account));
    }
    d.touchCategory(category);
    await s.save();
    if (date.isAfter(now) && !repeat) {
      s.notify(l.futureOperationNotice);
    } else {
      s.notify(isNew ? (repeat ? l.recurringOrderCreated : l.operationAdded) : l.operationSaved);
    }
    if (mounted) Navigator.pop(context);
  }

  /// Templates may keep the amount at 0 (asked when the template is used) and an empty title
  /// (the category name is shown), but need at least one of title and category.
  Future<void> _saveTemplate() async {
    final l = context.l10n;
    final t = title.text.trim();
    if (t.isEmpty && category == null) return setState(() => error = l.titleOrCategoryRequired);
    d.templates.add(Template(id: d.newId(), type: type, amountCents: amount, category: category, title: t, tags: [...tags], note: note.text.trim(), account: account));
    await widget.state.save();
    widget.state.notify(l.templateCreated);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final l = context.l10n;
    final s = widget.state;
    final r = widget.recurringOrder;
    if (r != null) {
      final choice = await choiceDialog(context, l.deleteRecurringTitle, l.deleteRecurringBody, l.deleteAll, l.keepBooked);
      if (choice == null) return;
      d.deleteRecurring(r.id, keepPast: choice == 1, now: today());
    } else {
      if (!await confirmDialog(context, l.deleteOperationTitle, l.cannotBeUndone)) return;
      d.operations.removeWhere((o) => o.id == widget.existing!.id);
    }
    await s.save();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cur = d.settings.currency;
    final cs = Theme.of(context).colorScheme;
    final cat = d.category(category);
    final suggestions = d.allTags().where((t) => !tags.contains(t)).take(8).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(isTemplate
            ? l.newTemplate
            : widget.newRecurring
                ? l.newRecurringOrder
                : widget.recurringOrder != null
                    ? l.recurringOrder
                    : (isNew ? l.newOperation : l.editOperation)),
        actions: [
          if (isNew && !isTemplate) IconButton(tooltip: l.template, icon: const Icon(Icons.file_copy_outlined), onPressed: _useTemplate),
          if (!isNew) IconButton(tooltip: l.delete, icon: const Icon(Icons.delete_outline), onPressed: _delete),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
              InkWell(
                onTap: _editAmount,
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(children: [
                    Icon(Icons.calculate_outlined, color: cs.onSurfaceVariant),
                    Expanded(
                      child: FittedBox(
                        alignment: Alignment.centerRight,
                        fit: BoxFit.scaleDown,
                        child: Text('${type == OpType.income ? '+' : '-'}${fmtMoney(amount, cur)}',
                            style: TextStyle(fontSize: 42, fontWeight: FontWeight.w300, color: amountColor(type))),
                      ),
                    ),
                  ]),
                ),
              ),
              const Divider(height: 20),
              _Row(
                Icons.extension_outlined,
                InkWell(
                  onTap: _pickCategory,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(children: [
                      if (cat != null) ...[categoryAvatar(d, category, size: 30), const SizedBox(width: 10)],
                      Expanded(child: Text(cat == null ? l.selectCategory : d.categoryPath(category), style: TextStyle(fontSize: 16, color: cat == null ? cs.onSurfaceVariant : null))),
                      const Icon(Icons.arrow_drop_down),
                    ]),
                  ),
                ),
              ),
              _Row(
                Icons.exposure,
                SegmentedButton<OpType>(
                  segments: [
                    ButtonSegment(value: OpType.expense, label: Text(l.expense), icon: const Icon(Icons.arrow_downward)),
                    ButtonSegment(value: OpType.income, label: Text(l.income), icon: const Icon(Icons.arrow_upward)),
                  ],
                  selected: {type},
                  onSelectionChanged: (s) => setState(() => type = s.first),
                ),
              ),
              _Row(Icons.edit_outlined, TextField(controller: title, maxLength: 80, decoration: InputDecoration(hintText: l.enterTitle, counterText: ''))),
              if (!isTemplate)
                _Row(
                  Icons.event_outlined,
                  InkWell(
                    onTap: () async {
                      final v = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2000), lastDate: DateTime(2100));
                      if (v != null) setState(() => date = dateOnly(v));
                    },
                    child: InputDecorator(decoration: InputDecoration(labelText: repeat ? l.startDate : l.date), child: Text(fmtDate(date))),
                  ),
                ),
              _Row(
                Icons.account_balance_outlined,
                DropdownButtonFormField<int>(
                  initialValue: account,
                  decoration: InputDecoration(labelText: l.account),
                  items: [for (final a in d.accounts.where((a) => !a.closed || a.id == account)) DropdownMenuItem(value: a.id, child: Text(a.name))],
                  onChanged: (v) => setState(() => account = v ?? account),
                ),
              ),
              _Row(
                Icons.local_offer_outlined,
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (tags.isNotEmpty)
                    Wrap(spacing: 6, runSpacing: 4, children: [
                      for (final t in tags) InputChip(label: Text('#$t'), onDeleted: () => setState(() => tags.remove(t))),
                    ]),
                  TextField(
                    controller: tagInput,
                    decoration: InputDecoration(hintText: l.addTags),
                    onSubmitted: _addTag,
                    onChanged: (v) {
                      if (v.endsWith(' ') || v.endsWith(',')) _addTag(v);
                    },
                  ),
                  if (suggestions.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Wrap(spacing: 6, children: [
                        for (final t in suggestions) ActionChip(label: Text('#$t'), onPressed: () => _addTag(t), visualDensity: VisualDensity.compact),
                      ]),
                    ),
                ]),
              ),
              _Row(Icons.notes, TextField(controller: note, maxLines: 3, minLines: 1, maxLength: 300, decoration: InputDecoration(hintText: l.enterNote, counterText: ''))),
              if (widget.recurringOrder == null && !isTemplate)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: saveTemplate,
                  onChanged: (v) => setState(() => saveTemplate = v ?? false),
                  title: Text(l.saveAsTemplate),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              if (isNew && !isTemplate && !widget.newRecurring)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: repeat,
                  onChanged: (v) => setState(() => repeat = v ?? false),
                  title: Text(l.recurringOrder),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              if (repeat) ...[
                _Row(
                  Icons.repeat,
                  DropdownButtonFormField<Frequency>(
                    initialValue: frequency,
                    decoration: InputDecoration(labelText: l.frequency),
                    items: [for (final f in Frequency.values) DropdownMenuItem(value: f, child: Text(f.label))],
                    onChanged: (v) => setState(() => frequency = v ?? frequency),
                  ),
                ),
                _Row(
                  Icons.event_busy_outlined,
                  InkWell(
                    onTap: () async {
                      final v = await showDatePicker(context: context, initialDate: endDate ?? date, firstDate: date, lastDate: DateTime(2100));
                      setState(() => endDate = v == null ? null : dateOnly(v));
                    },
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: l.endDate,
                        suffixIcon: endDate == null ? null : IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() => endDate = null)),
                      ),
                      child: Text(endDate == null ? l.noEndDate : fmtDate(endDate!)),
                    ),
                  ),
                ),
              ],
              if (isTemplate)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(l.templateZeroAmountHint, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13)),
                ),
              if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: const TextStyle(color: expenseColor))),
              const SizedBox(height: 16),
              FilledButton(onPressed: widget.state.busy ? null : _save, child: Text(l.ok)),
            ]),
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------- transfer

Future<void> openTransferForm(BuildContext context, AppState s, {Transfer? existing, int? from}) {
  if (s.data.accounts.where((a) => !a.closed).length < 2) {
    s.notify(appText.twoAccountsNeeded, error: true);
    return Future.value();
  }
  return Navigator.of(context).push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => TransferForm(state: s, existing: existing, from: from)));
}

class TransferForm extends StatefulWidget {
  final AppState state;
  final Transfer? existing;
  final int? from;
  const TransferForm({super.key, required this.state, this.existing, this.from});
  @override
  State<TransferForm> createState() => _TransferFormState();
}

class _TransferFormState extends State<TransferForm> {
  Data get d => widget.state.data;
  late int amount = widget.existing?.amountCents ?? 0;
  late int from = widget.existing?.from ?? widget.from ?? d.accounts.firstWhere((a) => !a.closed).id;
  late int to = widget.existing?.to ?? d.accounts.firstWhere((a) => !a.closed && a.id != from).id;
  late final title = TextEditingController(text: widget.existing?.title ?? '');
  late DateTime date = widget.existing?.date ?? today();
  String? error;

  @override
  void initState() {
    super.initState();
    if (widget.existing == null) WidgetsBinding.instance.addPostFrameCallback((_) => _editAmount());
  }

  Future<void> _editAmount() async {
    final v = await showCalculator(context, initialCents: amount, currency: d.settings.currency);
    if (v != null) setState(() => amount = v);
  }

  Future<void> _save() async {
    if (amount == 0) return setState(() => error = context.l10n.amountZero);
    if (from == to) return setState(() => error = context.l10n.chooseDifferentAccounts);
    final e = widget.existing;
    if (e != null) {
      e
        ..amountCents = amount
        ..from = from
        ..to = to
        ..title = title.text.trim()
        ..date = date;
      d.updateTransfer(e);
    } else {
      d.addTransfer(Transfer(id: d.newId(), from: from, to: to, amountCents: amount, title: title.text.trim(), date: date));
    }
    await widget.state.save();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cur = d.settings.currency;
    final accounts = d.accounts.where((a) => !a.closed || a.id == from || a.id == to).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? l.newTransfer : l.editTransfer),
        actions: [
          if (widget.existing != null)
            IconButton(
              tooltip: l.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (!await confirmDialog(context, l.deleteTransferTitle, l.deleteTransferBody)) return;
                d.deleteTransfer(widget.existing!.id);
                await widget.state.save();
                if (context.mounted) Navigator.pop(context);
              },
            ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        InkWell(
          onTap: _editAmount,
          child: Align(alignment: Alignment.centerRight, child: Text(fmtMoney(amount, cur), style: const TextStyle(fontSize: 42, fontWeight: FontWeight.w300, color: transferColor))),
        ),
        const Divider(height: 24),
        _Row(Icons.logout, DropdownButtonFormField<int>(
          initialValue: from,
          decoration: InputDecoration(labelText: l.fromAccount),
          items: [for (final a in accounts) DropdownMenuItem(value: a.id, child: Text(a.name))],
          onChanged: (v) => setState(() => from = v ?? from),
        )),
        _Row(Icons.login, DropdownButtonFormField<int>(
          initialValue: to,
          decoration: InputDecoration(labelText: l.toAccount),
          items: [for (final a in accounts) DropdownMenuItem(value: a.id, child: Text(a.name))],
          onChanged: (v) => setState(() => to = v ?? to),
        )),
        _Row(Icons.edit_outlined, TextField(controller: title, decoration: InputDecoration(hintText: l.transferTitle(d.accountName(from), d.accountName(to))))),
        _Row(
          Icons.event_outlined,
          InkWell(
            onTap: () async {
              final v = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2000), lastDate: DateTime(2100));
              if (v != null) setState(() => date = dateOnly(v));
            },
            child: InputDecorator(decoration: InputDecoration(labelText: l.date), child: Text(fmtDate(date))),
          ),
        ),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: const TextStyle(color: expenseColor))),
        const SizedBox(height: 16),
        FilledButton(onPressed: _save, child: Text(l.ok)),
      ]),
    );
  }
}

// ----------------------------------------------------------- category picker

enum CatOrder { tree, az, favorites, recent }

/// Category list with four tabs: own order (tree), A-Z, favourites, recent. Archived categories
/// are left out unless [includeArchived] (filters, which also look at past operations).
/// [exclude] is a category that cannot be picked.
Future<Category?> pickCategory(BuildContext context, AppState s, {OpType? preferred, bool includeArchived = false, int? exclude}) => showModalBottomSheet<Category>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (c) => SizedBox(
        height: MediaQuery.sizeOf(c).height * 0.8,
        child: CategoryList(state: s, onPick: (cat) => Navigator.pop(c, cat), preferred: preferred, includeArchived: includeArchived, exclude: exclude),
      ),
    );

class CategoryList extends StatefulWidget {
  final AppState state;
  final ValueChanged<Category> onPick;
  final OpType? preferred;
  /// Categories screen: whole tree, archived ones included, with an edit button.
  final bool manage;
  final bool includeArchived;
  /// Category that cannot be picked; its subcategories still can.
  final int? exclude;
  const CategoryList({super.key, required this.state, required this.onPick, this.preferred, this.manage = false, this.includeArchived = false, this.exclude});
  @override
  State<CategoryList> createState() => _CategoryListState();
}

class _CategoryListState extends State<CategoryList> {
  CatOrder order = CatOrder.tree;
  String q = '';

  /// Main category whose subcategories are shown. When picking, the own-order tab starts with
  /// only the main categories; tapping one opens its subcategories (one at a time), and its
  /// first row picks the main category itself. Searching and the categories screen show all.
  int? open;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final d = widget.state.data;
    final withArchived = widget.manage || widget.includeArchived;
    bool shown(Category c) => withArchived || !d.isArchived(c);
    List<Category> subsOf(int id) => d.children(id).where(shown).toList();
    final all = d.categories.where((c) => c.special == SpecialCat.none && c.id != widget.exclude && shown(c)).toList();
    final collapsed = order == CatOrder.tree && !widget.manage && q.isEmpty;
    List<Category> list;
    switch (order) {
      case CatOrder.tree:
        var parents = d.children(null).where(shown).toList();
        if (widget.preferred != null) {
          // the categories of the operation's type first
          parents = [...parents.where((c) => c.defaultType == widget.preferred), ...parents.where((c) => c.defaultType != widget.preferred)];
        }
        list = [];
        for (final p in parents) {
          list.add(p);
          final subs = subsOf(p.id);
          final excluded = p.id == widget.exclude;
          // an excluded main category stays only as the way to open its subcategories
          if (excluded && (!collapsed || subs.isEmpty)) list.removeLast();
          if (!collapsed) {
            list.addAll(subs);
          } else if (open == p.id && subs.isNotEmpty) {
            if (!excluded) list.add(p); // the "(generica)" row
            list.addAll(subs);
          }
        }
      case CatOrder.az:
        list = [...all]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      case CatOrder.favorites:
        list = all.where((c) => c.favorite).toList();
      case CatOrder.recent:
        list = all.where((c) => c.lastUsed != null).toList()..sort((a, b) => b.lastUsed!.compareTo(a.lastUsed!));
    }
    if (q.isNotEmpty) list = list.where((c) => c.name.toLowerCase().contains(q.toLowerCase())).toList();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: TextField(decoration: InputDecoration(hintText: l.searchCategory, prefixIcon: const Icon(Icons.search), isDense: true), onChanged: (v) => setState(() => q = v)),
      ),
      SegmentedButton<CatOrder>(
        showSelectedIcon: false,
        segments: [
          ButtonSegment(value: CatOrder.tree, icon: const Icon(Icons.account_tree_outlined), tooltip: l.orderOwn),
          ButtonSegment(value: CatOrder.az, icon: const Icon(Icons.sort_by_alpha), tooltip: l.orderAz),
          ButtonSegment(value: CatOrder.favorites, icon: const Icon(Icons.star_outline), tooltip: l.favorites),
          ButtonSegment(value: CatOrder.recent, icon: const Icon(Icons.history), tooltip: l.recent),
        ],
        selected: {order},
        onSelectionChanged: (s) => setState(() => order = s.first),
      ),
      const SizedBox(height: 6),
      Expanded(
        child: list.isEmpty
            ? EmptyState(text: order == CatOrder.favorites ? l.favoritesHint : null)
            : ListView.builder(
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final c = list[i];
                  // the main category repeated right under itself: picks it without a subcategory
                  final general = collapsed && i > 0 && list[i - 1].id == c.id;
                  final child = order == CatOrder.tree && (c.parent != null || general);
                  final expandable = collapsed && !general && c.parent == null && subsOf(c.id).isNotEmpty;
                  final archived = d.isArchived(c);
                  if (general) {
                    return ListTile(
                      contentPadding: const EdgeInsets.only(left: 48, right: 8),
                      leading: categoryAvatar(d, c.id, size: 32),
                      title: Text(l.categoryGeneral(c.name)),
                      onTap: () => widget.onPick(c),
                    );
                  }
                  final subtitle = [
                    if (order != CatOrder.tree && c.parent != null) d.categoryName(c.parent),
                    if (archived) l.archived,
                  ].join(' · ');
                  return ListTile(
                    contentPadding: EdgeInsets.only(left: child ? 48 : 16, right: 8),
                    leading: Opacity(opacity: archived ? 0.45 : 1, child: categoryAvatar(d, c.id, size: child ? 32 : 40)),
                    title: Text(
                      c.name,
                      style: TextStyle(
                        fontWeight: c.parent == null ? FontWeight.w600 : FontWeight.w400,
                        color: archived ? Theme.of(context).colorScheme.onSurfaceVariant : null,
                      ),
                    ),
                    subtitle: subtitle.isEmpty ? null : Text(subtitle),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (archived) const Icon(Icons.inventory_2_outlined, size: 16),
                      if (c.defaultType == OpType.income) const Icon(Icons.arrow_upward, size: 16, color: incomeColor),
                      IconButton(
                        icon: Icon(c.favorite ? Icons.star : Icons.star_border, color: c.favorite ? brandGold : null),
                        onPressed: () {
                          c.favorite = !c.favorite;
                          widget.state.save();
                          setState(() {});
                        },
                      ),
                      if (expandable) Icon(open == c.id ? Icons.expand_less : Icons.expand_more),
                      if (widget.manage) IconButton(tooltip: l.edit, icon: const Icon(Icons.edit_outlined), onPressed: () => openCategoryForm(context, widget.state, existing: c)),
                    ]),
                    onTap: expandable ? () => setState(() => open = open == c.id ? null : c.id) : () => widget.onPick(c),
                  );
                },
              ),
      ),
    ]);
  }
}
