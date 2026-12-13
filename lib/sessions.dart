import 'dart:convert';

import 'game.dart';

/// Tutti gli importi sono in decimi di euro. Vendite e premi sono entrate.
class Account {
  Account(this.name);
  final String name;
  int fees = 0, auctions = 0, purchases = 0, sales = 0, prizes = 0;
  int wins = 0;
  String get winLabel => switch (wins) {
    0 => 'Nessuna asta',
    1 => '1 asta vinta',
    _ => '$wins aste vinte',
  };
  int get expenses => fees + auctions + purchases;
  int get balance => prizes + sales - expenses;
}

class Summary {
  final List<Account> people;
  final int pot;
  List<int> get balances => [for (final p in people) p.balance];
  Summary._(this.people, this.pot);
  factory Summary(Iterable<Game> games, {bool inProgress = false}) {
    final accounts = <String, Account>{};
    int pot = 0;
    for (final game in games) {
      if (!inProgress && (game.phase != 3 || !game.complete)) {
        throw StateError('Partita incompleta');
      }
      pot += game.feeTotal;
      // Gli indici valgono solo nella singola partita.
      final seats = [
        for (final n in game.names)
          accounts.putIfAbsent(n.trim().toLowerCase(), () => Account(n)),
      ];
      final prizes = inProgress ? List.filled(seats.length, 0) : game.winnings;
      for (final (i, p) in seats.indexed) {
        p.fees += game.feeFor(i);
        p.prizes += prizes[i];
      }
      for (final m in game.moves) {
        if (m.seller == null) {
          pot += m.amount;
          seats[m.buyer].auctions += m.amount;
          seats[m.buyer].wins++;
        } else {
          seats[m.buyer].purchases += m.amount;
          seats[m.seller!].sales += m.amount;
        }
      }
    }
    return Summary._(accounts.values.toList(), pot);
  }
}

Game fresh(Game last, {bool keepNames = false}) => Game()
  ..fee = last.fee
  ..names = keepNames ? last.playingNames.toList() : []
  ..weights = last.weights.toList()
  ..percentage = last.percentage
  ..winners = List.filled(last.weights.length, null, growable: true)
  ..manual = List.filled(last.weights.length, 0, growable: true);

class Evening {
  Evening(this.current, {DateTime? started, this.label = ''})
    : started = started ?? DateTime.now();
  final DateTime started;
  String label;
  bool archived = false;
  final previous = <Game>[];
  Game current;
  int get number => previous.length + 1;
  bool get empty =>
      previous.isEmpty && current.phase == 0 && current.names.isEmpty;
  String get date {
    String two(int v) => v.toString().padLeft(2, '0');
    final d = started;
    return '${two(d.day)}/${two(d.month)}/${d.year} · ${two(d.hour)}:${two(d.minute)}';
  }

  String get title => label.isEmpty ? 'Serata del $date' : label;
  List<Game> get finished => [...previous, if (current.phase == 3) current];
  void next() {
    if (current.phase != 3 || !current.complete) {
      throw StateError('Assegna prima tutti i premi');
    }
    previous.add(current);
    current = fresh(current, keepNames: true);
  }

  void cancelDraft() {
    if (current.phase != 0 || previous.isEmpty) {
      throw StateError('Partita già iniziata');
    }
    current = previous.removeLast();
  }

  void removeRound(int numberToRemove) {
    if (number <= 1 || numberToRemove < 1 || numberToRemove > number) {
      throw RangeError('Numero partita non valido');
    }
    if (numberToRemove == number) {
      current = previous.removeLast();
    } else {
      previous.removeAt(numberToRemove - 1);
    }
  }

  Map<String, Object> toJson() => {
    'started': started.toIso8601String(),
    'archived': archived,
    'label': label,
    'current': current.toJson(),
    'previous': [for (final g in previous) g.toJson()],
  };
  factory Evening.fromJson(Map<String, dynamic> o) =>
      Evening(
          Game.fromJson(o['current']),
          started: DateTime.parse(o['started']),
          label: o['label'],
        )
        ..archived = (o['archived'] ?? false)
        ..previous.addAll([for (final g in o['previous']) Game.fromJson(g)]);
}

class Book {
  Book(this.active);
  Evening active;
  final saved = <Evening>[];
  List<Evening> get entries => [if (!active.empty) active, ...saved];

  void create() {
    if (!active.empty) pause();
    active = Evening(active.current);
  }

  void remove(Evening e) {
    if (e == active) {
      active = Evening(fresh(e.current));
    } else if (!saved.remove(e)) {
      throw StateError('Serata non trovata');
    }
  }

  void pause() {
    if (active.empty) return;
    saved.insert(0, active);
    active = Evening(fresh(active.current));
  }

  void resume(Evening other) {
    if (other == active) {
      other.archived = false;
      return;
    }
    if (!saved.remove(other)) throw StateError('Serata non trovata');
    if (!active.empty) saved.insert(0, active);
    other.archived = false;
    active = other;
  }

  String encode() =>
      jsonEncode({'version': 2, 'active': active, 'saved': saved});
  factory Book.decode(String s) {
    final d = jsonDecode(s);
    // Compatibilità con l'unica partita della 0.1.0.
    if (d['version'] == null) return Book(Evening(Game.fromJson(d)));
    if (d['version'] != 2) {
      throw const FormatException('Archivio incompatibile');
    }
    return Book(Evening.fromJson(d['active']))
      ..saved.addAll([for (final e in d['saved']) Evening.fromJson(e)]);
  }
}
