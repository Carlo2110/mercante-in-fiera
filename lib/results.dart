import 'package:flutter/foundation.dart' show compute;
import 'package:material_ui/material_ui.dart';

import 'components.dart';
import 'game.dart';
import 'sessions.dart';
import 'tablet.dart';

class Results extends StatefulWidget {
  final List<Game> games;
  final ScrollController? scroll;
  final ValueChanged<int>? select;
  final TableFormat format;
  const Results(
    this.games, {
    super.key,
    this.format = TableFormat.phone,
    this.scroll,
    this.select,
  });
  @override
  State<Results> createState() => _ResultsState();
}

class _ResultsState extends State<Results> {
  int selected = 0;
  late Summary summary;
  List<Payment>? payments;
  @override
  void initState() {
    super.initState();
    load(0);
  }

  void load(int round) {
    selected = round;
    summary = Summary(round == 0 ? widget.games : [widget.games[round - 1]]);
    final net = summary.balances;
    if (net.length <= 12) {
      payments = settle(net);
    } else {
      payments = null;
      compute(settle, net).then((value) {
        if (mounted && selected == round) setState(() => payments = value);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = payments;
    final people = summary.people;
    final count = widget.games.length;
    final single = selected > 0 || count == 1;
    final game = widget.games[selected > 0 ? selected - 1 : 0];
    final selector = <Widget>[
      if (count > 1) ...[
        DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xfff1e5cc),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: selected,
                isExpanded: true,
                style: strong.copyWith(
                  color: green,
                  fontSize: 15,
                  fontFamily: 'Roboto',
                ),
                icon: const Icon(Icons.unfold_more_rounded, color: green),
                items: [
                  DropdownMenuItem(
                    value: 0,
                    child: Text('Totale serata · $count partite'),
                  ),
                  for (int i = count; i >= 1; i--)
                    DropdownMenuItem(value: i, child: Text('Solo partita $i')),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  setState(() => load(v));
                  widget.select?.call(v);
                },
              ),
            ),
          ),
        ),
        gap,
      ],
    ];
    final transfers = <Widget>[
      Row(
        children: [
          Expanded(child: Text('Pagamenti', style: title(26))),
          Text(
            list == null ? '…' : '${list.length} in totale',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
      if (selected != 0)
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text(
            'Solo per confronto. Per saldare usa il totale serata.',
            style: TextStyle(color: muted),
          ),
        ),
      gap,
      if (list == null) const LinearProgressIndicator(),
      if (list != null && list.isEmpty) const Text('Siete tutti in pari.'),
      if (list != null)
        for (final p in list) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              children: [
                Expanded(child: Text(people[p.from].name, style: strong)),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: Icon(Icons.arrow_forward_rounded, size: 20),
                ),
                Expanded(child: Text(people[p.to].name, style: strong)),
                space,
                Text(euro(p.amount), style: strong),
              ],
            ),
          ),
          const Divider(),
        ],
    ];
    final details = <Widget>[
      if (single) ...[
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Movimenti e premi', style: strong),
          children: [
            Builder(
              builder: (_) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  detail(
                    game.retainedFees.isEmpty
                        ? 'Quota per giocatore'
                        : 'Quota giocatori attivi',
                    game.fee,
                  ),
                  for (final entry in game.retainedFees.entries)
                    detail('Quota · ${entry.key} (uscito)', entry.value),
                  for (final m in game.moves)
                    detail(
                      m.seller == null
                          ? 'Asta · ${game.names[m.buyer]}'
                          : '${game.names[m.buyer]} compra da ${game.names[m.seller!]}',
                      m.amount,
                    ),
                  const Divider(),
                  for (final (i, v) in game.prizes.indexed)
                    detail(
                      '${i + 1}° premio · ${game.names[game.winners[i]!]}',
                      v,
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    ];
    Widget account(int i) =>
        AccountCard(people[i], i, key: ValueKey('$selected-$i'));
    if (widget.format != TableFormat.phone) {
      final wide = widget.format == TableFormat.wide;
      final accounts = TabletList(
        key: ValueKey(selected),
        controller: wide ? null : widget.scroll,
        columns: wide ? 1 : widget.format.columns(context),
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!wide) ...[
              ...selector,
              ...transfers,
              const SizedBox(height: 19),
            ],
            Text('Bilancio', style: title(25)),
            gap,
          ],
        ),
        count: people.length,
        item: (_, i) => account(i),
        footer: Column(children: details),
      );
      if (!wide) return accounts;
      return TabletPanes(
        ListView(
          controller: widget.scroll,
          padding: const EdgeInsets.all(24),
          children: [...selector, ...transfers],
        ),
        accounts,
      );
    }
    return ListView(
      controller: widget.scroll,
      padding: const EdgeInsets.fromLTRB(17, 14, 17, 14),
      children: [
        ...selector,
        ...transfers,
        const SizedBox(height: 19),
        Text('Bilancio', style: title(25)),
        gap,
        for (int i = 0; i < people.length; i++) account(i),
        ...details,
      ],
    );
  }
}

Widget detail(String label, int n) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 6),
  child: Row(
    children: [
      Expanded(
        child: Text(label, style: const TextStyle(color: muted)),
      ),
      space,
      Text(
        euro(n),
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    ],
  ),
);

class AccountCard extends StatefulWidget {
  final Account person;
  final int index;
  const AccountCard(this.person, this.index, {super.key});
  @override
  State<AccountCard> createState() => _AccountCardState();
}

class _AccountCardState extends State<AccountCard> {
  bool open = false;
  Widget item(String label, int value) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: muted, fontSize: 13)),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(euro(value), style: strong.copyWith(fontSize: 15)),
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) {
    final p = widget.person;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        clipBehavior: Clip.antiAlias,
        color: const Color(0xfffffaf0),
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: line),
          borderRadius: BorderRadius.circular(15),
        ),
        child: InkWell(
          onTap: () => setState(() => open = !open),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(13, 10, 12, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    Figure(widget.index, size: 33),
                    const SizedBox(width: 8),
                    Expanded(child: Text(p.name, style: strong)),
                    const SizedBox(width: 4),
                    Text(
                      '${p.balance > 0 ? '+' : ''}${euro(p.balance)}',
                      style: strong.copyWith(
                        color: p.balance < 0 ? red : green,
                      ),
                    ),
                    Icon(
                      open ? Icons.expand_less : Icons.expand_more,
                      color: muted,
                      size: 21,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    item('Spesa', p.expenses),
                    item('Vendite', p.sales),
                    item('Premi', p.prizes),
                  ],
                ),
                if (open) ...[
                  gap,
                  const Divider(),
                  const SizedBox(height: 5),
                  detail('Quota', p.fees),
                  detail(p.winLabel, p.auctions),
                  detail('Acquisti', p.purchases),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class BidRow extends StatelessWidget {
  final Account person;
  final int index;
  final VoidCallback bid;
  final bool tablet;
  const BidRow({
    super.key,
    required this.person,
    required this.index,
    required this.bid,
    this.tablet = false,
  });
  Widget trade(String label, int signed) {
    final plus = signed > 0;
    final tint = plus ? green : red;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: plus ? const Color(0xffe6efdf) : const Color(0xfff8e6d9),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        child: Text(
          '$label ${plus ? '+' : ''}${euro(signed)}',
          style: TextStyle(
            color: tint,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final balance = person.balance;
    final primary = tablet ? strong.copyWith(fontSize: 19) : strong;
    const secondary = TextStyle(
      color: muted,
      fontSize: 13,
      fontWeight: FontWeight.w500,
      fontFeatures: [FontFeature.tabularFigures()],
    );
    return InkWell(
      onTap: bid,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Figure(index, size: 46),
                space,
                Expanded(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              person.name,
                              style: primary,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${balance > 0 ? '+' : ''}${euro(balance)}',
                            style: primary.copyWith(
                              color: balance < 0
                                  ? red
                                  : balance > 0
                                  ? green
                                  : muted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(
                            Icons.gavel_rounded,
                            size: 14,
                            color: muted,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(person.winLabel, style: secondary),
                          ),
                          if (person.wins > 0) ...[
                            const SizedBox(width: 4),
                            Text(euro(-person.auctions), style: secondary),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 5),
                IconButton.filled(
                  tooltip: 'Asta di ${person.name}',
                  onPressed: bid,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            if (person.purchases > 0 || person.sales > 0)
              Padding(
                padding: const EdgeInsets.only(left: 56, bottom: 3, top: 4),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  alignment: WrapAlignment.start,
                  children: [
                    if (person.purchases > 0)
                      trade('Acquisti', -person.purchases),
                    if (person.sales > 0) trade('Vendite', person.sales),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
