import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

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

bool isTabletSize(Size size) => size.shortestSide >= 600;

/// Sul tablet ripetiamo un piccolo campione di feltro anche dopo la rotazione.
/// Tenerla separata evita di ridisegnarla a ogni animazione del contenuto.
class GrainBackdrop extends StatelessWidget {
  final Widget child;
  const GrainBackdrop({required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    final grain = context.dependOnInheritedWidgetOfExactType<_GrainTexture>()!;
    return Stack(
      fit: StackFit.expand,
      children: [
        RawImage(
          image: grain.image,
          fit: grain.tileScale == null ? BoxFit.fill : BoxFit.none,
          scale: grain.tileScale ?? 1,
          repeat: grain.tileScale == null
              ? ImageRepeat.noRepeat
              : ImageRepeat.repeat,
          filterQuality: FilterQuality.low,
        ),
        child,
      ],
    );
  }
}

class _GrainTexture extends InheritedWidget {
  final ui.Image? image;
  final double? tileScale;
  const _GrainTexture(this.image, this.tileScale, {required super.child});

  @override
  bool updateShouldNotify(_GrainTexture oldWidget) => image != oldWidget.image;
}

/// Un'unica texture per copertina, home e tavolo, anche passando da una pagina all'altra.
class GrainScope extends StatefulWidget {
  final Widget child;
  const GrainScope({required this.child, super.key});

  @override
  State<GrainScope> createState() => _GrainScopeState();
}

class _GrainScopeState extends State<GrainScope> {
  ui.Image? texture;
  double? tileScale;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final screen = MediaQuery.sizeOf(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final nextScale = isTabletSize(screen) ? math.min(2.0, dpr) : null;
    if (nextScale != null && tileScale == nextScale && texture != null) return;
    tileScale = nextScale;
    final size = tileScale == null ? screen : const Size.square(384);
    texture?.dispose();
    texture = null;
    if (size.isEmpty) return;

    // Un solo livello raster, anche durante lo scorrimento. Limita la memoria
    // della trama sui display molto grandi a circa 12 MiB in RGBA.
    final scale =
        tileScale ??
        math.min(dpr, math.sqrt(3145728 / (size.width * size.height)));
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(scale);
    final rng = math.Random(24);
    final paint = Paint()
      ..color = const Color(0x10fff9de)
      ..strokeWidth = .7;
    // Stesso seme e densità della trama originale, una sola chiamata al canvas.
    final points = Float32List((size.width * size.height / 15).ceil() * 4);
    for (var i = 0; i < points.length; i += 4) {
      final x = size.width * rng.nextDouble();
      final y = size.height * rng.nextDouble();
      points[i] = x;
      points[i + 1] = y;
      points[i + 2] = x + 1.7;
      points[i + 3] = y - .8;
    }
    canvas.drawRawPoints(ui.PointMode.lines, points, paint);
    final picture = recorder.endRecording();
    texture = picture.toImageSync(
      (size.width * scale).ceil(),
      (size.height * scale).ceil(),
    );
    picture.dispose();
  }

  @override
  void dispose() {
    texture?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _GrainTexture(texture, tileScale, child: widget.child);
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
    final compact = MediaQuery.sizeOf(context).height < 700;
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
    editorSheet<T>(context, SingleChildScrollView(child: body));

Future<T?> editorSheet<T>(BuildContext context, Widget body) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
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
  final Iterable<String> excluded;
  final int? buyer, seller, remaining;
  const AmountSheet(
    this.heading, {
    this.initial = 0,
    this.percent = false,
    this.allowZero = false,
    this.names,
    this.excluded = const [],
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
  void clearError() {
    if (invalid) setState(() => invalid = false);
  }

  void setNumber(int n) {
    final text = fmt(n);
    field.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    clearError();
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
        if (!widget.excluded.contains(n) ||
            i == (first ? widget.buyer : widget.seller))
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
    return _Editor(
      action: ActionButton('Conferma', Icons.check, submit),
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
          onChanged: (_) => clearError(),
          onEditingComplete: () {},
          onSubmitted: (_) => submit(),
          decoration: InputDecoration(
            hintText: '0,00',
            suffixText: pct ? '%' : '€',
            suffixIcon: IconButton(
              tooltip: 'Azzera',
              icon: const Icon(Icons.backspace_outlined),
              onPressed: () {
                field.clear();
                clearError();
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
      ],
    );
  }
}

// Only the editor follows the keyboard. Keep its action within thumb reach.
class _Editor extends StatelessWidget {
  final List<Widget> children;
  final Widget action;
  const _Editor({required this.children, required this.action});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final fields = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [...children, gap],
      );
      if (box.maxHeight < 150) {
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [fields, action],
          ),
        );
      }
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: SingleChildScrollView(child: fields)),
          action,
        ],
      );
    },
  );
}

Future<String?> eveningNameSheet(
  BuildContext context,
  String label,
  String date, {
  bool exit = false,
}) {
  var draft = label;
  return editorSheet<String>(
    context,
    Builder(
      builder: (ctx) {
        void save() => Navigator.pop(ctx, draft.trim());
        return _Editor(
          action: Row(
            children: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Annulla'),
              ),
              space,
              Expanded(
                child: FilledButton(
                  onPressed: save,
                  child: Text(exit ? 'Salva ed esci' : 'Salva'),
                ),
              ),
            ],
          ),
          children: [
            Text(
              exit ? 'Salva la serata' : 'Nome della serata',
              style: title(24),
            ),
            if (exit) ...[
              gap,
              const Text(
                'Potrai riprenderla dalla home, con tutti i movimenti.',
              ),
            ],
            gap,
            TextFormField(
              initialValue: label,
              autofocus: true,
              maxLength: 40,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Nome facoltativo',
                hintText: date,
              ),
              onChanged: (value) => draft = value,
              onFieldSubmitted: (_) => save(),
            ),
          ],
        );
      },
    ),
  );
}

class PlayerSheet extends StatefulWidget {
  final Game game;
  final ValueChanged<String> add;
  const PlayerSheet({required this.game, required this.add, super.key});
  @override
  State<PlayerSheet> createState() => _PlayerSheetState();
}

class _PlayerSheetState extends State<PlayerSheet> {
  final field = TextEditingController();
  final focus = FocusNode();
  String? error;

  @override
  void dispose() {
    field.dispose();
    focus.dispose();
    super.dispose();
  }

  void submit({bool finish = false}) {
    final value = field.text.trim();
    if (finish && value.isEmpty) return Navigator.pop(context);
    final duplicate = widget.game.names.any(
      (n) => n.toLowerCase() == value.toLowerCase(),
    );
    if (value.isEmpty || duplicate) {
      setState(
        () => error = duplicate ? 'Nome già presente.' : 'Scrivi un nome.',
      );
      focus.requestFocus();
      return;
    }
    widget.add(value);
    if (finish) return Navigator.pop(context);
    field.clear();
    setState(() => error = null);
    focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final names = widget.game.playingNames;
    return _Editor(
      action: ValueListenableBuilder<TextEditingValue>(
        valueListenable: field,
        builder: (_, value, _) => ActionButton(
          value.text.trim().isEmpty ? 'Fine' : 'Aggiungi e chiudi',
          Icons.check,
          () => submit(finish: true),
        ),
      ),
      children: [
        Text('Aggiungi giocatori', style: title(25)),
        if (widget.game.phase == 1)
          Text('Quota di ingresso · ${euro(widget.game.fee)}', style: strong),
        gap,
        Text(
          names.isEmpty
              ? 'Premi Invio o + dopo ogni nome.'
              : '${names.length} al tavolo · Ultimo nome: ${names.last}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: muted),
        ),
        gap,
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: field,
                focusNode: focus,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                maxLength: 26,
                textInputAction: TextInputAction.next,
                // Keep the same input connection instead of advancing focus.
                onEditingComplete: () {},
                onSubmitted: (_) => submit(),
                onChanged: (_) {
                  if (error != null) setState(() => error = null);
                },
                decoration: InputDecoration(
                  labelText: 'Nome giocatore',
                  counterText: '',
                  errorText: error,
                ),
              ),
            ),
            space,
            IconButton.filled(
              iconSize: 28,
              padding: const EdgeInsets.all(11),
              tooltip: 'Aggiungi giocatore',
              icon: const Icon(Icons.add),
              onPressed: () => submit(),
            ),
          ],
        ),
      ],
    );
  }
}
