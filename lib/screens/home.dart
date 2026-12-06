import 'package:flutter/material.dart';

import '../brand.dart';
import '../format.dart';
import '../l10n/l10n.dart';
import '../model.dart';
import '../state.dart';
import '../stats.dart';
import '../theme.dart';
import '../widgets.dart';
import 'data_screens.dart';
import 'forms.dart';
import 'manage.dart';
import 'tabs.dart';

class HomeShell extends StatefulWidget {
  final AppState state;
  const HomeShell({super.key, required this.state});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0;
  /// Year shown by Report; null = the year of the current month.
  int? reportYear;
  bool expanded = false;

  List<(IconData, IconData, String)> _tabs(AppLocalizations l) => [
        (Icons.home_outlined, Icons.home, l.tabOperations),
        (Icons.style_outlined, Icons.style, l.tabOverview),
        (Icons.insights_outlined, Icons.insights, l.tabReports),
      ];

  void push(Widget Function() page) => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ListenableBuilder(listenable: widget.state, builder: (_, _) => page()),
      ));

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = widget.state;
    final d = s.data;
    final cur = d.settings.currency;
    final month = s.month;
    // The header is the net of what the Operazioni list shows, so it follows the filter.
    final net = d.listedOps(s.homeFilter, month).fold<int>(0, (a, o) => a + o.signed);

    final fd = d.settings.firstDayOfMonth;
    final ry = reportYear ?? monthPeriod(today(), fd).start.year;
    final ryPeriod = statYear(ry, fd);
    final PeriodBar title;
    if (tab == 2) {
      title = PeriodBar(
        title: '$ry',
        color: Colors.white,
        onPrev: ryPeriod.hasPreviousFrom(d.firstOperationDate()) ? () => setState(() => reportYear = ry - 1) : null,
        onNext: ryPeriod.hasNextUpTo(today()) ? () => setState(() => reportYear = ry + 1) : null,
      );
    } else if (tab == 1 && s.summaryByYear) {
      title = PeriodBar(
        title: '${s.shownYear}',
        color: Colors.white,
        onPrev: s.canShiftYearBack ? () => s.shiftYear(-1) : null,
        onNext: s.canShiftYearForward ? () => s.shiftYear(1) : null,
      );
    } else {
      title = PeriodBar(
        title: monthTitle(month.start, month.end),
        color: Colors.white,
        onPrev: s.canShiftBack ? () => s.shiftMonth(-1) : null,
        onNext: s.canShiftForward ? () => s.shiftMonth(1) : null,
        titleTooltip: l.chooseMonth,
        onTitleTap: () async {
          final m = await pickMonth(context, shown: s.cursor, first: d.firstOperationDate(), firstDayOfMonth: d.settings.firstDayOfMonth);
          if (m != null) s.showMonth(m);
        },
      );
    }

    final body = switch (tab) {
      0 => OperationsTab(state: s),
      1 => OverviewTab(state: s),
      _ => ReportTab(
          state: s,
          year: ry,
          onYear: () {
            s.showInSummary(ryPeriod.end, byYear: true);
            setState(() => tab = 1);
          },
          onMonth: (p) {
            s.showInSummary(p.start, byYear: false);
            setState(() => tab = 1);
          },
        ),
    };

    return Scaffold(
      drawer: _drawer(context),
      appBar: AppBar(
        title: title,
        actions: [
          if (tab == 0)
            IconButton(
              tooltip: l.filter,
              icon: Badge(isLabelVisible: s.homeFilter.active, child: const Icon(Icons.filter_alt_outlined)),
              onPressed: () => push(() => FilterScreen(state: s, filter: s.homeFilter, title: l.filterOperations)),
            ),
          if (s.demo || s.pinOn)
            IconButton(tooltip: s.demo ? l.exitDemo : l.lockNow, icon: Icon(s.demo ? Icons.logout : Icons.lock_outline), onPressed: s.lock),
        ],
        bottom: tab == 0
            ? PreferredSize(
                preferredSize: const Size.fromHeight(44),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(signedMoney(net, cur), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600)),
                ),
              )
            : null,
      ),
      // Only on the Operazioni tab: the other tabs are for looking at the data.
      floatingActionButton: tab == 0
          ? FloatingActionButton(
              tooltip: l.newOperation,
              onPressed: () => openOperationForm(context, s),
              child: const Icon(Icons.add, size: 30),
            )
          : null,
      body: Column(children: [
        if (s.demo)
          Material(
            color: warnColor.withValues(alpha: 0.15),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(children: [
                const Icon(Icons.science_outlined, color: warnColor, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(l.demoBanner, style: const TextStyle(color: warnColor, fontSize: 13))),
              ]),
            ),
          ),
        Expanded(child: body),
      ]),
      bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
        _balanceStrip(context),
        NavigationBar(
          selectedIndex: tab,
          height: 68,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: [for (final t in _tabs(l)) NavigationDestination(icon: Icon(t.$1), selectedIcon: Icon(t.$2, color: accentOf(context)), label: t.$3)],
        ),
      ]),
    );
  }

  /// "corrente" (wallet) and "previsto" (clock); tap to expand into a bottom sheet.
  Widget _balanceStrip(BuildContext context) {
    final s = widget.state;
    final d = s.data;
    final cur = d.settings.currency;
    final now = today();
    final current = d.currentBalance();
    final planned = d.plannedNetToMonthEnd(now);
    final cs = Theme.of(context).colorScheme;
    Widget value(IconData icon, String label, int? v) => Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: cs.primary, size: 22),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(label, style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
            Text(v == null ? '-' : signedMoney(v, cur), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: (v ?? 0) < 0 ? expenseColor : cs.onSurface)),
          ]),
        ]);
    return Material(
      color: cs.surface,
      elevation: 3,
      child: InkWell(
        onTap: () => setState(() => expanded = !expanded),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 180),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(expanded ? Icons.expand_more : Icons.expand_less, size: 18, color: cs.onSurfaceVariant),
              if (expanded) ...[
                for (final a in d.accounts.where((a) => a.included))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(children: [
                      Dot(Color(a.color)),
                      const SizedBox(width: 8),
                      Expanded(child: Text(a.name, overflow: TextOverflow.ellipsis)),
                      Text(signedMoney(d.accountBalance(a.id), cur), style: const TextStyle(fontWeight: FontWeight.w600)),
                    ]),
                  ),
                const Divider(height: 16),
              ],
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                value(Icons.account_balance_wallet, context.l10n.balanceCurrent, current),
                value(Icons.schedule, context.l10n.balancePlanned, planned),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _drawer(BuildContext context) {
    final l = context.l10n;
    final s = widget.state;
    final d = s.data;
    void go(Widget Function() page) {
      Navigator.pop(context);
      push(page);
    }

    Widget item(IconData icon, String label, VoidCallback onTap, {bool selected = false}) => ListTile(
          leading: Icon(icon, color: selected ? accentOf(context) : null),
          title: Text(label, style: TextStyle(fontWeight: selected ? FontWeight.w600 : FontWeight.w400, color: selected ? accentOf(context) : null)),
          selected: selected,
          onTap: onTap,
        );
    final included = d.accounts.where((a) => a.included).length;
    return NavigationDrawer(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 44, 20, 16),
          decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF1A9179), brandGreen, Color(0xFF0B6352)])),
          child: Row(children: [
            const NummiMark(size: 48, tone: LogoTone.onColor),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const NummiWordmark(fontSize: 28, color: Colors.white),
                const SizedBox(height: 4),
                Text(s.demo ? l.demoMode : l.encryptedOnPhone, style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
              ]),
            ),
          ]),
        ),
        ListTile(
          leading: const Icon(Icons.account_balance),
          title: Text(l.accounts.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.5)),
          subtitle: Text(l.accountsIncluded('$included', '${d.accounts.length}', signedMoney(d.currentBalance(), d.settings.currency))),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => go(() => AccountsScreen(state: s)),
        ),
        const Divider(),
        item(Icons.desktop_windows_outlined, l.menuHome, () => Navigator.pop(context), selected: true),
        item(Icons.extension_outlined, l.categories, () => go(() => CategoriesScreen(state: s))),
        item(Icons.file_copy_outlined, l.templates, () => go(() => TemplatesScreen(state: s))),
        const Divider(),
        item(Icons.help_outline, l.uncategorized, () => go(() => SimpleOpsScreen(state: s, kind: OpsList.uncategorized))),
        item(Icons.hourglass_empty, l.history, () => go(() => HistoryScreen(state: s))),
        item(Icons.repeat, l.recurringOrders, () => go(() => RecurringScreen(state: s))),
        item(Icons.event_repeat, l.plannedOperations, () => go(() => SimpleOpsScreen(state: s, kind: OpsList.planned))),
        item(Icons.swap_horiz, l.transfers, () => go(() => TransfersScreen(state: s))),
        const Divider(),
        item(Icons.backup_outlined, l.backup, () => go(() => BackupScreen(state: s))),
        item(Icons.import_export, l.importExport, () => go(() => ImportExportScreen(state: s))),
        item(Icons.settings_outlined, l.settings, () => go(() => SettingsScreen(state: s))),
        item(Icons.info_outline, l.about, () => go(() => const AboutScreen())),
        const SizedBox(height: 12),
      ],
    );
  }
}
