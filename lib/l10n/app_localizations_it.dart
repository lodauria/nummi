// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get appTitle => 'Nummi';

  @override
  String get cancel => 'Annulla';

  @override
  String get ok => 'OK';

  @override
  String get delete => 'Elimina';

  @override
  String get edit => 'Modifica';

  @override
  String get next => 'Avanti';

  @override
  String get clear => 'Pulisci';

  @override
  String get noData => 'Senza dati';

  @override
  String get expense => 'Spesa';

  @override
  String get income => 'Entrata';

  @override
  String get expenses => 'Spese';

  @override
  String get incomes => 'Entrate';

  @override
  String get balance => 'Saldo';

  @override
  String get account => 'Conto';

  @override
  String get category => 'Categoria';

  @override
  String get date => 'Data';

  @override
  String get name => 'Nome';

  @override
  String get color => 'Colore';

  @override
  String get tag => 'Etichetta';

  @override
  String get template => 'Template';

  @override
  String get allMasculine => 'Tutti';

  @override
  String get allFeminine => 'Tutte';

  @override
  String get previous => 'Precedente';

  @override
  String get following => 'Successivo';

  @override
  String get chooseMonth => 'Scegli il mese';

  @override
  String get currentMonth => 'Mese corrente';

  @override
  String get dateFrom => 'Data da';

  @override
  String get dateTo => 'Data a';

  @override
  String get uncategorized => 'Senza categoria';

  @override
  String get untitled => 'Senza titolo';

  @override
  String operationsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count operazioni',
      one: '1 operazione',
    );
    return '$_temp0';
  }

  @override
  String accountsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count conti',
      one: '1 conto',
    );
    return '$_temp0';
  }

  @override
  String get language => 'Lingua';

  @override
  String get languageSystem => 'Lingua del telefono';

  @override
  String get monthsShort => 'Gen|Feb|Mar|Apr|Mag|Giu|Lug|Ago|Set|Ott|Nov|Dic';

  @override
  String get monthsInDate =>
      'gennaio|febbraio|marzo|aprile|maggio|giugno|luglio|agosto|settembre|ottobre|novembre|dicembre';

  @override
  String get weekdays =>
      'Lunedì|Martedì|Mercoledì|Giovedì|Venerdì|Sabato|Domenica';

  @override
  String longDate(String weekday, String day, String month, String year) {
    return '$weekday $day $month $year';
  }

  @override
  String get frequencyDaily => 'Ogni giorno';

  @override
  String get frequencyWeekly => 'Ogni settimana';

  @override
  String get frequencyTwoWeeks => 'Ogni due settimane';

  @override
  String get frequencyThreeWeeks => 'Ogni tre settimane';

  @override
  String get frequencyMonthly => 'Una volta al mese';

  @override
  String get frequencyTwoMonths => 'Ogni due mesi';

  @override
  String get frequencyThreeMonths => 'Ogni tre mesi';

  @override
  String get frequencyFourMonths => 'Ogni quattro mesi';

  @override
  String get frequencySixMonths => 'Ogni sei mesi';

  @override
  String get frequencyYearly => 'Ogni anno';

  @override
  String get frequencyTwoYears => 'Ogni due anni';

  @override
  String get sortDateDesc => 'Data (più recenti)';

  @override
  String get sortDateAsc => 'Data (meno recenti)';

  @override
  String get sortAmountDesc => 'Importo (decrescente)';

  @override
  String get sortAmountAsc => 'Importo (crescente)';

  @override
  String get sortTitleAz => 'Titolo A→Z';

  @override
  String get sortTitleZa => 'Titolo Z→A';

  @override
  String get sortCategoryAz => 'Categoria A→Z';

  @override
  String get sortCategoryZa => 'Categoria Z→A';

  @override
  String get defaultAccountName => 'Conto personale';

  @override
  String get specialTransfer => 'Trasferimento';

  @override
  String get specialOpeningBalance => 'Saldo iniziale';

  @override
  String get specialAdjustment => 'Aggiustamento saldo';

  @override
  String transferTitle(String from, String to) {
    return 'Da: $from a: $to';
  }

  @override
  String get defaultCategory1 => 'Cibo';

  @override
  String get defaultCategory1Subs => 'Supermercato|Ristorante|Bar|Asporto';

  @override
  String get defaultCategory2 => 'Casa';

  @override
  String get defaultCategory2Subs =>
      'Affitto|Mutuo|Condominio|Elettricità|Gas|Acqua|Internet e telefono fisso|Tasse sulla casa|Arredamento|Manutenzione';

  @override
  String get defaultCategory3 => 'Trasporti';

  @override
  String get defaultCategory3Subs =>
      'Carburante|Mezzi pubblici|Taxi|Parcheggi e pedaggi|Assicurazione|Bollo e revisione|Manutenzione';

  @override
  String get defaultCategory4 => 'Salute';

  @override
  String get defaultCategory4Subs => 'Visite mediche|Analisi ed esami|Farmaci';

  @override
  String get defaultCategory5 => 'Cura personale';

  @override
  String get defaultCategory5Subs =>
      'Parrucchiere|Estetista|Cosmetici|Profumi|Igiene personale';

  @override
  String get defaultCategory6 => 'Sport';

  @override
  String get defaultCategory6Subs =>
      'Palestra|Corsi|Attrezzatura|Abbigliamento sportivo|Gare ed eventi';

  @override
  String get defaultCategory7 => 'Abbigliamento';

  @override
  String get defaultCategory7Subs => 'Vestiti|Scarpe|Borse e accessori';

  @override
  String get defaultCategory8 => 'Tecnologia';

  @override
  String get defaultCategory8Subs =>
      'Abbonamento cellulare|Dispositivi e accessori|App e cloud';

  @override
  String get defaultCategory9 => 'Tempo libero';

  @override
  String get defaultCategory9Subs =>
      'Cinema e concerti|Abbonamenti|Libri|Giochi';

  @override
  String get defaultCategory10 => 'Viaggi';

  @override
  String get defaultCategory10Subs => 'Trasporto|Alloggio|Attività';

  @override
  String get defaultCategory11 => 'Formazione';

  @override
  String get defaultCategory11Subs =>
      'Tasse universitarie|Corsi|Libri di studio|Esami e certificazioni';

  @override
  String get defaultCategory12 => 'Famiglia';

  @override
  String get defaultCategory12Subs => 'Bambini|Scuola|Animali';

  @override
  String get defaultCategory13 => 'Regali';

  @override
  String get defaultCategory13Subs => 'Amici|Familiari|Donazioni';

  @override
  String get defaultCategory14 => 'Banca e investimenti';

  @override
  String get defaultCategory14Subs =>
      'Costi bancari|Costi degli investimenti|Interessi|Dividendi e rendite';

  @override
  String get defaultCategory15 => 'Lavoro';

  @override
  String get defaultCategory15Subs => 'Stipendio|Bonus|Rimborsi';

  @override
  String get demoCreditCard => 'Carta di credito';

  @override
  String get demoSavings => 'Risparmi';

  @override
  String get demoWeeklyShopping => 'Spesa settimanale';

  @override
  String get demoFuel => 'Benzina';

  @override
  String get demoCinema => 'Cinema';

  @override
  String get demoPowerBill => 'Bolletta luce';

  @override
  String get demoPizzeria => 'Pizzeria';

  @override
  String get demoRunningShoes => 'Scarpe da corsa';

  @override
  String get demoPharmacy => 'Farmacia';

  @override
  String get demoCleaning => 'Detersivi';

  @override
  String get demoSupermarket => 'Supermercato';

  @override
  String get demoFiber => 'Fibra';

  @override
  String get demoSalary => 'Stipendio';

  @override
  String get demoRent => 'Affitto';

  @override
  String get demoSetAside => 'Accantonamento';

  @override
  String get demoStreaming => 'Streaming';

  @override
  String get demoCoffee => 'Caffè';

  @override
  String get demoTagCar => 'auto';

  @override
  String get demoTagLeisure => 'svago';

  @override
  String get demoTagBills => 'bollette';

  @override
  String tooManyAttempts(String seconds) {
    return 'Troppi tentativi. Riprova tra $seconds s.';
  }

  @override
  String wrongPinAttemptsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'PIN errato ($count tentativi prima dell\'attesa).',
      one: 'PIN errato (1 tentativo prima dell\'attesa).',
    );
    return '$_temp0';
  }

  @override
  String get wrongPin => 'PIN errato.';

  @override
  String get fingerprintNotRecognized =>
      'Impronta non riconosciuta o annullata.';

  @override
  String fingerprintUnavailable(String error) {
    return 'Impronta non disponibile ($error). Usa il PIN.';
  }

  @override
  String get unlockNummi => 'Sblocca Nummi';

  @override
  String get fingerprintTouchSensor => 'Appoggia il dito sul sensore';

  @override
  String get fingerprintUsePin => 'Usa il PIN';

  @override
  String get fingerprintRetry => 'Impronta non riconosciuta, riprova';

  @override
  String get dataKeyMismatch =>
      'Il file dei dati non corrisponde alla chiave di questo telefono.';

  @override
  String invalidDataFile(String error) {
    return 'File dati non valido: $error';
  }

  @override
  String recurringBooked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Registrati $count ordini ricorrenti',
      one: 'Registrato 1 ordine ricorrente',
    );
    return '$_temp0';
  }

  @override
  String get lockedForInactivity => 'Bloccata per inattività';

  @override
  String saveFailed(String error) {
    return 'Salvataggio non riuscito: $error';
  }

  @override
  String get notAvailableInDemo => 'Non disponibile in modalità prova.';

  @override
  String get currentPinWrong => 'Il PIN attuale non è corretto.';

  @override
  String get noFingerprintEnrolled =>
      'Nessuna impronta registrata nel telefono: aggiungila nelle impostazioni di Android.';

  @override
  String get confirmFingerprintToUse =>
      'Conferma l\'impronta per usarla in Nummi';

  @override
  String get corruptTooShort => 'file troppo corto';

  @override
  String get corruptUnknownFormat => 'formato sconosciuto';

  @override
  String get corruptNotBackup => 'non è un backup di Nummi';

  @override
  String get csvHeader =>
      'Data di operazione;Tipo;Titolo;Importo;Nota;Nome di categoria;Nome di categoria;Nome di conto;Etichette';

  @override
  String get csvColumns =>
      'data, tipo (0 = entrata, 1 = spesa), titolo, importo, nota, categoria, categoria principale, conto, etichette';

  @override
  String get tabOperations => 'Operazioni';

  @override
  String get tabOverview => 'Riepilogo';

  @override
  String get tabReports => 'Report';

  @override
  String get tags => 'Etichette';

  @override
  String get monthlyAverage => 'Media al mese';

  @override
  String get vsAverage => 'Rispetto alla media';

  @override
  String get vsLastYear => 'Rispetto all\'anno scorso';

  @override
  String get shareOfTotal => 'Sul totale';

  @override
  String get subcategories => 'Sottocategorie';

  @override
  String withoutSubcategory(String name) {
    return '$name · senza sottocategoria';
  }

  @override
  String get byCategory => 'Per categoria';

  @override
  String get trendLast12 => 'Ultimi 12 mesi';

  @override
  String get trendByMonth => 'Mese per mese';

  @override
  String get reportBalance => 'Bilancio';

  @override
  String balanceSaved(String amount) {
    return 'Risparmio $amount';
  }

  @override
  String balanceSavedShare(String amount, String percent) {
    return 'Risparmio $amount · $percent delle entrate';
  }

  @override
  String balanceDeficit(String amount) {
    return 'Disavanzo $amount';
  }

  @override
  String balanceDeficitShare(String amount, String percent) {
    return 'Disavanzo $amount · $percent oltre le entrate';
  }

  @override
  String get cashFlow => 'Flusso di cassa';

  @override
  String get flowSavings => 'Risparmio';

  @override
  String get flowFromSavings => 'Dai risparmi';

  @override
  String get otherCategories => 'Altre categorie';

  @override
  String get allCategories => 'Tutte le categorie';

  @override
  String detailsOf(String name) {
    return 'Dettaglio di $name';
  }

  @override
  String get legendOpensSubcategories => 'apre le sottocategorie';

  @override
  String get legendOpensDetails => 'apre il dettaglio';

  @override
  String get expensesByCategory => 'Spese per categoria';

  @override
  String get yearByYear => 'Anno per anno';

  @override
  String get deviationFromAverage => 'Scostamento dalla media';

  @override
  String changeFromYear(String year) {
    return 'Variazione sul $year';
  }

  @override
  String get deviationMonthCaption =>
      'Spese di ogni categoria rispetto alla media mensile degli ultimi 12 mesi.';

  @override
  String get deviationYearCaption =>
      'Spese di ogni categoria rispetto all\'anno precedente.';

  @override
  String get filter => 'Filtro';

  @override
  String get filterOperations => 'Filtro operazioni';

  @override
  String get exitDemo => 'Esci dalla prova';

  @override
  String get lockNow => 'Blocca ora';

  @override
  String get newOperation => 'Nuova operazione';

  @override
  String get demoBanner => 'Modalità prova: dati di esempio, non salvati.';

  @override
  String get balanceCurrent => 'corrente';

  @override
  String get balancePlanned => 'previsto entro fine mese';

  @override
  String get demoMode => 'Modalità prova';

  @override
  String get encryptedOnPhone => 'Dati cifrati sul telefono';

  @override
  String accountsIncluded(String included, String total, String balance) {
    return '$included di $total inclusi · $balance';
  }

  @override
  String get menuHome => 'Desktop';

  @override
  String get accounts => 'Conti';

  @override
  String get categories => 'Categorie';

  @override
  String get templates => 'Template';

  @override
  String get history => 'Cronologia';

  @override
  String get recurringOrders => 'Ordini ricorrenti';

  @override
  String get plannedOperations => 'Operazioni programmate';

  @override
  String get transfers => 'Trasferimenti';

  @override
  String get backup => 'Backup';

  @override
  String get importExport => 'Importa ed esporta';

  @override
  String get settings => 'Impostazioni';

  @override
  String get about => 'Informazioni';

  @override
  String get enterPin => 'Inserisci il PIN';

  @override
  String get onboardingTitle1 => 'Sai dove vanno\ni tuoi soldi?';

  @override
  String get onboardingText1 =>
      'Registra spese ed entrate in pochi secondi, con la calcolatrice integrata.';

  @override
  String get onboardingTitle2 => 'Controlla le spese\ne resta in positivo';

  @override
  String get onboardingText2 =>
      'Conti, categorie, ordini ricorrenti e operazioni programmate.';

  @override
  String get onboardingTitle3 => 'Analizza le statistiche\ne guarda i rapporti';

  @override
  String get onboardingText3 =>
      'Riepiloghi mensili e annuali, grafici per categoria ed etichetta.';

  @override
  String get wrongPasswordOrDamaged => 'Password errata o file danneggiato.';

  @override
  String invalidFile(String error) {
    return 'File non valido: $error';
  }

  @override
  String cannotReadFile(String error) {
    return 'Impossibile leggere il file: $error';
  }

  @override
  String get getStarted => 'Iniziare';

  @override
  String get restoreABackup => 'Ripristina un backup';

  @override
  String get tryWithSampleData => 'Prova con dati di esempio';

  @override
  String get initialSettings => 'Impostazioni iniziali';

  @override
  String get selectCurrency => 'Seleziona la tua valuta';

  @override
  String get mainAccountName => 'Nome del conto principale';

  @override
  String get moreAccountsHint =>
      'Potrai aggiungere altri conti (per esempio la carta di credito) dal menu «Conti».';

  @override
  String createPin(String length) {
    return 'Crea un PIN di $length cifre';
  }

  @override
  String get repeatPin => 'Ripeti il PIN';

  @override
  String backupReadCreatePin(String operations, String accounts) {
    return 'Backup letto: $operations in $accounts. Ora crea il PIN per aprire l\'app su questo telefono.';
  }

  @override
  String get pinIntro =>
      'Servirà per aprire l\'app. Protegge e cifra i tuoi dati.';

  @override
  String get pinTooEasy =>
      'PIN troppo facile: evita cifre uguali o in sequenza.';

  @override
  String get pinsDontMatch => 'I PIN non coincidono. Riprova.';

  @override
  String get unlockWithFingerprintQuestion => 'Sbloccare con l\'impronta?';

  @override
  String get pinAlwaysWorks => 'Potrai sempre usare anche il PIN.';

  @override
  String get confirmFingerprintForNummi => 'Conferma l\'impronta per Nummi';

  @override
  String get useFingerprint => 'Usa l\'impronta';

  @override
  String get pinOnly => 'Solo PIN';

  @override
  String get noOperationsMatchFilter =>
      'Nessuna operazione corrisponde al filtro.';

  @override
  String get welcomeAddOperation =>
      'Benvenuto!\nPremi il tasto + per aggiungere un\'operazione.';

  @override
  String get filterActive => 'Filtro attivo';

  @override
  String get month => 'Mese';

  @override
  String get year => 'Anno';

  @override
  String get invalidAmount => 'Importo non valido';

  @override
  String get amountNegative => 'L\'importo non può essere negativo';

  @override
  String get createAccountFirst => 'Crea prima un conto.';

  @override
  String get noTemplatesShort =>
      'Nessun template. Spunta «Salva come template» in un\'operazione.';

  @override
  String get amountZero => 'L\'importo non può essere 0.';

  @override
  String get titleEmpty => 'Il titolo non può essere vuoto.';

  @override
  String get editingRecurringTitle => 'Stai modificando un ordine ricorrente';

  @override
  String get editingRecurringBody =>
      'Applicare le modifiche a tutte le operazioni già registrate o solo alle prossime?';

  @override
  String get applyToFutureOnly => 'Solo future';

  @override
  String get futureOperationNotice =>
      'Operazione con data futura: la trovi in «Operazioni programmate» fino a quel giorno.';

  @override
  String get operationAdded => 'Operazione aggiunta';

  @override
  String get operationSaved => 'Operazione salvata';

  @override
  String get titleOrCategoryRequired =>
      'Indica almeno un titolo o una categoria.';

  @override
  String get templateCreated => 'Template creato';

  @override
  String get deleteRecurringTitle => 'Eliminare l\'ordine ricorrente?';

  @override
  String get deleteRecurringBody =>
      'Vuoi eliminare anche le operazioni già registrate?';

  @override
  String get deleteAll => 'Elimina tutto';

  @override
  String get keepBooked => 'Tieni le registrate';

  @override
  String get deleteOperationTitle => 'Eliminare l\'operazione?';

  @override
  String get cannotBeUndone => 'L\'operazione non si può annullare.';

  @override
  String get newTemplate => 'Nuovo template';

  @override
  String get newRecurringOrder => 'Nuovo ordine ricorrente';

  @override
  String get recurringOrderCreated => 'Ordine ricorrente creato';

  @override
  String get recurringOrder => 'Ordine ricorrente';

  @override
  String get editOperation => 'Modifica operazione';

  @override
  String get selectCategory => 'Seleziona categoria';

  @override
  String get enterTitle => 'Inserisci titolo';

  @override
  String get addTags => 'Aggiungi etichette';

  @override
  String get startDate => 'Data di inizio';

  @override
  String get enterNote => 'Inserisci nota';

  @override
  String get saveAsTemplate => 'Salva come template';

  @override
  String get frequency => 'Frequenza';

  @override
  String get endDate => 'Data finale';

  @override
  String get noEndDate => 'Senza data finale';

  @override
  String get noEndDateInline => 'senza data finale';

  @override
  String get templateZeroAmountHint =>
      'Se l\'importo cambia ogni volta lascialo a 0: lo inserirai quando usi il template.';

  @override
  String get twoAccountsNeeded =>
      'Servono almeno due conti per un trasferimento.';

  @override
  String get chooseDifferentAccounts => 'Scegli due conti diversi.';

  @override
  String get newTransfer => 'Nuovo trasferimento';

  @override
  String get editTransfer => 'Modifica trasferimento';

  @override
  String get deleteTransferTitle => 'Eliminare il trasferimento?';

  @override
  String get deleteTransferBody =>
      'Verranno tolte entrambe le operazioni collegate.';

  @override
  String get fromAccount => 'Dal conto';

  @override
  String get toAccount => 'Al conto';

  @override
  String get searchCategory => 'Cerca categoria';

  @override
  String categoryGeneral(String name) {
    return '$name (generica)';
  }

  @override
  String get orderOwn => 'Ordine';

  @override
  String get orderAz => 'A-Z';

  @override
  String get favorites => 'Preferite';

  @override
  String get recent => 'Recenti';

  @override
  String get favoritesHint =>
      'Tocca la stella di una categoria per averla qui.';

  @override
  String get enterName => 'Inserisci un nome.';

  @override
  String get categoryExists => 'Esiste già una categoria con questo nome.';

  @override
  String get newCategory => 'Nuova categoria';

  @override
  String get editCategory => 'Modifica categoria';

  @override
  String get mainCategory => 'Categoria principale';

  @override
  String get noneMainCategory => 'Nessuna (categoria principale)';

  @override
  String get defaultOperationType => 'Tipo predefinito delle operazioni';

  @override
  String get deleteCategoryTitle => 'Eliminare la categoria?';

  @override
  String get deleteCategoryUnused => 'Nessuna operazione la usa.';

  @override
  String get deleteCategoryChildren =>
      'Le sue sottocategorie diventano categorie principali e tengono le proprie operazioni.';

  @override
  String get deleteCategoryUncategorize => 'Segna come «senza categoria»';

  @override
  String get deleteCategoryMove => 'Sposta in un\'altra categoria';

  @override
  String recurringOrdersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ordini ricorrenti',
      one: '1 ordine ricorrente',
    );
    return '$_temp0';
  }

  @override
  String templatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count template',
      one: '1 template',
    );
    return '$_temp0';
  }

  @override
  String get archived => 'Archiviata';

  @override
  String get archiveCategory => 'Archiviata';

  @override
  String get archiveCategoryHint =>
      'Non viene proposta per le nuove operazioni; resta nei report e nelle operazioni già registrate.';

  @override
  String get archivedWithMain =>
      'Archiviata insieme alla sua categoria principale.';

  @override
  String get categoryShade => 'Sfumatura del colore della categoria principale';

  @override
  String get shadeDarker => 'Più scura';

  @override
  String get shadeLighter => 'Più chiara';

  @override
  String get shadeSame => 'Come la categoria principale';

  @override
  String get addAccount => 'Aggiungi conto';

  @override
  String get accountsHint =>
      'Spunta i conti da includere in elenchi, totali e rapporti.';

  @override
  String get accountClosed => 'chiuso';

  @override
  String get setDefaultAccount => 'Imposta come conto predefinito';

  @override
  String get reopen => 'Riapri';

  @override
  String get close => 'Chiudi';

  @override
  String get adjustBalance => 'Aggiusta saldo';

  @override
  String get keepOneAccount => 'Deve restare almeno un conto.';

  @override
  String get deleteAccountTitle => 'Eliminare il conto?';

  @override
  String deleteAccountBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Verranno eliminati anche le sue $count operazioni, i trasferimenti e gli ordini ricorrenti collegati.',
      one: 'Verranno eliminati anche la sua operazione, i trasferimenti e gli ordini ricorrenti collegati.',
      zero: 'Verranno eliminati anche i trasferimenti e gli ordini ricorrenti collegati.',
    );
    return '$_temp0';
  }

  @override
  String get negativeBalanceTitle => 'Saldo negativo?';

  @override
  String get negativeBalanceBody => 'Il saldo attuale inserito è negativo?';

  @override
  String get yesNegative => 'Sì, negativo';

  @override
  String adjustBalanceBody(String recorded, String actual, String difference) {
    return 'Saldo registrato: $recorded\nSaldo reale: $actual\nVerrà aggiunta un\'operazione di $difference.';
  }

  @override
  String get adjust => 'Aggiusta';

  @override
  String get newAccount => 'Nuovo conto';

  @override
  String get editAccount => 'Modifica conto';

  @override
  String get openingAmount => 'Importo all\'apertura';

  @override
  String get negative => 'Negativo';

  @override
  String get openingDate => 'Data di apertura';

  @override
  String get currentBalance => 'Saldo attuale';

  @override
  String get noTemplatesLong =>
      'Nessun template.\nTocca + per crearne uno, oppure spunta «Salva come template» quando aggiungi un\'operazione.';

  @override
  String get deleteTemplateTitle => 'Eliminare il template?';

  @override
  String get deleteTemplateBody => 'Le operazioni già create non cambiano.';

  @override
  String noPlannedOperations(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: 'Nessuna operazione programmata nei prossimi $months mesi.',
      one: 'Nessuna operazione programmata nel prossimo mese.',
    );
    return '$_temp0';
  }

  @override
  String get allCategorized => 'Tutte le operazioni hanno una categoria.';

  @override
  String plannedHorizon(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: 'Prossimi $months mesi',
      one: 'Prossimo mese',
    );
    return '$_temp0';
  }

  @override
  String get sort => 'Ordina';

  @override
  String get historyFilter => 'Cronologia – filtro';

  @override
  String get textFilter => 'Testo (titolo, nota, categoria)';

  @override
  String get criteria => 'Criteri';

  @override
  String get amountFrom => 'Importo da';

  @override
  String get amountTo => 'Importo a';

  @override
  String get noRecurringOrders =>
      'Nessun ordine ricorrente.\nTocca + per crearne uno, oppure spunta «Ordine ricorrente» quando aggiungi un\'operazione.';

  @override
  String get recurringEnded => 'Terminato';

  @override
  String nextRun(String date) {
    return 'Prossima esecuzione: $date';
  }

  @override
  String get noTransfers => 'Nessun trasferimento tra conti.';

  @override
  String saveFileTitle(String name) {
    return 'Salva $name';
  }

  @override
  String savedFile(String name) {
    return 'Salvato: $name';
  }

  @override
  String operationFailed(String error) {
    return 'Operazione non riuscita: $error';
  }

  @override
  String get backupPassword => 'Password del backup';

  @override
  String get backupPasswordHint =>
      'Il backup è cifrato: senza questa password nessuno può leggerlo, nemmeno tu. Conservala con cura.';

  @override
  String get password => 'Password';

  @override
  String get repeatPassword => 'Ripeti la password';

  @override
  String passwordMinLength(String length) {
    return 'Almeno $length caratteri.';
  }

  @override
  String get passwordsDontMatch => 'Le password non coincidono.';

  @override
  String get restoreBackupQuestion => 'Ripristinare il backup?';

  @override
  String get restoreBackupReplaces =>
      'I dati attuali saranno sostituiti da quelli del backup.';

  @override
  String get restore => 'Ripristina';

  @override
  String get backupRestored => 'Backup ripristinato';

  @override
  String get createBackup => 'Crea backup';

  @override
  String get createBackupText =>
      'Una copia completa e cifrata dei tuoi dati, protetta da una password che scegli tu.';

  @override
  String get saveToFolder => 'Salva in una cartella';

  @override
  String get createAndSend => 'Crea e invia';

  @override
  String get restoreBackup => 'Ripristina backup';

  @override
  String get restoreBackupText =>
      'Scegli un file di backup di Nummi (.nummi). Vanno bene anche i backup .mfb fatti prima del cambio di nome. I dati attuali saranno sostituiti.';

  @override
  String get chooseFile => 'Scegli file';

  @override
  String get backupNotInDemo =>
      'In modalità prova il backup non è disponibile.';

  @override
  String get exportCsvQuestion => 'Esportare in CSV?';

  @override
  String get exportCsvWarning =>
      'Il file CSV NON è cifrato: chi lo riceve può leggere le operazioni. Condividilo solo con chi ti fidi.';

  @override
  String get export => 'Esporta';

  @override
  String get import => 'Importa';

  @override
  String get allIncludedAccounts => 'Tutti i conti inclusi';

  @override
  String exportInfo(String operations, String columns) {
    return '$operations · colonne separate da «;»: $columns. Trasferimenti e saldi iniziali non vengono esportati.';
  }

  @override
  String get exportToFolder => 'Esporta in una cartella';

  @override
  String get exportAndSend => 'Esporta e invia';

  @override
  String importInfo(String columns) {
    return 'Importa un file CSV esportato da questa app o con lo stesso formato. Colonne separate da «;»: $columns. Categorie, categorie principali e conti mancanti vengono creati; le righe già presenti vengono saltate. Trasferimenti e saldi iniziali non sono nel file: aggiungili a mano o imposta il saldo iniziale dei conti.';
  }

  @override
  String get chooseCsvFile => 'Scegli file CSV';

  @override
  String get preview => 'Anteprima';

  @override
  String validRows(String count) {
    return 'Righe corrette: $count';
  }

  @override
  String invalidRows(String count) {
    return 'Righe non valide: $count';
  }

  @override
  String duplicateRows(String count) {
    return 'Già presenti (saltate): $count';
  }

  @override
  String importedOperations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importate $count operazioni',
      one: 'Importata 1 operazione',
    );
    return '$_temp0';
  }

  @override
  String get currentPin => 'PIN attuale';

  @override
  String newPin(String length) {
    return 'Nuovo PIN di $length cifre';
  }

  @override
  String get repeatNewPin => 'Ripeti il nuovo PIN';

  @override
  String get pinUpdated => 'PIN aggiornato';

  @override
  String get disablePinQuestion => 'Disattivare il PIN?';

  @override
  String get disablePinWarning =>
      'L\'app si aprirà senza chiedere nulla: chiunque abbia il tuo telefono sbloccato potrà vedere i tuoi dati. I dati restano comunque cifrati nella memoria del telefono.';

  @override
  String get turnOff => 'Disattiva';

  @override
  String get pinTurnedOff => 'PIN disattivato';

  @override
  String get pinTurnedOn => 'PIN attivato';

  @override
  String get general => 'Generale';

  @override
  String get currency => 'Valuta';

  @override
  String get firstDayOfMonth => 'Primo giorno del mese';

  @override
  String get firstDayOfMonthHint => 'Utile se ricevi lo stipendio a metà mese';

  @override
  String get theme => 'Tema';

  @override
  String get mainScreen => 'Schermata principale';

  @override
  String get categoryFirstLine => 'Categoria in prima riga';

  @override
  String get hideTags => 'Nascondi le etichette';

  @override
  String get excludeTransfers => 'Escludi i trasferimenti dalle statistiche';

  @override
  String get netByCategory => 'Raggruppa spese e entrate per categoria';

  @override
  String get netByCategoryHint =>
      'Riepilogo e Report mostrano ogni categoria una sola volta, con il suo saldo nel periodo';

  @override
  String get titleFromCategory => 'Titolo = nome della categoria se vuoto';

  @override
  String get titleRequired => 'Titolo obbligatorio';

  @override
  String get monthsAhead => 'Mesi in avanti da mostrare';

  @override
  String get security => 'Sicurezza';

  @override
  String get requirePin => 'Richiedi il PIN';

  @override
  String get pinOnText =>
      'Attivo: serve il PIN (o l\'impronta) per aprire l\'app';

  @override
  String get pinOffText =>
      'Disattivato: chiunque abbia il telefono sbloccato può aprire l\'app';

  @override
  String get changePin => 'Cambia PIN';

  @override
  String get fingerprintUnlock => 'Sblocco con impronta';

  @override
  String get turnOnPinFirst => 'Attiva prima il PIN';

  @override
  String get pinStillValid => 'Il PIN resta sempre valido';

  @override
  String get noFingerprintSettingsHint =>
      'Nessuna impronta registrata nel telefono: aggiungila in Impostazioni di Android › Sicurezza, poi torna qui';

  @override
  String get askPinAgain => 'Chiedi di nuovo il PIN';

  @override
  String get askPinAgainHint =>
      'Quando esci dall\'app, blocchi il telefono o non la usi';

  @override
  String get immediately => 'Subito';

  @override
  String afterMinutes(String minutes) {
    return 'Dopo $minutes min';
  }

  @override
  String get securityInfo =>
      'I dati sono cifrati (XChaCha20-Poly1305) con una chiave custodita dal telefono (Android Keystore). Il PIN non è salvato: ne è conservata solo un\'impronta Argon2id. Dopo 5 PIN errati l\'app attende 30 s, poi sempre di più. Nessuna pubblicità. L\'app va online solo se colleghi Google Drive, e solo per salvare e ripristinare sul tuo Google Drive backup cifrati con la tua password di backup.';

  @override
  String version(String version) {
    return 'Versione $version';
  }

  @override
  String get aboutText =>
      'App di finanze personali con lo stesso funzionamento di un classico gestore di spese: operazioni, conti, categorie con sottocategorie, template, ordini ricorrenti, operazioni programmate, trasferimenti, rapporti, backup e CSV. Tutto resta sul telefono, cifrato, con backup cifrati facoltativi sul tuo Google Drive.';

  @override
  String get googleDrive => 'Google Drive';

  @override
  String get driveBackupText =>
      'Tieni copie cifrate dei tuoi dati in una cartella \"Nummi\" del tuo Google Drive. Nummi vede solo i file che crea lì.';

  @override
  String get connectDrive => 'Collega Google Drive';

  @override
  String get disconnectDrive => 'Scollega';

  @override
  String get disconnectDriveQuestion => 'Scollegare Google Drive?';

  @override
  String get disconnectDriveText =>
      'I backup automatici si fermano. I backup già su Drive restano lì.';

  @override
  String driveConnectedAs(String email) {
    return 'Collegato come $email';
  }

  @override
  String get driveNotConnected => 'Non collegato';

  @override
  String get automaticBackup => 'Backup automatico';

  @override
  String get automaticBackupHint =>
      'Quando esci dall\'app, se i dati sono cambiati';

  @override
  String get driveAutoOff => 'Backup automatico spento';

  @override
  String get backupFrequency => 'Frequenza';

  @override
  String get freqEveryChange => 'Ad ogni modifica';

  @override
  String get freqDaily => 'Giornaliero';

  @override
  String get freqWeekly => 'Settimanale';

  @override
  String get freqMonthly => 'Mensile';

  @override
  String get backUpNow => 'Esegui backup ora';

  @override
  String lastBackupAt(String when) {
    return 'Ultimo backup: $when';
  }

  @override
  String get noDriveBackupYet => 'Nessun backup su Drive finora';

  @override
  String get driveNoConnection => 'nessuna connessione a internet';

  @override
  String driveError(String error) {
    return 'Google Drive: $error';
  }

  @override
  String driveLastAttemptFailed(String error) {
    return 'Ultimo tentativo non riuscito: $error. Nummi riproverà la prossima volta.';
  }

  @override
  String get driveReconnect =>
      'Google ha rifiutato l\'accesso: ricollega Google Drive';

  @override
  String get reconnectDrive => 'Ricollega';

  @override
  String get restoreFromDrive => 'Ripristina da Google Drive';

  @override
  String get chooseDriveBackup => 'Scegli un backup';

  @override
  String get noDriveBackups => 'Nessun backup nella cartella Nummi di Drive';

  @override
  String sizeKb(String size) {
    return '$size KB';
  }

  @override
  String get changeBackupPassword => 'Cambia password di backup';

  @override
  String get backupPasswordChanged =>
      'I prossimi backup useranno la nuova password';

  @override
  String get driveBackupDone => 'Backup salvato su Google Drive';

  @override
  String get driveBackupSettings => 'Backup su Google Drive';

  @override
  String get enableDriveAfterRestoreQuestion =>
      'Attivare il backup automatico?';

  @override
  String get enableDriveAfterRestoreText =>
      'Nummi continuerà a fare backup su questo Google Drive con la password appena usata.';

  @override
  String get turnOn => 'Attiva';

  @override
  String get driveBusy => 'C\'è già un backup in corso';

  @override
  String get driveRevokeFailed =>
      'Scollegato su questo telefono. Per togliere del tutto l\'accesso a Nummi apri il tuo account Google › Sicurezza › Accesso di terze parti.';

  @override
  String get driveAutoNotEnabled =>
      'Non è stato possibile attivare il backup automatico: attivalo da Backup';
}
