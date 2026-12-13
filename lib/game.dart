import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

String decimal(int n) =>
    '${n < 0 ? '−' : ''}${n.abs() ~/ 100},${(n.abs() % 100).toString().padLeft(2, '0')}';
// Il denaro è sempre un numero intero di decimi di euro.
String money(int n) => decimal(n * 10);
String euro(int n) => '${money(n)} €';
int? parseMoney(String text) {
  final v = parseHundredths(text);
  return v == null || v % 10 != 0 ? null : v ~/ 10;
}

int? parseHundredths(String value) {
  final s = value.trim().replaceAll(',', '.');
  if (!RegExp(r'^\d{1,7}(\.\d{0,2})?$').hasMatch(s)) return null;
  final parts = s.split('.');
  return int.parse(parts.first) * 100 +
      (parts.length == 1 ? 0 : int.parse(parts.last.padRight(2, '0')));
}

extension Sum on Iterable<int> {
  int get total => fold(0, (a, b) => a + b);
}

// Percentuali espresse in centesimi di punto. A parità prevale il primo premio.
List<int> splitPot(int pot, List<int> weights) {
  if (pot < 0 || weights.total != 10000 || weights.any((v) => v < 0)) {
    throw ArgumentError();
  }
  final units = pot;
  // Scomponi prima di moltiplicare per evitare overflow su cifre grandi.
  final shares = [
    for (final w in weights)
      (units ~/ 10000) * w + ((units % 10000) * w) ~/ 10000,
  ];
  int remainder(int i) => (units % 10000) * weights[i] % 10000;
  final order = List.generate(weights.length, (i) => i)
    ..sort((a, b) {
      final diff = remainder(b) - remainder(a);
      return diff == 0 ? a - b : diff;
    });
  final left = units - shares.total;
  for (var i = 0; i < left; i++) {
    shares[order[i]]++;
  }
  return shares;
}

class Move {
  final int buyer, amount;
  final int? seller;
  const Move(this.buyer, this.amount, [this.seller]);
}

class Game {
  Game();
  List<String> names = [];
  int fee = 20;
  int phase = 0;
  List<Move> moves = [];
  List<int> manual = List.filled(5, 0, growable: true);
  List<int> weights = [4000, 2500, 2000, 1000, 500];
  List<int?> winners = List.filled(5, null, growable: true);
  bool percentage = false;
  // Chi lascia la quota resta nel bilancio, ma non partecipa ai nuovi movimenti.
  // La quota viene congelata al momento dell'uscita.
  Map<String, int> retainedFees = {};
  int get activeCount => names.length - retainedFees.length;
  bool active(int i) => !retainedFees.containsKey(names[i]);
  Iterable<(int, String)> get players =>
      names.indexed.where((p) => active(p.$1));
  Iterable<String> get playingNames => players.map((p) => p.$2);
  int feeFor(int i) => retainedFees[names[i]] ?? fee;
  int get feeTotal => fee * activeCount + retainedFees.values.total;

  int contribution(int i) =>
      feeFor(i) +
      moves
          .where((m) => m.buyer == i && m.seller == null)
          .map((m) => m.amount)
          .total;

  void removePlayer(int i, {required bool keepMoney}) {
    RangeError.checkValidIndex(i, names);
    if (phase != 1 || !active(i) || activeCount <= 2) {
      throw StateError('Servono almeno due giocatori attivi durante le aste.');
    }
    if (keepMoney) {
      retainedFees[names[i]] = fee;
    } else {
      // Rimuovi solo i movimenti che coinvolgono chi esce. Riassegna gli
      // indici degli altri senza alterare importi, ordine o controparti.
      int shift(int id) => id > i ? id - 1 : id;
      moves = [
        for (final m in moves)
          if (m.buyer != i && m.seller != i)
            Move(
              shift(m.buyer),
              m.amount,
              m.seller == null ? null : shift(m.seller!),
            ),
      ];
      names.removeAt(i);
    }
    for (var j = 0; j < winners.length; j++) {
      final w = winners[j];
      if (w == i) {
        winners[j] = null;
      } else if (w != null && !keepMoney && w > i) {
        winners[j] = w - 1;
      }
    }
  }

  int get auctionTotal =>
      moves.where((m) => m.seller == null).map((m) => m.amount).total;
  int get pot => feeTotal + auctionTotal;
  List<int> get costs {
    final result = List.generate(names.length, feeFor);
    for (final m in moves) {
      result[m.buyer] += m.amount;
      if (m.seller != null) result[m.seller!] -= m.amount;
    }
    return result;
  }

  List<int> get prizes => !percentage
      ? manual
      : weights.total == 10000
      ? splitPot(pot, weights)
      : List.filled(weights.length, 0);
  bool get complete =>
      (!percentage || weights.total == 10000) &&
      prizes.total == pot &&
      prizes.every((n) => n > 0) &&
      !winners.contains(null);
  List<int> get winnings {
    final result = List.filled(names.length, 0);
    final amounts = prizes;
    for (var i = 0; i < winners.length; i++) {
      if (winners[i] != null) result[winners[i]!] += amounts[i];
    }
    return result;
  }

  List<int> get balances {
    final won = winnings, spent = costs;
    return List.generate(names.length, (i) => won[i] - spent[i]);
  }

  void setMode(bool pct) {
    if (!pct && percentage && weights.total == 10000) manual = prizes.toList();
    percentage = pct;
  }

  void resize(int delta) {
    if (delta == 1) {
      manual.add(0);
      weights.add(0);
      winners.add(null);
    }
    if (delta == -1 && winners.length > 1) {
      manual.removeLast();
      weights.removeLast();
      winners.removeLast();
    }
  }

  String encode() => jsonEncode(toJson());
  Map<String, dynamic> toJson() => {
    'names': names,
    if (retainedFees.isNotEmpty) 'retainedFees': retainedFees,
    'fee': fee,
    'phase': phase,
    'manual': manual,
    'weights': weights,
    'winners': winners,
    'percentage': percentage,
    'moves': [
      for (final m in moves) [m.buyer, m.amount, m.seller],
    ],
  };
  static Game decode(String s) => Game.fromJson(jsonDecode(s));
  factory Game.fromJson(Map<String, dynamic> d) {
    return Game()
      ..names = List<String>.from(d['names'])
      ..retainedFees = Map<String, int>.from(d['retainedFees'] ?? {})
      ..fee = d['fee']
      ..phase = d['phase']
      ..manual = List<int>.from(d['manual'])
      ..weights = List<int>.from(d['weights'])
      ..winners = List<int?>.from(d['winners'])
      ..percentage = d['percentage']
      ..moves = [for (final m in d['moves']) Move(m[0], m[1], m[2])];
  }
}

typedef Payment = ({int from, int to, int amount});

// In un ordine ottimo di n saldi, ogni prefisso a somma zero chiude un
// gruppo indipendente. Massimizzarne il numero g minimizza i pagamenti (n-g).
List<Payment> settle(List<int> net) {
  if (net.total != 0) {
    throw ArgumentError('Il bilancio deve essere in pareggio');
  }
  final ids = [
    for (var i = 0; i < net.length; i++)
      if (net[i] != 0) i,
  ];
  if (ids.isEmpty) return [];
  final order = <int>[];
  if (ids.length <= 20) {
    final size = 1 << ids.length;
    final sums = Int64List(size);
    final groups = Uint8List(size);
    final last = Uint8List(size);
    for (int mask = 1; mask < size; mask++) {
      final bit = mask & -mask;
      sums[mask] = sums[mask ^ bit] + net[ids[bit.bitLength - 1]];
      int best = -1;
      for (int rest = mask; rest > 0; rest &= rest - 1) {
        final b = rest & -rest;
        final score = groups[mask ^ b];
        if (score > best) {
          best = score;
          last[mask] = b.bitLength - 1;
        }
      }
      groups[mask] = best + (sums[mask] == 0 ? 1 : 0);
    }
    for (int mask = size - 1; mask > 0; mask ^= 1 << last[mask]) {
      order.add(ids[last[mask]]);
    }
  } else {
    // Per gruppi numerosi evita di allocare una tabella di 2^n elementi.
    // Unisci due saldi opposti, ricostruendo poi i gruppi per non creare intermediari.
    var bestCount = -1;
    final seen = <String>{};
    void visit(List<(int, List<int>)> open, List<int> done, int count) {
      if (open.isEmpty) {
        if (count > bestCount) {
          bestCount = count;
          order
            ..clear()
            ..addAll(done);
        }
        return;
      }
      final positive = open.where((x) => x.$1 > 0).length;
      if (count + min(positive, open.length - positive) <= bestCount) return;
      open.sort((a, b) => a.$1.compareTo(b.$1));
      if (!seen.add('$count:${open.map((e) => e.$1).join(",")}')) return;
      final a = open.first;
      for (int j = open.length - 1; j > 0 && open[j].$1 > 0; j--) {
        final b = open[j];
        if (j + 1 < open.length && open[j + 1].$1 == b.$1) continue;
        final rest = open.sublist(1)..removeAt(j - 1);
        final merged = [...a.$2, ...b.$2];
        if (a.$1 + b.$1 == 0) {
          visit(rest, [...done, ...merged], count + 1);
          break;
        }
        visit(rest..add((a.$1 + b.$1, merged)), done, count);
      }
    }

    visit(
      [
        for (final id in ids) (net[id], [id]),
      ],
      [],
      0,
    );
  }
  final result = <Payment>[];
  final due = net.toList();
  final payers = <int>[], receivers = <int>[];
  for (final i in order) {
    (net[i] < 0 ? payers : receivers).add(i);
    while (payers.isNotEmpty && receivers.isNotEmpty) {
      final from = payers.last, to = receivers.last;
      final amount = min(-due[from], due[to]);
      result.add((from: from, to: to, amount: amount));
      due[from] += amount;
      due[to] -= amount;
      if (due[from] == 0) payers.removeLast();
      if (due[to] == 0) receivers.removeLast();
    }
  }
  return result;
}
