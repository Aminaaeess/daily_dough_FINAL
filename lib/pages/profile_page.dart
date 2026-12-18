import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../data/fitness_repository.dart';
import '../data/stats.dart';
import '../services/photos.dart';
import '../theme/app_theme.dart';
import '../utils/settings.dart';
import '../widgets/glass.dart';
import 'awards_page.dart';
import 'body_page.dart';
import 'friends_page.dart';
import 'library_page.dart';
import 'onboarding_page.dart';
import 'overview_page.dart';
import 'plan_page.dart';
import 'saved_page.dart';

class ProfilePage extends StatelessWidget {
  ProfilePage({super.key, required this.onOpenTab, required this.onOpenFriends});
  final ValueChanged<int> onOpenTab;
  final VoidCallback onOpenFriends;

  @override
  Widget build(BuildContext context) {
    final repo = FitnessRepository.instance;
    final top = MediaQuery.paddingOf(context).top;
    return AppBackground(
      child: ListenableBuilder(
        listenable: Listenable.merge([repo.profileVN, repo.sessionsVN, repo.weightsVN, Settings.sound, Settings.darkMode]),
        builder: (context, _) {
          final user = repo.user;
          final name = repo.displayName;
          final month = Stats(repo.sessionsVN.value).countInMonth(DateTime.now());
          return ListView(
            padding: EdgeInsets.fromLTRB(24, top + 16, 24, 130),
            children: [
              Row(children: [
                SizedBox(width: 52),
                Expanded(child: Text('Профайл', textAlign: TextAlign.center, style: Txt.navTitle)),
                GlassIconButton(icon: Icons.edit_outlined, label: 'Нэр засах', onTap: () => _editName(context, name)),
              ]),
              SizedBox(height: 18),
              SizedBox(
                height: 214,
                child: Stack(alignment: Alignment.bottomCenter, children: [
                  Positioned(top: 0, left: 0, right: 0, height: 150, child: _cover(repo)),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Semantics(
                      button: true,
                      label: 'Профайл зураг солих',
                      child: GestureDetector(
                        onTap: () => _changePhoto(context),
                        child: Stack(children: [
                          Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: AppTheme.surface, width: 4),
                              boxShadow: [BoxShadow(color: AppTheme.shadow, blurRadius: 26, offset: Offset(0, 10))],
                            ),
                            child: (repo.profileVN.value['photoId'] as String? ?? '').isNotEmpty
                                ? PhotoBox(repo.profileVN.value['photoId'] as String, size: 128, circle: true)
                                : (user.photoURL ?? '').isNotEmpty
                                ? MediaBox(url: user.photoURL!, width: 128, height: 128, circle: true, label: '')
                                : InitialAvatar(name, size: 128, color: AppTheme.yellowLight),
                          ),
                          Positioned(
                            right: 2,
                            bottom: 2,
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(color: AppTheme.yellow, shape: BoxShape.circle, border: Border.all(color: AppTheme.surface, width: 3)),
                              child: Icon(Icons.photo_camera_rounded, size: 18, color: AppTheme.onAccent),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ]),
              ),
              SizedBox(height: 14),
              Text(name, textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
              Text(user.email ?? '', textAlign: TextAlign.center, style: Txt.sub.copyWith(fontSize: 14)),
              SizedBox(height: 24),
              Container(
                height: 72,
                padding: EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color: AppTheme.yellow,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [BoxShadow(color: AppTheme.yellow.withValues(alpha: .5), blurRadius: 24, offset: Offset(0, 10))],
                ),
                child: Row(children: [
                  Icon(Icons.fitness_center_rounded, size: 24, color: AppTheme.onAccent),
                  SizedBox(width: 12),
                  Expanded(child: Text('$month', style: Txt.num.copyWith(fontSize: 28, color: AppTheme.onAccent))),
                  Text('Энэ сарын дасгал', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.onAccent)),
                ]),
              ),
              SizedBox(height: 24),
              _row(Icons.group_outlined, 'Найзууд', trailing: '${repo.following.length}', onTap: () => push(context, FriendsPage())),
              _row(Icons.insert_chart_outlined_rounded, 'Статистик', onTap: () => push(context, OverviewPage())),
              _row(Icons.menu_book_outlined, 'Дасгалын сан', onTap: () => push(context, LibraryPage())),
              _row(Icons.badge_outlined, 'Миний мэдээлэл', trailing: 'нас, өндөр, зорилго', onTap: () => push(context, OnboardingPage(editing: true))),
              _row(Icons.monitor_weight_outlined, 'Жин ба бие',
                  trailing: repo.weightsVN.value.isEmpty ? null : '${repo.weightsVN.value.last.kg.toStringAsFixed(1)} кг',
                  onTap: () => push(context, BodyPage())),
              _row(Icons.event_note_outlined, '7 хоногийн төлөвлөгөө', trailing: '${repo.plan.length} өдөр', onTap: () => push(context, PlanPage())),
              _row(Icons.emoji_events_outlined, 'Шагнал ба тэргүүлэгчид', onTap: () => push(context, AwardsPage())),
              _row(Icons.bookmark_border_rounded, 'Хадгалсан дасгал', trailing: '${repo.favorites.length}',
                  onTap: () => push(context, SavedPage(onOpenWorkouts: () => onOpenTab(1)))),
              _row(
                AppTheme.dark ? Icons.dark_mode_rounded : Icons.light_mode_outlined,
                'Харанхуй горим',
                trailing: switch (Settings.darkMode.value) { null => 'Утасны тохиргоо', true => 'Асаалттай', false => 'Унтраалттай' },
                onTap: () => _pickTheme(context),
              ),
              Padding(
                padding: EdgeInsets.only(bottom: 14),
                child: Glass(
                  radius: 22,
                  height: 64,
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Row(children: [
                    Icon(Icons.music_note_outlined, size: 22),
                    SizedBox(width: 14),
                    Expanded(child: Text('Дуу', style: Txt.item)),
                    Switch(
                      value: Settings.sound.value,
                      activeTrackColor: AppTheme.yellow,
                      thumbColor: WidgetStatePropertyAll(AppTheme.ink),
                      onChanged: Settings.setSound,
                    ),
                  ]),
                ),
              ),
              if (kDebugMode)
                _row(
                  Icons.science_outlined,
                  repo.profileVN.value['demoDays'] != null ? 'Жишээ өгөгдөл устгах' : 'Жишээ өгөгдөл нэмэх',
                  trailing: 'туршилт',
                  onTap: () => _demo(context, repo.profileVN.value['demoDays'] != null),
                  chevron: false,
                ),
              _row(Icons.logout_rounded, 'Гарах', onTap: () => _signOut(context), chevron: false),
            ],
          );
        },
      ),
    );
  }

  /// Strip of workout pictures behind the avatar.
  Widget _cover(FitnessRepository repo) {
    final pics = [
      for (final w in repo.workoutsVN.value)
        if (w.imageUrl.isNotEmpty) w.imageUrl,
    ].take(3).toList();
    return Container(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: Stack(fit: StackFit.expand, children: [
        Row(children: [
          for (final u in pics) Expanded(child: MediaBox(url: u, label: '', height: 150)),
          if (pics.isEmpty) Expanded(child: Container(color: AppTheme.yellowLight)),
        ]),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppTheme.yellow.withValues(alpha: .15), AppTheme.cream.withValues(alpha: .9)],
            ),
          ),
        ),
      ]),
    );
  }

  Widget _row(IconData icon, String title, {String? trailing, required VoidCallback onTap, bool chevron = true}) => Padding(
        padding: EdgeInsets.only(bottom: 14),
        child: Glass(
          radius: 22,
          height: 64,
          padding: EdgeInsets.symmetric(horizontal: 20),
          onTap: onTap,
          child: Row(children: [
            Icon(icon, size: 22),
            SizedBox(width: 14),
            Expanded(child: Text(title, style: Txt.item)),
            if (trailing != null) Text(trailing, style: Txt.sub.copyWith(fontSize: 14)),
            if (chevron) Icon(Icons.chevron_right_rounded),
          ]),
        ),
      );

  Future<void> _changePhoto(BuildContext context) async {
    final source = await askPhotoSource(context);
    if (source == null) return;
    try {
      final b = await Photos.pick(camera: source == 'camera', maxSide: 400);
      if (b == null) return;
      final id = await Photos.upload(b);
      await FitnessRepository.instance.updateProfile({'photoId': id});
      if (context.mounted) toast(context, 'Профайл зураг шинэчлэгдлээ');
    } catch (_) {
      if (context.mounted) toast(context, 'Зураг хадгалж чадсангүй');
    }
  }

  Future<void> _editName(BuildContext context, String current) async {
    final ctrl = TextEditingController(text: current);
    final v = await showDialog<String>(
      context: context,
      builder: (dctx) => AlertDialog(
        title: Text('Нэр засах'),
        content: TextField(controller: ctrl, autofocus: true, maxLength: 40, decoration: InputDecoration(hintText: 'Таны нэр')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dctx), child: Text('Болих')),
          FilledButton(onPressed: () => Navigator.pop(dctx, ctrl.text.trim()), child: Text('Хадгалах')),
        ],
      ),
    );
    ctrl.dispose();
    if (v == null || v.isEmpty) return;
    await FitnessRepository.instance.setName(v);
    if (context.mounted) toast(context, 'Нэр шинэчлэгдлээ');
  }

  void _pickTheme(BuildContext context) {
    final current = Settings.darkMode.value;
    Widget option(String title, IconData icon, bool? value, BuildContext sheet) => ListTile(
          leading: Icon(icon),
          title: Text(title),
          trailing: current == value ? Icon(Icons.check_rounded, color: AppTheme.ink) : null,
          onTap: () {
            Navigator.pop(sheet);
            Settings.setDarkMode(value);
          },
        );
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Харанхуй горим', style: Txt.h2),
          SizedBox(height: 8),
          option('Утасны тохиргоогоор', Icons.phone_iphone_rounded, null, sheet),
          option('Гэгээн', Icons.light_mode_outlined, false, sheet),
          option('Харанхуй', Icons.dark_mode_rounded, true, sheet),
          SizedBox(height: 8),
        ]),
      ),
    );
  }

  Future<void> _demo(BuildContext context, bool seeded) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dctx) => AlertDialog(
        title: Text(seeded ? 'Жишээ өгөгдлийг устгах уу?' : 'Жишээ өгөгдөл нэмэх үү?'),
        content: Text(seeded
            ? 'Нэмсэн жишээ дасгал, сүүлийн 31 хоногийн ус, 2 сорилт устна. Таны өөрөө хийсэн дасгал үлдэнэ.'
            : 'Сүүлийн 30 хоногийн дасгал, ус (өнөөдөр 1000 мл), 2 сорилт таны бүртгэлд нэмэгдэнэ. Дараа нь энэ товчоор устгаж болно.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dctx, false), child: Text('Болих')),
          FilledButton(onPressed: () => Navigator.pop(dctx, true), child: Text(seeded ? 'Устгах' : 'Нэмэх')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    toast(context, seeded ? 'Устгаж байна…' : 'Нэмж байна…');
    try {
      if (seeded) {
        await DemoData.clearHistory();
      } else {
        await DemoData.seedHistory();
      }
      if (context.mounted) toast(context, seeded ? 'Жишээ өгөгдөл устлаа' : 'Жишээ өгөгдөл нэмэгдлээ');
    } catch (e) {
      if (context.mounted) toast(context, 'Алдаа: firestore.rules-ээ deploy хийсэн эсэхээ шалгана уу');
    }
  }

  Future<void> _signOut(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dctx) => AlertDialog(
        title: Text('Гарах уу?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dctx, false), child: Text('Болих')),
          FilledButton(onPressed: () => Navigator.pop(dctx, true), child: Text('Гарах')),
        ],
      ),
    );
    if (ok == true) await FirebaseAuth.instance.signOut();
  }
}
