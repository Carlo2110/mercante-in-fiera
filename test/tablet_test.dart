import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mercante_in_fiera/components.dart';
import 'package:mercante_in_fiera/game.dart';
import 'package:mercante_in_fiera/main.dart';
import 'package:mercante_in_fiera/results.dart';
import 'package:mercante_in_fiera/sessions.dart';
import 'package:mercante_in_fiera/tablet.dart';

const vertical = Size(800, 1280);
const horizontal = Size(1280, 800);

Future<void> resize(WidgetTester t, Size size) async {
  t.view.physicalSize = size * t.view.devicePixelRatio;
  await t.pumpAndSettle();
  expect(t.takeException(), isNull);
}

Future<void> tap(WidgetTester t, Finder target) async {
  await t.tap(target.first);
  await t.pumpAndSettle();
  expect(t.takeException(), isNull);
}

Future<void> start(
  WidgetTester t,
  Book book,
  Size size, {
  Future<void> Function(String)? save,
}) async {
  t.view.devicePixelRatio = 2;
  t.view.physicalSize = size * 2;
  addTearDown(t.view.reset);
  await t.pumpWidget(Mercante.fromBook(book, save: save ?? (_) async {}));
  await tap(t, find.text('Premi per iniziare'));
  await tap(t, find.text('Continua'));
}

Game finished(int fee) => Game()
  ..names = ['Ada', 'Leo']
  ..fee = fee
  ..winners = [0]
  ..manual = [fee * 2]
  ..weights = [10000]
  ..phase = 3;

void main() {
  testWidgets('Un telefono ruotato non attiva la vista tablet', (t) async {
    final game = Game()
      ..names = ['Ada', 'Leo']
      ..phase = 1;
    await start(t, Book(Evening(game)), const Size(412, 915));
    for (final size in [const Size(1000, 440), const Size(412, 915)]) {
      await resize(t, size);
      expect(find.byType(TabletBanner), findsNothing);
      expect(find.byType(TabletList), findsNothing);
      expect(find.byType(BannerTop), findsOneWidget);
      expect(find.byType(ListView), findsOneWidget);
      expect(t.getSize(find.byType(ListView)).width, lessThanOrEqualTo(620));
    }
  });

  testWidgets('Rotazione con importo aperto, correzione, premi e ripristino', (
    t,
  ) async {
    final game = Game()
      ..names = ['Ada', 'Leo', 'Ina', 'Mia']
      ..percentage = true;
    String? saved;
    await start(
      t,
      Book(Evening(game)),
      vertical,
      save: (v) async {
        saved = v;
      },
    );
    await resize(t, horizontal);
    expect(find.text('Giocatori'), findsOneWidget);
    await tap(t, find.text('Inizia partita'));
    await resize(t, vertical);
    expect(t.getCenter(find.text('Ada')).dx, lessThan(400));
    expect(t.getCenter(find.text('Leo')).dx, greaterThan(400));
    await tap(t, find.byTooltip('Asta di Ada'));
    await t.enterText(find.byType(TextField), '1,50');
    t.view.viewInsets = const FakeViewPadding(bottom: 600);
    await resize(t, horizontal);
    expect(
      t.widget<TextField>(find.byType(TextField)).controller!.text,
      '1,50',
    );
    await tap(t, find.text('Conferma'));
    t.view.resetViewInsets();
    await t.pumpAndSettle();
    expect(game.pot, 95);
    expect(t.getCenter(find.text('Ultimi movimenti')).dx, greaterThan(640));
    await tap(t, find.text('Asta · Ada'));
    await t.enterText(find.byType(TextField), '2,00');
    await tap(t, find.text('Conferma'));
    expect(game.moves.single.amount, 20);
    await resize(t, vertical);
    expect(
      t.getTopLeft(find.text('Ultimi movimenti')).dy,
      greaterThan(t.getTopLeft(find.text('Mia')).dy),
    );
    await tap(t, find.text('Gestisci premi'));
    expect(find.text('Riepilogo premi'), findsOneWidget);
    for (final n in ['Ada', 'Ada', 'Leo', 'Ina', 'Mia']) {
      await tap(t, find.text('Assegna'));
      await tap(t, find.text(n).last);
    }
    await resize(t, horizontal);
    expect(
      find.descendant(
        of: find.byType(PrizeRecap),
        matching: find.text('6,50 €'),
      ),
      findsOneWidget,
    );
    await tap(t, find.text('Calcola pagamenti'));
    expect(find.text('Pagamenti'), findsOneWidget);
    expect(t.getCenter(find.text('Bilancio')).dx, greaterThan(640));
    await resize(t, vertical);
    final restored = Book.decode(saved!).active.current;
    expect(restored.phase, 3);
    expect(restored.prizes.total, 100);
    expect(restored.balances, [25, 0, -10, -15]);
    expect(restored.balances.total, 0);
  });

  testWidgets(
    'Il bilancio selezionato sopravvive alla rotazione e alla finestra ridotta',
    (t) async {
      final evening = Evening(finished(20))..previous.add(finished(15));
      final book = Book(evening);
      await start(t, book, horizontal);
      final data = book.encode();
      await tap(t, find.text('Totale serata · 2 partite'));
      await tap(t, find.text('Solo partita 1').last);
      for (final size in [
        vertical,
        const Size(600, 960),
        const Size(540, 900),
        horizontal,
      ]) {
        await resize(t, size);
        expect(
          t.widget<DropdownButton<int>>(find.byType(DropdownButton<int>)).value,
          1,
        );
        expect(find.text('3,00 €'), findsWidgets);
        expect(find.text('1,50 €'), findsWidgets);
        expect(book.encode(), data);
      }
    },
  );

  testWidgets(
    'Molti giocatori e movimenti, liste indipendenti e caricamento parziale',
    (t) async {
      final game = Game()
        ..names = List.generate(80, (i) => 'Giocatore $i')
        ..phase = 1
        ..moves = List.generate(180, (i) => Move(i % 80, 10));
      game.withdraw(1, Withdrawal.keepAll);
      await start(t, Book(Evening(game)), horizontal);
      expect(find.byTooltip('Asta di Giocatore 1'), findsNothing);
      expect(find.byType(BidRow).evaluate().length, lessThan(30));
      final recent = find.byType(RecentMoves);
      final tiles = find.descendant(
        of: recent,
        matching: find.byType(ListTile),
      );
      expect(tiles.evaluate().length, lessThan(30));
      expect(find.text('Asta · Giocatore 19'), findsOneWidget);
      await t.drag(find.byType(BidRow).first, const Offset(0, -450));
      await t.pumpAndSettle();
      expect(find.text('Asta · Giocatore 19'), findsOneWidget);
      await resize(t, vertical);
      expect(find.byType(BidRow).evaluate().length, lessThan(65));
      expect(game.moves.length, 180);
    },
  );

  testWidgets(
    'Il feltro usa una trama limitata e la riutilizza ruotando il tablet',
    (t) async {
      await start(t, Book(Evening(finished(20))), horizontal);
      final layer = find
          .descendant(
            of: find.byType(GrainBackdrop),
            matching: find.byType(RawImage),
          )
          .first;
      final original = t.widget<RawImage>(layer).image!;
      expect(original.width * original.height, lessThanOrEqualTo(768 * 768));
      await resize(t, vertical);
      expect(t.widget<RawImage>(layer).image, same(original));
      await resize(t, const Size(540, 900));
      expect(original.debugDisposed, isTrue);
      expect(t.widget<RawImage>(layer).repeat, ImageRepeat.noRepeat);
    },
  );

  testWidgets('La consultazione dei risultati dalla home segue la rotazione', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = vertical;
    addTearDown(t.view.reset);
    final book = Book(Evening(finished(20)));
    await t.pumpWidget(Mercante.fromBook(book, save: (_) async {}));
    await tap(t, find.text('Premi per iniziare'));
    await tap(t, find.byTooltip('Gestisci serata'));
    await tap(t, find.text('Risultati delle partite concluse'));
    expect(find.text('Pagamenti'), findsOneWidget);
    expect(find.byType(TabletPanes), findsNothing);
    await resize(t, horizontal);
    expect(find.byType(TabletPanes), findsOneWidget);
    expect(find.text('Bilancio'), findsOneWidget);
  });

  testWidgets('Nomi lunghi e testo ingrandito su tablet piccolo', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final game = Game()
      ..phase = 1
      ..names = ['Giocatore dal nome molto lungo', 'Leo', 'Mia']
      ..moves = [const Move(0, 20), const Move(1, 30, 0)];
    await start(t, Book(Evening(game)), const Size(960, 600));
    await resize(t, const Size(600, 960));
    await resize(t, vertical);
    expect(
      t.getTopLeft(find.text('Leo')).dy,
      greaterThan(t.getTopLeft(find.text(game.names.first)).dy),
    );
    await tap(t, find.text('Gestisci premi'));
    await resize(t, const Size(960, 600));
    expect(find.text('Riepilogo premi'), findsOneWidget);
  });

  testWidgets('Serate in più colonne, anche dopo la rotazione', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = horizontal;
    addTearDown(t.view.reset);
    final book = Book(Evening(Game()))
      ..saved.addAll([
        for (int i = 0; i < 60; i++) Evening(finished(20), label: 'Serata $i'),
      ]);
    await t.pumpWidget(Mercante.fromBook(book, save: (_) async {}));
    await tap(t, find.text('Premi per iniziare'));
    double y(int i) => t.getTopLeft(find.text('Serata $i')).dy;
    expect(y(2), y(0));
    expect(find.text('Serata 59'), findsNothing);
    await resize(t, vertical);
    expect(y(1), y(0));
    expect(y(2), greaterThan(y(0)));
    await tap(t, find.text('Archiviate (0)'));
    expect(find.text('Nessuna serata archiviata'), findsOneWidget);
    await resize(t, horizontal);
    await tap(t, find.text('Nuova partita'));
    expect(find.text('Chi gioca stasera?'), findsOneWidget);
  });
}
