import 'package:flutter/material.dart';

import '../calculator.dart';
import '../format.dart';
import '../l10n/l10n.dart';
import '../model.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'forms.dart';

// ------------------------------------------------------------------ categories

class CategoriesScreen extends StatelessWidget {
  final AppState state;
  const CategoriesScreen({super.key, required this.state});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.l10n.categories)),
        floatingActionButton: FloatingActionButton(tooltip: context.l10n.newCategory, onPressed: () => openCategoryForm(context, state), child: const Icon(Icons.add)),
        body: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CategoryList(state: state, manage: true, onPick: (c) => openCategoryForm(context, state, existing: c)),
        ),
      );
}

Future<void> openCategoryForm(BuildContext context, AppState s, {Category? existing}) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
        child: _CategoryForm(state: s, existing: existing),
      ),
    );

class _CategoryForm extends StatefulWidget {
  final AppState state;
  final Category? existing;
  const _CategoryForm({required this.state, this.existing});
  @override
  State<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<_CategoryForm> {
  Data get d => widget.state.data;
  late final name = TextEditingController(text: widget.existing?.name ?? '');
  late int? parent = widget.existing?.parent;
  // palette colour of a main category; a subcategory uses its parent's with [shade]
  late int color = widget.existing?.color ?? palette[d.children(null).length % palette.length];
  late int shade = widget.existing?.shade ?? 0;
  late bool archived = widget.existing?.archived ?? false;
  late OpType type = widget.existing?.defaultType ?? OpType.expense;
  String? error;

  void _save() {
    final n = name.text.trim();
    if (n.isEmpty) return setState(() => error = context.l10n.enterName);
    if (d.categories.any((c) => c.parent == parent && c.name.toLowerCase() == n.toLowerCase() && c.id != widget.existing?.id)) {
      return setState(() => error = context.l10n.categoryExists);
    }
    final main = d.category(parent);
    final c = main?.color ?? color;
    final sh = main == null ? 0 : shade;
    final e = widget.existing;
    if (e != null) {
      e
        ..name = n
        ..parent = parent
        ..color = c
        ..shade = sh
        ..archived = archived
        ..defaultType = type;
    } else {
      d.categories.add(Category(id: d.newId(), name: n, parent: parent, color: c, shade: sh, defaultType: type, order: d.categories.length));
    }
    widget.state.save();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    // archived main categories take no new subcategories (but keep the ones they have)
    final parents = d.children(null).where((c) => c.id != widget.existing?.id && (!c.archived || c.id == parent)).toList();
    final hasChildren = widget.existing != null && d.categories.any((c) => c.parent == widget.existing!.id);
    final main = d.category(parent);
    final mainArchived = main?.archived ?? false;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(widget.existing == null ? l.newCategory : l.editCategory, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        TextField(controller: name, maxLength: 40, decoration: InputDecoration(labelText: l.name)),
        DropdownButtonFormField<int?>(
          initialValue: parent,
          decoration: InputDecoration(labelText: l.mainCategory),
          items: [
            DropdownMenuItem<int?>(value: null, child: Text(l.noneMainCategory)),
            if (!hasChildren) for (final p in parents) DropdownMenuItem<int?>(value: p.id, child: Text(p.name)),
          ],
          onChanged: (v) => setState(() {
            parent = v;
            if (v != null) {
              color = d.category(v)!.color;
              type = d.category(v)!.defaultType;
            }
          }),
        ),
        const SizedBox(height: 14),
        if (main == null) ...[
          Text(l.color),
          const SizedBox(height: 8),
          ColorChooser(value: color, onChanged: (c) => setState(() => color = c)),
        ] else ...[
          Text(l.categoryShade),
          ShadeSlider(base: main.color, value: shade, onChanged: (v) => setState(() => shade = v)),
        ],
        const SizedBox(height: 14),
        Text(l.defaultOperationType),
        const SizedBox(height: 6),
        SegmentedButton<OpType>(
          segments: [ButtonSegment(value: OpType.expense, label: Text(l.expense)), ButtonSegment(value: OpType.income, label: Text(l.income))],
          selected: {type},
          onSelectionChanged: (s) => setState(() => type = s.first),
        ),
        if (widget.existing != null) ...[
          const SizedBox(height: 6),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.archiveCategory),
            subtitle: Text(mainArchived ? l.archivedWithMain : l.archiveCategoryHint),
            value: archived || mainArchived,
            onChanged: mainArchived ? null : (v) => setState(() => archived = v),
          ),
        ],
        if (error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(error!, style: const TextStyle(color: expenseColor))),
        const SizedBox(height: 16),
        Row(children: [
          if (widget.existing != null) ...[
            IconButton.outlined(
              tooltip: l.delete,
              icon: const Icon(Icons.delete_outline, color: expenseColor),
              onPressed: () async {
                final choice = await _askDeleteCategory(context, widget.state, widget.existing!);
                if (choice == null) return;
                d.deleteCategory(widget.existing!.id, moveTo: choice.moveTo);
                widget.state.save();
                if (context.mounted) Navigator.pop(context);
              },
            ),
            const SizedBox(width: 12),
          ],
          Expanded(child: FilledButton(onPressed: _save, child: Text(l.ok))),
        ]),
      ]),
    );
  }
}

/// Asks to confirm deleting [c] and, if it is in use, where its operations go (`moveTo` null =
/// uncategorized). Returns null when cancelled.
Future<({int? moveTo})?> _askDeleteCategory(BuildContext context, AppState s, Category c) =>
    showDialog<({int? moveTo})>(context: context, builder: (_) => _DeleteCategoryDialog(state: s, category: c));

class _DeleteCategoryDialog extends StatefulWidget {
  final AppState state;
  final Category category;
  const _DeleteCategoryDialog({required this.state, required this.category});
  @override
  State<_DeleteCategoryDialog> createState() => _DeleteCategoryDialogState();
}

class _DeleteCategoryDialogState extends State<_DeleteCategoryDialog> {
  bool move = false;
  int? target;

  Future<void> _pickTarget() async {
    final c = await pickCategory(context, widget.state, preferred: widget.category.defaultType, exclude: widget.category.id);
    if (c != null && mounted) setState(() => target = c.id);
  }

  void _choose(bool? v) {
    setState(() => move = v ?? false);
    if (move && target == null) _pickTarget();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final d = widget.state.data;
    final usage = d.categoryUsage(widget.category.id);
    final counts = [
      if (usage.operations > 0) l.operationsCount(usage.operations),
      if (usage.recurring > 0) l.recurringOrdersCount(usage.recurring),
      if (usage.templates > 0) l.templatesCount(usage.templates),
    ];
    final used = counts.isNotEmpty;
    return AlertDialog(
      title: Text(l.deleteCategoryTitle),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(used ? counts.join(' · ') : l.deleteCategoryUnused),
          if (d.children(widget.category.id).isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(l.deleteCategoryChildren),
          ],
          if (used) ...[
            const SizedBox(height: 8),
            RadioGroup<bool>(
              groupValue: move,
              onChanged: _choose,
              child: Column(children: [
                RadioListTile<bool>(contentPadding: EdgeInsets.zero, value: false, title: Text(l.deleteCategoryUncategorize)),
                RadioListTile<bool>(contentPadding: EdgeInsets.zero, value: true, title: Text(l.deleteCategoryMove)),
              ]),
            ),
            if (move)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: target == null ? null : categoryAvatar(d, target, size: 30),
                title: Text(target == null ? l.selectCategory : d.categoryPath(target)),
                trailing: const Icon(Icons.arrow_drop_down),
                onTap: _pickTarget,
              ),
          ],
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: expenseColor, minimumSize: const Size(0, 40)),
          onPressed: move && target == null ? null : () => Navigator.pop(context, (moveTo: move ? target : null)),
          child: Text(l.delete),
        ),
      ],
    );
  }
}

// -------------------------------------------------------------------- accounts

class AccountsScreen extends StatelessWidget {
  final AppState state;
  const AccountsScreen({super.key, required this.state});
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final d = state.data;
    final cur = d.settings.currency;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(l.accounts), actions: [
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: Colors.white),
          onPressed: () {
            for (final a in d.accounts) {
              a.included = true;
            }
            state.save();
          },
          icon: const Icon(Icons.done_all),
          label: Text(l.allMasculine),
        ),
      ]),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => openAccountForm(context, state), icon: const Icon(Icons.add), label: Text(l.addAccount)),
      body: ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 96), children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
          child: Text(l.accountsHint, style: TextStyle(color: cs.onSurfaceVariant)),
        ),
        for (final a in d.accounts)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Checkbox(
                value: a.included,
                onChanged: (v) {
                  a.included = v ?? true;
                  if (!d.accounts.any((x) => x.included)) a.included = true;
                  state.save();
                },
              ),
              title: Row(children: [
                Flexible(child: Text(a.name, style: TextStyle(fontWeight: FontWeight.w600, decoration: a.closed ? TextDecoration.lineThrough : null))),
                if (d.settings.defaultAccount == a.id)
                  const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.star, size: 16, color: brandGold)),
              ]),
              subtitle: Text('${signedMoney(d.accountBalance(a.id), cur)}${a.closed ? ' · ${l.accountClosed}' : ''}'),
              trailing: PopupMenuButton<String>(
                onSelected: (v) => _action(context, a, v),
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'default', child: Text(l.setDefaultAccount)),
                  PopupMenuItem(value: 'edit', child: Text(l.edit)),
                  PopupMenuItem(value: 'close', child: Text(a.closed ? l.reopen : l.close)),
                  PopupMenuItem(value: 'transfer', child: Text(l.newTransfer)),
                  PopupMenuItem(value: 'adjust', child: Text(l.adjustBalance)),
                  PopupMenuItem(value: 'delete', child: Text(l.delete, style: const TextStyle(color: expenseColor))),
                ],
              ),
              onTap: () => openAccountForm(context, state, existing: a),
            ),
          ),
      ]),
    );
  }

  Future<void> _action(BuildContext context, Account a, String v) async {
    final d = state.data;
    switch (v) {
      case 'default':
        d.settings.defaultAccount = a.id;
      case 'edit':
        return openAccountForm(context, state, existing: a);
      case 'close':
        a.closed = !a.closed;
      case 'transfer':
        return openTransferForm(context, state, from: a.id);
      case 'adjust':
        return _adjust(context, a);
      case 'delete':
        if (d.accounts.length == 1) {
          state.notify(context.l10n.keepOneAccount, error: true);
          return;
        }
        final n = d.operations.where((o) => o.account == a.id).length;
        if (!await confirmDialog(context, context.l10n.deleteAccountTitle, context.l10n.deleteAccountBody(n))) return;
        d.deleteAccount(a.id);
    }
    await state.save();
  }

  Future<void> _adjust(BuildContext context, Account a) async {
    final d = state.data;
    final now = d.accountBalance(a.id);
    final v = await showCalculator(context, initialCents: now.abs(), currency: d.settings.currency);
    if (v == null || !context.mounted) return;
    final negative = now < 0 && await confirmDialog(context, context.l10n.negativeBalanceTitle, context.l10n.negativeBalanceBody, ok: context.l10n.yesNegative, danger: false);
    final target = negative ? -v : v;
    final diff = target - now;
    if (!context.mounted) return;
    final l = context.l10n;
    final cur = d.settings.currency;
    if (!await confirmDialog(context, l.adjustBalance, l.adjustBalanceBody(signedMoney(now, cur), signedMoney(target, cur), signedMoney(diff, cur)), ok: l.adjust, danger: false)) return;
    d.adjustBalance(a.id, target, l.specialAdjustment);
    await state.save();
  }
}

Future<void> openAccountForm(BuildContext context, AppState s, {Account? existing}) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (c) => Padding(padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom), child: _AccountForm(state: s, existing: existing)),
    );

class _AccountForm extends StatefulWidget {
  final AppState state;
  final Account? existing;
  const _AccountForm({required this.state, this.existing});
  @override
  State<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<_AccountForm> {
  Data get d => widget.state.data;
  late final name = TextEditingController(text: widget.existing?.name ?? '');
  late int opening = widget.existing?.openingCents.abs() ?? 0;
  late bool negative = (widget.existing?.openingCents ?? 0) < 0;
  late DateTime openDate = widget.existing?.openingDate ?? today();
  late int color = widget.existing?.color ?? palette[(d.accounts.length + 8) % palette.length];
  String? error;

  void _save() {
    final n = name.text.trim();
    if (n.isEmpty) return setState(() => error = context.l10n.enterName);
    final cents = negative ? -opening : opening;
    final e = widget.existing;
    if (e != null) {
      e
        ..name = n
        ..openingCents = cents
        ..openingDate = openDate
        ..color = color;
    } else {
      d.accounts.add(Account(id: d.newId(), name: n, openingCents: cents, openingDate: openDate, color: color));
    }
    widget.state.save();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cur = d.settings.currency;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(widget.existing == null ? l.newAccount : l.editAccount, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        TextField(controller: name, maxLength: 40, decoration: InputDecoration(labelText: l.name)),
        Row(children: [
          Expanded(
            child: InkWell(
              onTap: () async {
                final v = await showCalculator(context, initialCents: opening, currency: cur);
                if (v != null) setState(() => opening = v);
              },
              child: InputDecorator(decoration: InputDecoration(labelText: l.openingAmount), child: Text(fmtMoney(negative ? -opening : opening, cur))),
            ),
          ),
          const SizedBox(width: 10),
          FilterChip(label: Text(l.negative), selected: negative, onSelected: (v) => setState(() => negative = v)),
        ]),
        const SizedBox(height: 12),
        InkWell(
          onTap: () async {
            final v = await showDatePicker(context: context, initialDate: openDate, firstDate: DateTime(1990), lastDate: DateTime(2100));
            if (v != null) setState(() => openDate = dateOnly(v));
          },
          child: InputDecorator(decoration: InputDecoration(labelText: l.openingDate), child: Text(fmtDate(openDate))),
        ),
        if (widget.existing != null) ...[
          const SizedBox(height: 12),
          InputDecorator(decoration: InputDecoration(labelText: l.currentBalance), child: Text(signedMoney(d.accountBalance(widget.existing!.id), cur))),
        ],
        const SizedBox(height: 14),
        Text(l.color),
        const SizedBox(height: 8),
        ColorChooser(value: color, onChanged: (c) => setState(() => color = c)),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(error!, style: const TextStyle(color: expenseColor))),
        const SizedBox(height: 16),
        FilledButton(onPressed: _save, child: Text(l.ok)),
      ]),
    );
  }
}

// ------------------------------------------------------------------- templates

class TemplatesScreen extends StatelessWidget {
  final AppState state;
  const TemplatesScreen({super.key, required this.state});
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final d = state.data;
    return Scaffold(
      appBar: AppBar(title: Text(l.templates)),
      floatingActionButton: FloatingActionButton(
        tooltip: l.newTemplate,
        onPressed: () => openTemplateForm(context, state),
        child: const Icon(Icons.add, size: 30),
      ),
      body: d.templates.isEmpty
          ? EmptyState(text: l.noTemplatesLong)
          : ListView(padding: const EdgeInsets.only(bottom: 96), children: [
              for (final t in d.templates)
                ListTile(
                  leading: categoryAvatar(d, t.category),
                  title: Text(t.title.isEmpty ? d.categoryName(t.category) : t.title),
                  subtitle: Text('${d.categoryPath(t.category)} · ${d.accountName(t.account)}'),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(fmtMoney(t.amountCents, d.settings.currency), style: TextStyle(color: amountColor(t.type), fontWeight: FontWeight.w600)),
                    IconButton(
                      tooltip: l.delete,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        if (!await confirmDialog(context, l.deleteTemplateTitle, l.deleteTemplateBody)) return;
                        d.templates.remove(t);
                        state.save();
                      },
                    ),
                  ]),
                  onTap: () => openOperationForm(context, state, template: t),
                ),
            ]),
    );
  }
}

// --------------------------------------------------------- simple op lists

enum OpsList { uncategorized, planned }

class SimpleOpsScreen extends StatelessWidget {
  final AppState state;
  final OpsList kind;
  const SimpleOpsScreen({super.key, required this.state, required this.kind});
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final d = state.data;
    final now = today();
    final planned = kind == OpsList.planned;
    final ops = planned ? d.plannedOps(now) : d.bookedOps(now: now).where((o) => o.category == null).toList();
    final inc = ops.where((o) => o.type == OpType.income).fold<int>(0, (a, o) => a + o.amountCents);
    final exp = ops.where((o) => o.type == OpType.expense).fold<int>(0, (a, o) => a + o.amountCents);
    final cur = d.settings.currency;
    return Scaffold(
      appBar: AppBar(title: Text(planned ? l.plannedOperations : l.uncategorized)),
      body: ops.isEmpty
          ? EmptyState(text: planned ? l.noPlannedOperations(d.settings.plannedMonthsAhead) : l.allCategorized)
          : ListView(padding: const EdgeInsets.only(bottom: 32), children: [
              Container(
                color: brandGreen,
                padding: const EdgeInsets.all(14),
                child: Text(
                  planned
                      ? l.plannedSummary(d.settings.plannedMonthsAhead, fmtMoney(inc, cur), fmtMoney(exp, cur))
                      : l.uncategorizedCount(ops.length),
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              ...groupedOps(context, d, planned ? ops : ops, planned: planned, onTap: (o) => openOperation(context, state, o)),
            ]),
    );
  }
}

// --------------------------------------------------------------------- history

class HistoryScreen extends StatefulWidget {
  final AppState state;
  const HistoryScreen({super.key, required this.state});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final filter = OpFilter()..from = DateTime(today().year - 1, today().month, today().day);
  SortBy sort = SortBy.dateDesc;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = widget.state;
    final d = s.data;
    final cur = d.settings.currency;
    final now = today();
    // stops at today even when the filter's end date is later: future ones are "programmate"
    final ops = d.filtered(filter, sort: sort, until: now);
    final to = filter.to;
    final inc = ops.where((o) => o.type == OpType.income).fold<int>(0, (a, o) => a + o.amountCents);
    final exp = ops.where((o) => o.type == OpType.expense).fold<int>(0, (a, o) => a + o.amountCents);
    final byDate = sort == SortBy.dateDesc || sort == SortBy.dateAsc;
    return Scaffold(
      appBar: AppBar(title: Text(l.history), actions: [
        PopupMenuButton<SortBy>(
          icon: const Icon(Icons.sort),
          tooltip: l.sort,
          initialValue: sort,
          onSelected: (v) => setState(() => sort = v),
          itemBuilder: (_) => [for (final v in SortBy.values) PopupMenuItem(value: v, child: Text(v.label))],
        ),
        IconButton(
          tooltip: l.filter,
          icon: Badge(isLabelVisible: filter.active, child: const Icon(Icons.filter_alt_outlined)),
          onPressed: () async {
            await Navigator.of(context).push(MaterialPageRoute(builder: (_) => FilterScreen(state: s, filter: filter, title: l.historyFilter)));
            setState(() {});
          },
        ),
      ]),
      body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.periodLabel(
                  filter.from == null ? l.periodFromStart : l.periodFromDate(fmtDate(filter.from!)),
                  to == null || !to.isBefore(now) ? l.periodToToday : l.periodToDate(fmtDate(to)),
                )),
                if (filter.category != null) Text(l.categoryLabel(d.categoryName(filter.category))),
                if (filter.account != null) Text(l.accountLabel(d.accountName(filter.account))),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: Text('${l.incomes}\n${fmtMoney(inc, cur)}', style: const TextStyle(color: incomeColor, fontWeight: FontWeight.w600))),
                  Expanded(child: Text('${l.expenses}\n${fmtMoney(exp, cur)}', style: const TextStyle(color: expenseColor, fontWeight: FontWeight.w600))),
                  Expanded(child: Text('${l.balance}\n${signedMoney(inc - exp, cur)}', style: const TextStyle(fontWeight: FontWeight.w600))),
                ]),
              ]),
            ),
          ),
        ),
        if (ops.isEmpty) const EmptyState(),
        if (byDate)
          ...groupedOps(context, d, ops, onTap: (o) => openOperation(context, s, o))
        else
          for (final o in ops) OpTile(data: d, op: o, showDate: true, onTap: () => openOperation(context, s, o)),
      ]),
    );
  }
}

class FilterScreen extends StatefulWidget {
  final AppState state;
  final OpFilter filter;
  final String title;
  const FilterScreen({super.key, required this.state, required this.filter, required this.title});
  @override
  State<FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends State<FilterScreen> {
  OpFilter get f => widget.filter;
  late final text = TextEditingController(text: f.text);
  late final tag = TextEditingController(text: f.tag);
  late final minC = TextEditingController(text: f.minCents == null ? '' : moneyInput(f.minCents!));
  late final maxC = TextEditingController(text: f.maxCents == null ? '' : moneyInput(f.maxCents!));

  Widget _date(String label, DateTime? v, ValueChanged<DateTime?> set) => Expanded(
        child: InkWell(
          onTap: () async {
            final r = await showDatePicker(context: context, initialDate: v ?? today(), firstDate: DateTime(2000), lastDate: DateTime(2100));
            if (r != null) setState(() => set(dateOnly(r)));
          },
          child: InputDecorator(
            decoration: InputDecoration(labelText: label, suffixIcon: v == null ? null : IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() => set(null)))),
            child: Text(v == null ? '—' : fmtDate(v)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final d = widget.state.data;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        // Both can be on, not both off (the list would always be empty).
        SegmentedButton<OpType>(
          multiSelectionEnabled: true,
          segments: [
            ButtonSegment(value: OpType.expense, label: Text(l.expenses), icon: const Icon(Icons.arrow_downward)),
            ButtonSegment(value: OpType.income, label: Text(l.incomes), icon: const Icon(Icons.arrow_upward)),
          ],
          selected: {if (f.expenses) OpType.expense, if (f.incomes) OpType.income},
          onSelectionChanged: (s) => setState(() {
            f.expenses = s.contains(OpType.expense);
            f.incomes = s.contains(OpType.income);
          }),
          style: SegmentedButton.styleFrom(minimumSize: const Size(0, 48)),
        ),
        const SizedBox(height: 16),
        TextField(controller: text, decoration: InputDecoration(labelText: l.textFilter, prefixIcon: const Icon(Icons.search))),
        const SizedBox(height: 12),
        InkWell(
          onTap: () async {
            final c = await pickCategory(context, widget.state, includeArchived: true);
            if (c != null) setState(() => f.category = c.id);
          },
          child: InputDecorator(
            decoration: InputDecoration(labelText: l.category, suffixIcon: f.category == null ? null : IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() => f.category = null))),
            child: Text(f.category == null ? l.allFeminine : d.categoryPath(f.category)),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int?>(
          initialValue: f.account,
          decoration: InputDecoration(labelText: l.account),
          items: [DropdownMenuItem<int?>(value: null, child: Text(l.allMasculine)), for (final a in d.accounts) DropdownMenuItem<int?>(value: a.id, child: Text(a.name))],
          onChanged: (v) => setState(() => f.account = v),
        ),
        const SizedBox(height: 16),
        Text(l.criteria, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Row(children: [_date(l.dateFrom, f.from, (v) => f.from = v), const SizedBox(width: 10), _date(l.dateTo, f.to, (v) => f.to = v)]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: TextField(controller: minC, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: l.amountFrom))),
          const SizedBox(width: 10),
          Expanded(child: TextField(controller: maxC, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: l.amountTo))),
        ]),
        const SizedBox(height: 12),
        Autocomplete<String>(
          initialValue: TextEditingValue(text: f.tag),
          optionsBuilder: (v) => d.allTags().where((t) => t.toLowerCase().contains(v.text.toLowerCase())),
          onSelected: (v) => tag.text = v,
          fieldViewBuilder: (c, ctrl, focus, _) {
            ctrl.addListener(() => tag.text = ctrl.text);
            return TextField(controller: ctrl, focusNode: focus, decoration: InputDecoration(labelText: l.tag, prefixIcon: const Icon(Icons.local_offer_outlined)));
          },
        ),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 50)),
              onPressed: () {
                f.clear();
                Navigator.pop(context);
                widget.state.save();
              },
              child: Text(l.clear),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              onPressed: () {
                f.text = text.text.trim();
                f.tag = tag.text.trim().replaceAll('#', '');
                f.minCents = minC.text.trim().isEmpty ? null : parseMoney(minC.text);
                f.maxCents = maxC.text.trim().isEmpty ? null : parseMoney(maxC.text);
                Navigator.pop(context);
                widget.state.save();
              },
              child: Text(l.ok),
            ),
          ),
        ]),
      ]),
    );
  }
}

// ------------------------------------------------------------------- recurring

class RecurringScreen extends StatelessWidget {
  final AppState state;
  const RecurringScreen({super.key, required this.state});
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final d = state.data;
    final cur = d.settings.currency;
    return Scaffold(
      appBar: AppBar(title: Text(l.recurringOrders)),
      floatingActionButton: FloatingActionButton(tooltip: l.newRecurringOrder, onPressed: () => openNewRecurringForm(context, state), child: const Icon(Icons.add)),
      body: d.recurring.isEmpty
          ? EmptyState(text: l.noRecurringOrders)
          : ListView(padding: const EdgeInsets.all(12), children: [
              for (final r in d.recurring)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    leading: categoryAvatar(d, r.category),
                    title: Row(children: [
                      Expanded(child: Text(r.title.isEmpty ? d.categoryName(r.category) : r.title, style: const TextStyle(fontWeight: FontWeight.w700))),
                      Text('${r.type == OpType.income ? '+' : '-'}${fmtMoney(r.amountCents, cur)}', style: TextStyle(fontWeight: FontWeight.w700, color: amountColor(r.type))),
                    ]),
                    subtitle: Text(
                      '${r.frequency.label} · ${fmtDate(r.start)} – ${r.end == null ? l.noEndDateInline : fmtDate(r.end!)}\n'
                      '${r.end != null && r.nextDate.isAfter(r.end!) ? l.recurringEnded : l.nextRun(fmtDate(r.nextDate))} · ${d.accountName(r.account)}',
                    ),
                    isThreeLine: true,
                    onTap: () => openRecurringForm(context, state, r),
                  ),
                ),
            ]),
    );
  }
}

// ------------------------------------------------------------------- transfers

class TransfersScreen extends StatelessWidget {
  final AppState state;
  const TransfersScreen({super.key, required this.state});
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final d = state.data;
    final list = [...d.transfers]..sort((a, b) => b.date.compareTo(a.date));
    return Scaffold(
      appBar: AppBar(title: Text(l.transfers)),
      floatingActionButton: FloatingActionButton(tooltip: l.newTransfer, onPressed: () => openTransferForm(context, state), child: const Icon(Icons.add)),
      body: list.isEmpty
          ? EmptyState(text: l.noTransfers)
          : ListView(children: [
              for (final t in list)
                ListTile(
                  leading: const Avatar(text: '', color: 0xFF3F51B5, icon: Icons.swap_horiz),
                  title: Text(t.title.isEmpty ? l.transferTitle(d.accountName(t.from), d.accountName(t.to)) : t.title),
                  subtitle: Text('${fmtDate(t.date)} · ${d.accountName(t.from)} → ${d.accountName(t.to)}'),
                  trailing: Text(fmtMoney(t.amountCents, d.settings.currency), style: const TextStyle(color: transferColor, fontWeight: FontWeight.w700)),
                  onTap: () => openTransferForm(context, state, existing: t),
                ),
            ]),
    );
  }
}
