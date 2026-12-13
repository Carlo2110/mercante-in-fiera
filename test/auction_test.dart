import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mercante_in_fiera/game.dart';
import 'package:mercante_in_fiera/main.dart';
import 'package:mercante_in_fiera/sessions.dart';
import 'package:mercante_in_fiera/results.dart';

Game sample() => Game()
  ..phase = 1
  ..names = ['Carlo', 'Marco', 'Andrea']
  ..moves = [
    const Move(0, 20),
    const Move(0, 15),
    const Move(0, 15),
    const Move(0, 23, 1),
    const Move(2, 10, 0),
  ];

void main() {
  test('Il saldo include entrambi gli scambi, il banco e il conteggio li escludono', () {
    final game = Game.decode(sample().encode());
    final summary = Summary([game], inProgress: true);
    expect(summary.balances, [-83, 3, -30]);
    expect(summary.balances.total, -game.pot);
    expect(game.feeTotal, 60);
    expect(game.auctionTotal, 50);
    expect(summary.people.map((p) => p.wins), [3, 0, 0]);
    game.moves[1] = const Move(0, 25);
    expect(game.auctionTotal, 60);
    expect(Summary([game], inProgress: true).people.first.wins, 3);
    game.moves.removeAt(1);
    expect(Summary([game], inProgress: true).people.first.wins, 2);
  });
  test('Nuova partita azzera le aste, il bilancio di serata somma le vittorie per nome', () {
    final g = sample()
      ..phase = 3
      ..manual = [110]
      ..winners = [0];
    final e = Evening(g)..next();
    final next = e.current;
    expect(Summary([next], inProgress: true).people.first.wins, 0);
    next.names = ['Marco', 'Carlo'];
    next.moves = [const Move(1, 10), const Move(0, 13)];
    next.phase = 3;
    next.manual = [63];
    next.winners = [1];
    final totals = Summary(e.finished);
    expect(totals.people.map((p) => p.wins), [4, 1, 0]);
    expect(totals.people.first.auctions, 60);
    expect(totals.balances.total, 0);
  });
  testWidgets(
    'Riepilogo, modifica quota e rimozione di un’asta dallo storico',
    (t) async {
      t.view.physicalSize = const Size(360, 780);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final g = sample();
      String? saved;
      Future<void> tap(Finder f) async {
        await t.tap(f);
        await t.pumpAndSettle();
      }

      await t.pumpWidget(
        Mercante(
          g,
          save: (s) async {
            saved = s;
          },
        ),
      );
      await t.pumpAndSettle();
      await tap(find.text('Premi per iniziare'));
      await tap(find.text('Continua'));
      expect(find.text('3 aste effettuate'), findsOneWidget);
      expect(find.text('Quote 6,00 €  ·  Aste 5,00 €'), findsOneWidget);
      expect(find.text('3 aste vinte'), findsOneWidget);
      expect(find.text('Nessuna asta'), findsNWidgets(2));
      expect(find.text('−8,30 €'), findsOneWidget);
      expect(find.text('+0,30 €'), findsOneWidget);
      expect(find.text('−5,00 €'), findsOneWidget);
      expect(find.text('Acquisti −2,30 €'), findsOneWidget);
      expect(find.text('Vendite +1,00 €'), findsOneWidget);
      await tap(find.text('Quota 2,00 €'));
      await t.enterText(find.byType(TextField), '2,30');
      await tap(find.text('Conferma'));
      expect(find.text('Quote 6,90 €  ·  Aste 5,00 €'), findsOneWidget);
      expect(find.text('−8,60 €'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(BidRow).at(1),
          matching: find.text('0,00 €'),
        ),
        findsOneWidget,
      );
      await tap(find.byTooltip('Storico'));
      await tap(find.byTooltip('Elimina').at(2));
      await tap(find.text('Elimina'));
      await tap(find.text('Chiudi'));
      expect(find.text('2 aste effettuate'), findsOneWidget);
      expect(find.text('2 aste vinte'), findsOneWidget);
      expect(find.text('−7,10 €'), findsOneWidget);
      expect(find.text('Quote 6,90 €  ·  Aste 3,50 €'), findsOneWidget);
      expect(Book.decode(saved!).active.current.pot, 104);
    },
  );
}
