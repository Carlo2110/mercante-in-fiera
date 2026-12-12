# Mercante in Fiera

Progetto di una piccola app Android per chi tiene i conti durante una partita di Mercante in Fiera. Le carte restano sul tavolo. Sul telefono si registrano solo quote, aste e premi.

## Come funziona una partita

1. Inserisci i nomi e la quota di ingresso comune.
2. Per ogni asta, scegli il giocatore e registra quanto ha offerto. Il totale personale e il montepremi si aggiornano insieme.
3. Dividi il montepremi in cinque premi e assegna ciascuno al vincitore. La stessa persona può ricevere più premi. La somma deve coincidere con il montepremi.
4. Consulta i saldi e la lista dei pagamenti da effettuare a fine partita.

Gli importi si calcolano in centesimi interi, con inserimento rapido a passi di 0,10 €.

## Come ridurre i pagamenti

Il saldo di ogni giocatore è **premi vinti − quota di ingresso − aste vinte**. Chi ha saldo zero ha già chiuso i conti. Chi ha saldo negativo paga direttamente chi ha saldo positivo.

Supponiamo che tre giocatori debbano pagare 6 €, 4 € e 3 €, mentre altri due debbano ricevere 7 € e 6 €. Abbinando prima gli importi più grandi, il primo giocatore versa 6 € a chi deve riceverne 7. Rimane 1 € da coprire e servono in tutto quattro pagamenti.

Si può fare meglio con tre pagamenti, il minimo perché ciascun debitore deve pagare almeno una volta.

| Chi paga | Chi riceve | Importo |
| --- | --- | ---: |
| A | E | 6 € |
| B | D | 4 € |
| C | D | 3 € |

L'algoritmo previsto cerca il maggior numero di gruppi separati in cui la somma dei saldi è zero. Qui i gruppi sono due, A con E e B con C e D. In un gruppo di k persone che non può essere diviso ulteriormente servono esattamente k − 1 pagamenti. Con meno pagamenti qualcuno resterebbe in un sottogruppo separato, che dovrebbe già avere saldo complessivo zero. Perciò più gruppi indipendenti si trovano, meno pagamenti servono.

## Stato

Progetto in fase di definizione. L'app e l'algoritmo sono ancora da implementare.
