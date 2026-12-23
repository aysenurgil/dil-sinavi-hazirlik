import 'dart:math';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../logic/store.dart';
import 'motion.dart';
import 'theme.dart';

/// Gives every screen the store and rebuilds it when the store changes.
class Scope extends InheritedNotifier<Store> {
  const Scope({super.key, required Store store, required super.child}) : super(notifier: store);
  static Store of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<Scope>()!.notifier!;
  static Store read(BuildContext c) => c.getInheritedWidgetOfExactType<Scope>()!.notifier!;
}

// ---------- Ice background ----------

/// Blurred facets of ice, drawn once into a small image and stretched.
/// Nothing on it moves, so an idle screen costs no battery.
class IceBackground extends StatelessWidget {
  const IceBackground({super.key});
  @override
  Widget build(BuildContext context) => RepaintBoundary(child: CustomPaint(painter: _IcePainter(Ice.of(context)), size: Size.infinite, isComplex: true));
}

class _IcePainter extends CustomPainter {
  _IcePainter(this.ice);
  final Ice ice;
  static final Map<bool, ui.Image> _cache = {};

  static const _shapes = <(int, List<double>)>[
    (0, [0, 0, 230, 0, 90, 250, 0, 190]), (1, [230, 0, 400, 0, 400, 210, 250, 330, 90, 250]), (2, [230, 0, 300, 150, 90, 250]),
    (2, [0, 190, 90, 250, 150, 430, 0, 440]), (0, [90, 250, 250, 330, 150, 430]), (0, [400, 210, 400, 400, 250, 330]),
    (3, [250, 330, 400, 400, 400, 530, 240, 570, 150, 430]), (1, [0, 440, 150, 430, 240, 570, 110, 660, 0, 600]), (2, [240, 570, 400, 530, 400, 710, 280, 740]),
    (3, [0, 600, 110, 660, 130, 860, 0, 860]), (0, [110, 660, 240, 570, 280, 740, 220, 860, 130, 860]), (1, [280, 740, 400, 710, 400, 860, 220, 860]),
  ];

  ui.Image _image() => _cache[ice.dark] ??= () {
        const w = 120, h = 258, pad = 1.35;
        final rec = ui.PictureRecorder(), c = Canvas(rec)..drawColor(ice.bg, BlendMode.src);
        c.saveLayer(null, Paint()..imageFilter = ui.ImageFilter.blur(sigmaX: 7, sigmaY: 7, tileMode: TileMode.clamp));
        c.translate(w / 2, h / 2);
        c.scale(w / 400 * pad, h / 860 * pad);
        c.translate(-200, -430);
        for (final (i, p) in _shapes) {
          final path = Path()..addPolygon([for (var k = 0; k < p.length; k += 2) Offset(p[k], p[k + 1])], true);
          c.drawPath(path, Paint()..color = ice.facets[i]);
        }
        c.restore();
        return rec.endRecording().toImageSync(w, h);
      }();

  @override
  void paint(Canvas canvas, Size size) {
    final img = _image();
    canvas.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), Offset.zero & size, Paint()..filterQuality = FilterQuality.medium);
  }

  @override
  bool shouldRepaint(_IcePainter old) => old.ice.dark != ice.dark;
}

// ---------- Surfaces ----------

/// A soft shadow around a translucent shape, cut out underneath so it does not dirty the glass.
class _Shade extends CustomPainter {
  _Shade(this.radius, this.color, this.sigma, this.drop);
  final BorderRadius radius;
  final Color color;
  final double sigma, drop;
  @override
  void paint(Canvas canvas, Size size) {
    final box = radius.toRRect(Offset.zero & size);
    canvas.save();
    canvas.clipPath(Path()
      ..fillType = PathFillType.evenOdd
      ..addRect((Offset.zero & size).inflate(sigma * 3 + drop))
      ..addRRect(box));
    canvas.drawRRect(box.shift(Offset(0, drop)), Paint()
      ..color = color
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Shade o) => o.color != color || o.radius != radius;
}

/// Frosted content surface. The background is already blurred, so this needs no live
/// blur of its own and stays cheap inside scrolling lists.
class Frost extends StatelessWidget {
  const Frost({super.key, required this.child, this.radius = 26, this.padding = EdgeInsets.zero, this.color});
  final Widget child;
  final double radius;
  final EdgeInsets padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ice = Ice.of(context), shape = BorderRadius.circular(radius);
    return CustomPaint(
      painter: Scope.of(context).simple ? null : _Shade(shape, ice.shadow, 15, 10),
      child: DecoratedBox(
        decoration: BoxDecoration(color: color ?? ice.mat, borderRadius: shape),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(borderRadius: shape, border: Border.all(color: ice.edge, width: .75)),
          child: ClipRRect(borderRadius: shape, child: Padding(padding: padding, child: child)),
        ),
      ),
    );
  }
}

/// Glass. Only the tab bar is [live]: content scrolls under it. Everything else lies on ice that
/// is already blurred, where a live blur would cost the most of the whole screen and change nothing.
class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, required this.radius, this.padding = EdgeInsets.zero, this.color, this.live = false});
  final bool live;
  final Widget child;
  final BorderRadius radius;
  final EdgeInsets padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ice = Ice.of(context), solid = MediaQuery.highContrastOf(context) || (live && Scope.of(context).simple);
    final fill = DecoratedBox(
      decoration: BoxDecoration(color: solid ? Color.alphaBlend(ice.sheet, ice.bg).withValues(alpha: 1) : color ?? ice.glass, borderRadius: radius, border: Border.all(color: ice.edge, width: .75)),
      child: Padding(padding: padding, child: child),
    );
    return CustomPaint(
      painter: Scope.of(context).simple ? null : _Shade(radius, ice.shadow, 12, 8),
      child: ClipRRect(borderRadius: radius, child: solid || !live ? fill : BackdropFilter(filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16), child: fill)),
    );
  }
}

// ---------- Controls ----------

/// Shared press feedback, focus ring and semantics for everything tappable.
class Tap extends StatefulWidget {
  const Tap({super.key, required this.onTap, required this.child, this.label, this.selected, this.shrink = true, this.radius = 26});
  final VoidCallback? onTap;
  final Widget child;
  final String? label;
  final bool? selected;
  final bool shrink;
  final double radius;
  @override
  State<Tap> createState() => _TapState();
}

class _TapState extends State<Tap> {
  bool _down = false, _focus = false;

  void _press(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: on,
      selected: widget.selected,
      label: widget.label,
      excludeSemantics: widget.label != null,
      onTap: widget.onTap,
      child: FocusableActionDetector(
        enabled: on,
        onShowFocusHighlight: (v) => setState(() => _focus = v),
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onTap?.call())},
        child: GestureDetector(
          excludeFromSemantics: true,
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onTapDown: on ? (_) => _press(true) : null,
          onTapUp: on ? (_) => _press(false) : null,
          onTapCancel: on ? () => _press(false) : null,
          child: AnimatedScale(
            scale: _down && widget.shrink && !still(context) ? .96 : 1,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.radius),
                color: _down && !widget.shrink ? Ice.of(context).lens : null,
                border: _focus ? Border.all(color: Ice.of(context).tint, width: 3) : null,
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(this.text, {super.key, required this.onTap, this.busy = false});
  final String text;
  final VoidCallback? onTap;
  final bool busy;
  @override
  Widget build(BuildContext context) => Tap(
        onTap: busy ? null : onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          width: double.infinity,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          decoration: BoxDecoration(
            color: onTap == null ? Ice.of(context).ink3 : Ice.button,
            borderRadius: BorderRadius.circular(26),
            boxShadow: onTap == null ? null : const [BoxShadow(color: Color(0x3D1E6EF4), blurRadius: 20, offset: Offset(0, 8))],
          ),
          child: Text(busy ? 'Bekle…' : text, textAlign: TextAlign.center, style: T.headline.on(const Color(0xFFFFFFFF))),
        ),
      );
}

class GlassButton extends StatelessWidget {
  const GlassButton(this.text, {super.key, required this.onTap, this.icon, this.iconColor});
  final String text;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? iconColor;
  @override
  Widget build(BuildContext context) {
    final ice = Ice.of(context);
    return Tap(
      onTap: onTap,
      child: Glass(
        radius: BorderRadius.circular(26),
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 8, children: [
            if (icon != null) Icon(icon, size: 22, color: iconColor ?? ice.tint),
            Flexible(child: Text(text, textAlign: TextAlign.center, style: T.headline.on(ice.ink))),
          ]),
        ),
      ),
    );
  }
}

class LinkButton extends StatelessWidget {
  const LinkButton(this.text, {super.key, required this.onTap, this.danger = false});
  final String text;
  final VoidCallback? onTap;
  final bool danger;
  @override
  Widget build(BuildContext context) => Tap(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.center,
          child: Text(text, textAlign: TextAlign.center, style: T.body.on(danger ? Ice.of(context).no : Ice.of(context).tint)),
        ),
      );
}

class RoundGlass extends StatelessWidget {
  const RoundGlass({super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Tap(
        onTap: onTap,
        label: label,
        radius: 24,
        child: Glass(radius: BorderRadius.circular(24), child: SizedBox.square(dimension: 48, child: Icon(icon, size: 20, color: Ice.of(context).ink))),
      );
}

// ---------- Rows ----------

class IconTile extends StatelessWidget {
  const IconTile(this.icon, this.color, {super.key});
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(9)),
        child: Icon(icon, size: 19, color: const Color(0xFFFFFFFF)),
      );
}

class ListRow extends StatelessWidget {
  const ListRow({super.key, required this.title, this.subtitle, this.leading, this.value, this.trailing, this.onTap, this.last = false, this.chevron = true, this.titleBold = false, this.minHeight = 60, this.english = false, this.color, this.selected});
  final String title;
  final String? subtitle, value;
  final Widget? leading, trailing;
  final VoidCallback? onTap;
  final bool last, chevron, titleBold, english;
  final double minHeight;
  final Color? color;
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final ice = Ice.of(context);
    final row = LayoutBuilder(builder: (context, box) => Container(
      constraints: BoxConstraints(minHeight: minHeight),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(color: color, border: last ? null : Border(bottom: BorderSide(color: ice.line, width: .5))),
      child: Row(spacing: 12, children: [
        ?leading,
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(title, locale: english ? const Locale('en', 'GB') : null, style: (titleBold ? T.headline : T.body).on(ice.ink)),
            if (subtitle != null) Text(subtitle!, style: T.note.on(ice.ink2)),
          ]),
        ),
        if (value != null) ConstrainedBox(constraints: BoxConstraints(maxWidth: box.maxWidth * .45), child: Text(value!, textAlign: TextAlign.right, style: T.body.on(ice.ink2))),
        ?trailing,
        if (onTap != null && chevron && trailing == null) Icon(CupertinoIcons.chevron_right, size: 16, color: ice.ink3),
      ]),
    ));
    return onTap == null ? MergeSemantics(child: row) : Tap(onTap: onTap, shrink: false, radius: 0, selected: selected, child: row);
  }
}

class Tick extends StatelessWidget {
  const Tick(this.known, {super.key});
  final bool known;
  @override
  Widget build(BuildContext context) => Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(color: known ? Ice.button : Ice.danger, shape: BoxShape.circle),
        child: Icon(known ? CupertinoIcons.checkmark_alt : CupertinoIcons.xmark, size: known ? 17 : 14, color: const Color(0xFFFFFFFF)),
      );
}

class CardTitle extends StatelessWidget {
  const CardTitle(this.icon, this.text, {super.key});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) {
    final c = Ice.of(context).tint;
    return Row(spacing: 7, children: [Icon(icon, size: 17, color: c), Flexible(child: Text(text, style: T.sub.bold.on(c)))]);
  }
}

class Metric extends StatelessWidget {
  const Metric(this.value, this.label, {super.key});
  final String value, label;
  @override
  Widget build(BuildContext context) {
    final ice = Ice.of(context);
    return MergeSemantics(
      child: Column(children: [
        FittedBox(child: Text(value, style: T.number.on(ice.ink))),
        Text(label, textAlign: TextAlign.center, style: T.note.on(ice.ink2)),
      ]),
    );
  }
}

// ---------- Progress ----------

class ProgressBar extends StatelessWidget {
  const ProgressBar({super.key, required this.value, required this.label});
  final double value;
  final String label;
  @override
  Widget build(BuildContext context) {
    final ice = Ice.of(context);
    return Semantics(
      label: label,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: Container(
          height: 6,
          color: ice.fill,
          alignment: Alignment.centerLeft,
          child: AnimatedFractionallySizedBox(
            duration: Duration(milliseconds: still(context) ? 0 : 500),
            curve: Curves.easeOutCubic,
            widthFactor: value.clamp(0, 1),
            heightFactor: 1,
            child: DecoratedBox(decoration: BoxDecoration(color: ice.tint, borderRadius: BorderRadius.circular(3))),
          ),
        ),
      ),
    );
  }
}

class Ring extends StatelessWidget {
  const Ring({super.key, required this.value, required this.size, required this.stroke, this.child, this.color});
  final double value, size, stroke;
  final Widget? child;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final ice = Ice.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: still(context) ? value : 0, end: value.clamp(0, 1)),
      duration: Duration(milliseconds: still(context) ? 0 : 1200),
      curve: Curves.easeOutCubic,
      builder: (_, v, child) => CustomPaint(painter: _RingPainter(v, stroke, ice.fill, color ?? ice.tint), child: child),
      child: SizedBox.square(dimension: size, child: child == null ? null : Padding(padding: EdgeInsets.all(stroke + 6), child: child)),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.stroke, this.track, this.color);
  final double value, stroke;
  final Color track, color;
  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(0, 0, size.width, size.height).deflate(stroke / 2);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(r, p..color = track);
    if (value > 0) canvas.drawArc(r, -pi / 2, 2 * pi * value, false, p..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.value != value || o.color != color || o.track != track;
}

// ---------- Page layouts ----------

/// Keeps content clear of the notch when the phone is held sideways. The ice still fills the screen.
class Sides extends StatelessWidget {
  const Sides({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => SafeArea(top: false, bottom: false, child: child);
}

/// One column on phones; two panes, split at the hinge, from 840 dp.
class Panes extends StatelessWidget {
  const Panes({super.key, required this.left, required this.right, this.nav = true, this.centered = false, this.footer});
  final List<Widget> left, right;

  /// Leaves room for the tab bar.
  final bool nav, centered;

  /// Stays at the bottom of the single column, or under the left pane.
  final Widget? footer;

  static double navInset(BuildContext c) => isWide(c) ? 0 : MediaQuery.paddingOf(c).bottom + (isApple ? 96 : 92);

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);
    if (!isWide(context)) {
      final body = [...left, ...right];
      return Sides(child: Column(children: [
        Expanded(
          child: LayoutBuilder(
            builder: (_, box) => SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, safe.top + 14, 20, nav ? navInset(context) + 18 : 18),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 600, minHeight: centered ? max(0, box.maxHeight - safe.top - 32) : 0),
                  child: Column(mainAxisAlignment: centered ? MainAxisAlignment.center : MainAxisAlignment.start, crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 18, children: [for (final (i, c) in body.indexed) Rise(i, child: c)]),
                ),
              ),
            ),
          ),
        ),
        if (footer != null) Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, safe.bottom + 16), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 600), child: footer)),
      ]));
    }
    final (l, r) = split(context);
    Widget pane(List<Widget> kids, {Widget? bottom}) => LayoutBuilder(
          builder: (_, box) => Column(children: [
            Expanded(
              child: SingleChildScrollView(
                clipBehavior: Clip.none,
                padding: EdgeInsets.only(top: safe.top + 24, bottom: safe.bottom + 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: centered ? max(0, box.maxHeight - safe.vertical - 48) : 0),
                  child: Column(mainAxisAlignment: centered ? MainAxisAlignment.center : MainAxisAlignment.start, crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 18, children: [for (final (i, c) in kids.indexed) Rise(i, child: c)]),
                ),
              ),
            ),
            if (bottom != null) Padding(padding: EdgeInsets.only(bottom: safe.bottom + 24), child: bottom),
          ]),
        );
    final start = safe.left + (nav ? 100 : 24), end = safe.right + 16;
    return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(padding: EdgeInsets.only(left: start, right: 12), child: SizedBox(width: l - 12 - start, child: pane(left, bottom: footer))),
      Padding(padding: EdgeInsets.only(left: 12, right: end), child: SizedBox(width: r - 12 - end, child: pane(right))),
    ]);
  }

  /// Widths of the two halves. Uses the real hinge when the phone reports one.
  static (double, double) split(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    for (final f in MediaQuery.displayFeaturesOf(context)) {
      if (f.bounds.height > f.bounds.width && f.bounds.left > 200 && f.bounds.right < w - 200) return (f.bounds.center.dx, w - f.bounds.center.dx);
    }
    // Sideways with a notch there is little width: share what is left after the tab rail evenly.
    final shift = MediaQuery.paddingOf(context).horizontal > 0 ? 42.0 : 0.0;
    return (w / 2 + shift, w / 2 - shift);
  }
}

/// A pushed page: round back button, large title, one column.
class SubPage extends StatelessWidget {
  const SubPage({super.key, required this.title, required this.children, this.footer});
  final String title;
  final List<Widget> children;
  final Widget? footer;
  @override
  Widget build(BuildContext context) {
    final ice = Ice.of(context), safe = MediaQuery.paddingOf(context), keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return ColoredBox(
      color: ice.bg,
      child: Stack(children: [
        const Positioned.fill(child: IceBackground()),
        Sides(child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(children: [
              Expanded(
                child: ListView(padding: EdgeInsets.fromLTRB(20, safe.top + 10, 20, 24), children: [
                  Align(alignment: Alignment.centerLeft, child: RoundGlass(icon: CupertinoIcons.chevron_back, label: 'Geri', onTap: () => Navigator.of(context).maybePop())),
                  const SizedBox(height: 14),
                  Semantics(header: true, child: Text(title, style: T.large.on(ice.ink))),
                  const SizedBox(height: 14),
                  for (final c in children) Padding(padding: const EdgeInsets.only(bottom: 18), child: c),
                ]),
              ),
              if (footer != null) Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, max(safe.bottom, keyboard) + 16), child: footer),
            ]),
          ),
        )),
      ]),
    );
  }
}

void buzz(Store s, {bool strong = false}) {
  if (s.haptics) strong ? HapticFeedback.mediumImpact() : HapticFeedback.selectionClick();
}
