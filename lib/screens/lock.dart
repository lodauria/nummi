// First-run setup (welcome cards, currency, main account or backup to restore, PIN, fingerprint)
// and the PIN lock.

import 'dart:async';

import 'package:flutter/material.dart';

import '../brand.dart';
import '../drive.dart';
import '../l10n/l10n.dart';
import '../model.dart';
import '../state.dart';
import '../theme.dart';
import '../vault.dart';
import '../widgets.dart';
import 'data_screens.dart';
import 'drive_section.dart';

/// Numeric keypad with dots for the 6-digit PIN.
class PinPad extends StatefulWidget {
  final String title;
  final String? subtitle;
  final String? error;
  final bool enabled;
  final ValueChanged<String> onComplete;
  final VoidCallback? onBiometric;
  const PinPad({super.key, required this.title, this.subtitle, this.error, this.enabled = true, required this.onComplete, this.onBiometric});
  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String pin = '';

  void _key(String k) {
    if (!widget.enabled) return;
    setState(() {
      if (k == '⌫') {
        if (pin.isNotEmpty) pin = pin.substring(0, pin.length - 1);
      } else if (pin.length < pinLength) {
        pin += k;
      }
    });
    if (pin.length == pinLength) {
      final p = pin;
      Future.delayed(const Duration(milliseconds: 120), () {
        if (mounted) setState(() => pin = '');
        widget.onComplete(p);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget key(String k, {Widget? child}) => SizedBox(
          width: 76,
          height: 76,
          child: k.isEmpty && child == null
              ? null
              : InkResponse(
                  onTap: k.isEmpty ? widget.onBiometric : () => _key(k),
                  radius: 40,
                  child: Center(child: child ?? Text(k, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w400))),
                ),
        );
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text(widget.title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
      if (widget.subtitle != null) ...[
        const SizedBox(height: 6),
        Text(widget.subtitle!, textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant)),
      ],
      const SizedBox(height: 22),
      Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < pinLength; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            margin: const EdgeInsets.symmetric(horizontal: 8),
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < pin.length ? cs.primary : Colors.transparent,
              border: Border.all(color: i < pin.length ? cs.primary : cs.outline, width: 2),
            ),
          ),
      ]),
      SizedBox(
        height: 40,
        child: Center(child: widget.error == null ? null : Text(widget.error!, textAlign: TextAlign.center, style: const TextStyle(color: expenseColor))),
      ),
      for (final row in const [
        ['1', '2', '3'],
        ['4', '5', '6'],
        ['7', '8', '9'],
      ])
        Row(mainAxisSize: MainAxisSize.min, children: [for (final k in row) key(k)]),
      Row(mainAxisSize: MainAxisSize.min, children: [
        key('', child: widget.onBiometric == null ? null : Icon(Icons.fingerprint, size: 34, color: cs.primary)),
        key('0'),
        key('⌫', child: const Icon(Icons.backspace_outlined)),
      ]),
    ]);
  }
}

class LockScreen extends StatefulWidget {
  final AppState state;
  const LockScreen({super.key, required this.state});
  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String? error;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) async {
      final w = await SecureKeys.waitSeconds();
      if (mounted && w > 0) setState(() => error = appText.tooManyAttempts('$w'));
    });
    if (widget.state.biometricOn) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _bio());
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _bio() async {
    final e = await widget.state.unlockWithBiometric();
    if (mounted && e != null) setState(() => error = e);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              const NummiLogo(height: 56),
              const SizedBox(height: 28),
              if (s.busy) const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator()),
              PinPad(
                title: context.l10n.enterPin,
                error: error,
                enabled: !s.busy,
                onBiometric: s.biometricOn ? _bio : null,
                onComplete: (pin) async {
                  final e = await s.unlockWithPin(pin);
                  if (mounted) setState(() => error = e);
                },
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Welcome cards → currency and main account → PIN (twice) → fingerprint.
/// "Ripristina un backup" on the cards reads a backup instead of the currency/account step.
class OnboardingScreen extends StatefulWidget {
  final AppState state;
  const OnboardingScreen({super.key, required this.state});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int step = 0; // 0..2 cards, 3 setup, 4 pin, 5 repeat pin, 6 fingerprint
  String currency = '€';
  late final account = TextEditingController(text: appText.defaultAccountName);
  String? firstPin;
  String? error;
  Data? restored; // backup read on the welcome cards, used instead of new data
  String? drivePassword; // backup password to keep backing up to Drive with, after a Drive restore
  bool reading = false;

  List<(IconData, String, String)> _cards(AppLocalizations l) => [
        (Icons.account_balance_wallet_outlined, l.onboardingTitle1, l.onboardingText1),
        (Icons.trending_down, l.onboardingTitle2, l.onboardingText2),
        (Icons.pie_chart_outline, l.onboardingTitle3, l.onboardingText3),
      ];

  /// Changes the language during the first run; the default account name follows it
  /// unless the person already typed another one.
  Future<void> _setLanguage(String choice) async {
    final wasDefault = account.text == appText.defaultAccountName;
    await widget.state.setLanguage(choice);
    if (wasDefault) account.text = appText.defaultAccountName;
  }

  Widget _languagePicker(AppLocalizations l) => DropdownButtonFormField<String>(
        initialValue: widget.state.language,
        decoration: InputDecoration(labelText: l.language, prefixIcon: const Icon(Icons.translate)),
        items: [
          DropdownMenuItem(value: systemLanguage, child: Text(l.languageSystem)),
          for (final code in appLanguages) DropdownMenuItem(value: code, child: Text(languageNames[code]!)),
        ],
        onChanged: (v) => _setLanguage(v ?? systemLanguage),
      );

  Future<void> _finish(bool bio) async {
    await widget.state.finishOnboarding(currency: currency, accountName: account.text, pin: firstPin!, useBiometric: bio, restored: restored, driveBackupPassword: drivePassword);
  }

  /// Reads the backup right away, so a wrong password is reported before the PIN is created.
  Future<void> _restoreBackup() async {
    final bytes = await pickFileBytes(widget.state);
    if (bytes == null || !mounted) return;
    final pw = await askBackupPassword(context, create: false);
    if (pw == null || !mounted) return;
    setState(() {
      reading = true;
      error = null;
    });
    try {
      final d = await readBackup(bytes, pw);
      if (!mounted) return;
      setState(() {
        restored = d;
        drivePassword = null;
        step = 4;
      });
    } on WrongPassword {
      if (mounted) setState(() => error = appText.wrongPasswordOrDamaged);
    } on CorruptFile catch (e) {
      if (mounted) setState(() => error = appText.invalidFile('$e'));
    } catch (e) {
      if (mounted) setState(() => error = appText.cannotReadFile('$e'));
    } finally {
      if (mounted) setState(() => reading = false);
    }
  }

  /// Connects Google Drive, lets the person pick a backup and reads it with the password.
  Future<void> _restoreFromDrive() async {
    final s = widget.state;
    setState(() {
      reading = true;
      error = null;
    });
    try {
      final files = await s.outside(() async {
        await s.drive.connect();
        return s.drive.listBackups();
      });
      if (!mounted) return;
      setState(() => reading = false);
      final f = await pickDriveBackup(context, files);
      if (f == null || !mounted) return;
      final pw = await askBackupPassword(context, create: false);
      if (pw == null || !mounted) return;
      setState(() => reading = true);
      final bytes = await s.outside(() => s.drive.download(f.id));
      final d = await readBackup(bytes, pw);
      if (!mounted) return;
      setState(() => reading = false);
      final auto = await confirmDialog(context, appText.enableDriveAfterRestoreQuestion, appText.enableDriveAfterRestoreText, ok: appText.turnOn, danger: false);
      if (!mounted) return;
      setState(() {
        restored = d;
        drivePassword = auto ? pw : null;
        step = 4;
      });
    } on DriveCancelled {
      // closed by the person
    } on WrongPassword {
      if (mounted) setState(() => error = appText.wrongPasswordOrDamaged);
    } on CorruptFile catch (e) {
      if (mounted) setState(() => error = appText.invalidFile('$e'));
    } catch (e) {
      if (mounted) setState(() => error = driveErrorText(appText, e));
    } finally {
      if (mounted) setState(() => reading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    Widget body;
    if (step < 3) {
      final (icon, title, text) = _cards(l)[step];
      body = Column(mainAxisSize: MainAxisSize.min, children: [
        const NummiLogo(height: 36),
        const SizedBox(height: 32),
        Container(
          width: 140,
          height: 140,
          decoration: BoxDecoration(color: cs.primary.withValues(alpha: 0.12), shape: BoxShape.circle),
          child: Icon(icon, size: 72, color: cs.primary),
        ),
        const SizedBox(height: 28),
        Text(title, textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: cs.primary, height: 1.2)),
        const SizedBox(height: 12),
        Text(text, textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 15)),
        const SizedBox(height: 28),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < 3; i++)
            Container(margin: const EdgeInsets.all(4), width: i == step ? 22 : 8, height: 8, decoration: BoxDecoration(color: i == step ? cs.primary : cs.outlineVariant, borderRadius: BorderRadius.circular(4))),
        ]),
        const SizedBox(height: 28),
        FilledButton(onPressed: reading ? null : () => setState(() {
              step++;
              error = null;
            }), child: Text(step == 2 ? l.getStarted : l.next)),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: reading ? null : _restoreBackup,
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46)),
          icon: const Icon(Icons.restore),
          label: Text(l.restoreABackup),
        ),
        if (widget.state.drive.available) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: reading ? null : _restoreFromDrive,
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46)),
            icon: const Icon(Icons.add_to_drive),
            label: Text(l.restoreFromDrive),
          ),
        ],
        const SizedBox(height: 4),
        TextButton(onPressed: reading ? null : widget.state.startDemo, child: Text(l.tryWithSampleData)),
        if (reading) const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator()),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: expenseColor))),
      ]);
    } else if (step == 3) {
      body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text(l.initialSettings, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        const SizedBox(height: 20),
        _languagePicker(l),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
          initialValue: currency,
          decoration: InputDecoration(labelText: l.selectCurrency, prefixIcon: const Icon(Icons.currency_exchange)),
          items: [for (final c in currencies) DropdownMenuItem(value: c, child: Text(c))],
          onChanged: (v) => setState(() => currency = v ?? currency),
        ),
        const SizedBox(height: 14),
        TextField(controller: account, maxLength: 40, decoration: InputDecoration(labelText: l.mainAccountName, prefixIcon: const Icon(Icons.account_balance_outlined))),
        Text(l.moreAccountsHint, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13)),
        const SizedBox(height: 20),
        FilledButton(onPressed: () => setState(() => step = 4), child: Text(l.next)),
      ]);
    } else if (step == 4 || step == 5) {
      body = PinPad(
        key: ValueKey(step),
        title: step == 4 ? l.createPin('$pinLength') : l.repeatPin,
        subtitle: step != 4
            ? null
            : restored != null
                ? l.backupReadCreatePin(l.operationsCount(restored!.operations.length), l.accountsCount(restored!.accounts.length))
                : l.pinIntro,
        error: error,
        onComplete: (pin) {
          setState(() {
            if (step == 4) {
              if (isWeakPin(pin)) {
                error = l.pinTooEasy;
                return;
              }
              firstPin = pin;
              error = null;
              step = 5;
            } else if (pin != firstPin) {
              error = l.pinsDontMatch;
              step = 4;
            } else {
              error = null;
              step = 6;
              if (!widget.state.biometricAvailable) _finish(false);
            }
          });
        },
      );
    } else {
      body = Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.fingerprint, size: 96, color: cs.primary),
        const SizedBox(height: 16),
        Text(l.unlockWithFingerprintQuestion, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(l.pinAlwaysWorks, style: TextStyle(color: cs.onSurfaceVariant)),
        const SizedBox(height: 24),
        if (widget.state.busy) const CircularProgressIndicator() else ...[
          FilledButton(
            onPressed: () async {
              // check once that the fingerprint really works before relying on it
              final e = await widget.state.checkBiometric(l.confirmFingerprintForNummi);
              if (e != null) widget.state.notify(e, error: true);
              await _finish(e == null);
            },
            child: Text(l.useFingerprint),
          ),
          TextButton(onPressed: () => _finish(false), child: Text(l.pinOnly)),
        ],
      ]);
    }
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: body),
          ),
        ),
      ),
    );
  }
}

const currencies = ['€', '\$', '£', 'CHF', '¥', 'zł', 'kr', 'Kč', 'Ft', 'lei', 'R\$', '₹'];
