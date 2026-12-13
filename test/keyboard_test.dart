import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mercante_in_fiera/components.dart';
import 'package:mercante_in_fiera/game.dart';
import 'package:mercante_in_fiera/main.dart';

extension Phone on WidgetTester {
  Future<void> start(Game g) async {
    view.devicePixelRatio = 1;
    view.physicalSize = const Size(360, 720);
    view.viewPadding = const FakeViewPadding(bottom: 24);
    addTearDown(view.reset);
    await keyboard(0);
    await pumpWidget(Mercante(g, save: (_) async {}));
    await tapAndSettle(find.text('Premi per iniziare'));
  }

  Future<void> keyboard(double height) async {
    view.viewInsets = FakeViewPadding(bottom: height);
    view.padding = FakeViewPadding(bottom: height == 0 ? 24 : 0);
    await pumpAndSettle();
  }

  Future<void> tapAndSettle(Finder f) async {
    await tap(f.last);
    await pumpAndSettle();
  }

  Future<void> checkEditor(String action, String background) async {
    final markers = [find.byType(BannerTop), find.text(background)];
    final rects = markers.map(getRect).toList();
    for (final height in [160.0, 340.0, 0.0]) {
      await keyboard(height);
      expect(markers.map(getRect), rects);
      expect(getRect(find.text(action).last).bottom, lessThan(720 - height));
      expect(find.text(action).last.hitTestable(), findsOneWidget);
      expect(takeException(), isNull);
    }
    await binding.handlePopRoute();
    await pumpAndSettle();
  }
}

void main() {
  testWidgets('Inserimento continuo con Invio, +, duplicati e ultimo nome', (
    t,
  ) async {
    final g = Game();
    await t.start(g);
    await t.tapAndSettle(find.text('Nuova partita'));
    final top = t.getRect(find.byType(BannerTop));
    final panel = t.getRect(find.text('Quota di ingresso'));
    await t.tapAndSettle(find.text('Aggiungi giocatori'));
    await t.keyboard(330);
    final field = find.byType(TextField);
    for (final n in [' Ada ', 'ada', 'Leo']) {
      await t.enterText(field, n);
      await t.testTextInput.receiveAction(TextInputAction.next);
      await t.pumpAndSettle();
      expect(t.testTextInput.isVisible, isTrue);
      expect(t.widget<TextField>(field).focusNode!.hasFocus, isTrue);
      expect(t.getRect(find.byType(BannerTop)), top);
      expect(t.getRect(find.text('Quota di ingresso')), panel);
      if (n == 'ada') {
        expect(find.text('Nome già presente.'), findsOneWidget);
      } else {
        expect(t.widget<TextField>(field).controller!.text, isEmpty);
      }
    }
    await t.enterText(field, 'Carlo');
    await t.tapAndSettle(find.byTooltip('Aggiungi giocatore'));
    expect(t.testTextInput.isVisible, isTrue);
    await t.enterText(field, 'Marco');
    await t.pumpAndSettle();
    await t.tapAndSettle(find.text('Aggiungi e chiudi'));
    await t.keyboard(0);
    expect(g.names, ['Ada', 'Leo', 'Carlo', 'Marco']);
    expect(field, findsNothing);
    expect(t.getRect(find.byType(BannerTop)), top);
    await t.tapAndSettle(find.text('Quota di ingresso'));
    await t.checkEditor('Conferma', 'Inizia partita');
  });

  testWidgets('Tavolo immobile durante aste, scambi, quota e correzioni', (
    t,
  ) async {
    final g = Game()
      ..names = ['Ada', 'Leo']
      ..phase = 1
      ..moves = [const Move(0, 12)];
    await t.start(g);
    await t.tapAndSettle(find.text('Continua'));
    for (final f in [
      find.byTooltip('Asta di Ada'),
      find.text('Quota 2,00 €'),
      find.text('Compravendita'),
    ]) {
      await t.tapAndSettle(f);
      await t.showKeyboard(find.byType(TextField));
      await t.checkEditor('Conferma', 'Gestisci premi');
    }
    await t.tapAndSettle(find.byTooltip('Storico'));
    await t.tapAndSettle(find.byTooltip('Modifica'));
    await t.checkEditor('Conferma', 'Gestisci premi');
    await t.tapAndSettle(find.text('Chiudi'));
    await t.tapAndSettle(find.text('Gestisci premi'));
    await t.tapAndSettle(find.text('0,00 €').first);
    await t.checkEditor('Conferma', 'Calcola pagamenti');
    await t.tapAndSettle(find.text('Percentuali'));
    await t.tapAndSettle(find.text('40%'));
    await t.checkEditor('Conferma', 'Calcola pagamenti');
  });

  testWidgets('Salvataggio e rinomina non spostano bilancio e home', (t) async {
    final g = Game()
      ..names = ['Ada', 'Leo']
      ..phase = 3
      ..manual = [40]
      ..winners = [0]
      ..weights = [10000];
    await t.start(g);
    await t.tapAndSettle(find.text('Continua'));
    await t.tapAndSettle(find.text('Salva ed esci'));
    await t.checkEditor('Salva ed esci', 'Continua con la partita 2');
    await t.tapAndSettle(find.byTooltip('Torna alla home'));
    await t.tapAndSettle(find.byTooltip('Gestisci serata'));
    await t.tapAndSettle(find.text('Rinomina'));
    final before = t.getRect(find.text('Nuova partita'));
    await t.keyboard(340);
    expect(t.getRect(find.text('Nuova partita')), before);
    await t.enterText(find.byType(TextField), 'Serata test');
    await t.tapAndSettle(find.text('Salva'));
    await t.keyboard(0);
    expect(find.text('Serata test'), findsOneWidget);
  });
}
