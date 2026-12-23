import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons, CupertinoSwitch, CupertinoTextField;
import 'package:material_ui/material_ui.dart' show showLicensePage;
import 'package:flutter/services.dart';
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
        child: Tap(
          onTap: () => sheet<void>(context, title: 'Profilin', child: (_) => const _EditProfile()),
          shrink: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
            child: Row(spacing: 16, children: [
              Avatar(s.avatar, 62),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.name ?? 'Adını ekle', style: T.title.on(s.name == null ? ice.tint : ice.ink)),
                  const SizedBox(height: 2),
                  Text('Seviye ${l.level}', style: T.sub.bold.on(ice.ink)),
                  Text('Sonraki için ${thousands(l.cost - l.into)} XP kaldı', style: T.note.on(ice.ink2)),
                  const SizedBox(height: 9),
                  ExcludeSemantics(child: ProgressBar(value: l.into / l.cost, label: '')),
                ]),
              ),
              Icon(CupertinoIcons.chevron_right, size: 16, color: ice.ink3),
            ]),
          ),
        ),
      ),
      Frost(
        padding: const EdgeInsets.fromLTRB(12, 18, 12, 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 18, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Metric(thousands(s.cards.length), 'kelime')),
            Expanded(child: Metric('${s.longestStreak}', 'en uzun seri')),
            Expanded(child: Metric('${s.studyDays}', 'çalışma günü')),
          ]),
          const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: _Calendar()),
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
      Frost(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 14, children: [
          Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text('Ödüller', style: T.headline.on(ice.ink))),
          for (var r = 0; r < 4; r++)
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final b in s.badges.skip(r * 3).take(3)) Expanded(child: _BadgeView(b))]),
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

// ---------- Name and picture ----------

/// Kept on this phone. The order is saved, so new pictures go to the end.
const avatars = <(IconData, String, Color, Color)>[
  (CupertinoIcons.snow, 'Kar', Color(0xFF5E9BE6), Color(0xFF2A66BE)),
  (CupertinoIcons.flame_fill, 'Alev', Color(0xFFF08A3C), Color(0xFFC2410C)),
  (CupertinoIcons.star_fill, 'Yıldız', Color(0xFFD9A52E), Color(0xFF9A6412)),
  (CupertinoIcons.tree, 'Ağaç', Color(0xFF4FA88F), Color(0xFF1F6B58)),
  (CupertinoIcons.moon_stars_fill, 'Ay', Color(0xFF7583D9), Color(0xFF3B47A3)),
  (CupertinoIcons.heart_fill, 'Kalp', Color(0xFFE77A95), Color(0xFFB4304F)),
  (CupertinoIcons.rocket_fill, 'Roket', Color(0xFF9B7BD8), Color(0xFF5F3FA6)),
  (CupertinoIcons.paw, 'Pati', Color(0xFF8A99AC), Color(0xFF46566B)),
];

class Avatar extends StatelessWidget {
  const Avatar(this.index, this.size, {super.key});
  final int index;
  final double size;
  @override
  Widget build(BuildContext context) {
    final (icon, _, a, b) = avatars[index % avatars.length];
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [a, b])),
        child: Icon(icon, size: size * .5, color: const Color(0xFFFFFFFF)),
      ),
    );
  }
}

class _EditProfile extends StatefulWidget {
  const _EditProfile();
  @override
  State<_EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends State<_EditProfile> {
  late final _name = TextEditingController(text: Scope.read(context).name);
  late int _picture = Scope.read(context).avatar % avatars.length;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    Scope.read(context).setProfile(_name.text, _picture);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final ice = Ice.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 16, children: [
      CupertinoTextField(
        controller: _name,
        placeholder: 'Adın',
        style: T.body.on(ice.ink),
        placeholderStyle: T.body.on(ice.ink2),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(color: ice.card, borderRadius: BorderRadius.circular(26), border: Border.all(color: ice.edge)),
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        inputFormatters: [LengthLimitingTextInputFormatter(20)],
        onSubmitted: (_) => _save(),
      ),
      Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 320), child: Wrap(alignment: WrapAlignment.center, spacing: 12, runSpacing: 12, children: [
        for (final (i, a) in avatars.indexed)
          Tap(
            onTap: () => setState(() => _picture = i),
            label: a.$2,
            selected: i == _picture,
            radius: 33,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: i == _picture ? ice.tint : const Color(0x00000000), width: 3)),
              child: Avatar(i, 52),
            ),
          ),
      ]))),
      Text('Adın ve simgen yalnız bu telefonda görünür.', textAlign: TextAlign.center, style: T.note.on(ice.ink2)),
      PrimaryButton('Kaydet', onTap: _save),
    ]);
  }
}

/// The last twelve weeks, one square a day, Monday on top.
class _Calendar extends StatelessWidget {
  const _Calendar();
  static const _weeks = 12;
  @override
  Widget build(BuildContext context) {
    final s = Scope.of(context), ice = Ice.of(context), first = s.today - weekdayOf(s.today) - (_weeks - 1) * 7;
    final studied = s.days.entries.where((e) => e.key >= first && e.value.words > 0).length;
    Color colour(int day) {
      if (day > s.today) return const Color(0x00000000);
      final d = s.days[day];
      return d == null || d.words == 0 ? ice.fill : d.complete ? ice.tint : ice.mid;
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 10, children: [
      Text('Son $_weeks haftada $studied gün çalıştın', style: T.sub.bold.on(ice.ink)),
      ExcludeSemantics(
        child: Row(spacing: 4, children: [
          for (var w = 0; w < _weeks; w++)
            Expanded(
              child: Column(spacing: 4, children: [
                for (var d = 0; d < 7; d++)
                  AspectRatio(
                    aspectRatio: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colour(first + w * 7 + d),
                        borderRadius: BorderRadius.circular(6),
                        border: first + w * 7 + d == s.today ? Border.all(color: ice.tint, width: 1.5) : null,
                      ),
                    ),
                  ),
              ]),
            ),
        ]),
      ),
      Text('En belirgin kareler, hedefini tamamladığın günler.', style: T.note.on(ice.ink2)),
    ]);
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
          padding: const EdgeInsets.all(8),
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(b.mark, textScaler: TextScaler.noScaling, style: T.headline.on(b.earned ? const Color(0xFF0B2A57) : ice.ink2).copyWith(fontSize: 20))),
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
          SwitchRow(title: 'Titreşim', value: s.haptics, onChanged: s.setHaptics),
          SwitchRow(title: 'Sade görünüm', subtitle: 'Bulanıklığı ve geçiş efektlerini kapatır. Eski telefonlarda daha akıcıdır.', value: s.simple, onChanged: s.setSimple, last: !s.cloud.available),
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
