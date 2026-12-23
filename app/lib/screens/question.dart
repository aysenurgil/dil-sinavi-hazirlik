import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

import '../logic/questions.dart';
import '../ui/parts.dart';
import '../ui/theme.dart';

/// Three answers. Once one is picked, the right one turns blue and a wrong pick red.
class OptionList extends StatelessWidget {
  const OptionList(this.question, {super.key, required this.picked, required this.onPick});
  final Question question;
  final int? picked;
  final void Function(int) onPick;

  @override
  Widget build(BuildContext context) {
    final ice = Ice.of(context), q = question, english = q.ask == Ask.meaning ? null : const Locale('en', 'GB');
    const white = Color(0xFFFFFFFF);
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: ColoredBox(
        color: ice.fill,
        child: Column(children: [
          for (final (i, text) in q.options.indexed)
            () {
              final ok = picked != null && i == q.right, bad = picked == i && i != q.right;
              return Tap(
                onTap: picked == null ? () => onPick(i) : null,
                shrink: false,
                radius: 0,
                child: AnimatedContainer(
                  duration: Duration(milliseconds: still(context) ? 0 : 220),
                  curve: Curves.easeOut,
                  constraints: const BoxConstraints(minHeight: 56),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  decoration: BoxDecoration(
                    color: ok ? Ice.button : bad ? Ice.danger : null,
                    border: i == q.options.length - 1 ? null : Border(bottom: BorderSide(color: ice.line, width: .5)),
                  ),
                  child: Row(children: [
                    Expanded(child: Text(text, locale: english, style: (ok || bad ? T.headline : T.body).on(ok || bad ? white : ice.ink))),
                    if (ok || bad) Icon(ok ? CupertinoIcons.checkmark_alt : CupertinoIcons.xmark, size: 20, color: white, semanticLabel: ok ? 'doğru' : 'yanlış'),
                  ]),
                ),
              );
            }(),
        ]),
      ),
    );
  }
}

/// The sentence with its gap; the word fills it once the question is answered.
class GapSentence extends StatelessWidget {
  const GapSentence(this.question, {super.key, required this.filled});
  final Question question;
  final bool filled;
  @override
  Widget build(BuildContext context) {
    final ice = Ice.of(context), q = question, style = T.title.on(ice.ink).copyWith(fontSize: 21, height: 1.4, fontWeight: FontWeight.w500, letterSpacing: 0);
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: q.before),
        TextSpan(text: filled ? q.options[q.right] : '\u2009_______\u2009', style: TextStyle(color: ice.tint, fontWeight: FontWeight.w700)),
        TextSpan(text: q.after),
      ]),
      locale: const Locale('en', 'GB'),
      semanticsLabel: filled ? null : '${q.before} boşluk ${q.after}',
      style: style,
    );
  }
}
