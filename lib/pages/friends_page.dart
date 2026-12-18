import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../data/fitness_repository.dart';
import '../models/fitness.dart';
import '../theme/app_theme.dart';
import '../widgets/detail_widgets.dart';
import '../widgets/glass.dart';

/// People you follow, plus suggestions.
class FriendsPage extends StatefulWidget {
  const FriendsPage({super.key});

  @override
  State<FriendsPage> createState() => _FriendsPageState();
}

class _FriendsPageState extends State<FriendsPage> {
  final repo = FitnessRepository.instance;
  late Future<List<LeaderRow>> _names = repo.leaderboard(repo.following.where((u) => !u.startsWith('demo_')).toList());

  String _name(String uid, List<LeaderRow> rows) =>
      DemoData.demoUsers[uid] ?? rows.where((r) => r.uid == uid).firstOrNull?.name ?? 'Хэрэглэгч';

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: AppBackground(
        child: ValueListenableBuilder(
          valueListenable: repo.profileVN,
          builder: (context, _, _) {
            final following = repo.following;
            final suggestions = DemoData.showPosts ? DemoData.demoUsers.keys.where((u) => !following.contains(u)).toList() : <String>[];
            return FutureBuilder<List<LeaderRow>>(
              future: _names,
              builder: (context, snap) {
                final rows = snap.data ?? <LeaderRow>[];
                return ListView(
                  padding: EdgeInsets.fromLTRB(24, top + 12, 24, 40),
                  children: [
                    DetailHeader(title: 'Найзууд'),
                    SizedBox(height: 22),
                    Text('Дагаж байгаа · ${following.length}', style: Txt.h2),
                    SizedBox(height: 10),
                    if (following.isEmpty) Glass(child: Text('Та одоогоор хэнийг ч дагаагүй байна. Хамт олны постоос дагаарай.', style: Txt.body)),
                    for (final uid in following) _row(uid, _name(uid, rows), true),
                    if (suggestions.isNotEmpty) ...[
                      SizedBox(height: 22),
                      Text('Санал болгох', style: Txt.h2),
                      SizedBox(height: 10),
                      for (final uid in suggestions) _row(uid, DemoData.demoUsers[uid]!, false),
                    ],
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _row(String uid, String name, bool follows) => Padding(
        padding: EdgeInsets.only(bottom: 10),
        child: Glass(
          radius: 20,
          padding: EdgeInsets.fromLTRB(12, 10, 10, 10),
          child: Row(children: [
            InitialAvatar(name, size: 44, color: follows ? AppTheme.yellow : AppTheme.grayDark),
            SizedBox(width: 12),
            Expanded(child: Text(name, style: Txt.item)),
            PillButton(
              label: follows ? 'Дагаж байна' : 'Дагах',
              dark: follows,
              height: 40,
              expand: false,
              onTap: () async {
                await repo.setFollowing(uid, !follows);
                setState(() => _names = repo.leaderboard(repo.following.where((u) => !u.startsWith('demo_')).toList()));
              },
            ),
          ]),
        ),
      );
}
