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

La 0.5.0 è in prova su Android. La home e il tavolo restano fermi durante la digitazione. Per i nuovi campi usa editorSheet in components.dart e controlla la visibilità della conferma. Invio o + registra subito un giocatore e mantiene il campo attivo. Fine chiude la finestra, Aggiungi e chiudi registra anche il nome in corso. Controlla test/keyboard_test.dart quando modifichi queste schermate.

### Verifiche e prossimi passi

- Sul commit `4afacf2`, `flutter analyze` non ha segnalato problemi e tutti i 22 test sono passati. I test della tastiera simulano diverse altezze e verificano la posizione del tavolo e dei comandi.
- La build di prova Android ARM64 0.5.0+5 è stata installata sulla precedente build di sviluppo 0.4.0 e avviata senza disinstallazione.
- Resta da provare con la tastiera Samsung reale la sequenza di nomi, inclusi duplicati e ultimo nome, e controllare che sfondo e conferma restino al loro posto durante gli scambi e la modifica dei premi.
- Il pulsante nel README scarica ancora la v0.4.0. Dopo la prova, se viene richiesta la pubblicazione, seguire [la guida alla firma](docs/nuovo-pc.md) e aggiornare la cronologia.
