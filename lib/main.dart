import 'dart:async';

import 'sessions.dart';
import 'results.dart';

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
      home: TableScreen(book, save),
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

class _TableState extends State<TableScreen> {
  Book get book => widget.initial;
  Evening get evening => book.active;
  Game get game => evening.current;
  final name = TextEditingController();
  final focus = FocusNode();
  final scroll = ScrollController();
  Future<void> queue = Future.value();
  bool savingError = false;
  String? nameError;
  @override
  void dispose() {
    name.dispose();
    focus.dispose();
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
      name.clear();
      nameError = null;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  Future<void> saveAndExit() async {
    var draft = evening.label;
    final label = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text('Salva la serata', style: title(23)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Potrai riprenderla dalla cartella in alto, con tutti i movimenti.',
                ),
                gap,
                TextFormField(
                  initialValue: draft,
                  maxLength: 40,
                  onChanged: (s) => draft = s.trim(),
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Nome facoltativo',
                    hintText: evening.date,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annulla'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, draft),
              child: const Text('Salva ed esci'),
            ),
          ],
        );
      },
    );
    if (!mounted || label == null) return;
    switchGame(() {
      evening.label = label;
      book.pause();
    });
    await queue;
    if (mounted && !savingError && evening.empty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Serata salvata sul telefono.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> archive() async {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    FocusScope.of(context).unfocus();
    final pending = game.phase != 3 && evening.previous.isNotEmpty;
    final result = await sheet<int>(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Serate salvate', style: title(26)),
          gap,
          if (!evening.empty) ...[
            Text(evening.title, style: strong),
            Text(
              'Partita ${evening.number} · Salvataggio automatico',
              style: const TextStyle(color: muted),
            ),
            gap,
            ActionButton(
              'Salva ed esci',
              Icons.bookmark_outline,
              () => Navigator.pop(context, -1),
              outline: true,
            ),
            if (pending)
              TextButton(
                onPressed: () => Navigator.pop(context, -2),
                child: const Text('Rivedi le partite concluse'),
              ),
            gap,
            const Divider(),
            gap,
          ],
          if (book.saved.isEmpty)
            const Text(
              'Qui troverai le serate che decidi di mettere da parte.',
            ),
          if (book.saved.isNotEmpty) ...[
            Text('Riprendi una serata', style: title(21)),
            gap,
            if (!evening.empty)
              const Text(
                'Quella attuale verrà conservata.',
                style: TextStyle(color: muted),
              ),
            for (final (i, e) in book.saved.indexed) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(e.title, style: strong),
                subtitle: Text(
                  '${e.label.isEmpty ? '' : '${e.date}\n'}Partita ${e.number} · ${['Preparazione', 'Aste', 'Premi', 'Risultati'][e.current.phase]}\n${e.current.names.join(', ')}',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.pop(context, i),
              ),
              const Divider(),
            ],
          ],
        ],
      ),
    );
    if (!mounted || result == null) return;
    if (result == -1) {
      await saveAndExit();
      return;
    }
    if (result == -2) {
      await showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        useSafeArea: true,
        isScrollControlled: true,
        builder: (ctx) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(ctx).height * .77,
            child: Results(evening.previous),
          ),
        ),
      );
      return;
    }
    switchGame(() => book.resume(book.saved[result]));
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
        if (evening.empty && book.saved.isNotEmpty)
          TextButton.icon(
            onPressed: archive,
            icon: const Icon(Icons.folder_open),
            label: Text('Riprendi una serata (${book.saved.length})'),
          ),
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
    final people = Summary([game], inProgress: true).people;
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(19, 14, 16, 12),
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
        for (final (i, p) in people.indexed) ...[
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

  Widget results() => Results(
    evening.finished,
    scroll: scroll,
    select: (i) => setState(() => selection = i),
  );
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
                      phase == 3 && evening.number > 1
                          ? (selection == 0
                                ? 'Montepremi serata'
                                : 'Montepremi · Partita $selection')
                          : evening.number > 1
                          ? 'Montepremi · Partita ${evening.number}'
                          : phase == 0
                          ? 'Montepremi iniziale'
                          : 'Montepremi',
                      euro(
                        phase != 3
                            ? game.pot
                            : selection == 0
                            ? evening.finished.map((g) => g.pot).total
                            : evening.finished[selection - 1].pot,
                      ),
                      archive: archive,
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
                              key: ValueKey((evening, game, phase)),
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
