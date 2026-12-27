# Nummi — mechanics sheet

(Logo, colours and brand files: `branding/`.)

Platform: Android app built with Flutter.

## Data model

| Entity | Fields |
|---|---|
| `Account` | `name, openingCents, openingDate, included, closed` + default account in settings |
| `Category` | `name, parent, color, shade, defaultType, favorite, archived, special, order, lastUsed` |
| `Operation` | title, type (income/expense), amount in cents, note, date, category, account, recurring order, tags (list) |
| `RecurringOrder` | operation fields + `frequency, start, end, nextDate` |
| `Template` | title, type, amount, note, category, account, tags |
| `Transfer` | `from, to, …` + two linked operations |

* Money in integer cents.
* One currency for the whole app.
* Special categories: opening balance, transfer, balance adjustment.
* No budgets, limits or goals.

## Rules and formulas

* **Transfer** = an expense in the source account and an income in the target, both in the
  Transfer category (`Data.addTransfer`).
* **Account balance** = opening amount + operations up to the day (`accountBalance`).
  **Total / "corrente"** = income − expense over *included* accounts, only operations dated up
  to today (`currentBalance`).
* **"previsto"**: the net of the planned operations (future single operations plus recurring
  occurrences) from tomorrow to the end of the current month period. It is NOT added to the
  current balance (`plannedNetToMonthEnd`); shown as "-" when there is nothing planned.
* **Included accounts** filter every list and total.
* **Operazioni header** and **day headers** = net of the operations listed under them, transfers
  included, so they follow the Operazioni filter (`Data.listedOps`, `groupedOps`). The two legs of
  a transfer between included accounts cancel out; with only incomes or only expenses selected,
  one leg is listed and counts.
* **Shared filter** (`AppState.homeFilter`, funnel icon in the header): one filter for
  Operazioni, Riepilogo, Report and the detail page; "Filtro attivo" with "Pulisci" is shown
  while it is on. Riepilogo, Report and the detail page compute everything, averages and
  comparisons included, on the matching operations (`AppState.statData`, `Data.filteredBy`), so
  with only expenses or only incomes selected there is nothing to net by category. Its dates
  combine with the period shown, and averages skip the months outside them. Balances and the
  period arrows ignore it. Cronologia has its own filter.
* **Today is the limit**: lists, totals and reports (Operazioni, Riepilogo, Report,
  Cronologia, Senza categoria) only use operations dated up to today (`Data.bookedOps`,
  `statOps`); later ones appear only in Operazioni programmate and in "previsto". The arrows
  stop at the current month / year (`Period.hasNextUpTo`) and, going back, at the one
  holding the first operation (`Data.firstOperationDate`, `Period.hasPreviousFrom`). CSV
  export keeps every operation.
* **Month picker**: tapping the month title (Operazioni, Riepilogo and Report by month) slides down from
  the top a year with its 12 months, limited the same way, and a "Mese corrente" button
  (`pickMonth`). The title looks the same as before, with no extra icon.
* **Month period** starts on the "first day of the month" setting (default 1); if today is before
  it, the period began last month (`monthPeriod`). Anno in Riepilogo and Report uses the year's
  twelve month periods (`statYear`; with first day 1 it is the calendar year).
* **Exclude transfers from statistics**: default **true** (`Data.statOps`).
* **Group expenses and incomes by category** (`Settings.netByCategory`, default **true**): in
  Riepilogo and Report each main category (subcategories included; "Senza categoria" counts as
  one) is listed once, with income − expense of the period shown: among the expenses if negative,
  the incomes if positive, nowhere at zero. The income and expense totals are the sums of these
  balances; the net never changes. Each period is netted on its own, so a year's incomes can
  differ from the sum of its months'. The detail page lists the operations of both types and uses
  balances for total, average, trend and subcategories; a subcategory on the other side keeps its
  own sign, without a percentage. Tags always keep the two amounts apart. Transfers, when not
  excluded, cancel out between included accounts. Off: expenses and incomes are counted separately.
* **Recurring** (`Frequency`, 11 values): every day, week, 2 weeks, 3 weeks, month, 2, 3, 4,
  6 months, year, 2 years; optional end date only. Due occurrences are booked at unlock / resume
  (`materializeRecurring`); month steps keep the start day, clamped to the month end.
* **Planned operations** = future single operations + projected occurrences of recurring orders,
  up to 12 months ahead by default (`plannedOps`). Ended orders (next date after their end date)
  add nothing.
* **New recurring order**: "+" in Ordini ricorrenti opens the operation form with the recurrence
  already on (no checkbox); "+" in Template likewise creates a template.
* **Editing a recurring order** asks "Tutte / Solo future" (`regenerateRecurring`).
* **Balance adjustment** books the difference in the adjustment category (`adjustBalance`).
* **Deleting an account** removes its operations, templates and recurring orders.
* **Deleting a category** asks where its operations, recurring orders and templates go: "Senza
  categoria" (default) or another category, not archived or special (`Data.deleteCategory`,
  `moveTo`). Only what is directly in the category moves: its children are lifted one level, keep
  their operations and take the deleted category's palette colour.
* **Category colours**: a main category has one of the 16 palette colours (`palette`, chosen in
  the category form). A subcategory always shows its main category's colour, made lighter or
  darker by its `shade` (slider, −4…+4, 0 = same colour; `shadeColor`, `Data.categoryColor`), so
  it follows when the main colour changes. Loading data moves main colours outside the palette to
  the nearest palette colour and makes subcategories mirror their parent
  (`normalizeCategoryColors`).
* **Archived categories** (switch in the category form): kept with their operations in lists,
  reports, statistics and filters, and shown dimmed in Categorie, but not offered when picking a
  category for a new or edited operation, template or recurring order (`Data.isArchived`;
  archiving a main category archives its subcategories too). Existing operations, templates and
  recurring orders keep their category; an archived main category takes no new subcategories.
* **Riepilogo**: the month or the year (Mese | Anno, `AppState.summaryByYear`) by top-level
  category for expenses and incomes (bar, percentage, amount) and by tag (amounts only: an
  operation can have several tags). A row opens the **detail page** (`StatsDetailScreen`):
  for a category the total, share and monthly average, plus the difference from that average for
  a month, or from the year before for a year (`previousYearAmount`: the running year is compared
  up to the same day; hidden when the category had nothing, or a balance on the other side, the
  year before); for a tag its expense and income amounts and the net; then a line of the last
  12 months or of the year's months, subcategories (or, for a tag, categories) and operations.
  Its arrows move the same month / year. Among the subcategories, the main category's own row is
  what is in none of them; it opens the same page for those operations only
  (`StatSubject.direct`), as its box in Report's cash flow does.
* **Report**: charts for the same month or year as Riepilogo (same Mese | Anno switch, same
  statistics rules, so the totals match). Data: `ReportStats` in `lib/stats.dart`; drawing:
  `lib/report_charts.dart`. Four cards:
  * **Bilancio**: income and expense bars, with the savings or the deficit.
  * **Flusso di cassa**: income categories on the left, expense categories on the right; the
    difference is "Risparmio" on the right or "Dai risparmi" on the left, so both sides are equal.
    Beyond 7 expense or 4 income categories the smallest ones become "Altre categorie" (never
    just one). Tapping a category with subcategories in the period (chevron, notched bar), or
    "Altre categorie", shows its breakdown in the card; one without (arrow icon) opens the
    detail page. The open category stays while moving between periods, as long as it has an
    amount there. Netted subcategories on the other side are drawn next to their main category.
  * **Spese per categoria**: stacked columns for the last 12 months, or one per year (at most
    6); the 6 largest categories keep their colour. Tapping a column shows that period.
  * **Scostamento dalla media** (month: against the average of the last 12 months) or
    **Variazione sul {year}** (year: against `previousYearAmount`), at most 8 categories; hidden
    when there is nothing earlier to compare with. Above ten times the reference the change is
    shown as ">10×" instead of a percentage, here and in the detail page (`fmtChange`).
* **Settings defaults**: simple date format on, first month day 1, category in first line off,
  hide tags off, exclude transfers on, group by category on, default title = category **off**, title required off,
  planned months 12, automatic backups off (10 kept).
* **CSV export**: UTF-8, first line = header in the app language (Italian:
  `Data di operazione;Tipo;Titolo;Importo;Nota;Nome di categoria;Nome di categoria;Nome di conto;Etichette`),
  then one line per operation ordered by date: `dd-MM-yyyy` ; type 0 income / 1 expense ; title
  (never quoted) ; amount with a dot (e.g. 12.50) ; note ; category name (empty for "Senza
  categoria") ; parent category name (empty for main categories) ; account name ; tags
  (space-separated). Operations of special categories (transfers, opening balance, adjustments)
  are **not** exported. Values starting with a formula character are neutralised.
* **CSV import** reads the same layout: 8 or 9 fields, header line skipped, extra `;` in titles
  rejoined, duplicates skipped, missing categories/parents/accounts created. Dates `dd-MM-yyyy`,
  `dd.MM.yyyy`, `yyyy.MM.dd`, `yyyy-MM-dd`, `dd/MM/yyyy`.
* **Default categories**: Cibo, Casa, Trasporti, Salute, Cura personale, Sport, Abbigliamento,
  Tecnologia, Tempo libero, Viaggi, Formazione, Famiglia, Regali, Banca e investimenti (expense)
  and Lavoro (income), with their subcategories; children share the parent's colour and type,
  except Interessi and Dividendi e rendite (income, in Banca e investimenti). Created in the
  current language (`defaultCategoryTree`, `defaultCategoryNames`).
* **UI**: tabs Operazioni / Riepilogo / Report, side menu (Conti, Categorie, Template,
  Senza categoria, Cronologia, Ordini ricorrenti, Operazioni programmate, Trasferimenti, Backup,
  Importa/esporta, Impostazioni). Operation form order: amount via calculator (✕ red / ✓ green),
  category, Spesa/Entrata, title, date, account, tags, note, save as template, recurring +
  frequency + end date. With "default title = category" on, picking a category fills the title
  unless one was typed by hand. Category list tabs: order / A-Z / favourites / recent. When picking a category, the
  order tab shows only main categories; tapping one opens its subcategories (one at a time),
  with a first "(generica)" row to pick the main category itself. Searching, and the Categorie
  screen, show the whole tree. Colours from the Nummi brand
  (green `#0F7C67` bars, yellow `#F3C14E` "+" button, mint `#3FD0A7` accent in the dark theme;
  `lib/theme.dart`).

## Languages

* English and Italian (Flutter gen-l10n, `lib/l10n/`). The CSV header is written in the app
  language; the importer skips any header line.

## Left out on purpose

* Ads, subscriptions, sync to a developer server, web version. The only network use is the
  optional backup to the person's own Google Drive.
* Daily "no operations today" reminder notification: not built yet. Automatic backups exist only
  towards Google Drive (below), not to a local folder.

## Security

* Data file encrypted with XChaCha20-Poly1305 (fresh 24-byte nonce per save, authenticated);
  the 256-bit data key is random and kept in Android Keystore-backed secure storage.
* Unlock with a **6-digit PIN** (weak PINs like 111111 / 123456 refused) or fingerprint.
  Only an Argon2id hash of the PIN is stored (19 MiB, 2 passes, 16-byte salt).
* The PIN is on by default and can be turned off in Impostazioni (current PIN required, with a
  warning); then the app opens directly, the data file stays encrypted with the Keystore key.
* 5 wrong PINs → 30 s wait, doubling every further 5 (max 1 h).
* The PIN is asked again **as soon as the app is left** (Home, other app, screen off) — default
  "Subito"; can be relaxed to 1, 5 or 15 minutes. File pickers, share sheet and the fingerprint
  window don't trigger it.
* Fingerprint: checked and prompted through Android's own APIs (MainActivity channel
  `nummi/fingerprint`: FingerprintManager dialog on Android 6-8, system BiometricPrompt on 9+),
  because the androidx/local_auth library reports "no hardware" on some Android 7 phones.
  Turning it on asks for a fingerprint once.
* FLAG_SECURE in release builds (no screenshots, hidden in recent apps); allowBackup=false +
  data-extraction rules.
* Backups are encrypted with a separate backup password (Argon2id + XChaCha20-Poly1305), so they
  can be restored on another phone. Data file `nummi.vault` (header `NMV1`), backups `.nummi`
  (header `NMB1`); backups with the older header `MFB1` (`.mfb`) are still accepted. CSV export
  warns that it is not encrypted and guards against spreadsheet formula injection.
* **Google Drive backup** (optional, Backup screen): Google sign-in (google_sign_in 7) with the
  `drive.file` scope only, files in a visible "Nummi" folder, newest 10 kept. Only `NMB1` files
  encrypted with the backup password leave the phone (Google sees the file name (with date and time) and size).
  Two phones connected to the same account share the folder and its newest-10 retention. The
  release build has the INTERNET permission for this; nothing goes online until Drive is connected.
  Automatic backups: the backup password is asked once; its Argon2id key and salt are kept in
  Keystore-backed storage (never inside the data or the backups), so each backup is just an
  XChaCha20-Poly1305 seal. They run when the app is left, and on unlock / return if one is due
  (data changed and every change / daily / weekly / monthly passed); no background work, since
  the data only changes while the app is used. Settings of this phone: `drive_backup_v1` in
  secure storage (`lib/auto_backup.dart`, `lib/drive_backup.dart`).
