import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mercante_in_fiera/game.dart';
import 'package:mercante_in_fiera/main.dart';
import 'package:mercante_in_fiera/sessions.dart';

Game table() => Game()
  ..phase = 1
  ..names = ['Ada', 'Carlo', 'Leo', 'Lia']
  ..moves = [
    const Move(1, 25),
    const Move(1, 15, 2),
    const Move(0, 10, 1),
    const Move(3, 17),
    const Move(2, 8, 3),
  ]
  ..winners = [1, 3, 2, 1, 0]
  ..percentage = true;

void main() {
  test('Rimborso totale, scambi in entrambi i sensi e indici riallineati', () {
    final g = table();
    expect(g.pot, 122);
    expect(g.contribution(1), 45);
    g.removePlayer(1, keepMoney: false);
    expect(g.names, ['Ada', 'Leo', 'Lia']);
    expect(g.pot, 77);
    expect(g.costs, [20, 28, 29]);
    expect(g.winners, [null, 2, 1, null, 0]);
    expect(g.moves.length, 2);
    expect(g.moves.last.seller, 2);
    expect(g.moves.last.buyer, 1);
    expect(g.moves.first.buyer, 2);
    expect(g.prizes.total, 77);
    expect(g.complete, false);
    g.winners = [0, 2, 1, 0, 0];
    expect(g.balances.total, 0);
    expect(Game.decode(g.encode()).balances, g.balances);
  });

  test('Quota trattenuta, salvataggio, pagamenti, nuove partite', () {
    final g = table();
    final initial = g.costs;
    g.removePlayer(1, keepMoney: true);
    expect(g.pot, 122);
    expect(g.costs, initial);
    expect(g.winners, [null, 3, 2, null, 0]);
    expect(g.playingNames, ['Ada', 'Leo', 'Lia']);
    expect(() => g.removePlayer(1, keepMoney: false), throwsStateError);
    g.fee = 10;
    expect(g.feeTotal, 50);
    expect(g.costs[1], 50);
    expect(g.pot, 92);
    g.winners = [0, 3, 2, 0, 0];
    g.phase = 3;
    final b = Book.decode(Book(Evening(g)).encode());
    final round = b.active.current;
    expect(round.playingNames, ['Ada', 'Leo', 'Lia']);
    expect(round.complete, true);
    final totals = Summary([round]);
    expect(totals.balances, round.balances);
    expect(totals.balances.total, 0);
    expect(totals.people[1].balance, -50);
    expect(
      settle(totals.balances)
          .where((p) => p.from == 1)
          .map((p) => p.amount)
          .total,
      50,
    );
    b.active.next();
    expect(b.active.current.names, ['Ada', 'Leo', 'Lia']);
    expect(b.active.current.retainedFees, isEmpty);
    expect(b.active.previous.single.costs, round.costs);
  });

  test('Due attivi minimi e compatibilità delle vecchie serate', () {
    final g = Game.decode(table().encode());
    expect(g.retainedFees, isEmpty);
    g.removePlayer(3, keepMoney: true);
    g.removePlayer(0, keepMoney: false);
    expect(g.activeCount, 2);
    expect(g.playingNames, ['Carlo', 'Leo']);
    expect(g.feeFor(2), 20);
    expect(g.costs.total, g.pot);
    expect(() => g.removePlayer(0, keepMoney: true), throwsStateError);
    expect(() => g.removePlayer(1, keepMoney: false), throwsStateError);
  });

  test('Uscite miste e saldi conservati su tavoli casuali', () {
    final r = Random(72);
    for (var k = 0; k < 100; k++) {
      final n = 3 + r.nextInt(13);
      final g = Game()
        ..phase = 1
        ..names = List.generate(n, (i) => 'Giocatore $i')
        ..fee = r.nextInt(60);
      for (var j = 0; j < 40; j++) {
        final buyer = r.nextInt(n);
        final seller = r.nextBool() ? null : (buyer + 1 + r.nextInt(n - 1)) % n;
        g.moves.add(Move(buyer, 1 + r.nextInt(200), seller));
      }
      while (g.activeCount > 2) {
        final id = g.players.elementAt(r.nextInt(g.activeCount)).$1;
        final was = g.pot, paid = g.contribution(id);
        final keep = r.nextBool();
        final before = g.costs;
        g.removePlayer(id, keepMoney: keep);
        if (keep) expect(g.costs, before);
        expect(g.pot, was - (keep ? 0 : paid));
        expect(g.costs.total, g.pot);
        expect(Game.decode(g.encode()).costs, g.costs);
      }
    }
  });

  test(
    'Il rimborso riguarda solo la partita in corso e lascia intatte le altre',
    () {
      final prior = table()..phase = 3;
      final snapshot = prior.encode();
      final round = table()
        ..percentage = false
        ..manual = [40, 30, 22, 20, 10];
      final evening = Evening(round)..previous.add(prior);
      round.removePlayer(1, keepMoney: false);
      expect(round.manual.total, 122);
      expect(round.complete, false);
      round.manual = [25, 20, 15, 10, 7];
      round.winners = [0, 2, 1, 1, 2];
      round.phase = 3;
      final restored = Book.decode(Book(evening).encode()).active;
      expect(restored.previous.single.encode(), snapshot);
      final totals = Summary(restored.finished);
      expect(
        totals.people.singleWhere((p) => p.name == 'Carlo').balance,
        prior.balances[1],
      );
      expect(totals.balances.total, 0);
      expect(restored.current.complete, true);
    },
  );

  for (final keep in [true, false]) {
    testWidgets('Aste, ingresso e uscita con conferma (trattieni: $keep)', (
      t,
    ) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(360, 780);
      addTearDown(t.view.reset);
      final g = Game()
        ..phase = 1
        ..names = ['Ada', 'Leo'];
      String? saved;
      await t.pumpWidget(
        Mercante(
          g,
          save: (s) async {
            saved = s;
          },
        ),
      );
      Future<void> tap(Finder f) async {
        await t.tap(f.last);
        await t.pumpAndSettle();
      }

      Future<void> label(String s) => tap(find.text(s));
      Future<void> menu() => tap(find.byTooltip('Partita'));
      await label('Premi per iniziare');
      await label('Continua');
      await menu();
      expect(find.text('Servono almeno due giocatori.'), findsOneWidget);
      await label('Aggiungi giocatore');
      await t.enterText(find.byType(TextField), 'Lia');
      await t.pumpAndSettle();
      await label('Aggiungi e chiudi');
      expect(g.pot, 60);
      await tap(find.byTooltip('Asta di Ada'));
      await t.enterText(find.byType(TextField), '1,50');
      await label('Conferma');
      await menu();
      await label('Rimuovi giocatore');
      await label('Ada');
      await label('Annulla');
      expect(g.pot, 75);
      await menu();
      await label('Rimuovi giocatore');
      await label('Ada');
      await label(keep ? 'Lascia nel montepremi' : 'Restituisci tutto');
      await label('Rimuovi');
      expect(find.byTooltip('Asta di Ada'), findsNothing);
      expect(find.text('2 giocatori'), findsOneWidget);
      final stored = Book.decode(saved!).active.current;
      expect(stored.pot, keep ? 75 : 40);
      expect(stored.playingNames, ['Leo', 'Lia']);
      await label('Compravendita');
      await label('Chi compra');
      expect(find.text('Ada'), findsNothing);
      await label('Leo');
      await label('Chi vende');
      await label('Lia');
      await t.enterText(find.byType(TextField), '1');
      await label('Conferma');
      expect(g.names[g.moves.last.buyer], 'Leo');
      expect(g.names[g.moves.last.seller!], 'Lia');
      await label('Gestisci premi');
      await tap(find.text('Assegna').first);
      expect(find.text('Ada'), findsNothing);
      await label('Lia');
      expect(g.names[g.winners[0]!], 'Lia');
    });
  }
}
