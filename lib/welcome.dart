import 'package:material_ui/material_ui.dart';

import 'components.dart';
import 'sessions.dart';
import 'game.dart';
import 'results.dart';
import 'tablet.dart';

/// Copertina e home non creano partite fino a un'azione esplicita.
class Cover extends StatelessWidget {
  final VoidCallback enter;
  const Cover({super.key, required this.enter});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: green,
      body: Semantics(
        button: true,
        label: 'Premi per iniziare',
        excludeSemantics: true,
        onTap: enter,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enter,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -.18),
                radius: .85,
                colors: [Color(0xff20563c), green, Color(0xff082b1c)],
              ),
            ),
            child: GrainBackdrop(
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: CustomPaint(
                    painter: const _Frame(),
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final compact = box.maxHeight < 480;
                        final format = TableFormat.of(context);
                        final tablet = format != TableFormat.phone;
                        final art = Image.asset(
                          'assets/copertina.png',
                          fit: BoxFit.contain,
                          width: tablet ? 540 : 390,
                          cacheWidth: 1000,
                        );
                        final heading = FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Il mercante\nin fiera',
                            textAlign: TextAlign.center,
                            style: title(
                              tablet ? 68 : 48,
                              paper,
                            ).copyWith(height: 1.04, letterSpacing: -1.1),
                          ),
                        );
                        final start = ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 295),
                          child: FilledButton(
                            onPressed: enter,
                            style: FilledButton.styleFrom(
                              backgroundColor: gold,
                              foregroundColor: ink,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(child: Text('Premi per iniziare')),
                                space,
                                Icon(Icons.arrow_forward_rounded, size: 21),
                              ],
                            ),
                          ),
                        );
                        if (format == TableFormat.wide &&
                            box.maxWidth > box.maxHeight) {
                          return Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1150),
                              child: Padding(
                                padding: const EdgeInsets.all(48),
                                child: Row(
                                  children: [
                                    Expanded(child: art),
                                    Expanded(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Flexible(child: heading),
                                          const SizedBox(height: 22),
                                          const _Ornament('GESTIONALE'),
                                          const SizedBox(height: 46),
                                          start,
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(21),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Spacer(flex: 2),
                                Flexible(flex: 13, child: art),
                                const Spacer(),
                                Flexible(flex: 8, child: heading),
                                if (!compact) ...[
                                  const SizedBox(height: 18),
                                  const _Ornament('GESTIONALE'),
                                ],
                                const Spacer(flex: 3),
                                start,
                                const Spacer(flex: 2),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Frame extends CustomPainter {
  const _Frame();
  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = gold.withValues(alpha: .77)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final frame = (Offset.zero & size);
    canvas.drawRRect(
      RRect.fromRectAndRadius(frame, const Radius.circular(23)),
      pen,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(frame.deflate(5), const Radius.circular(18)),
      pen..strokeWidth = .5,
    );
    for (final x in [20.0, size.width - 20]) {
      for (final y in [20.0, size.height - 20]) {
        canvas.drawPath(
          Path()
            ..moveTo(x, y - 8)
            ..lineTo(x + 2, y - 2)
            ..lineTo(x + 7, y)
            ..lineTo(x + 2, y + 2)
            ..lineTo(x, y + 8)
            ..lineTo(x - 2, y + 2)
            ..lineTo(x - 7, y)
            ..lineTo(x - 2, y - 2)
            ..close(),
          pen..style = PaintingStyle.fill,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Frame oldDelegate) => false;
}

class _Ornament extends StatelessWidget {
  final String label;
  const _Ornament(this.label);
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      const SizedBox(width: 32, child: Divider(color: gold)),
      space,
      Flexible(
        child: Text(
          label,
          style: const TextStyle(
            color: gold,
            fontWeight: FontWeight.w700,
            fontSize: 12,
            letterSpacing: 2.6,
          ),
        ),
      ),
      space,
      const SizedBox(width: 32, child: Divider(color: gold)),
    ],
  );
}

class Lobby extends StatefulWidget {
  final Book book;
  final VoidCallback create;
  final ValueChanged<Evening> resume;
  final ValueChanged<VoidCallback> update;
  final bool savingError;
  const Lobby(
    this.book, {
    required this.create,
    required this.resume,
    required this.update,
    required this.savingError,
    super.key,
  });
  @override
  State<Lobby> createState() => _LobbyState();
}

enum _Action { rename, archive, restore, removeRound, removeAll, review }

class _LobbyState extends State<Lobby> {
  bool archived = false;
  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  Future<void> rename(Evening e) async {
    final label = await eveningNameSheet(context, e.label, e.date);
    if (label != null && mounted) widget.update(() => e.label = label);
  }

  Future<void> remove(Evening e, {int? round}) async {
    final all = round == null;
    final many = e.number > 1;
    final label = all
        ? (many ? 'Elimina serata' : 'Elimina partita')
        : 'Elimina partita $round';
    final question = all
        ? (many
              ? 'Eliminare tutte le ${e.number} partite?'
              : 'Eliminare la partita?')
        : 'Eliminare la partita $round?';
    final message = all
        ? 'Tutti i movimenti e i risultati andranno persi.'
        : 'Le altre partite resteranno salvate e i saldi verranno ricalcolati.';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(question, style: title(22)),
        content: SingleChildScrollView(
          child: Text(
            '${e.title}\n${e.current.playingNames.join(', ')}\n\n$message Non puoi annullare questa operazione.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(label),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      widget.update(() {
        if (round == null) {
          widget.book.remove(e);
        } else {
          e.removeRound(round);
        }
      });
    }
  }

  Future<void> manage(Evening e) async {
    final many = e.number > 1;
    final action = await sheet<_Action>(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(e.title, style: title(23)),
          const SizedBox(height: 5),
          Text(
            '${e.number} ${many ? 'partite' : 'partita'} · ${e.current.playingNames.join(', ')}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: muted),
          ),
          gap,
          if (e.finished.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title: const Text('Risultati delle partite concluse'),
              onTap: () => Navigator.pop(context, _Action.review),
            ),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Rinomina'),
            onTap: () => Navigator.pop(context, _Action.rename),
          ),
          ListTile(
            leading: Icon(
              e.archived ? Icons.unarchive_outlined : Icons.archive_outlined,
            ),
            title: Text(e.archived ? 'Ripristina' : 'Chiudi e archivia'),
            subtitle: Text(
              e.archived
                  ? 'Rimetti la serata tra quelle in corso.'
                  : 'Puoi riaprirla in qualsiasi momento.',
            ),
            onTap: () => Navigator.pop(
              context,
              e.archived ? _Action.restore : _Action.archive,
            ),
          ),
          const Divider(),
          if (many)
            ListTile(
              textColor: red,
              iconColor: red,
              leading: const Icon(Icons.remove_circle_outline),
              title: const Text('Elimina una sola partita'),
              onTap: () => Navigator.pop(context, _Action.removeRound),
            ),
          ListTile(
            textColor: red,
            iconColor: red,
            leading: const Icon(Icons.delete_outline),
            title: Text(many ? 'Elimina tutta la serata' : 'Elimina partita'),
            onTap: () => Navigator.pop(context, _Action.removeAll),
          ),
        ],
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _Action.rename:
        await rename(e);
      case _Action.archive:
      case _Action.restore:
        widget.update(() => e.archived = action == _Action.archive);
      case _Action.removeAll:
        await remove(e);
      case _Action.removeRound:
        final rounds = [...e.previous, e.current];
        final n = await sheet<int>(
          context,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Quale partita vuoi eliminare?', style: title(22)),
              gap,
              for (final (i, g) in rounds.indexed)
                ListTile(
                  title: Text('Partita ${i + 1} · ${euro(g.pot)}'),
                  subtitle: Text(
                    '${phaseLabel(g)} · ${g.playingNames.join(', ')}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pop(context, i + 1),
                ),
            ],
          ),
        );
        if (n != null && mounted) await remove(e, round: n);
      case _Action.review:
        final tablet = TableFormat.of(context) != TableFormat.phone;
        await showModalBottomSheet<void>(
          context: context,
          constraints: tablet
              ? BoxConstraints(maxWidth: TableFormat.wide.maxWidth)
              : null,
          showDragHandle: true,
          useSafeArea: true,
          isScrollControlled: true,
          builder: (ctx) => SafeArea(
            child: SizedBox(
              height: MediaQuery.sizeOf(ctx).height * .77,
              child: Results(
                e.finished,
                format: tablet ? TableFormat.of(ctx) : TableFormat.phone,
              ),
            ),
          ),
        );
    }
  }

  String phaseLabel(Game game) =>
      const ['Preparazione', 'Aste', 'Premi', 'Risultati'][game.phase];
  Widget entry(Evening e) {
    final g = e.current;
    final heading = e.label.isEmpty
        ? 'Serata del ${e.date.split(' · ').first}'
        : e.label;
    return Material(
      color: const Color(0xfffffaf0),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: line),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 2, 0),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        heading,
                        style: title(19),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        e.label.isEmpty
                            ? 'Ore ${e.date.split(' · ').last}'
                            : e.date,
                        style: const TextStyle(color: muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => manage(e),
                  tooltip: 'Gestisci serata',
                  icon: const Icon(Icons.more_vert_rounded),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 11, 14, 9),
            child: Row(
              children: [
                const Figure(15, size: 36),
                space,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Partita ${e.number} · ${phaseLabel(g)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        g.names.isEmpty
                            ? 'Nessun giocatore'
                            : g.playingNames.join(', '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.only(left: 14, right: 6),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Montepremi',
                        style: TextStyle(color: muted, fontSize: 11),
                      ),
                      Text(euro(g.pot), style: strong),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: () => widget.resume(e),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 19),
                  iconAlignment: IconAlignment.end,
                  label: Text(
                    e.archived ? 'Riapri' : 'Continua',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.book.entries;
    final list = all.where((e) => e.archived == archived).toList();
    final closed = all.where((e) => e.archived).length;
    final format = TableFormat.of(context);
    final small = MediaQuery.sizeOf(context).height < 550;
    final tabs = SegmentedButton<bool>(
      showSelectedIcon: false,
      segments: [
        ButtonSegment(
          value: false,
          label: Text('In corso (${all.length - closed})'),
        ),
        ButtonSegment(value: true, label: Text('Archiviate ($closed)')),
      ],
      selected: {archived},
      onSelectionChanged: (v) => setState(() => archived = v.single),
    );
    final header = <Widget>[
      Text('Le tue serate', style: title(28)),
      gap,
      tabs,
      const SizedBox(height: 16),
      if (list.isEmpty) ...[
        SizedBox(height: small ? 5 : 34),
        Center(child: Figure(archived ? 10 : 7, size: 108)),
        gap,
        Text(
          archived ? 'Nessuna serata archiviata' : 'Il tavolo è pronto',
          style: title(22),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 7),
        Text(
          archived
              ? 'Le serate che chiudi resteranno qui.'
              : 'Inizia una nuova partita. Potrai riprenderla qui quando vuoi.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: muted, fontSize: 15),
        ),
      ],
    ];
    final create = ActionButton(
      'Nuova partita',
      Icons.add_rounded,
      widget.create,
    );
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: green,
      body: GrainBackdrop(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: format.maxWidth),
            child: Column(
              children: [
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: small ? 6 : 20,
                      horizontal: 20,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset(
                            'assets/copertina.png',
                            width: small ? 54 : 91,
                            cacheWidth: 400,
                          ),
                          space,
                          Text(
                            small
                                ? 'Il mercante in fiera'
                                : 'Il mercante\nin fiera',
                            style: title(
                              small ? 23 : 30,
                              paper,
                            ).copyWith(height: 1.03),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Material(
                    clipBehavior: Clip.antiAlias,
                    color: paper,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(27),
                    ),
                    child: SafeArea(
                      maintainBottomViewPadding: true,
                      top: false,
                      child: Column(
                        children: [
                          if (widget.savingError)
                            TextButton(
                              onPressed: () => widget.update(() {}),
                              child: const Text(
                                'Salvataggio fallito · Riprova',
                                style: TextStyle(color: red),
                              ),
                            ),
                          Expanded(
                            child: format == TableFormat.phone
                                ? ListView(
                                    controller: scroll,
                                    padding: const EdgeInsets.fromLTRB(
                                      18,
                                      20,
                                      18,
                                      14,
                                    ),
                                    children: [
                                      ...header,
                                      for (final e in list) ...[
                                        Builder(builder: (_) => entry(e)),
                                        gap,
                                      ],
                                    ],
                                  )
                                : TabletList(
                                    controller: scroll,
                                    header: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: header,
                                    ),
                                    columns: format
                                        .columns(context, max: 3)
                                        .clamp(
                                          1,
                                          list.isEmpty ? 1 : list.length,
                                        ),
                                    count: list.length,
                                    item: (_, i) => Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 16,
                                      ),
                                      child: entry(list[i]),
                                    ),
                                  ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
                            child: format == TableFormat.phone
                                ? create
                                : ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 480,
                                    ),
                                    child: create,
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
