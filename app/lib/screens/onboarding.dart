import 'package:flutter/widgets.dart';

import '../ui/motion.dart';
import '../ui/parts.dart';
import '../ui/theme.dart';
import 'account.dart';
import 'exam.dart';
import 'legal.dart';
import 'open.dart';

/// Two steps: which exam, then when and how much. No account, no permission requests.
class Onboarding extends StatefulWidget {
  const Onboarding({super.key});
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  bool _second = false;

  void _start({bool test = false}) {
    final nav = Navigator.of(context), s = Scope.read(context);
    s.finishOnboarding();
    WidgetsBinding.instance.addPostFrameCallback((_) => test ? openPlacement(nav.context) : openRound(nav.context));
  }

  @override
  Widget build(BuildContext context) {
    final ice = Ice.of(context);
    Widget h(String t) => Semantics(header: true, child: Text(t, style: T.large.on(ice.ink)));
    return PopScope(
      canPop: !_second,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _second = false);
      },
      child: ColoredBox(
        color: ice.bg,
        child: Stack(children: [
          const Positioned.fill(child: IceBackground()),
          Positioned.fill(
            child: SlideSwitch(index: _second ? 1 : 0, child: _second
                ? Panes(
                    key: const ValueKey(2),
                    nav: false,
                    left: [
                      h('Ne kadar vaktin var?'),
                      Text('Sınav gününü ve günlük hedefini seç. İkisini de sonradan değiştirebilirsin.', style: T.body.on(ice.ink2)),
                    ],
                    right: [const DateRow(), const GoalPicker(), const PlanNote(), PlacementRow(onTap: () => _start(test: true))],
                    footer: Column(mainAxisSize: MainAxisSize.min, children: [
                      PrimaryButton('Kartlara Başla', onTap: _start),
                      LinkButton('Geri', onTap: () => setState(() => _second = false)),
                    ]),
                  )
                : Panes(
                    key: const ValueKey(1),
                    nav: false,
                    left: [
                      const Align(alignment: Alignment.centerLeft, child: AppMark(64)),
                      h('Hangi sınava hazırlanıyorsun?'),
                      Text('Kelimelerini ve günlük hedefini buna göre seçeriz.', style: T.body.on(ice.ink2)),
                    ],
                    right: [const ExamList(), LinkButton('Yedekten geri yükle', onTap: () => restoreBackup(context))],
                    footer: Column(mainAxisSize: MainAxisSize.min, children: [
                      PrimaryButton('Devam Et', onTap: () => setState(() => _second = true)),
                      LinkButton('Gizlilik ve koşullar', onTap: () => push(context, const LegalIndex())),
                    ]),
                  )),
          ),
        ]),
      ),
    );
  }
}

/// The iceberg: the word you see, and the meaning under the water.
class AppMark extends StatelessWidget {
  const AppMark(this.size, {super.key});
  final double size;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: CustomPaint(size: Size.square(size), painter: const AppMarkPainter()));
}

class AppMarkPainter extends CustomPainter {
  const AppMarkPainter({this.square = false, this.symbolOnly = false});

  /// Full-bleed square for store icons; the system rounds it.
  final bool square, symbolOnly;

  static Path _p(List<double> v) => Path()..addPolygon([for (var i = 0; i < v.length; i += 2) Offset(v[i], v[i + 1])], true);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64);
    const box = Rect.fromLTWH(0, 0, 64, 64);
    if (!symbolOnly) {
      final bg = Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFF7FBFF), Color(0xFFA9CDF2)]).createShader(box);
      square ? canvas.drawRect(box, bg) : canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(15)), bg);
    }
    canvas.drawPath(_p([33, 11, 45, 27, 20, 27]), Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawPath(_p([33, 11, 45, 27, 34, 27]), Paint()..color = const Color(0xFFD3E6FA));
    canvas.drawPath(_p([14, 31, 50, 31, 42, 48, 31, 55, 20, 46]),
        Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF3F8CF2), Color(0xFF0E4FB8)]).createShader(const Rect.fromLTRB(14, 31, 50, 55)));
    canvas.drawPath(_p([34, 31, 50, 31, 42, 48, 31, 55]), Paint()..color = const Color(0x33FFFFFF));
  }

  @override
  bool shouldRepaint(AppMarkPainter o) => false;
}
