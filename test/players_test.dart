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
  for (final choice in Withdrawal.values) {
    test('Ritiro $choice conserva scambi, premi e saldo delle controparti', () {
      final g = table();
      final refund = [45, 25, 0][choice.index];
      final original = g.costs;
      final trades = g.moves.where((m) => m.seller != null).toList();
      expect(g.refundFor(1, choice), refund);
      g.withdraw(1, choice);
      expect(g.moves.where((m) => m.seller != null), trades);
      expect(g.costs, original..[1] -= refund);
      expect(g.winners, [1, 3, 2, 1, 0]);
      expect(g.pot, 122 - refund);
      expect(g.prizes.total, g.pot);
      expect(g.complete, true);
      g.phase = 3;
      final restored = Game.decode(g.encode());
      expect(restored.active(1), false);
      expect(restored.winnings[1], g.prizes[0] + g.prizes[3]);
      expect(restored.balances, g.balances);
      expect(restored.balances.total, 0);
      expect(Summary([restored]).balances, g.balances);
    });
  }

  test('Quota trattenuta, salvataggio, pagamenti, nuove partite', () {
    final g = table();
    final initial = g.costs;
    g.withdraw(1, Withdrawal.keepAll);
    expect(g.pot, 122);
    expect(g.costs, initial);
    expect(g.winners, [1, 3, 2, 1, 0]);
    expect(g.playingNames, ['Ada', 'Leo', 'Lia']);
    expect(() => g.withdraw(1, Withdrawal.refundAllBank), throwsStateError);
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
    g.withdraw(3, Withdrawal.keepAll);
    g.withdraw(0, Withdrawal.refundAllBank);
    expect(g.activeCount, 2);
    expect(g.playingNames, ['Carlo', 'Leo']);
    expect(g.feeFor(3), 20);
    expect(g.costs.total, g.pot);
    expect(() => g.withdraw(0, Withdrawal.keepAll), throwsStateError);
    expect(() => g.withdraw(1, Withdrawal.refundAllBank), throwsStateError);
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
        final choice = Withdrawal.values[r.nextInt(3)];
        final was = g.pot, refund = g.refundFor(id, choice);
        final before = g.costs;
        final trades = g.moves.where((m) => m.seller != null).toList();
        g.withdraw(id, choice);
        expect(g.moves.where((m) => m.seller != null), trades);
        expect(g.costs, before..[id] -= refund);
        expect(g.pot, was - refund);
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
      round.withdraw(1, Withdrawal.refundAllBank);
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
        prior.balances[1] + 15 + 10 - 5,
      );
      expect(totals.balances.total, 0);
      expect(restored.current.complete, true);
    },
  );

  for (final choice in Withdrawal.values) {
    testWidgets('Aste, ingresso e uscita con conferma ($choice)', (t) async {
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
      expect(find.text('In pari'), findsOneWidget);
      expect(find.text('Deve pagare 2,00 €'), findsOneWidget);
      expect(find.text('Deve pagare 3,50 €'), findsOneWidget);
      for (final (label, amount) in [
        ('Restituisci quota e aste', '3,50 €'),
        ('Restituisci solo le aste', '1,50 €'),
      ]) {
        final row = find.ancestor(
          of: find.text(label),
          matching: find.byType(ListTile),
        );
        expect(
          find.descendant(of: row, matching: find.text(amount)),
          findsOneWidget,
        );
      }
      await label('Annulla');
      expect(g.pot, 75);
      await menu();
      await label('Rimuovi giocatore');
      await label('Ada');
      await label(
        [
          'Restituisci quota e aste',
          'Restituisci solo le aste',
          'Lascia tutto nel montepremi',
        ][choice.index],
      );
      await label('Rimuovi');
      expect(find.byTooltip('Asta di Ada'), findsNothing);
      expect(find.text('2 giocatori'), findsOneWidget);
      final stored = Book.decode(saved!).active.current;
      expect(stored.pot, [40, 60, 75][choice.index]);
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
      expect(find.text('Ritirato'), findsOneWidget);
      await label('Ada');
      expect(g.names[g.winners[0]!], 'Ada');
      expect(Book.decode(saved!).active.current.winners[0], 0);
    });
  }
}
