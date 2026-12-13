# Riprendere il progetto

Il mercante usa un solo telefono Android per registrare i conti di un gioco con carte fisiche. Nessun conto online o pagamento reale. Priorità ad Android, interazioni rapide e funzionamento offline.

## Decisioni di gioco

- La quota iniziale è comune e modificabile. Il numero di carte distribuite non entra nei conti.
- Solo quote e aste alimentano il montepremi. Una compravendita fra giocatori sposta saldo dal compratore al venditore, anche durante i premi.
- Prima dei premi il saldo è vendite meno quota, aste e acquisti. Mostrare separatamente numero di aste vinte, spesa per aste, acquisti e vendite. Un saldo positivo è possibile anche prima dei premi.
- Utilizzare passi di 0,10 € e visualizzare sempre due decimali. Numero di premi libero, importi manuali o percentuali con arrotondamento che conserva il totale.
- Una serata può includere più partite. Ripartono i conteggi della singola partita, si cumulano i saldi per minimizzare i pagamenti finali. Vedi README per l’algoritmo.

## Dove intervenire

In lib, game.dart e sessions.dart gestiscono calcoli e serate. main.dart inizializza anche SharedPreferencesAsync. welcome.dart, components.dart e results.dart contengono le schermate e i componenti. I salvataggi restano sul dispositivo.

## Punto di ripresa

La prima release pubblica firmata è v0.4.0. Il download è nel README. Sul nuovo PC seguire docs/nuovo-pc.md e verificare l’ambiente. La disponibilità del backup della firma va confermata separatamente prima della prossima pubblicazione.

La 0.6.0 è la versione pubblica per Android. La home e il tavolo restano fermi durante la digitazione. Per i nuovi campi usa editorSheet in components.dart e controlla la visibilità della conferma. Invio o + registra subito un giocatore e mantiene il campo attivo. Fine chiude la finestra, Aggiungi e chiudi registra anche il nome in corso.

### Ingressi e uscite durante le aste

- Il menu è disponibile anche prima della prima asta. I nuovi partecipanti pagano la quota corrente. Devono restare almeno due partecipanti attivi.
- **Restituisci tutto** rimuove il giocatore dalla partita corrente, annulla gli scambi su entrambi i lati e ricalcola il montepremi togliendo solo la sua quota e le sue aste. Gli indici di acquirenti, venditori e vincitori vengono aggiornati.
- **Lascia nel montepremi** conserva anche gli scambi. Il giocatore resta nel bilancio finale con il saldo dovuto. Il campo facoltativo `retainedFees` conserva la quota al momento dell’uscita. `names` contiene tutte le persone da contabilizzare, `players` solo i partecipanti ancora al tavolo con i loro indici originali. Usa questi ultimi per nuove aste, scambi e assegnazioni.
- In entrambi i casi i premi del giocatore vanno riassegnati. Gli importi manuali vanno ricontrollati se il totale cambia. Non si modificano le partite precedenti. Nella partita successiva ripartono i soli giocatori attivi.

### Verifiche e prossimi passi

- `flutter analyze` senza segnalazioni e 30 test superati. I test in `test/players_test.dart` includono rimborsi, scambi, salvataggi e serate cumulative. In `test/rendering_test.dart` si verifica il riuso della trama con 15 giocatori, durante lo scorrimento e l’apertura della tastiera.
- La 0.6.0 ARM64 è compilata in modalità release, firmata per le prove locali e installata sopra la precedente versione di sviluppo. Non distribuire questo APK come release pubblica.
- Da completare sul dispositivo sbloccato il confronto dello scorrimento della lista Aste. Ripetere quattro scorrimenti alternati sullo stesso elenco. Misurare i tempi dei frame presentati escludendo le pause tra i gesti. Distinguere le misure sul telefono dai test del singolo sfondo su PC.
- Il pulsante nel README segue la release più recente. Per le prossime pubblicazioni seguire [la guida alla firma](docs/nuovo-pc.md).
