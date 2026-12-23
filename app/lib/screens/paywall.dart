import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/services.dart';
import '../ui/parts.dart';
import '../ui/theme.dart';
import 'legal.dart';
import 'open.dart';
import 'words.dart';

/// States the full price, the period, the renewal and what stays free.
class PaywallPage extends StatefulWidget {
  const PaywallPage({super.key});
  @override
  State<PaywallPage> createState() => _PaywallPageState();
}

class _PaywallPageState extends State<PaywallPage> {
  List<Offer>? _offers;
  String? _picked, _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final shop = Scope.read(context).shop;
    if (!shop.available || shop.premium) return;
    setState(() => _error = null);
    try {
      final o = await shop.offers();
      if (!mounted) return;
      setState(() {
        _offers = o;
        _picked = o.firstOrNull?.id;
        if (o.isEmpty) _error = 'Abonelikler şu an yüklenemiyor.';
      });
    } on AppError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _go({bool restore = false}) async {
    final s = Scope.read(context);
    setState(() => _busy = true);
    String? message;
    try {
      String? id;
      try {
        id = await s.cloud.ensureUserId();
      } on AppError {
        id = null; // Offline accounts must never block a purchase.
      }
      final ok = restore ? await s.shop.restore(id) : await s.shop.buy(_picked!, id);
      if (ok) {
        await s.downloadMissingDeck();
        message = 'Premium açık. İyi çalışmalar.';
      } else if (restore) {
        message = 'Bu mağaza hesabında etkin bir abonelik bulunamadı.';
      }
    } on AppError catch (e) {
      message = e.message;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (message != null) await note(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final s = Scope.of(context), ice = Ice.of(context), offers = _offers ?? const <Offer>[], picked = offers.where((o) => o.id == _picked).firstOrNull;
    Widget perk(IconData i, String t, String d, {bool last = false}) => ListRow(leading: IconTile(i, Ice.button), title: t, subtitle: d, last: last);
    return SubPage(
      title: 'Premium',
      footer: s.shop.premium || picked == null
          ? null
          : Column(mainAxisSize: MainAxisSize.min, children: [
              PrimaryButton('Abone Ol: ${picked.price} / ${picked.period}', busy: _busy, onTap: _go),
              LinkButton('Satın almayı geri yükle', onTap: _busy ? null : () => _go(restore: true)),
            ]),
      children: [
        Text(s.shop.premium ? 'Premium açık. Desteğin için teşekkürler.' : 'Ücretsiz sürümde tekrarların her zaman sınırsız. Premium şunları ekler:', style: T.body.on(ice.ink2)),
        Frost(
          child: Column(children: [
            perk(CupertinoIcons.rectangle_fill_on_rectangle_fill, 'Sınırsız yeni kelime', 'Ücretsiz sürümde günde 15'),
            perk(CupertinoIcons.book_fill, 'Fen ve sosyal bilimler setleri', 'YÖKDİL Fen ve YÖKDİL Sosyal için'),
            perk(CupertinoIcons.arrow_2_circlepath, 'Zayıf kelime turları', 'Yalnız seni zorlayanlarla çalış', last: true),
          ]),
        ),
        if (s.shop.premium)
          LinkButton('Aboneliği yönet', onTap: () => launchUrl(Uri.parse(isApple ? 'https://apps.apple.com/account/subscriptions' : 'https://play.google.com/store/account/subscriptions'), mode: LaunchMode.externalApplication))
        else if (!s.shop.available)
          Frost(padding: const EdgeInsets.all(20), child: Text('Satın alma henüz açılmadı. Açılana kadar günlük kelime sınırı uygulanmıyor.', style: T.body.on(ice.ink)))
        else if (_error != null)
          Column(children: [Text(_error!, textAlign: TextAlign.center, style: T.body.on(ice.ink2)), LinkButton('Tekrar dene', onTap: _load)])
        else if (_offers == null)
          Text('Fiyatlar yükleniyor…', textAlign: TextAlign.center, style: T.body.on(ice.ink2))
        else ...[
          Frost(
            child: Column(children: [
              for (final o in offers)
                ListRow(
                  title: '${o.title} abonelik',
                  titleBold: o.id == _picked,
                  value: '${o.price} / ${o.period}',
                  selected: o.id == _picked,
                  trailing: Icon(o.id == _picked ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.circle, size: 24, color: o.id == _picked ? ice.tint : ice.ink3),
                  last: o == offers.last,
                  onTap: () => setState(() => _picked = o.id),
                ),
            ]),
          ),
          Text(
              'Abonelik her dönem sonunda aynı süre için kendiliğinden yenilenir ve ücret ${isApple ? 'Apple' : 'Google Play'} hesabından alınır. '
              'Yenilenmemesi için dönem bitmeden en az 24 saat önce mağaza hesabından iptal et. Uygulama abonelik olmadan da kullanılır.',
              style: T.note.on(ice.ink2)),
          Row(children: [
            Expanded(child: LinkButton('Kullanım koşulları', onTap: () => push(context, const LegalPage(LegalDoc.kosullar)))),
            Expanded(child: LinkButton('Gizlilik politikası', onTap: () => push(context, const LegalPage(LegalDoc.gizlilik)))),
          ]),
        ],
      ],
    );
  }
}
