import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons, CupertinoTextField;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../data/backup.dart';
import '../services/services.dart';
import '../ui/parts.dart';
import '../ui/theme.dart';
import 'exam.dart';
import 'legal.dart';
import 'open.dart';
import 'words.dart';

/// E-mail and a one-time code. There is no password to steal or forget.
class SignInPage extends StatefulWidget {
  const SignInPage({super.key});
  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _email = TextEditingController(), _code = TextEditingController();
  bool _sent = false, _busy = false;
  String? _error;
  DateTime _next = DateTime(2000);

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() job) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await job();
    } on AppError catch (e) {
      _error = e.message;
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _send() async {
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$').hasMatch(_email.text.trim())) return setState(() => _error = 'E-posta adresini kontrol et.');
    final wait = _next.difference(DateTime.now()).inSeconds;
    if (wait > 0) return setState(() => _error = 'Yeni kod için $wait saniye bekle.');
    await _run(() async {
      await Scope.read(context).cloud.sendCode(_email.text);
      _sent = true;
      _next = DateTime.now().add(const Duration(seconds: 60));
    });
  }

  Future<void> _verify() => _run(() async {
        final s = Scope.read(context), nav = Navigator.of(context);
        await s.cloud.verify(_email.text, _code.text);
        await s.syncNow();
        if (mounted) nav.pop();
      });

  Widget _field(TextEditingController c, String hint, {bool code = false}) {
    final ice = Ice.of(context);
    return CupertinoTextField(
      controller: c,
      placeholder: hint,
      autofocus: true,
      style: (code ? T.number : T.body).on(ice.ink).copyWith(letterSpacing: code ? 8 : null),
      placeholderStyle: T.body.on(ice.ink2),
      textAlign: code ? TextAlign.center : TextAlign.start,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(color: ice.card, borderRadius: BorderRadius.circular(26), border: Border.all(color: _error == null ? ice.edge : ice.no)),
      keyboardType: code ? TextInputType.number : TextInputType.emailAddress,
      textInputAction: TextInputAction.done,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: [code ? AutofillHints.oneTimeCode : AutofillHints.email],
      inputFormatters: [if (code) FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(code ? 8 : 200)],
      onSubmitted: (_) => code ? _verify() : _send(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ice = Ice.of(context);
    return SubPage(title: _sent ? 'Kodu yaz' : 'Giriş yap', footer: PrimaryButton(_sent ? 'Onayla' : 'Kod Gönder', busy: _busy, onTap: _sent ? _verify : _send), children: [
      Text(
          _sent
              ? '${_email.text.trim()} adresine bir kod gönderdik. Birkaç dakika sürebilir, istenmeyen klasörüne de bak.'
              : 'E-postana tek kullanımlık bir kod göndeririz. Parola yok. İlerlemen yedeklenir, ligde yarışabilirsin.',
          style: T.body.on(ice.ink2)),
      _sent ? _field(_code, 'Kod', code: true) : _field(_email, 'E-posta adresin'),
      if (_error != null) Semantics(liveRegion: true, child: Text(_error!, style: T.sub.on(ice.no))),
      if (_sent)
        LinkButton('Yeni kod gönder', onTap: _busy ? null : _send)
      else
        Wrap(children: [
          Text('Devam etmeden önce okuyabilirsin: ', style: T.note.on(ice.ink2)),
          LinkButton('Aydınlatma metni', onTap: () => push(context, const LegalPage(LegalDoc.aydinlatma))),
        ]),
    ]);
  }
}

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});
  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  String? _nickname;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadName());
  }

  Future<void> _loadName({bool roll = false}) async {
    final s = Scope.read(context);
    if (!s.cloud.signedIn) return;
    try {
      final n = await s.cloud.nickname(roll: roll);
      if (mounted) setState(() => _nickname = n);
    } on AppError catch (e) {
      if (mounted && roll) await note(context, e.message);
    }
  }

  Future<void> _try(Future<void> Function() job, String done) async {
    if (_busy) return;
    setState(() => _busy = true);
    var message = done;
    try {
      await job();
    } on AppError catch (e) {
      message = e.message;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _nickname = null;
    });
    await note(context, message);
  }

  Future<void> _export() async {
    final s = Scope.read(context), box = context.findRenderObject() as RenderBox?;
    await s.files.share('dil-sinavi-yedek.json', s.exportJson(), box == null ? null : box.localToGlobal(Offset.zero) & const Size(1, 1));
  }

  Future<void> _delete() async {
    final s = Scope.read(context), account = s.cloud.userId != null;
    final sure = await sheet<bool>(
      context,
      title: account ? 'Hesabın silinsin mi?' : 'Verilerin silinsin mi?',
      child: (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 6, children: [
        Text(
            '${account ? 'Hesabın, e-posta adresin, ' : ''}tekrar geçmişin, serin, puanların ve favorilerin ${account ? 'sunucudan ve ' : ''}bu telefondan kalıcı olarak silinir. Geri alınamaz.'
            '${s.shop.available ? '\n\nEtkin bir aboneliğin varsa onu ayrıca mağazadan iptal etmelisin.' : ''}',
            style: T.body.on(Ice.of(c).ink2)),
        const SizedBox(height: 8),
        PrimaryButton('Vazgeç', onTap: () => Navigator.of(c).pop(false)),
        LinkButton('Kalıcı olarak sil', danger: true, onTap: () => Navigator.of(c).pop(true)),
      ]),
    );
    if (sure ?? false) await _try(s.deleteAccount, account ? 'Hesabın ve verilerin silindi.' : 'Verilerin silindi.');
  }

  @override
  Widget build(BuildContext context) {
    final s = Scope.of(context), ice = Ice.of(context), c = s.cloud;
    return SubPage(title: c.available ? 'Hesap' : 'Verilerim', children: [
      if (!c.available)
        Text('İlerlemen yalnız bu telefonda tutulur, bize gelmez. Telefon değiştirmeden önce yedeğini al, yenisinde geri yükle.', style: T.body.on(ice.ink2))
      else if (!c.signedIn)
        Frost(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 14, children: [
            Text('İlerlemen yalnız bu telefonda. Giriş yaparsan yedeklenir, başka cihazda kaldığın yerden sürer.', style: T.body.on(ice.ink2)),
            PrimaryButton('Giriş Yap', onTap: () => push(context, const SignInPage())),
          ]),
        )
      else
        Frost(
          child: Column(children: [
            ListRow(title: 'E-posta', subtitle: c.email),
            ListRow(title: 'Ligdeki adın', subtitle: 'Rastgele üretilir. Değiştirmek için dokun.', value: _nickname ?? '…', chevron: false, onTap: () => _loadName(roll: true)),
            ListRow(
                title: 'Yedekleme',
                subtitle: s.syncError,
                value: s.syncing ? 'Sürüyor' : s.syncError == null ? 'Güncel' : 'Tekrar dene',
                chevron: false,
                last: true,
                onTap: s.syncNow),
          ]),
        ),
      Frost(
        child: Column(children: [
          ListRow(leading: const IconTile(CupertinoIcons.square_arrow_up, Ice.button), title: c.available ? 'Verilerimi indir' : 'Yedek al', onTap: _export),
          if (!c.signedIn) ListRow(leading: const IconTile(CupertinoIcons.square_arrow_down, Color(0xFF2E7D6B)), title: 'Yedekten geri yükle', onTap: () => restoreBackup(context)),
          if (c.signedIn) ListRow(leading: const IconTile(CupertinoIcons.arrow_right_square, Color(0xFF5B6B80)), title: 'Çıkış yap', subtitle: 'İlerlemen yedeklenir ve bu telefondan kalkar.', chevron: false, onTap: () => _try(s.signOut, 'Çıkış yapıldı.')),
          ListRow(leading: const IconTile(CupertinoIcons.trash_fill, Ice.danger), title: c.userId != null ? 'Hesabımı sil' : 'Verilerimi sil', last: true, onTap: _delete),
        ]),
      ),
      if (_busy) Text('Bekle…', textAlign: TextAlign.center, style: T.sub.on(ice.ink2)),
    ]);
  }
}

/// Reads a backup the user picks, shows what is in it, and replaces this phone's progress if they agree.
Future<void> restoreBackup(BuildContext context) async {
  final s = Scope.read(context);
  final Backup b;
  try {
    final text = await s.files.open();
    if (text == null) return;
    b = Backup.read(text);
  } on AppError catch (e) {
    if (context.mounted) await note(context, e.message);
    return;
  } on FormatException {
    if (context.mounted) await note(context, 'Bu dosya geçerli bir Dil Sınavı Hazırlık yedeği değil. Telefonundaki ilerleme değişmedi.');
    return;
  }
  if (!context.mounted) return;
  final here = s.cards.length;
  final sure = await sheet<bool>(
    context,
    title: 'Yedek yüklensin mi?',
    child: (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 6, children: [
      Text(
          'Yedekte ${thousands(b.cards.length)} kelime ve ${thousands(b.xp)} XP var.'
          '${here == 0 ? '' : ' Bu telefondaki ${thousands(here)} kelimelik ilerlemenin yerine geçer. Geri alınamaz.'}',
          style: T.body.on(Ice.of(c).ink2)),
      const SizedBox(height: 8),
      PrimaryButton('Yedeği Yükle', onTap: () => Navigator.of(c).pop(true)),
      LinkButton('Vazgeç', onTap: () => Navigator.of(c).pop(false)),
    ]),
  );
  if (!(sure ?? false)) return;
  s.restore(b);
  if (context.mounted) await note(context, 'Yedeğin yüklendi.');
}
