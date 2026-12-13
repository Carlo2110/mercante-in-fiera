import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mercante_in_fiera/components.dart';
import 'package:mercante_in_fiera/game.dart';
import 'package:mercante_in_fiera/main.dart';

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

    await tap(find.text('Premi per iniziare'));
    await tap(find.text('Continua'));
    final layer = find
        .descendant(
          of: find.byType(GrainBackdrop),
          matching: find.byType(RawImage),
        )
        .first;
    final original = t.widget<RawImage>(layer).image!;
    expect(original.width, 1080);
    expect(original.height, 2400);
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
}
