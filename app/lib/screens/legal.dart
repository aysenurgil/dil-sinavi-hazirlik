import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../ui/parts.dart';
import '../ui/theme.dart';
import 'open.dart';

/// The same files build the public web pages (see web/build.py).
enum LegalDoc {
  gizlilik('Gizlilik politikası'), kosullar('Kullanım koşulları'), aydinlatma('Aydınlatma metni'), kaynaklar('İçerik ve kaynaklar'), destek('Destek');

  const LegalDoc(this.title);
  final String title;
}

class LegalIndex extends StatelessWidget {
  const LegalIndex({super.key});
  @override
  Widget build(BuildContext context) {
    // Without a server no personal data is processed, so there is nothing to give notice of.
    final docs = [for (final d in LegalDoc.values) if (d != LegalDoc.aydinlatma || Scope.of(context).cloud.available) d];
    return SubPage(title: 'Yasal', children: [
      Frost(child: Column(children: [for (final d in docs) ListRow(title: d.title, last: d == docs.last, onTap: () => push(context, LegalPage(d)))])),
    ]);
  }
}

class LegalPage extends StatefulWidget {
  const LegalPage(this.doc, {super.key});
  final LegalDoc doc;
  @override
  State<LegalPage> createState() => _LegalPageState();
}

class _LegalPageState extends State<LegalPage> {
  late final _text = rootBundle.loadString('assets/legal/${widget.doc.name}.md');

  @override
  Widget build(BuildContext context) {
    final ice = Ice.of(context);
    return SubPage(title: widget.doc.title, children: [
      FutureBuilder(
        future: _text,
        builder: (_, snap) => Frost(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 10, children: [
            for (final line in (snap.data ?? '').split('\n').where((l) => l.trim().isNotEmpty && !l.startsWith('# ')))
              if (line.startsWith('## '))
                Padding(padding: const EdgeInsets.only(top: 8), child: Semantics(header: true, child: Text(line.substring(3), style: T.headline.on(ice.ink))))
              else if (line.startsWith('- '))
                Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8, children: [Text('•', style: T.sub.on(ice.ink2)), Expanded(child: Text(line.substring(2), style: T.sub.on(ice.ink)))])
              else
                Text(line, style: T.sub.on(ice.ink)),
          ]),
        ),
      ),
    ]);
  }
}
