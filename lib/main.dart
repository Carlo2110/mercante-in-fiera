import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game.dart';
import 'components.dart';

const slot = 'partita.v1';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = SharedPreferencesAsync();
  try {
    final data = await store.getString(slot);
    final initial = data == null ? Game() : Game.decode(data);
    runApp(Mercante(initial, save: (s) => store.setString(slot, s)));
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
  final Game game;
  final Future<void> Function(String) save;
  const Mercante(this.game, {super.key, required this.save});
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
      home: TableScreen(game, save),
    );
  }
}

class TableScreen extends StatefulWidget {
  final Game initial;
  final Future<void> Function(String) save;
  const TableScreen(this.initial, this.save, {super.key});
  @override
  State<TableScreen> createState() => _TableState();
}

class _TableState extends State<TableScreen> {
  late Game game = widget.initial;
  final name = TextEditingController();
  final focus = FocusNode();
  final scroll = ScrollController();
  Future<void> queue = Future.value();
  List<Payment>? payments;
  bool savingError = false;
  int revision = 0;
  String? nameError;
  @override
  void initState() {
    super.initState();
    if (game.phase == 3) calculate();
  }

  @override
  void dispose() {
    name.dispose();
    focus.dispose();
    scroll.dispose();
    super.dispose();
  }

  void change(VoidCallback action) {
    setState(action);
    revision++;
    final data = game.encode();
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
      payments = null;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
    if (phase == 3) calculate();
  }

  Future<void> calculate() async {
    final generation = revision;
    final net = game.balances;
    final plan = net.length <= 12 ? settle(net) : await compute(settle, net);
    if (mounted && revision == generation) setState(() => payments = plan);
  }

  Future<void> reset() async {
    if (!await confirm(
          context,
          'Chiudere la partita e cancellare i movimenti?',
          'Nuova partita',
        ) ||
        !mounted) {
      return;
    }
    change(() {
      game = Game()
        ..fee = game.fee
        ..weights = game.weights.toList()
        ..percentage = game.percentage
        ..winners = List.filled(game.weights.length, null, growable: true)
        ..manual = List.filled(game.weights.length, 0, growable: true);
      name.clear();
      nameError = null;
      payments = null;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  String? validateName(String n, [int? index]) {
    if (n.isEmpty) return 'Scrivi un nome.';
    if (game.names.indexed.any(
      (e) => e.$1 != index && e.$2.toLowerCase() == n.toLowerCase(),
    )) {
      return 'Nome già presente.';
    }
    return null;
  }

  void add() {
    final n = name.text.trim();
    nameError = validateName(n);
    if (nameError != null) {
      setState(() {});
      return;
    }
    change(() {
      game.names.add(n);
      name.clear();
    });
    focus.unfocus();
  }

  Future<void> editFee() async {
    final value = await sheet<int>(
      context,
      AmountSheet('Quota di ingresso', initial: game.fee, allowZero: true),
    );
    if (value != null && mounted) change(() => game.fee = value);
  }

  Future<void> move({int? index, int? bidder}) async {
    final old = index == null ? null : game.moves[index];
    Move? item;
    if (bidder == null) {
      item = await sheet<Move>(
        context,
        AmountSheet(
          'Compravendita',
          names: game.names,
          buyer: old?.buyer,
          seller: old?.seller,
          initial: old?.amount ?? 0,
        ),
      );
    } else {
      final v = await sheet<int>(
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
              Text('Quota per giocatore · ${euro(game.fee)}'),
              gap,
              Expanded(
                child: game.moves.isEmpty
                    ? const Center(child: Text('Ancora nessun movimento.'))
                    : ListView.builder(
                        itemCount: game.moves.length,
                        itemBuilder: (_, k) {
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
    '${game.names.length} giocatori',
    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
  );
  Widget setup() {
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(19, 18, 19, 12),
      children: [
        section('Nuova partita', counter()),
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
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: name,
                focusNode: focus,
                textCapitalization: TextCapitalization.words,
                maxLength: 26,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => add(),
                onChanged: (_) {
                  if (nameError != null) setState(() => nameError = null);
                },
                decoration: InputDecoration(
                  labelText: 'Nome giocatore',
                  counterText: '',
                  errorText: nameError,
                ),
              ),
            ),
            space,
            IconButton.filled(
              iconSize: 28,
              padding: const EdgeInsets.all(11),
              tooltip: 'Aggiungi giocatore',
              onPressed: add,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        gap,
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
        for (final (i, n) in game.names.indexed.toList().reversed) ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Figure(i),
            title: Text(n, style: strong),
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
          ),
          const Divider(),
        ],
      ],
    );
  }

  Widget auction() {
    final spent = List.filled(game.names.length, game.fee), costs = game.costs;
    for (final m in game.moves) {
      if (m.seller == null) spent[m.buyer] += m.amount;
    }
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(20, 14, 16, 12),
      children: [
        section('Aste', counter()),
        gap,
        const Row(
          children: [
            Expanded(
              child: Text(
                'Giocatore',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            Text('Quota e aste', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(width: 55),
          ],
        ),
        const SizedBox(height: 8),
        const Divider(),
        for (final (i, n) in game.names.indexed) ...[
          InkWell(
            onTap: () => move(bidder: i),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Figure(i, size: 47),
                  space,
                  Expanded(
                    child: Text(
                      n,
                      style: strong,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(euro(spent[i]), style: strong),
                      if (spent[i] != costs[i])
                        Text(
                          'Scambi ${spent[i] > costs[i] ? '+' : ''}${euro(spent[i] - costs[i])}',
                          style: const TextStyle(fontSize: 12, color: muted),
                        ),
                    ],
                  ),
                  const SizedBox(width: 5),
                  IconButton.filled(
                    tooltip: 'Asta di $n',
                    onPressed: () => move(bidder: i),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            ),
          ),
          const Divider(),
        ],
      ],
    );
  }

  Future<void> editPrize(int i) async {
    final pct = game.percentage;
    final list = pct ? game.weights : game.manual;
    final v = await sheet<int>(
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

  Widget prizes() {
    final pct = game.percentage, amounts = game.prizes;
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(17, 10, 17, 12),
      children: [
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
        for (final (i, w) in game.winners.indexed) ...[
          Row(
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
                      if (!pct || game.weights.total == 10000)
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
          ),
          const Divider(),
        ],
        TextButton.icon(
          onPressed: () => move(),
          icon: const Icon(Icons.swap_horiz),
          label: const Text('Compravendita'),
        ),
      ],
    );
  }

  Widget prizeStatus() {
    final pct = game.percentage;
    final left = pct
        ? 10000 - game.weights.total
        : game.pot - game.manual.total;
    final unit = pct ? '${decimal(left.abs())}%' : euro(left.abs());
    final missing = game.winners.where((i) => i == null).length;
    return Text(
      left != 0
          ? '${left > 0 ? 'Da distribuire' : 'In eccesso'} · $unit'
          : game.prizes.contains(0)
          ? 'Ogni premio deve valere almeno 0,1 €'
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

  Widget results() {
    final balances = game.balances, spent = game.costs, won = game.winnings;
    final list = payments;
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      children: [
        section(
          'Pagamenti',
          Text(
            list == null ? '…' : '${list.length} in totale',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        gap,
        if (list == null) const LinearProgressIndicator(),
        if (list != null && list.isEmpty) const Text('Siete tutti in pari.'),
        if (list != null)
          for (final p in list) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: Row(
                children: [
                  Expanded(child: Text(game.names[p.from], style: strong)),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6),
                    child: Icon(Icons.arrow_forward_rounded, size: 20),
                  ),
                  Expanded(child: Text(game.names[p.to], style: strong)),
                  space,
                  Text(euro(p.amount), style: strong),
                ],
              ),
            ),
            const Divider(),
          ],
        const SizedBox(height: 23),
        Text('Bilancio', style: title(25)),
        gap,
        for (final (i, n) in game.names.indexed) ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Figure(i, size: 38),
            title: Text(n, style: strong),
            subtitle: Text(
              'Spesa netta ${euro(spent[i])} · Premi ${euro(won[i])}',
            ),
            trailing: Text(
              '${balances[i] > 0 ? '+' : ''}${euro(balances[i])}',
              style: strong.copyWith(color: balances[i] < 0 ? red : green),
            ),
          ),
          const Divider(),
        ],
      ],
    );
  }

  Widget bottom() {
    final phase = game.phase;
    return SafeArea(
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
              gap,
              ActionButton(
                'Gestisci premi',
                Icons.arrow_forward_rounded,
                game.pot > 0 ? () => go(2) : null,
              ),
            ],
            if (phase == 2) ...[
              prizeStatus(),
              gap,
              ActionButton(
                'Calcola pagamenti',
                Icons.calculate_outlined,
                game.complete ? () => go(3) : null,
              ),
            ],
            if (phase == 3) ActionButton('Nuova partita', Icons.refresh, reset),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final phase = game.phase;
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    final setupLocked = game.moves.isNotEmpty;
    void back() {
      if (phase == 1 && setupLocked) {
        showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          builder: (ctx) => SafeArea(
            child: Column(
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
                  leading: const Icon(Icons.history),
                  title: const Text('Storico movimenti'),
                  onTap: () {
                    Navigator.pop(ctx);
                    history();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.refresh),
                  title: const Text('Nuova partita'),
                  onTap: () {
                    Navigator.pop(ctx);
                    reset();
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

    return PopScope(
      canPop: phase == 0 || phase == 1 && setupLocked,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && phase > 0) back();
      },
      child: Scaffold(
        backgroundColor: green,
        body: CustomPaint(
          painter: const Grain(),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                children: [
                  if (!typing)
                    BannerTop(
                      phase == 0 ? 'Montepremi iniziale' : 'Montepremi',
                      euro(game.pot),
                      back: phase == 0 ? null : back,
                      history: phase == 1 || phase == 2 ? history : null,
                      menu: phase == 1 && setupLocked,
                    )
                  else
                    SizedBox(height: MediaQuery.paddingOf(context).top),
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
                              key: ValueKey(phase),
                              child: switch (phase) {
                                0 => setup(),
                                1 => auction(),
                                2 => prizes(),
                                _ => results(),
                              },
                            ),
                          ),
                          if (!typing ||
                              (phase == 0 &&
                                  MediaQuery.sizeOf(context).height -
                                          MediaQuery.viewInsetsOf(context)
                                              .bottom >
                                      300))
                            bottom(),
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
