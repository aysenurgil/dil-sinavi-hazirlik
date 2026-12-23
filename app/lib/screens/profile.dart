import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons, CupertinoSwitch;
import 'package:material_ui/material_ui.dart' show showLicensePage;
import 'package:flutter/widgets.dart';

import '../logic/rules.dart';
import '../logic/store.dart';
import '../ui/parts.dart';
import '../ui/theme.dart';
import 'account.dart';
import 'exam.dart';
import 'legal.dart';
import 'open.dart';
import 'words.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Scope.of(context), ice = Ice.of(context), l = levelFor(s.totalXp);
    return Panes(left: [
      Semantics(header: true, child: Text('Profil', style: T.large.on(ice.ink))),
      Frost(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
        child: MergeSemantics(
          child: Row(spacing: 16, children: [
            ExcludeSemantics(
              child: Container(
                width: 62,
                height: 62,
                alignment: Alignment.center,
                decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF5E9BE6), Color(0xFF2A66BE)])),
                child: Text('${l.level}', textScaler: TextScaler.noScaling, style: T.title.on(const Color(0xFFFFFFFF)).copyWith(fontSize: 26)),
              ),
            ),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Seviye ${l.level}', style: T.title.on(ice.ink)),
                Text('Seviye ${l.level + 1} için ${thousands(l.cost - l.into)} XP kaldı', style: T.note.on(ice.ink2)),
                const SizedBox(height: 9),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: Container(height: 6, color: ice.fill, alignment: Alignment.centerLeft, child: FractionallySizedBox(widthFactor: l.into / l.cost, child: ColoredBox(color: ice.tint, child: const SizedBox.expand()))),
                ),
              ]),
            ),
          ]),
        ),
      ),
      Frost(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 14, children: [
          Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text('Ödüller', style: T.headline.on(ice.ink))),
          for (var r = 0; r < 2; r++)
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final b in s.badges.skip(r * 3).take(3)) Expanded(child: _BadgeView(b))]),
        ]),
      ),
    ], right: [
      Frost(
        child: Column(children: [
          ListRow(leading: const IconTile(CupertinoIcons.calendar, Color(0xFFE5484D)), title: 'Sınavım', value: s.exam.title, onTap: () => openExam(context)),
          ListRow(leading: const IconTile(CupertinoIcons.book_fill, Color(0xFF2E7D6B)), title: 'Kelimelerim', onTap: () => openWords(context, WordFilter.all)),
          ListRow(leading: const IconTile(CupertinoIcons.bell_fill, Ice.danger), title: 'Hatırlatma', value: s.reminder == null ? 'Kapalı' : clock(s.reminder!), onTap: () => _reminder(context, s)),
          if (s.shop.available) ListRow(leading: const IconTile(CupertinoIcons.star_fill, Ice.button), title: 'Premium', value: s.shop.premium ? 'Açık' : null, onTap: () => openPaywall(context)),
          ListRow(leading: const IconTile(CupertinoIcons.person_crop_circle_fill, Color(0xFF4A5BC0)), title: s.cloud.available ? 'Hesap' : 'Verilerim', value: !s.cloud.available ? null : s.cloud.signedIn ? 'Yedekleniyor' : 'Giriş yapılmadı', onTap: () => push(context, const AccountPage())),
          ListRow(leading: const IconTile(CupertinoIcons.gear_solid, Color(0xFF5B6B80)), title: 'Ayarlar', last: true, onTap: () => push(context, const SettingsPage())),
        ]),
      ),
    ]);
  }

  Future<void> _reminder(BuildContext context, Store s) async {
    const times = [8 * 60, 12 * 60 + 30, 18 * 60, 20 * 60, 21 * 60 + 30];
    final pick = await sheet<int>(
      context,
      title: 'Hatırlatma',
      child: (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 14, children: [
        Text('Günde en çok bir bildirim. Hedefini tamamladığın gün gelmez.', style: T.sub.on(Ice.of(c).ink2)),
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: ColoredBox(
            color: Ice.of(c).fill,
            child: Column(children: [
              ListRow(title: 'Kapalı', titleBold: s.reminder == null, selected: s.reminder == null, chevron: false, minHeight: 52, onTap: () => Navigator.of(c).pop(-1)),
              for (final t in times) ListRow(title: clock(t), titleBold: s.reminder == t, selected: s.reminder == t, chevron: false, minHeight: 52, last: t == times.last, onTap: () => Navigator.of(c).pop(t)),
            ]),
          ),
        ),
      ]),
    );
    if (pick == null) return;
    final ok = await s.setReminder(pick < 0 ? null : pick);
    if (!ok && context.mounted) await note(context, 'Bildirim izni kapalı. Telefonun ayarlarından bu uygulama için bildirimleri açabilirsin.');
  }
}

class _BadgeView extends StatelessWidget {
  const _BadgeView(this.b);
  final Badge b;
  @override
  Widget build(BuildContext context) {
    final ice = Ice.of(context);
    return Semantics(
      label: '${b.label}, ${b.earned ? 'kazanıldı' : 'henüz kazanılmadı'}',
      excludeSemantics: true,
      child: Column(spacing: 8, children: [
        Container(
          width: 68,
          height: 68,
          alignment: Alignment.center,
          decoration: b.earned
              ? const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFEAF4FF), Color(0xFF86B4EA)]),
                  boxShadow: [BoxShadow(color: Color(0x33285A9A), blurRadius: 12, offset: Offset(0, 5))])
              : BoxDecoration(shape: BoxShape.circle, color: ice.fill),
          child: Text(b.mark, textScaler: TextScaler.noScaling, style: T.headline.on(b.earned ? const Color(0xFF0B2A57) : ice.ink2).copyWith(fontSize: 20)),
        ),
        Text(b.label, textAlign: TextAlign.center, style: T.note.on(b.earned ? ice.ink : ice.ink2)),
      ]),
    );
  }
}

class SwitchRow extends StatelessWidget {
  const SwitchRow({super.key, required this.title, required this.value, required this.onChanged, this.subtitle, this.last = false});
  final String title;
  final String? subtitle;
  final bool value, last;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) => MergeSemantics(child: ListRow(title: title, subtitle: subtitle, last: last, trailing: CupertinoSwitch(value: value, activeTrackColor: Ice.button, onChanged: onChanged)));
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Scope.of(context);
    return SubPage(title: 'Ayarlar', children: [
      Frost(
        child: Column(children: [
          SwitchRow(title: 'Titreşim', value: s.haptics, onChanged: s.setHaptics, last: !s.cloud.available),
          if (s.cloud.available) SwitchRow(title: 'Lige katıl', subtitle: 'Kapalıyken adın hiçbir sıralamada görünmez.', value: s.inLeague, onChanged: s.setInLeague, last: true),
        ]),
      ),
      const GoalPicker(),
      Frost(
        child: Column(children: [
          ListRow(title: 'Gizlilik ve yasal bilgiler', onTap: () => push(context, const LegalIndex())),
          ListRow(title: 'Açık kaynak lisansları', last: true, onTap: () => showLicensePage(context: context, applicationName: 'Dil Sınavı Hazırlık')),
        ]),
      ),
    ]);
  }
}
