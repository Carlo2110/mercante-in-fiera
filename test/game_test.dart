import 'package:flutter_test/flutter_test.dart';
import 'package:mercante_in_fiera/game.dart';

import 'dart:math';

int exhaustive(List<int> net) {
  if (net.every((n) => n == 0)) return 0;
  int best = net.length;
  for (var i = 0; i < net.length; i++) {
    if (net[i] >= 0) continue;
    for (var j = 0; j < net.length; j++) {
      if (net[j] <= 0) continue;
      final v = min(-net[i], net[j]);
      final next = net.toList();
      next[i] += v;
      next[j] -= v;
      best = min(best, 1 + exhaustive(next));
    }
  }
  return best;
}

void check(List<int> net, int? count) {
  final plan = settle(net);
  final left = net.toList();
  if (count != null) expect(plan.length, count);
  for (final p in plan) {
    expect(net[p.from], lessThan(0));
    expect(net[p.to], greaterThan(0));
    expect(p.amount, greaterThan(0));
    left[p.from] += p.amount;
    left[p.to] -= p.amount;
  }
  expect(left, everyElement(0));
}

void main() {
  test('Solo multipli di dieci centesimi', () {
    expect(parseMoney('2,50'), 25);
    expect(parseMoney('2.5'), 25);
    expect(parseMoney('0,10'), 1);
    expect(parseMoney('0,01'), isNull);
    expect(parseMoney('2.55'), isNull);
    expect(parseMoney('-5'), isNull);
    expect(euro(-1), '−0,10 €');
  });
  test('Premi percentuali e resti', () {
    expect(splitPot(355, [4000, 2500, 2000, 1000, 500]), [142, 89, 71, 35, 18]);
    for (var pot = 1; pot < 10000; pot++) {
      final parts = splitPot(pot, [3333, 3333, 3334]);
      expect(parts.total, pot);
      expect(parts.every((v) => v >= 0), isTrue);
    }
    expect(() => splitPot(20, [9900]), throwsArgumentError);
  });
  test('Le vendite creano un credito senza alterare il montepremi', () {
    final g = Game()
      ..names = ['A', 'B', 'C']
      ..moves = [const Move(0, 15), const Move(1, 30, 2)];
    expect(g.pot, 75);
    expect(g.costs, [35, 50, -10]);
    g.manual = [45, 30];
    g.winners = [0, 0];
    g.weights = [6000, 4000];
    expect(g.complete, isTrue);
    expect(g.balances, [40, -50, 10]);
    check(g.balances, 2);
    final copy = Game.decode(g.encode());
    expect(copy.encode(), g.encode());
    copy.moves.removeAt(0);
    expect(copy.complete, isFalse);
    copy.setMode(true);
    expect(copy.prizes, [36, 24]);
    copy.setMode(false);
    expect(copy.manual, [36, 24]);
    copy.resize(1);
    expect(copy.complete, isFalse);
  });
  test('Minimo esatto anche dove il greedy fallisce', () {
    check([-60, -40, -30, 70, 60], 3);
    check([0, 0], 0);
    check([
      for (int i = 1; i <= 11; i++) ...[-i, i],
    ], 11);
    check([for (int i = 0; i < 21; i++) -1, 21], 21);
    check([for (int i = 0; i < 14; i++) -1, 14], 14);
    expect(() => settle([1, -3]), throwsArgumentError);
  });
  test('Confronto con ricerca esaustiva indipendente', () {
    final rng = Random(43);
    for (var i = 0; i < 220; i++) {
      final net = List.generate(
        2 + rng.nextInt(5),
        (_) => rng.nextInt(21) - 10,
      );
      net.add(-net.total);
      check(net, exhaustive(net));
    }
  });
  test('15 giocatori, 5 gruppi distinti e 10 trasferimenti', () {
    // I due debitori in ogni terna pagano un singolo creditore.
    final values = <int>[
      for (var i = 1; i <= 5; i++) ...[-(i + 10), -i, 10 + 2 * i],
    ];
    values.shuffle(Random(7));
    check(values, 10);
  });
  test('Partita salvata in assegnazione, con premi ripetuti e scambi', () {
    final game = Game()
      ..names = ['Anna', 'Bruno', 'Ciro']
      ..percentage = true
      ..phase = 2
      ..moves = [const Move(1, 13), const Move(2, 27, 0)]
      ..winners = [1, 1, null, 0, 2];
    final restored = Game.decode(game.encode());
    expect(restored.complete, isFalse);
    expect(restored.phase, 2);
    expect(restored.pot, 73);
    expect(restored.costs, [-7, 33, 47]);
    restored.winners[2] = 0;
    expect(restored.complete, isTrue);
    expect(restored.balances.total, 0);
    check(restored.balances, null);
  });
}
