# Riprendere il progetto

Il mercante usa un solo dispositivo Android per registrare i conti di un gioco con carte fisiche. Nessun conto online o pagamento reale. Priorità ad Android, interazioni rapide e funzionamento offline.

## Decisioni di gioco

- La quota iniziale è comune e modificabile. Il numero di carte distribuite non entra nei conti.
- Solo quote e aste alimentano il montepremi. Una compravendita fra giocatori sposta saldo dal compratore al venditore, anche durante i premi.
- Prima dei premi il saldo è vendite meno quota, aste e acquisti. Mostrare separatamente numero di aste vinte, spesa per aste, acquisti e vendite. Un saldo positivo è possibile anche prima dei premi.
- Utilizzare passi di 0,10 € e visualizzare sempre due decimali. Numero di premi libero, importi manuali o percentuali con arrotondamento che conserva il totale.
- Una serata può includere più partite. Ripartono i conteggi della singola partita, si cumulano i saldi per minimizzare i pagamenti finali. Vedi README per l’algoritmo.

## Dove intervenire

In lib, game.dart e sessions.dart gestiscono calcoli e serate. main.dart inizializza anche SharedPreferencesAsync. welcome.dart, components.dart e results.dart contengono le schermate e i componenti. I salvataggi restano sul dispositivo.

## Punto di ripresa

La [1.1.0](https://github.com/Carlo2110/mercante-in-fiera/releases/tag/v1.1.0) (codice 10) è la versione stabile Android pubblicata il 31 dicembre 2026. Le anteprime in `docs/tablet` mostrano 800 × 1280 e 1280 × 800 pixel logici con dati di esempio.

- `isTabletSize` in `components.dart` richiede un lato corto di almeno 600 pixel logici. `TableFormat` in `tablet.dart` affianca i pannelli in orizzontale da 960 pixel di larghezza. Sotto i 760 pixel o con testo molto ingrandito le griglie tornano a una colonna. Conservare la vista smartphone anche ruotando un telefono.
- La 1.1.0 usa gli stessi modelli, salvataggi, editor e calcoli della 1.0.1. Il riepilogo dei premi somma gli importi per posto. Le aste mostrano solo i giocatori attivi e mantengono gli indici originali.
- Con Flutter 3.50.3, analisi pulita e 44 test superati. Gli otto test in `test/tablet_test.dart` coprono anche rotazione con tastiera, ripristino, bilancio cumulativo, testo ingrandito, 80 partecipanti con un ritiro, 180 movimenti e 60 serate. Il test a 2560 × 1600 con densità 2 verifica il riuso della trama da 768 × 768 pixel dopo la rotazione (2,25 MiB di dati RGBA).
- Confronto locale con la 1.0.1 a 360 × 780 e 412 × 892 pixel logici. I 14 PNG di copertina, home, preparazione, inserimento importo, aste, premi e risultati sono identici a parità di dati e caratteri.
- La [compilazione GitHub Actions](https://github.com/Carlo2110/mercante-in-fiera/actions/runs/52976151407) del commit `0e5360d` ha superato analisi e test. L’APK universale è firmato in locale con lo stesso certificato della 1.0.1. Verificati identificativo, versione, architetture, allineamento e firme v2 e v3. Il download pubblico dal README corrisponde al file firmato (SHA-256 `75f89de100188f0488cbe3b285ae2938b3000c8b931f9839637ecf918c74a8b5`).
- Resta da provare la 1.1.0 su Galaxy Tab S9 FE+ in entrambi gli orientamenti, verificando tastiera Samsung, scorrimento e passaggio tra app a pieno schermo e in finestra. Le misure su Galaxy S21 riportate sotto riguardano la 1.0.1.

### Versioni precedenti

La prima release pubblica firmata è v0.4.0. Il download è nel README. Sul nuovo PC seguire docs/nuovo-pc.md e verificare l’ambiente. Per i trasferimenti, conservare un backup portabile della firma e la relativa chiave di recupero separata fuori dalla repository. Verificarne la disponibilità prima di cambiare PC.

La 1.0.0 è la prima versione stabile per Android (codice 8). La home e il tavolo restano fermi durante la digitazione. Per i nuovi campi usa editorSheet in components.dart e controlla la visibilità della conferma. Invio o + registra subito un giocatore e mantiene il campo attivo. Fine chiude la finestra, Aggiungi e chiudi registra anche il nome in corso.

### Ingressi e uscite durante le aste

- Il menu è disponibile anche prima della prima asta. I nuovi partecipanti pagano la quota corrente. Devono restare almeno due partecipanti attivi.
- Il ritiro riguarda solo gli importi del banco. **Restituisci quota e aste** azzera entrambi, **Restituisci solo le aste** mantiene la quota corrente, **Lascia tutto nel montepremi** mantiene entrambi. Il rimborso del banco è accanto alla scelta. Sotto compaiono il montepremi risultante e quanto il giocatore deve ancora pagare o ricevere prima dei premi. Se il saldo è zero, appare “In pari”.
- Le compravendite restano valide per entrambi i giocatori. Il ritirato può ricevere premi e conserva quelli già assegnati. Non può partecipare a nuove aste o scambi. Nella partita successiva ripartono i soli attivi.
- Una voce in `retainedFees` indica il ritiro anche se vale zero. Non rimuovere o rinumerare i posti. Usa `names` per bilancio e premi e `players` per i soli attivi. I salvataggi della 0.6.0 restano leggibili. Le operazioni già cancellate in passato non possono essere ricostruite.

### Verifiche della 1.0.1

- `flutter analyze` senza segnalazioni e 36 test superati. I test in `test/players_test.dart` includono rimborsi, scambi, salvataggi e serate cumulative. In `test/rendering_test.dart` si verifica il riuso della trama con 15 giocatori, tra copertina, home e tavolo, durante lo scorrimento e l’apertura della tastiera. Sono coperti anche la digitazione degli importi, la home con 60 serate e il dettaglio dei movimenti.
- La release pubblica è universale e usa lo stesso certificato della 0.6.0. La build ARM64 di prova è compilata in modalità release, firmata per le prove locali e installata sopra la precedente versione di sviluppo. Non distribuire questo APK come release pubblica.
- La release pubblica 1.0.1 (codice 9) mantiene la firma della 1.0.0. Le 11 immagini di confronto generate dai test Flutter prima e dopo sono identiche.
- Confronto su Galaxy S21, build in modalità release, 15 giocatori e 180 movimenti fittizi in un’app separata. In quattro scorrimenti alternati da 650 ms nella lista Aste, SurfaceFlinger ha registrato un intervallo mediano di 8,34 ms sia prima sia dopo (297 e 296 intervalli, escluse le pause fra i gesti). Il 90° percentile è rimasto a 8,41 ms.
- Durante due sequenze di 16 tasti ciascuna nel campo Compravendita, le mediane di Flutter FrameTiming su 53 e 56 fotogrammi sono passate da 3,47 a 1,64 ms per la costruzione dell’interfaccia, da 4,53 a 5,18 ms per la rasterizzazione e da 10,55 a 8,66 ms per il tempo complessivo del fotogramma. Campione breve, limitato a questo scenario. La build per l’uso normale è priva di strumentazione.
- Il pulsante nel README segue la release più recente. Per le prossime pubblicazioni seguire [la guida alla firma](docs/nuovo-pc.md).
