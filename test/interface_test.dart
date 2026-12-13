import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mercante_in_fiera/game.dart';
import 'package:mercante_in_fiera/main.dart';
import 'package:mercante_in_fiera/components.dart';

void main() {
  testWidgets('Partita sul telefono, correzioni, premi e ripristino', (
    t,
  ) async {
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final game = Game();
    String? saved;
    Future<void> tap(Finder f) async {
      await t.tap(f.last);
      await t.pumpAndSettle();
    }

    Future<void> text(String s) async {
      await t.enterText(find.byType(TextField).last, s);
      await t.pumpAndSettle();
    }

    await t.pumpWidget(
      Mercante(
        game,
        save: (s) async {
          saved = s;
        },
      ),
    );
    await t.pumpAndSettle();
    for (final name in ['Carlo', 'Marco', 'Andrea', 'Luca', 'Paolo']) {
      await text(name);
      await tap(find.byTooltip('Aggiungi giocatore'));
    }
    await tap(find.text('Inizia partita'));
    await tap(find.byTooltip('Asta di Carlo'));
    await text('1,25');
    await tap(find.text('Conferma'));
    expect(game.moves, isEmpty);
    await text('1,50');
    await tap(find.text('Conferma'));
    expect(game.pot, 115);
    await tap(find.byTooltip('Storico'));
    await tap(find.byTooltip('Modifica'));
    await text('2');
    await tap(find.text('Conferma'));
    await tap(find.text('Chiudi'));
    expect(game.pot, 120);
    await tap(find.text('Compravendita'));
    await tap(find.text('Chi compra'));
    await tap(find.text('Marco'));
    await tap(find.text('Chi vende'));
    await tap(find.text('Luca'));
    await text('3');
    await tap(find.text('Conferma'));
    expect(game.costs, [40, 50, 20, -10, 20]);
    expect(game.pot, 120);
    await tap(find.text('Gestisci premi'));
    await tap(find.text('Percentuali'));
    expect(game.prizes, [48, 30, 24, 12, 6]);
    for (int i = 0; i < 5; i++) {
      await tap(find.text('Assegna').first);
      await tap(find.text('Paolo'));
    }
    await tap(find.text('Calcola pagamenti'));
    expect(find.text('4 in totale'), findsOneWidget);
    expect(find.text('Pagamenti'), findsOneWidget);
    expect(game.balances, [-40, -50, -20, 10, 100]);
    expect(Game.decode(saved!).balances, game.balances);
    await tap(find.text('Nuova partita'));
    await tap(find.text('Nuova partita'));
    expect(find.text('Chi gioca stasera?'), findsOneWidget);
    expect(Game.decode(saved!).names, isEmpty);
  });
  testWidgets('Importi manuali, vincitore multiplo e totali', (t) async {
    t.view.physicalSize = const Size(360, 720);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final g = Game()
      ..names = ['Ada', 'Leo']
      ..phase = 2
      ..manual = [0, 0]
      ..weights = [5000, 5000]
      ..winners = [0, 0];
    await t.pumpWidget(Mercante(g, save: (_) async {}));
    await t.pumpAndSettle();
    for (final n in ['1,5', '2,5']) {
      await t.tap(find.text('0,0 €').first);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), n);
      await t.tap(find.text('Conferma'));
      await t.pumpAndSettle();
    }
    expect(g.complete, isTrue);
    expect(g.prizes, [15, 25]);
    expect(g.balances, [20, -20]);
    expect(find.byType(ActionButton), findsOneWidget);
  });
}
