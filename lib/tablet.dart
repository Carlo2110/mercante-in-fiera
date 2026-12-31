import 'package:material_ui/material_ui.dart';

import 'components.dart';
import 'game.dart';

// Il lato corto esclude i telefoni anche quando ruotano. Per le due
// colonne conta lo spazio disponibile nella finestra, anche in multi-view.
enum TableFormat {
  phone,
  tablet,
  wide;

  static TableFormat of(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    if (!isTabletSize(size)) return phone;
    return size.width >= 960 && size.width > size.height ? wide : tablet;
  }

  double get maxWidth => switch (this) {
    phone => 620,
    tablet => 920,
    wide => 1360,
  };

  int columns(BuildContext context, {int max = 2}) {
    final width = MediaQuery.sizeOf(context).width.clamp(0, maxWidth);
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    if (scale > 1.25 || width < 760) return 1;
    return max == 3 && width >= 1200 ? 3 : 2;
  }
}

class TabletBanner extends StatelessWidget {
  final BannerTop banner;
  const TabletBanner(this.banner, {super.key});

  @override
  Widget build(BuildContext context) {
    final wide = TableFormat.of(context) == TableFormat.wide;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Row(
                children: [
                  if (banner.back != null)
                    IconButton(
                      tooltip: banner.menu ? 'Partita' : 'Indietro',
                      onPressed: banner.back,
                      icon: Icon(
                        banner.menu
                            ? Icons.menu_rounded
                            : Icons.arrow_back_rounded,
                        color: paper,
                        size: 28,
                      ),
                    ),
                  Expanded(
                    child: FittedBox(
                      alignment: Alignment.centerLeft,
                      fit: BoxFit.scaleDown,
                      child: Row(
                        children: [
                          Figure(15, size: wide ? 76 : 58),
                          space,
                          Text(
                            'Il mercante\nin fiera',
                            textAlign: TextAlign.center,
                            style: title(
                              wide ? 33 : 26,
                              paper,
                            ).copyWith(height: 1.04),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 4,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(width: 30, child: Divider(color: gold)),
                        space,
                        Text(
                          banner.caption.toUpperCase(),
                          style: const TextStyle(
                            color: gold,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            letterSpacing: 2,
                          ),
                        ),
                        space,
                        const SizedBox(width: 30, child: Divider(color: gold)),
                      ],
                    ),
                    Text(banner.amount, style: title(46, paper)),
                    if (banner.breakdown != null)
                      Text(
                        banner.breakdown!,
                        style: const TextStyle(color: paper, fontSize: 16),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (banner.history != null)
                    IconButton(
                      tooltip: 'Storico',
                      onPressed: banner.history,
                      icon: const Icon(
                        Icons.history_rounded,
                        color: paper,
                        size: 29,
                      ),
                    ),
                  IconButton(
                    tooltip: 'Torna alla home',
                    onPressed: banner.home,
                    icon: const Icon(
                      Icons.home_outlined,
                      color: paper,
                      size: 29,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TabletPanes extends StatelessWidget {
  final Widget main, side;
  const TabletPanes(this.main, this.side, {super.key});

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(flex: 7, child: main),
      const VerticalDivider(width: 1, color: line),
      Expanded(
        flex: 5,
        child: Material(color: const Color(0xfff8ecd5), child: side),
      ),
    ],
  );
}

// Righe di altezza naturale per non tagliare nomi lunghi o testo ingrandito.
// I contenuti fuori dalla zona di scorrimento vengono creati su richiesta.
class TabletList extends StatelessWidget {
  final ScrollController? controller;
  final int count, columns;
  final IndexedWidgetBuilder item;
  final Widget? header, footer;
  final Widget? nextSliver;
  final bool asSliver, divided;
  const TabletList({
    super.key,
    this.controller,
    required this.count,
    required this.item,
    this.columns = 1,
    this.header,
    this.footer,
    this.asSliver = false,
    this.nextSliver,
    this.divided = false,
  });

  @override
  Widget build(BuildContext context) {
    final rows = (count + columns - 1) ~/ columns;
    final list = SliverList.builder(
      itemCount: rows + 2,
      itemBuilder: (context, row) {
        if (row == 0) return header ?? const SizedBox.shrink();
        if (row > rows) return footer ?? const SizedBox.shrink();
        final first = (row - 1) * columns;
        final content = columns == 1
            ? item(context, first)
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (int i = first; i < first + columns; i++) ...[
                    if (i > first) const SizedBox(width: 18),
                    Expanded(
                      child: i < count
                          ? item(context, i)
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              );
        return divided ? Column(children: [content, const Divider()]) : content;
      },
    );
    final section = SliverPadding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 14),
      sliver: list,
    );
    if (asSliver) return section;
    return CustomScrollView(
      primary: false,
      controller: controller,
      slivers: [section, ?nextSliver],
    );
  }
}

class RecentMoves extends StatelessWidget {
  final Game game;
  final VoidCallback history;
  final ValueChanged<int> edit;
  const RecentMoves(
    this.game, {
    super.key,
    required this.history,
    required this.edit,
  });

  @override
  Widget build(BuildContext context) {
    final inline = TableFormat.of(context) != TableFormat.wide;
    return TabletList(
      asSliver: inline,
      key: ValueKey(game.moves.length),
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ultimi movimenti', style: title(26)),
          TextButton.icon(
            onPressed: history,
            icon: const Icon(Icons.history),
            label: const Text('Storico completo'),
          ),
          const Divider(),
          if (game.moves.isEmpty) ...[
            const SizedBox(height: 36),
            const Center(child: Figure(3, size: 84)),
            gap,
            const Center(
              child: Text(
                'Qui vedrai le aste e gli scambi.',
                style: TextStyle(color: muted),
              ),
            ),
          ],
        ],
      ),
      count: inline ? game.moves.length.clamp(0, 5) : game.moves.length,
      item: (_, row) {
        final i = game.moves.length - 1 - row;
        final move = game.moves[i];
        final buyer = game.names[move.buyer];
        return Column(
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                move.seller == null
                    ? Icons.gavel_rounded
                    : Icons.swap_horiz_rounded,
                color: green,
              ),
              title: Text(
                move.seller == null
                    ? 'Asta · $buyer'
                    : '$buyer compra da ${game.names[move.seller!]}',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(euro(move.amount), style: strong),
                  space,
                  const Icon(Icons.edit_outlined, size: 18, color: muted),
                ],
              ),
              onTap: () => edit(i),
            ),
            const Divider(),
          ],
        );
      },
    );
  }
}

class PrizeRecap extends StatelessWidget {
  final Game game;
  final List<int> amounts;
  final int pot;
  final bool ready;
  const PrizeRecap(
    this.game,
    this.amounts,
    this.pot, {
    required this.ready,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final totals = <int, int>{};
    int assigned = 0;
    for (final (i, winner) in game.winners.indexed) {
      if (winner == null) continue;
      assigned++;
      totals[winner] = (totals[winner] ?? 0) + amounts[i];
    }
    final winners = totals.entries.toList();

    return TabletList(
      asSliver: TableFormat.of(context) != TableFormat.wide,
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Riepilogo premi', style: title(26)),
          gap,
          Text('$assigned di ${game.winners.length} assegnati', style: strong),
          if (ready)
            Text(
              '${euro(totals.values.total)} su ${euro(pot)}',
              style: const TextStyle(color: muted, fontSize: 16),
            ),
          gap,
          const Divider(),
          if (winners.isEmpty) ...[
            const SizedBox(height: 32),
            const Center(child: Figure(0, size: 84)),
            gap,
            const Center(
              child: Text(
                'Assegna i premi per vedere il totale di ogni vincitore.',
                textAlign: TextAlign.center,
                style: TextStyle(color: muted),
              ),
            ),
          ],
        ],
      ),
      count: winners.length,
      item: (_, i) {
        final winner = winners[i];
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Figure(winner.key),
          title: Text(game.names[winner.key], style: strong),
          trailing: ready
              ? Text(euro(winner.value), style: strong.copyWith(color: green))
              : null,
        );
      },
    );
  }
}
