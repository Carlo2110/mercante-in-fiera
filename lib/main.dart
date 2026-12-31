import 'dart:async';

import 'sessions.dart';
import 'welcome.dart';
import 'results.dart';
import 'tablet.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game.dart';
import 'components.dart';

const slot = 'serate.v2';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = SharedPreferencesAsync();
  try {
    final data =
        await store.getString(slot) ?? await store.getString('partita.v1');
    final initial = data == null ? Book(Evening(Game())) : Book.decode(data);
    runApp(Mercante.fromBook(initial, save: (s) => store.setString(slot, s)));
  } catch (_) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: Text(
                'Impossibile leggere la partita. Riapri l’app per riprovare.',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class Mercante extends StatelessWidget {
  final Book book;
  final Future<void> Function(String) save;
  Mercante(Game game, {super.key, required this.save})
    : book = Book(Evening(game));
  const Mercante.fromBook(this.book, {super.key, required this.save});
  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(14));
    final style = FilledButton.styleFrom(
      backgroundColor: green,
      foregroundColor: paper,
      minimumSize: const Size(0, 52),
      shape: const RoundedRectangleBorder(borderRadius: radius),
      textStyle: strong.copyWith(fontFamily: 'Roboto'),
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Il mercante in fiera: gestionale',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: green,
          primary: green,
          surface: paper,
          onSurface: ink,
          error: red,
        ),
        scaffoldBackgroundColor: paper,
        dividerColor: line,
        dividerTheme: const DividerThemeData(color: line, space: 1),
        filledButtonTheme: FilledButtonThemeData(style: style),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 52),
            shape: const RoundedRectangleBorder(borderRadius: radius),
            textStyle: strong.copyWith(fontFamily: 'Roboto'),
            foregroundColor: green,
            side: const BorderSide(color: green, width: 1.4),
          ),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: radius),
          isDense: true,
          filled: true,
          fillColor: Color(0x66ffffff),
        ),
      ),
      home: GrainScope(child: TableScreen(book, save)),
    );
  }
}

class TableScreen extends StatefulWidget {
  final Book initial;
  final Future<void> Function(String) save;
  const TableScreen(this.initial, this.save, {super.key});
  @override
  State<TableScreen> createState() => _TableState();
}

enum _Page { cover, lobby, table }

class _TableState extends State<TableScreen> {
  _Page page = _Page.cover;
  void home() {
    switchGame(() {
      book.pause();
      page = _Page.lobby;
    });
  }

  void open([Evening? e]) {
    switchGame(() {
      if (e == null) {
        book.create();
      } else {
        book.resume(e);
      }
      page = _Page.table;
    });
  }

  Book get book => widget.initial;
  Evening get evening => book.active;
  Game get game => evening.current;
  final scroll = ScrollController();
  Future<void> queue = Future.value();
  bool savingError = false;
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void change(VoidCallback action) {
    setState(action);
    final data = book.encode();
    queue = queue.then((_) async {
      try {
        await widget.save(data);
        if (mounted && savingError) setState(() => savingError = false);
      } catch (_) {
        if (mounted) setState(() => savingError = true);
      }
    });
  }

  void go(int phase) {
    FocusScope.of(context).unfocus();
    change(() {
      game.phase = phase;
      selection = 0;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  int selection = 0;

  void switchGame(VoidCallback update) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    FocusScope.of(context).unfocus();
    change(() {
      update();
      selection = 0;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  Future<void> saveAndExit() async {
    final label = await eveningNameSheet(
      context,
      evening.label,
      evening.date,
      exit: true,
    );
    if (!mounted || label == null) return;
    switchGame(() {
      evening.label = label;
      book.pause();
      page = _Page.lobby;
    });
  }

  Future<void> addPlayers() => editorSheet<void>(
    context,
    PlayerSheet(
      game: game,
      add: (value) => change(() => game.names.add(value)),
    ),
  );

  Future<void> removePlayer() async {
    final i = await sheet<int>(
      context,
      Builder(
        builder: (ctx) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Rimuovi giocatore', style: title(25)),
            gap,
            for (final (id, name) in game.players)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Figure(id),
                title: Text(name, style: strong),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.pop(ctx, id),
              ),
          ],
        ),
      ),
    );
    if (!mounted || i == null) return;
    final name = game.names[i];
    final account = Summary([game], inProgress: true).people[i];
    final pot = game.pot;
    final choice = await sheet<Withdrawal>(
      context,
      Builder(
        builder: (ctx) {
          Widget option(Withdrawal mode, String label, IconData icon) {
            final refund = game.refundFor(i, mode);
            final net = account.balance + refund;
            final outcome = net < 0
                ? 'Deve pagare ${euro(-net)}'
                : net > 0
                ? 'Deve ricevere ${euro(net)}'
                : 'In pari';
            return ListTile(
              contentPadding: EdgeInsets.zero,
              minLeadingWidth: 22,
              horizontalTitleGap: 10,
              leading: Icon(icon, color: green),
              title: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(label, style: strong.copyWith(fontSize: 16)),
                  ),
                  if (mode != Withdrawal.keepAll) ...[
                    space,
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 110),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          euro(refund),
                          style: strong.copyWith(color: green),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              subtitle: Wrap(
                spacing: 10,
                children: [
                  Text('Montepremi ${euro(pot - refund)}'),
                  Text(
                    outcome,
                    style: TextStyle(
                      color: net < 0 ? red : green,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              onTap: () => Navigator.pop(ctx, mode),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Ritiro di $name', style: title(25)),
              gap,
              detail('Quota', account.fees),
              detail('Aste', account.auctions),
              if (account.purchases > 0) detail('Acquisti', account.purchases),
              if (account.sales > 0) detail('Vendite', account.sales),
              gap,
              const Text(
                'Gli scambi restano validi. Chi si ritira può ancora vincere. Gli importi da pagare o ricevere escludono i premi.',
                style: TextStyle(color: muted),
              ),
              gap,
              const Divider(),
              option(
                Withdrawal.refundAllBank,
                'Restituisci quota e aste',
                Icons.undo_rounded,
              ),
              const Divider(),
              option(
                Withdrawal.refundAuctions,
                'Restituisci solo le aste',
                Icons.gavel,
              ),
              const Divider(),
              option(
                Withdrawal.keepAll,
                'Lascia tutto nel montepremi',
                Icons.savings_outlined,
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Annulla'),
              ),
            ],
          );
        },
      ),
    );
    if (!mounted || choice == null) return;
    final refund = game.refundFor(i, choice);
    final question = refund == 0
        ? 'Confermi il ritiro di $name senza rimborso?'
        : 'Confermi il ritiro di $name con un rimborso di ${euro(refund)} dal montepremi?';
    if (await confirm(context, question, 'Rimuovi') && mounted) {
      change(() => game.withdraw(i, choice));
    }
  }

  Future<void> editFee() async {
    final value = await editorSheet<int>(
      context,
      AmountSheet('Quota di ingresso', initial: game.fee, allowZero: true),
    );
    if (value != null && mounted) change(() => game.fee = value);
  }

  Future<void> move({int? index, int? bidder}) async {
    final old = index == null ? null : game.moves[index];
    Move? item;
    if (bidder == null) {
      item = await editorSheet<Move>(
        context,
        AmountSheet(
          'Compravendita',
          names: game.names,
          excluded: game.retainedFees.keys,
          buyer: old?.buyer,
          seller: old?.seller,
          initial: old?.amount ?? 0,
        ),
      );
    } else {
      final v = await editorSheet<int>(
        context,
        AmountSheet('Asta di ${game.names[bidder]}', initial: old?.amount ?? 0),
      );
      if (v != null) item = Move(bidder, v);
    }
    if (item == null || !mounted) return;
    change(() {
      if (index == null) {
        game.moves.add(item!);
      } else {
        game.moves[index] = item!;
      }
    });
  }

  Future<void> history() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => SizedBox(
          height: MediaQuery.sizeOf(ctx).height * .65,
          child: Column(
            children: [
              Text('Storico movimenti', style: title(26)),
              gap,
              Text(
                game.retainedFees.isEmpty
                    ? 'Quota per giocatore · ${euro(game.fee)}'
                    : 'Quota attivi · ${euro(game.fee)}',
              ),
              gap,
              Expanded(
                child: game.moves.isEmpty && game.retainedFees.isEmpty
                    ? const Center(child: Text('Ancora nessun movimento.'))
                    : ListView.builder(
                        itemCount: game.moves.length + game.retainedFees.length,
                        itemBuilder: (_, k) {
                          if (k >= game.moves.length) {
                            final entry = game.retainedFees.entries.elementAt(
                              k - game.moves.length,
                            );
                            return ListTile(
                              leading: const Icon(Icons.person_remove_outlined),
                              title: Text('${entry.key} · Ritirato'),
                              subtitle: Text(
                                'Quota nel montepremi · ${euro(entry.value)}',
                              ),
                            );
                          }
                          final i = game.moves.length - k - 1,
                              m = game.moves[i];
                          return ListTile(
                            leading: Icon(
                              m.seller == null ? Icons.gavel : Icons.swap_horiz,
                            ),
                            title: Text(
                              m.seller == null
                                  ? 'Asta · ${game.names[m.buyer]}'
                                  : '${game.names[m.buyer]} compra da ${game.names[m.seller!]}',
                            ),
                            subtitle: Text(euro(m.amount)),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Modifica',
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () async {
                                    await move(
                                      index: i,
                                      bidder: m.seller == null ? m.buyer : null,
                                    );
                                    if (ctx.mounted) refresh(() {});
                                  },
                                ),
                                IconButton(
                                  tooltip: 'Elimina',
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: red,
                                  ),
                                  onPressed: () async {
                                    if (await confirm(
                                          ctx,
                                          'Eliminare il movimento di ${euro(m.amount)}?',
                                          'Elimina',
                                        ) &&
                                        ctx.mounted) {
                                      change(() => game.moves.removeAt(i));
                                      refresh(() {});
                                    }
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              SafeArea(
                maintainBottomViewPadding: true,
                top: false,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Chiudi'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget section(String text, Widget right) => Row(
    children: [
      Expanded(child: Text(text, style: title(27))),
      right,
    ],
  );
  Widget counter() => Text(
    '${game.activeCount} giocatori',
    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
  );
  Widget setup(TableFormat format) {
    final intro = <Widget>[
      section(
        evening.number == 1 ? 'Nuova partita' : 'Partita ${evening.number}',
        counter(),
      ),
      if (evening.number > 1) ...[
        gap,
        const Text(
          'Puoi cambiare i partecipanti. Usa lo stesso nome per sommare i saldi.',
          style: TextStyle(color: muted),
        ),
        TextButton(
          onPressed: () => switchGame(evening.cancelDraft),
          child: const Text('Torna ai risultati senza iniziare'),
        ),
      ],
      gap,
      Material(
        color: const Color(0xfff4e7cd),
        borderRadius: BorderRadius.circular(14),
        child: ListTile(
          onTap: editFee,
          title: const Text(
            'Quota di ingresso',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(euro(game.fee), style: strong),
              space,
              const Icon(Icons.edit_outlined, size: 19),
            ],
          ),
        ),
      ),
      const SizedBox(height: 18),
      ActionButton(
        'Aggiungi giocatori',
        Icons.person_add_alt_1,
        addPlayers,
        outline: true,
      ),
      gap,
    ];
    final empty = <Widget>[
      if (game.names.isEmpty) ...[
        const SizedBox(height: 14),
        const Center(child: Figure(2, size: 108)),
        gap,
        Text(
          'Chi gioca stasera?',
          textAlign: TextAlign.center,
          style: title(21),
        ),
        const SizedBox(height: 6),
        const Text(
          'Aggiungi almeno due giocatori.',
          textAlign: TextAlign.center,
          style: TextStyle(color: muted),
        ),
      ],
    ];
    Widget player(int i, String n) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Figure(i),
      title: Text(
        n,
        style: format == TableFormat.phone
            ? strong
            : strong.copyWith(fontSize: 19),
      ),
      trailing: IconButton(
        tooltip: 'Rimuovi $n',
        icon: const Icon(Icons.close),
        onPressed: () => change(() {
          game.names.removeAt(i);
          for (int j = 0; j < game.winners.length; j++) {
            final w = game.winners[j];
            if (w != null && w >= i) {
              game.winners[j] = w == i ? null : w - 1;
            }
          }
        }),
      ),
    );
    if (format != TableFormat.phone) {
      final wide = format == TableFormat.wide;
      final roster = TabletList(
        controller: scroll,
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!wide) ...intro,
            if (wide) ...[Text('Giocatori', style: title(27)), gap],
            ...empty,
          ],
        ),
        count: game.names.length,
        columns: wide ? 1 : format.columns(context),
        divided: true,
        item: (_, row) {
          final i = game.names.length - 1 - row;
          return player(i, game.names[i]);
        },
      );
      return wide
          ? TabletPanes(
              roster,
              ListView(
                primary: false,
                padding: const EdgeInsets.all(24),
                children: [
                  const Center(child: Figure(7, size: 96)),
                  gap,
                  ...intro,
                ],
              ),
            )
          : roster;
    }
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(19, 18, 19, 12),
      children: [
        ...intro,
        ...empty,
        for (final (i, n) in game.names.indexed.toList().reversed) ...[
          player(i, n),
          const Divider(),
        ],
      ],
    );
  }

  Widget auction(Summary bids, TableFormat format) {
    final people = bids.people;
    final count = people.map((p) => p.wins).total;
    const labels = Row(
      children: [
        Expanded(
          child: Text(
            'Giocatore',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        Text('Saldo', style: TextStyle(fontWeight: FontWeight.bold)),
        SizedBox(width: 55),
      ],
    );
    final columns = format == TableFormat.tablet ? format.columns(context) : 1;
    final header = <Widget>[
      section('Aste', counter()),
      Row(
        children: [
          Expanded(
            child: Text(
              count == 1 ? '1 asta effettuata' : '$count aste effettuate',
              style: const TextStyle(color: muted, fontSize: 14),
            ),
          ),
          TextButton(
            onPressed: editFee,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              backgroundColor: const Color(0xfff3e7d0),
              minimumSize: const Size(0, 34),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Quota ${euro(game.fee)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(width: 5),
                const Icon(Icons.edit_outlined, size: 16),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 3),
      if (columns == 1)
        labels
      else
        const Row(
          children: [
            Expanded(child: labels),
            SizedBox(width: 18),
            Expanded(child: labels),
          ],
        ),
      const SizedBox(height: 8),
      const Divider(),
    ];
    if (format != TableFormat.phone) {
      final seats = game.players.map((seat) => seat.$1).toList();
      final wide = format == TableFormat.wide;
      final recent = RecentMoves(
        game,
        history: history,
        edit: (i) {
          final item = game.moves[i];
          move(index: i, bidder: item.seller == null ? item.buyer : null);
        },
      );
      final players = TabletList(
        controller: scroll,
        columns: columns,
        header: Column(children: header),
        count: seats.length,
        divided: true,
        item: (_, row) {
          final i = seats[row];
          return BidRow(
            person: people[i],
            index: i,
            bid: () => move(bidder: i),
            tablet: true,
          );
        },
        nextSliver: wide || game.moves.isEmpty ? null : recent,
      );
      if (wide) return TabletPanes(players, recent);
      return players;
    }
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(19, 14, 16, 12),
      children: [
        ...header,
        for (final (i, p) in people.indexed)
          if (game.active(i)) ...[
            BidRow(
              person: p,
              index: i,
              bid: () => move(bidder: i),
            ),
            const Divider(),
          ],
      ],
    );
  }

  Future<void> editPrize(int i) async {
    final pct = game.percentage;
    final list = pct ? game.weights : game.manual;
    final v = await editorSheet<int>(
      context,
      AmountSheet(
        '${i + 1}° premio',
        initial: list[i],
        percent: pct,
        allowZero: true,
        remaining: (pct ? 10000 : game.pot) - list.total + list[i],
      ),
    );
    if (v != null && mounted) change(() => list[i] = v);
  }

  Future<void> winner(int i) async {
    final w = await sheet<int>(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Chi vince il ${i + 1}° premio?', style: title(23)),
          gap,
          for (final (id, n) in game.names.indexed)
            ListTile(
              leading: Figure(id),
              title: Text(n, style: strong),
              subtitle: game.active(id) ? null : const Text('Ritirato'),
              selected: game.winners[i] == id,
              onTap: () => Navigator.pop(context, id),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context, -1),
            child: const Text('Da assegnare'),
          ),
        ],
      ),
    );
    if (w != null && mounted) change(() => game.winners[i] = w < 0 ? null : w);
  }

  Widget prizes(TableFormat format, int pot, List<int> amounts) {
    final pct = game.percentage;
    final showAmounts = !pct || game.weights.total == 10000;
    final intro = <Widget>[
      section(
        'Premi',
        Row(
          children: [
            IconButton(
              tooltip: 'Togli premio',
              onPressed: game.winners.length == 1
                  ? null
                  : () async {
                      if ((game.winners.last != null ||
                              game.weights.last > 0 ||
                              game.manual.last > 0) &&
                          !await confirm(
                            context,
                            'Rimuovere l’ultimo premio?',
                            'Rimuovi',
                          )) {
                        return;
                      }
                      if (mounted) change(() => game.resize(-1));
                    },
              icon: const Icon(Icons.remove_circle_outline),
            ),
            Text('${game.winners.length}', style: strong),
            IconButton(
              tooltip: 'Aggiungi premio',
              onPressed: () => change(() => game.resize(1)),
              icon: const Icon(Icons.add_circle_outline),
            ),
          ],
        ),
      ),
      SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: false, label: Text('Importi')),
          ButtonSegment(value: true, label: Text('Percentuali')),
        ],
        selected: {pct},
        onSelectionChanged: (v) => change(() => game.setMode(v.first)),
      ),
      gap,
    ];
    Widget prize(int i, int? w) => Row(
      children: [
        SizedBox(width: 32, child: Text('${i + 1}°', style: title(19))),
        Expanded(
          flex: 5,
          child: TextButton(
            onPressed: () => editPrize(i),
            child: Column(
              children: [
                if (pct)
                  Text(
                    '${decimal(game.weights[i]).replaceFirst(',00', '')}%',
                    style: strong,
                  ),
                if (showAmounts)
                  Text(
                    euro(amounts[i]),
                    style: pct ? const TextStyle(color: muted) : strong,
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          flex: 6,
          child: TextButton(
            onPressed: () => winner(i),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    w == null ? 'Assegna' : game.names[w],
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(Icons.expand_more),
              ],
            ),
          ),
        ),
      ],
    );
    final trade = TextButton.icon(
      onPressed: () => move(),
      icon: const Icon(Icons.swap_horiz),
      label: const Text('Compravendita'),
    );
    if (format != TableFormat.phone) {
      final wide = format == TableFormat.wide;
      final recap = PrizeRecap(game, amounts, pot, ready: showAmounts);
      final list = TabletList(
        nextSliver: wide ? null : recap,
        controller: scroll,
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: intro,
        ),
        count: game.winners.length,
        item: (_, i) =>
            Column(children: [prize(i, game.winners[i]), const Divider()]),
        footer: trade,
      );
      return wide ? TabletPanes(list, recap) : list;
    }
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(17, 10, 17, 12),
      children: [
        ...intro,
        for (final (i, w) in game.winners.indexed) ...[
          prize(i, w),
          const Divider(),
        ],
        trade,
      ],
    );
  }

  Widget prizeStatus(int pot, List<int> amounts) {
    final pct = game.percentage;
    final left = pct ? 10000 - game.weights.total : pot - game.manual.total;
    final unit = pct ? '${decimal(left.abs())}%' : euro(left.abs());
    final missing = game.winners.where((i) => i == null).length;
    return Text(
      left != 0
          ? '${left > 0 ? 'Da distribuire' : 'In eccesso'} · $unit'
          : amounts.contains(0)
          ? 'Ogni premio deve valere almeno 0,10 €'
          : missing > 0
          ? 'Premi da assegnare · $missing'
          : 'Tutti i premi assegnati',
      textAlign: TextAlign.center,
      style: TextStyle(
        color: left < 0 ? red : ink,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget results(TableFormat format) => Results(
    evening.finished,
    format: format,
    scroll: scroll,
    select: (i) => setState(() => selection = i),
  );
  Widget bottom(int pot, TableFormat format, List<int>? amounts) {
    final phase = game.phase;
    final actions = <Widget>[
      if (phase == 0)
        ActionButton(
          'Inizia partita',
          Icons.arrow_forward,
          game.names.length < 2 ? null : () => go(1),
        ),
      if (phase == 1) ...[
        ActionButton(
          'Compravendita',
          Icons.swap_horiz_rounded,
          () => move(),
          outline: true,
        ),
        ActionButton(
          'Gestisci premi',
          Icons.arrow_forward_rounded,
          pot > 0 ? () => go(2) : null,
        ),
      ],
      if (phase == 2) ...[
        prizeStatus(pot, amounts!),
        ActionButton(
          'Calcola pagamenti',
          Icons.calculate_outlined,
          game.complete ? () => go(3) : null,
        ),
      ],
      if (phase == 3) ...[
        ActionButton(
          'Continua con la partita ${evening.number + 1}',
          Icons.arrow_forward,
          () => switchGame(evening.next),
        ),
        TextButton.icon(
          icon: const Icon(Icons.bookmark_outline),
          label: const Text('Salva ed esci'),
          onPressed: saveAndExit,
        ),
      ],
    ];
    return SafeArea(
      maintainBottomViewPadding: true,
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (savingError)
              TextButton(
                onPressed: () => change(() {}),
                child: const Text(
                  'Salvataggio fallito · Riprova',
                  style: TextStyle(color: red),
                ),
              ),
            if (format == TableFormat.phone) ...[
              actions.first,
              if (actions.length == 2) ...[if (phase != 3) gap, actions.last],
            ] else if (actions.length == 1)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: actions.single,
              )
            else
              Row(
                children: [
                  Expanded(child: actions.first),
                  const SizedBox(width: 20),
                  Expanded(child: actions.last),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (page == _Page.cover) {
      return Cover(enter: () => setState(() => page = _Page.lobby));
    }
    if (page == _Page.lobby) {
      return Lobby(
        book,
        create: open,
        resume: open,
        update: change,
        savingError: savingError,
      );
    }
    final phase = game.phase;
    final amounts = phase == 2 ? game.prizes : null;
    final bids = phase == 1 ? Summary([game], inProgress: true) : null;
    final pot = phase != 3
        ? (bids?.pot ?? game.pot)
        : selection == 0
        ? evening.finished.map((g) => g.pot).total
        : evening.finished[selection - 1].pot;
    final setupLocked =
        game.moves.isNotEmpty ||
        game.retainedFees.isNotEmpty ||
        game.winners.any((w) => w != null);
    void back() {
      if (phase == 1) {
        sheet<void>(
          context,
          Builder(
            builder: (ctx) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: const Text('Modifica quota di ingresso'),
                  onTap: () {
                    Navigator.pop(ctx);
                    editFee();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.person_add_alt_1),
                  title: const Text('Aggiungi giocatore'),
                  onTap: () {
                    Navigator.pop(ctx);
                    addPlayers();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.person_remove_outlined),
                  title: const Text('Rimuovi giocatore'),
                  subtitle: game.activeCount > 2
                      ? null
                      : const Text('Servono almeno due giocatori.'),
                  enabled: game.activeCount > 2,
                  onTap: game.activeCount <= 2
                      ? null
                      : () {
                          Navigator.pop(ctx);
                          removePlayer();
                        },
                ),
                ListTile(
                  leading: const Icon(Icons.history),
                  title: const Text('Storico movimenti'),
                  onTap: () {
                    Navigator.pop(ctx);
                    history();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.refresh),
                  title: const Text('Salva ed esci'),
                  onTap: () {
                    Navigator.pop(ctx);
                    saveAndExit();
                  },
                ),
              ],
            ),
          ),
        );
      } else {
        go(phase - 1);
      }
    }

    final format = TableFormat.of(context);
    final banner = BannerTop(
      phase == 3 && evening.number > 1
          ? (selection == 0
                ? 'Montepremi serata'
                : 'Montepremi · Partita $selection')
          : evening.number > 1
          ? 'Montepremi · Partita ${evening.number}'
          : phase == 0
          ? 'Montepremi iniziale'
          : 'Montepremi',
      euro(pot),
      breakdown: phase == 1
          ? 'Quote ${euro(game.feeTotal)}  ·  Aste ${euro(pot - game.feeTotal)}'
          : null,
      home: home,
      back: phase == 0 ? null : back,
      history: phase == 1 || phase == 2 ? history : null,
      menu: phase == 1,
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (phase == 0 || (phase == 1 && setupLocked)) {
          home();
        } else {
          go(phase - 1);
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: green,
        body: GrainBackdrop(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: format.maxWidth),
              child: Column(
                children: [
                  if (format == TableFormat.phone)
                    banner
                  else
                    TabletBanner(banner),
                  Expanded(
                    child: Material(
                      color: paper,
                      clipBehavior: Clip.antiAlias,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(26),
                      ),
                      child: Column(
                        children: [
                          Expanded(
                            child: KeyedSubtree(
                              key: ValueKey((evening, game, phase)),
                              child: switch (phase) {
                                0 => setup(format),
                                1 => auction(bids!, format),
                                2 => prizes(format, pot, amounts!),
                                _ => results(format),
                              },
                            ),
                          ),
                          bottom(pot, format, amounts),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
