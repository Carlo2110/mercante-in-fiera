import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mercante_in_fiera/components.dart';
import 'package:mercante_in_fiera/game.dart';
import 'package:mercante_in_fiera/main.dart';
import 'package:mercante_in_fiera/sessions.dart';

class _TrackedGame extends Game {
  int potReads = 0;
  @override
  int get pot {
    potReads++;
    return super.pot;
  }
}

void main() {
  testWidgets('La trama non viene rigenerata durante scroll, tastiera e aste', (
    t,
  ) async {
    t.view.devicePixelRatio = 3;
    t.view.physicalSize = const Size(1080, 2400);
    addTearDown(t.view.reset);
    final game = Game()
      ..phase = 1
      ..names = List.generate(15, (i) => 'Giocatore $i');
    await t.pumpWidget(Mercante(game, save: (_) async {}));
    Future<void> tap(Finder f) async {
      await t.tap(f);
      await t.pumpAndSettle();
    }

    final layer = find
        .descendant(
          of: find.byType(GrainBackdrop),
          matching: find.byType(RawImage),
        )
        .first;
    final original = t.widget<RawImage>(layer).image!;
    expect(original.width, 1080);
    expect(original.height, 2400);
    await tap(find.text('Premi per iniziare'));
    expect(t.widget<RawImage>(layer).image, same(original));
    await tap(find.text('Continua'));
    expect(t.widget<RawImage>(layer).image, same(original));
    for (final dy in [-450.0, 450.0]) {
      await t.drag(find.byType(ListView), Offset(0, dy));
      await t.pumpAndSettle();
      expect(t.widget<RawImage>(layer).image, same(original));
    }
    await tap(find.byTooltip('Asta di Giocatore 0'));
    t.view.viewInsets = const FakeViewPadding(bottom: 990);
    await t.pumpAndSettle();
    expect(t.widget<RawImage>(layer).image, same(original));
    await t.enterText(find.byType(TextField), '1');
    await tap(find.text('Conferma'));
    t.view.resetViewInsets();
    await t.pumpAndSettle();
    expect(game.moves.single.amount, 10);
    expect(t.widget<RawImage>(layer).image, same(original));
    t.view.physicalSize = const Size(1080, 2100);
    await t.pumpAndSettle();
    final resized = t.widget<RawImage>(layer).image!;
    expect(resized.height, 2100);
    expect(original.debugDisposed, isTrue);
  });

  testWidgets(
    'La digitazione aggiorna solo il campo importo, senza ricreare i menu',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(360, 800);
      addTearDown(t.view.reset);
      final game = Game()
        ..phase = 1
        ..names = List.generate(15, (i) => 'Giocatore $i');
      await t.pumpWidget(Mercante(game, save: (_) async {}));
      Future<void> tap(Finder f) async {
        await t.tap(f);
        await t.pumpAndSettle();
      }

      await tap(find.text('Premi per iniziare'));
      await tap(find.text('Continua'));
      await tap(find.text('Compravendita'));
      final menus = find.byType(DropdownButtonFormField<int>);
      expect(menus, findsNWidgets(2));
      final buyer = t.widget(menus.first), seller = t.widget(menus.last);
      final input = find.byType(TextField);
      for (final value in ['1', '1,', '1,2', '1,25']) {
        await t.enterText(input, value);
        await t.pump();
        expect(t.widget(menus.first), same(buyer));
        expect(t.widget(menus.last), same(seller));
      }
      await tap(find.text('Conferma'));
      expect(game.moves, isEmpty);
      final error = find.textContaining('Usa importi');
      // La validazione dà priorità alla selezione dei giocatori se l'importo è valido.
      expect(error, findsOneWidget);
      await t.enterText(input, '1,20');
      await t.pumpAndSettle();
      expect(error, findsNothing);
      await tap(find.text('+0,50'));
      expect(t.widget<TextField>(input).controller!.text, '1,70');
      await tap(find.byTooltip('Azzera'));
      expect(t.widget<TextField>(input).controller!.text, isEmpty);
      await tap(find.text('Conferma'));
      expect(error, findsOneWidget);
      await tap(find.byTooltip('Azzera'));
      expect(error, findsNothing);
    },
  );

  testWidgets('La home prepara i totali solo per le serate vicine alla vista', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 780);
    addTearDown(t.view.reset);
    final games = List.generate(
      60,
      (i) => _TrackedGame()
        ..phase = 1
        ..names = ['Ada', 'Leo']
        ..moves = [Move(1, i + 1)],
    );
    final book = Book(Evening(Game()))
      ..saved.addAll([
        for (final (i, g) in games.indexed) Evening(g, label: 'Tavolo $i'),
      ]);
    await t.pumpWidget(Mercante.fromBook(book, save: (_) async {}));
    await t.tap(find.text('Premi per iniziare'));
    await t.pumpAndSettle();
    expect(games.first.potReads, greaterThan(0));
    expect(games.last.potReads, 0);
    await t.scrollUntilVisible(
      find.text('Tavolo 59'),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    expect(games.last.potReads, greaterThan(0));
    expect(find.text('10,00 €'), findsOneWidget);
  });

  testWidgets('Riepilogo espandibile con aste e scambi', (t) async {
    final game = Game()
      ..names = ['Ada', 'Leo']
      ..phase = 3
      ..moves = [const Move(0, 20), const Move(1, 5, 0)]
      ..winners = [0]
      ..manual = [60]
      ..weights = [10000];
    await t.pumpWidget(Mercante(game, save: (_) async {}));
    Future<void> tap(String s) async {
      await t.tap(find.text(s));
      await t.pumpAndSettle();
    }

    await tap('Premi per iniziare');
    await tap('Continua');
    final details = find.text('Movimenti e premi');
    await t.scrollUntilVisible(
      details,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    expect(find.text('Leo compra da Ada'), findsNothing);
    await tap('Movimenti e premi');
    expect(find.text('Asta · Ada'), findsOneWidget);
    expect(find.text('Leo compra da Ada'), findsOneWidget);
    expect(find.text('1° premio · Ada'), findsOneWidget);
    await tap('Movimenti e premi');
    expect(find.text('Leo compra da Ada'), findsNothing);
  });
}
