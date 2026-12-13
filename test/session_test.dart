import 'package:flutter_test/flutter_test.dart';
import 'package:mercante_in_fiera/game.dart';
import 'package:mercante_in_fiera/sessions.dart';

Game round(List<String> names, int winner, {int fee = 20}) => Game()
  ..names = names
  ..fee = fee
  ..phase = 3
  ..manual = [names.length * fee]
  ..weights = [10000]
  ..winners = [winner];
void main() {
  test('Due decimali, ma solo passi da 10 centesimi', () {
    expect(euro(23), '2,30 €');
    expect(euro(0), '0,00 €');
    expect(euro(-120), '−12,00 €');
    expect(parseMoney('2,30'), 23);
    expect(parseMoney('2,35'), isNull);
  });
  test('Tre partite, saldi opposti, una sola operazione a fine serata', () {
    final s = Evening(round(['Carlo', 'Luca'], 0));
    s.next();
    expect(s.current.names, ['Carlo', 'Luca']);
    expect(s.current.fee, 20);
    expect(s.current.phase, 0);
    expect(s.current.winners, [null]);
    expect(s.current.manual, [0]);
    s.current = round(['Luca', 'Carlo'], 0);
    s.next();
    expect(settle(Summary(s.finished).balances), isEmpty);
    s.current = round(['Carlo', 'Luca'], 1, fee: 15);
    final summary = Summary(s.finished);
    expect(summary.balances, [-15, 15]);
    expect(summary.pot, 110);
    expect(settle(summary.balances), [(from: 0, to: 1, amount: 15)]);
    expect(summary.people.first.fees, 55);
    expect(summary.people.first.prizes, 40);
  });
  test('Scambi, aste e persone che entrano o escono dalla serata', () {
    final g = round(['A', 'B'], 0)
      ..moves = [const Move(0, 12), const Move(0, 31, 1), const Move(1, 10, 0)]
      ..manual = [52];
    final s = Summary([
      g,
      round(['C', 'a'], 0),
    ]);
    expect(s.people.map((p) => p.name), ['A', 'B', 'C']);
    expect(s.balances, [-21, 1, 20]);
    final a = s.people.first;
    expect(
      [a.fees, a.auctions, a.purchases, a.sales, a.expenses, a.prizes],
      [40, 12, 31, 10, 83, 52],
    );
    expect(s.pot, 92);
  });
  test('Ripristino della vecchia partita e serate indipendenti', () {
    final g = round(['A', 'B'], 1);
    final b = Book.decode(g.encode());
    b.active.next();
    b.active.cancelDraft();
    expect(b.active.number, 1);
    b.active.next();
    b.active.current.phase = 1;
    b.active.current.moves.add(const Move(1, 23));
    b.pause();
    b.active.current = round(['C', 'D'], 0);
    final restored = Book.decode(b.encode());
    restored.resume(restored.saved.single);
    expect(restored.active.current.moves.single.amount, 23);
    expect(restored.active.current.phase, 1);
    expect(restored.saved.single.current.names, ['C', 'D']);
    expect(Summary(restored.active.finished).pot, 40);
    expect(() => restored.active.next(), throwsStateError);
    expect(Book.decode(restored.encode()).encode(), restored.encode());
  });
}
