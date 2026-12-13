import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:mercante_in_fiera/game.dart';
import 'package:mercante_in_fiera/main.dart';
import 'package:mercante_in_fiera/sessions.dart';

Game done(int winner) => Game()
  ..names = ['Ada', 'Leo']
  ..phase = 3
  ..manual = [40]
  ..winners = [winner]
  ..weights = [10000];
void main() {
  test('Archivio compatibile con la v2, rimozione di una sola partita e saldi ricalcolati', () {
    final old = Book(Evening(done(1))..previous.addAll([done(0), done(1)]));
    final v2 = old.encode().replaceAll('"archived":false,', '');
    final b = Book.decode(v2);
    expect(b.active.archived, isFalse);
    b.active.removeRound(2);
    expect(b.active.number, 2);
    expect(Summary(b.active.finished).balances, [0, 0]);
    b.active.removeRound(2);
    expect(Summary(b.active.finished).balances, [20, -20]);
    expect(() => b.active.removeRound(1), throwsRangeError);
    b.create();
    expect(b.saved.single.number, 1);
    b.remove(b.saved.single);
    expect(Book.decode(b.encode()).entries, isEmpty);
  });
  testWidgets('Chiudi, ripristina e cancella solo dopo conferma', (t) async {
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final b = Book(
      Evening(
        Game()
          ..names = ['Ada', 'Leo']
          ..phase = 1
          ..moves = [const Move(0, 12)],
        label: 'Da Leo',
      ),
    );
    String saved = b.encode();
    await t.pumpWidget(
      Mercante.fromBook(
        b,
        save: (s) async {
          saved = s;
        },
      ),
    );
    Future<void> tap(Finder f) async {
      await t.tap(f.last);
      await t.pumpAndSettle();
    }

    await tap(find.text('Premi per iniziare'));
    await tap(find.byTooltip('Gestisci serata'));
    await tap(find.text('Chiudi e archivia'));
    expect(Book.decode(saved).entries.single.archived, isTrue);
    await tap(find.text('Archiviate (1)'));
    await tap(find.text('Riapri'));
    expect(find.text('Aste'), findsOneWidget);
    expect(b.active.current.pot, 52);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Da Leo'), findsOneWidget);
    await tap(find.byTooltip('Gestisci serata'));
    await tap(find.text('Elimina partita'));
    await tap(find.text('Annulla'));
    expect(b.entries.single.current.moves.length, 1);
    await tap(find.byTooltip('Gestisci serata'));
    await tap(find.text('Elimina partita'));
    await tap(find.text('Elimina partita'));
    expect(Book.decode(saved).entries, isEmpty);
    expect(find.text('Il tavolo è pronto'), findsOneWidget);
  });
  testWidgets('Scarta la partita incompleta senza perdere la precedente', (
    t,
  ) async {
    final e = Evening(done(0))..next();
    e.current.phase = 1;
    final b = Book(e);
    await t.pumpWidget(Mercante.fromBook(b, save: (_) async {}));
    Future<void> tap(Finder f) async {
      await t.tap(f.last);
      await t.pumpAndSettle();
    }

    await tap(find.text('Premi per iniziare'));
    await tap(find.byTooltip('Gestisci serata'));
    await tap(find.text('Elimina una sola partita'));
    await tap(find.text('Partita 2 · 4,00 €'));
    await tap(find.text('Elimina partita 2'));
    expect(e.number, 1);
    await tap(find.text('Continua'));
    expect(find.text('Pagamenti'), findsOneWidget);
    expect(Summary(e.finished).balances, [20, -20]);
    await tap(find.text('Salva ed esci'));
    await tap(find.text('Salva ed esci'));
    expect(find.text('Le tue serate'), findsOneWidget);
  });
}
