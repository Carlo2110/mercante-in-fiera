# Il mercante in fiera: gestionale

**Versione stabile 1.0.1** · [Note di rilascio](https://github.com/Carlo2110/mercante-in-fiera/releases/tag/v1.0.1)

App Flutter per Android che tiene i conti di una partita con carte fisiche. Il mercante registra quote, aste, scambi e vincite su un solo dispositivo. A fine partita ciascuno sa a chi pagare e quanto. L’app funziona offline e non esegue trasferimenti di denaro.

[![Scarica l’APK per Android](https://img.shields.io/badge/Scarica_per_Android-APK-18533F?style=for-the-badge&logo=android&logoColor=white)](https://github.com/Carlo2110/mercante-in-fiera/releases/latest/download/mercante-in-fiera.apk)

Apri il link dal telefono, scarica **mercante-in-fiera.apk** e tocca il file per installarlo. Per aggiornare l’app, scarica di nuovo l’APK e scegli **Aggiorna**. Le [versioni precedenti e le note di rilascio](https://github.com/Carlo2110/mercante-in-fiera/releases) restano disponibili su GitHub.

> Se hai una versione di sviluppo con firma diversa, Android impedisce l’aggiornamento diretto. Disinstallarla cancella le partite locali.

| Copertina | Home | Gestione |
| --- | --- | --- |
| ![Premi per iniziare](docs/copertina.png) | ![Le tue serate](docs/home.png) | ![Menu della serata](docs/gestione.png) |

| Partita | Aste | Premi | Bilancio |
| --- | --- | --- | --- |
| ![Nuova partita](docs/partita.png) | ![Aste](docs/aste.png) | ![Premi](docs/premi.png) | ![Bilancio](docs/pagamenti.png) |

Anteprime generate dai widget Flutter con dati di esempio. I caratteri possono variare sul dispositivo.

## Tablet · anteprima della 1.1.0

La versione in sviluppo adatta il tavolo allo spazio disponibile. In verticale scorri sotto i giocatori per vedere gli ultimi cinque movimenti. In orizzontale, su uno schermo abbastanza largo, puoi scorrere i movimenti accanto ai giocatori. Tocca una riga per correggerla. In **Storico completo** puoi anche eliminare un movimento.

In **Premi** il riepilogo somma le vincite di chi riceve più premi. Nei risultati puoi consultare i pagamenti insieme ai saldi. Puoi ruotare il tablet mentre inserisci un importo o consulti una partita della serata.

| Schermata | Verticale | Orizzontale |
| --- | --- | --- |
| Home | [Serate](docs/tablet/home-verticale.png) | [Serate](docs/tablet/home-orizzontale.png) |
| Nuova partita | [Partecipanti](docs/tablet/partita-verticale.png) | [Partecipanti e quota](docs/tablet/partita-orizzontale.png) |
| Aste | [Giocatori e movimenti](docs/tablet/aste-verticale.png) | [Giocatori e movimenti](docs/tablet/aste-orizzontale.png) |
| Premi | [Assegnazione](docs/tablet/premi-verticale.png) | [Assegnazione e riepilogo](docs/tablet/premi-orizzontale.png) |
| Risultati | [Bilancio](docs/tablet/bilancio-verticale.png) | [Pagamenti e bilancio](docs/tablet/bilancio-orizzontale.png) |

## Le tue serate

Tocca **Premi per iniziare** per aprire la home. **Nuova partita** crea una serata separata e apre l’inserimento dei giocatori. **Continua** riprende una partita esattamente dalla schermata in cui l’avevi lasciata. L’icona della casa ti riporta alla home senza perdere le operazioni confermate.

Apri il menu **⋮** di una serata per rinominarla o consultare i risultati delle partite concluse.

- **Chiudi e archivia** sposta la serata da **In corso** ad **Archiviate**. Puoi riaprirla in qualsiasi momento.
- **Elimina partita** richiede conferma e rimuove i movimenti e i risultati di quella partita.
- Se hai giocato più partite nella stessa serata, scegli **Elimina una sola partita** e controlla il numero, il montepremi e i partecipanti prima di confermare. I saldi vengono ricalcolati e le partite rimaste vengono rinumerate.
- **Elimina tutta la serata** cancella tutte le partite del gruppo. La cancellazione è definitiva e non annulla eventuali pagamenti già effettuati tra i giocatori.

## Al tavolo

1. Scegli **Aggiungi giocatori**. Premi Invio o **+** dopo ogni nome, poi **Fine**. Imposta la quota comune. Il valore iniziale è 2,00 €.
2. Durante le aste tocca il nome o il pulsante **+**. La colonna **Saldo** mostra le vendite meno la quota, le aste e gli acquisti. Sotto il nome compaiono il numero di aste vinte e la relativa spesa. Le compravendite sono indicate separatamente.
3. Per uno scambio tra giocatori, scegli **Compravendita**, specifica chi compra, chi vende e il prezzo. Lo scambio modifica i saldi personali e lascia invariato il montepremi. Dall’icona dell’orologio puoi correggere o eliminare i movimenti.
4. In **Gestisci premi** scegli quanti premi assegnare con i pulsanti − e +. Tocca ciascun valore per modificarlo e assegna i vincitori. Una persona può vincere più volte. Puoi registrare scambi anche in questa fase.
5. Quando la somma coincide con il montepremi, **Calcola pagamenti** mostra le istruzioni e il bilancio individuale.

## Cambiare giocatori durante le aste

Apri il menu **☰** in alto a sinistra. Con **Aggiungi giocatore** la quota entra subito nel montepremi. Con **Rimuovi giocatore** puoi controllare gli importi prima di confermare. Devono restare almeno due giocatori attivi.

- **Restituisci quota e aste** sottrae dal montepremi la quota e tutte le aste del giocatore.
- **Restituisci solo le aste** lascia nel montepremi la quota di ingresso.
- **Lascia tutto nel montepremi** mantiene sia la quota sia le aste.

Accanto alle opzioni di rimborso trovi la cifra restituita. Sotto ogni scelta vedi il nuovo montepremi e quanto il giocatore deve ancora pagare o ricevere prima dei premi. Se leggi **In pari**, non resta nulla da regolare per quella partita prima delle vincite.

**Le compravendite restano valide in tutti e tre i casi.** Chi si ritira rimane nel bilancio, conserva i premi già assegnati e può ancora vincere. Lo trovi tra i vincitori con la dicitura **Ritirato**. Non partecipa a nuove aste o scambi e non viene aggiunto automaticamente alla partita successiva.

Le partite precedenti restano invariate. Se il montepremi cambia, ricontrolla i premi manuali.

## Come leggere la schermata Aste

Sotto il montepremi trovi il totale delle quote e quello delle aste. Accanto al numero di aste effettuate puoi toccare **Quota** per modificare l’importo dovuto da ciascun giocatore nella partita in corso.

Con una quota di 2,00 €, tre aste da 5,00 € complessivi, acquisti per 2,30 € e vendite per 1,00 €, Carlo ha un saldo di **−8,30 €**. Solo la quota e le aste portano denaro nel montepremi, per un totale di 7,00 €.

Ogni movimento d’asta vale una vittoria, indipendentemente da quante carte comprende. Correggere il prezzo non cambia il conteggio. Eliminando l’asta si aggiornano sia il conteggio sia il saldo. I contatori ripartono da zero a ogni partita.

## Una serata, più partite

L’app salva automaticamente sul dispositivo la serata dopo ogni operazione confermata. Con **Salva ed esci** puoi dare un nome alla serata e riprenderla più avanti, anche se mancano dei premi da assegnare. Se apri una serata diversa l’app conserva quella in corso. La versione 0.3.0 legge i salvataggi delle versioni 0.1.0 e 0.2.0. I dati restano sul telefono e si perdono disinstallando l’app.

Dopo il bilancio premi **Continua con la partita 2** per portare avanti i saldi. I nomi, la quota e le preferenze dei premi sono già impostati e puoi modificarli. Ogni partita ha un nuovo montepremi. Mantieni lo stesso nome per ciascun giocatore, anche se salta una partita o cambia posto. L’app ignora le differenze tra maiuscole e minuscole. Due omonimi devono avere nomi distinti.

Paga solo a fine serata usando **Totale serata**. I saldi delle partite concluse si compensano prima del calcolo dei pagamenti. Il menu consente di consultare anche i singoli risultati e i movimenti precedenti. Per iniziare da zero dopo aver saldato, usa **Salva ed esci**.

Nel **Bilancio** tocca un giocatore per vedere le quote, le aste vinte con la relativa spesa e gli acquisti, per la singola partita o per tutta la serata. Vendite e premi sono due entrate distinte. Il saldo è la loro somma meno la spesa.

<img src="docs/serata.png" width="270" alt="Tre partite insieme">

## Unità e arrotondamento

Ogni unità monetaria interna vale **0,10 €**. Tutti gli importi vengono visualizzati con due decimali. Il campo accetta `2,5` e `2,50` e rifiuta `2,55`. I calcoli usano esclusivamente interi. Le percentuali possono avere due decimali e devono sommare al 100%.

Con il metodo dei maggiori resti, ogni quota percentuale viene prima arrotondata per difetto al decimo di euro. I decimi rimasti vanno ai premi con la parte frazionaria maggiore. A parità prevale il premio che compare prima. Con 35,50 € e percentuali 40 / 25 / 20 / 10 / 5 si ottengono 14,20 + 8,90 + 7,10 + 3,50 + 1,80 = **35,50 €**.

## Perché il numero di pagamenti è minimo

**Saldo = premi + vendite − quota − aste − acquisti.** I saldi nulli sono già regolati. Gli altri giocatori devono formare gruppi in cui la somma dei saldi è zero.

Supponiamo che A, B e C debbano pagare 6 €, 4 € e 3 €, mentre D ed E debbano ricevere 7 € e 6 €. Abbinando prima le cifre più grandi si ottengono quattro pagamenti. Separando il gruppo A ed E dal gruppo B, C e D bastano tre.

| Chi paga | Chi riceve | Importo |
| --- | --- | ---: |
| A | E | 6 € |
| B | D | 4 € |
| C | D | 3 € |

Ogni gruppo connesso di k persone richiede almeno k − 1 pagamenti. All’interno del gruppo basta abbinare debitori e creditori fino a esaurire un saldo a ogni passo, chiudendo gli ultimi due insieme. Quindi per n saldi non nulli e g gruppi indipendenti il minimo è **n − g** quando g è massimo.

In [game.dart](lib/game.dart) l’algoritmo cerca un ordine dei saldi con il massimo numero di somme parziali nulle. Ogni ritorno a zero identifica un gruppo. Fino a 20 saldi non nulli usa programmazione dinamica sui sottoinsiemi, con tempo O(n · 2ⁿ) e spazio O(2ⁿ). Oltre questa soglia usa una ricerca esatta con potatura e memorizzazione degli stati. Con gruppi molto numerosi il calcolo può richiedere più tempo. Sopra i 12 partecipanti viene eseguito in background.

## Sviluppo

Progetto Android inizializzato con Flutter 3.50.3 e Dart 3.14.3. Per compilare servono Android SDK e le relative licenze.

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

Per le prove locali su ARM64 esegui `flutter build apk --debug --split-per-abi --target-platform android-arm64`.

Il workflow **Android release** si può avviare da **Actions → Android release → Run workflow**. Esegue analisi e test, poi compila un APK universale senza firma. Per distribuire una versione, scarica l’artefatto del commit verificato e firma l’APK in locale con `apksigner` e la stessa chiave di rilascio usata in precedenza. Verifica la firma con `apksigner verify --verbose --print-certs mercante-in-fiera.apk`.

Allega **mercante-in-fiera.apk** alla release del tag corrispondente. Mantieni questo nome per far funzionare il pulsante di download. Tieni chiavi, password e partite personali fuori dalla repository.
