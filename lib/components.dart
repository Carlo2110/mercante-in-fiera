import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'game.dart';

const green = Color(0xff103f2c),
    paper = Color(0xfffff6e5),
    gold = Color(0xffe6bd77),
    ink = Color(0xff113929),
    line = Color(0xffd5bf98),
    muted = Color(0xff635c49),
    red = Color(0xff94372c);
TextStyle title(double size, [Color color = ink]) => TextStyle(
  fontFamily: 'serif',
  color: color,
  fontSize: size,
  fontWeight: FontWeight.w700,
  height: 1.13,
);
const strong = TextStyle(
  fontWeight: FontWeight.bold,
  fontSize: 17,
  fontFeatures: [FontFeature.tabularFigures()],
);
const gap = SizedBox(height: 12);
const space = SizedBox(width: 10);

class Figure extends StatelessWidget {
  final int id;
  final double size;
  const Figure(this.id, {this.size = 44, super.key});
  @override
  Widget build(BuildContext context) {
    final i = id % 16;
    return SizedBox.square(
      dimension: size,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment(
            (i % 4) * 2 / 3 - 1 - (i == 2 || i == 13 ? 0.022 : 0),
            (i ~/ 4) * 2 / 3 - 1,
          ),
          minWidth: size * 4,
          maxWidth: size * 4,
          minHeight: size * 4,
          maxHeight: size * 4,
          child: Image.asset(
            'assets/figure.png',
            excludeFromSemantics: true,
            filterQuality: FilterQuality.medium,
          ),
        ),
      ),
    );
  }
}

class Grain extends CustomPainter {
  const Grain();
  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(24);
    final paint = Paint()
      ..color = const Color(0x10fff9de)
      ..strokeWidth = .7;
    for (int i = 0; i < size.width * size.height / 15; i++) {
      final at = Offset(
        size.width * rng.nextDouble(),
        size.height * rng.nextDouble(),
      );
      canvas.drawLine(at, at + const Offset(1.7, -.8), paint);
    }
  }

  @override
  bool shouldRepaint(Grain oldDelegate) => false;
}

class ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? tap;
  final bool outline;
  const ActionButton(
    this.label,
    this.icon,
    this.tap, {
    super.key,
    this.outline = false,
  });
  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 22),
        space,
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
    return SizedBox(
      width: double.infinity,
      child: outline
          ? OutlinedButton(onPressed: tap, child: content)
          : FilledButton(onPressed: tap, child: content),
    );
  }
}

class BannerTop extends StatelessWidget {
  final String caption;
  final String amount;
  final VoidCallback? back, history;
  final VoidCallback home;
  final bool menu;
  final String? breakdown;
  const BannerTop(
    this.caption,
    this.amount, {
    super.key,
    this.back,
    this.history,
    required this.home,
    this.menu = false,
    this.breakdown,
  });
  @override
  Widget build(BuildContext context) {
    final compact =
        MediaQuery.sizeOf(context).height < 700 ||
        MediaQuery.viewInsetsOf(context).bottom > 0;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          12,
          compact ? 4 : 12,
          12,
          breakdown != null
              ? 10
              : compact
              ? 10
              : 21,
        ),
        child: Column(
          children: [
            Row(
              children: [
                if (back != null)
                  IconButton(
                    onPressed: back,
                    icon: Icon(
                      menu ? Icons.menu_rounded : Icons.arrow_back_rounded,
                      color: paper,
                    ),
                    tooltip: menu ? 'Partita' : 'Indietro',
                  )
                else
                  const Figure(15, size: 48),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!compact && back != null) ...[
                          const Figure(15, size: 61),
                          space,
                        ],
                        Text(
                          compact
                              ? 'Il mercante in fiera'
                              : 'Il mercante\nin fiera',
                          textAlign: TextAlign.center,
                          style: title(
                            compact ? 26 : 32,
                            paper,
                          ).copyWith(height: 1.04),
                        ),
                      ],
                    ),
                  ),
                ),
                if (history != null)
                  IconButton(
                    onPressed: history,
                    icon: const Icon(
                      Icons.history_rounded,
                      color: paper,
                      size: 28,
                    ),
                    tooltip: 'Storico',
                  ),
                IconButton(
                  onPressed: home,
                  tooltip: 'Torna alla home',
                  icon: const Icon(Icons.home_outlined, color: paper, size: 26),
                ),
              ],
            ),
            if (!compact) gap,
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(width: 32, child: Divider(color: gold)),
                space,
                Flexible(
                  child: Text(
                    caption.toUpperCase(),
                    style: const TextStyle(
                      color: gold,
                      fontSize: 12,
                      letterSpacing: 2.1,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                space,
                const SizedBox(width: 32, child: Divider(color: gold)),
              ],
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(amount, style: title(compact ? 32 : 48, paper)),
            ),
            if (breakdown != null) ...[
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  breakdown!,
                  style: const TextStyle(
                    color: paper,
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Future<bool> confirm(
  BuildContext context,
  String question,
  String label,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(question, style: title(22)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(label),
          ),
        ],
      ),
    ) ??
    false;

Future<T?> sheet<T>(BuildContext context, Widget body) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: body,
          ),
        ),
      ),
    );

class AmountSheet extends StatefulWidget {
  final String heading;
  final int initial;
  final bool percent, allowZero;
  final List<String>? names;
  final int? buyer, seller, remaining;
  const AmountSheet(
    this.heading, {
    this.initial = 0,
    this.percent = false,
    this.allowZero = false,
    this.names,
    this.buyer,
    this.seller,
    this.remaining,
    super.key,
  });
  @override
  State<AmountSheet> createState() => _AmountSheetState();
}

class _AmountSheetState extends State<AmountSheet> {
  late final field = TextEditingController(
    text: widget.initial == 0 ? '' : fmt(widget.initial),
  );
  late int? buyer = widget.buyer, seller = widget.seller;
  bool invalid = false;
  String fmt(int n) => widget.percent ? decimal(n) : money(n);
  int? get value =>
      widget.percent ? parseHundredths(field.text) : parseMoney(field.text);
  void setNumber(int n) {
    field.text = fmt(n);
    field.selection = TextSelection.collapsed(offset: field.text.length);
    setState(() => invalid = false);
  }

  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  void submit() {
    final v = value;
    if (v == null ||
        (!widget.allowZero && v == 0) ||
        (widget.percent && v > 10000)) {
      setState(() => invalid = true);
      return;
    }
    if (widget.names != null) {
      if (buyer == null || seller == null || buyer == seller) {
        setState(() => invalid = true);
        return;
      }
      Navigator.pop(context, Move(buyer!, v, seller));
    } else {
      Navigator.pop(context, v);
    }
  }

  Widget person(bool first) => DropdownButtonFormField<int>(
    decoration: InputDecoration(labelText: first ? 'Chi compra' : 'Chi vende'),
    initialValue: first ? buyer : seller,
    isExpanded: true,
    items: [
      for (final (i, n) in widget.names!.indexed)
        DropdownMenuItem(
          value: i,
          child: Text(n, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: (v) => setState(() {
      if (first) {
        buyer = v;
      } else {
        seller = v;
      }
      invalid = false;
    }),
  );
  @override
  Widget build(BuildContext context) {
    final pct = widget.percent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.heading, style: title(26)),
        gap,
        if (widget.names != null) ...[person(true), gap, person(false), gap],
        TextField(
          controller: field,
          textAlign: TextAlign.center,
          style: title(30),
          autofocus: widget.names == null,
          onTap: () {
            field.selection = TextSelection(
              baseOffset: 0,
              extentOffset: field.text.length,
            );
          },
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
            LengthLimitingTextInputFormatter(10),
          ],
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() => invalid = false),
          onSubmitted: (_) => submit(),
          decoration: InputDecoration(
            hintText: '0,00',
            suffixText: pct ? '%' : '€',
            suffixIcon: IconButton(
              tooltip: 'Azzera',
              icon: const Icon(Icons.backspace_outlined),
              onPressed: () {
                field.clear();
                setState(() => invalid = false);
              },
            ),
          ),
        ),
        if (invalid)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              value != null && value! > 0 && widget.names != null
                  ? 'Scegli due giocatori diversi.'
                  : pct
                  ? 'Inserisci una percentuale tra 0 e 100.'
                  : 'Usa importi ${widget.allowZero ? '' : 'positivi '}a passi di 0,10 €.',
              style: const TextStyle(color: red),
            ),
          ),
        gap,
        if (!pct)
          Row(
            children: [
              for (final n in [1, 5, 10, 20, 50])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 44),
                      ),
                      onPressed: () {
                        if (field.text.isNotEmpty && value == null) {
                          setState(() => invalid = true);
                          return;
                        }
                        setNumber((value ?? 0) + n);
                      },
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '+${money(n)}',
                          style: const TextStyle(fontSize: 15),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        if (widget.remaining != null && widget.remaining! > 0)
          TextButton(
            onPressed: () => setNumber(widget.remaining!),
            child: Text(
              'Usa il resto · ${fmt(widget.remaining!)} ${pct ? '%' : '€'}',
            ),
          ),
        gap,
        ActionButton('Conferma', Icons.check, submit),
      ],
    );
  }
}
