import 'package:flutter/material.dart';

import '../data/fitness_repository.dart';
import '../models/fitness.dart';
import '../theme/app_theme.dart';
import '../widgets/glass.dart';
import 'challenge_detail_page.dart';

class ChallengesPage extends StatefulWidget {
  ChallengesPage({super.key});

  @override
  State<ChallengesPage> createState() => _ChallengesPageState();
}

class _ChallengesPageState extends State<ChallengesPage> {
  final repo = FitnessRepository.instance;
  bool _onlyMine = false;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: AppBackground(
        child: ListenableBuilder(
          listenable: Listenable.merge([repo.challengesVN, repo.joinedVN]),
          builder: (context, _) {
            final joined = repo.joinedVN.value;
            var list = repo.challengesVN.value;
            if (_onlyMine) list = list.where((c) => joined.containsKey(c.id)).toList();
            return ListView(
              padding: EdgeInsets.fromLTRB(24, top + 16, 24, 40),
              children: [
                Row(children: [
                  GlassIconButton(icon: Icons.arrow_back_rounded, label: 'Буцах', onTap: () => Navigator.pop(context)),
                  SizedBox(width: 14),
                  Expanded(child: Text('Сорилтууд', style: Txt.h1)),
                  GlassIconButton(
                    icon: _onlyMine ? Icons.flag_rounded : Icons.outlined_flag_rounded,
                    label: _onlyMine ? 'Бүх сорилт' : 'Миний сорилтууд',
                    tint: _onlyMine ? AppTheme.yellow : null,
                    onTap: () => setState(() => _onlyMine = !_onlyMine),
                  ),
                ]),
                SizedBox(height: 26),
                if (list.isEmpty)
                  Glass(child: Text('Та одоогоор сорилтод нэгдээгүй байна', style: Txt.item))
                else ...[
                  Text(_onlyMine ? 'Миний сорилтууд' : 'Танд санал болгох', style: Txt.h2),
                  SizedBox(height: 14),
                  ChallengeCard(challenge: list.first, joined: joined.containsKey(list.first.id)),
                  if (list.length > 1) ...[
                    SizedBox(height: 26),
                    if (!_onlyMine) ...[
                      Text('Алдартай сорилтууд', style: Txt.h2),
                      SizedBox(height: 14),
                    ],
                    for (final c in list.skip(1))
                      Padding(
                        padding: EdgeInsets.only(bottom: 16),
                        child: ChallengeCard(challenge: c, joined: joined.containsKey(c.id)),
                      ),
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class ChallengeCard extends StatelessWidget {
  ChallengeCard({super.key, required this.challenge, required this.joined});
  final Challenge challenge;
  final bool joined;

  @override
  Widget build(BuildContext context) {
    final c = challenge;
    final color = Color(c.color);
    final repo = FitnessRepository.instance;
    return Container(
      height: 250,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [BoxShadow(color: color.withValues(alpha: .45), blurRadius: 28, offset: Offset(0, 12))],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(30),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => push(context, ChallengeDetailPage(challenge: c)),
          child: Stack(children: [
            Positioned(
              right: -90,
              top: -40,
              child: Container(
                width: 320,
                height: 320,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppTheme.surface.withValues(alpha: .22), width: 40)),
              ),
            ),
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: 150,
              child: MediaBox(url: c.imageUrl, label: '', color: AppTheme.surface.withValues(alpha: .25)),
            ),
            Padding(
              padding: EdgeInsets.all(22),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                FutureBuilder<int>(
                  future: repo.memberCount(c),
                  builder: (_, s) => Row(children: [
                    _Avatars(),
                    SizedBox(width: 10),
                    Text('${s.data ?? 0} хүн', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.onAccent)),
                  ]),
                ),
                SizedBox(height: 12),
                SizedBox(width: 190, child: Text(c.title, style: Txt.num.copyWith(fontSize: 26, color: AppTheme.onAccent))),
                SizedBox(height: 4),
                Text('${c.days} хоног', style: TextStyle(fontSize: 15, color: AppTheme.onAccent.withValues(alpha: .75))),
                Spacer(),
                PillButton(
                  label: joined ? 'Нэгдсэн' : 'Нэгдэх',
                  arrow: true,
                  height: 48,
                  expand: false,
                  onTap: () async {
                    if (joined) {
                      push(context, ChallengeDetailPage(challenge: c));
                      return;
                    }
                    try {
                      await repo.joinChallenge(c);
                      if (context.mounted) toast(context, '"${c.title}" сорилтод нэгдлээ!');
                    } catch (_) {
                      if (context.mounted) toast(context, 'Нэгдэж чадсангүй');
                    }
                  },
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Avatars extends StatelessWidget {
  _Avatars();
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36 + 26.0 * 2,
      height: 36,
      child: Stack(children: [
        for (var i = 0; i < 3; i++)
          Positioned(
            left: i * 26.0,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: [AppTheme.ink, AppTheme.yellowLight, AppTheme.surface][i],
                border: Border.all(color: AppTheme.surface, width: 2),
              ),
              child: Icon(Icons.person_rounded, size: 18, color: i == 0 ? AppTheme.yellow : AppTheme.ink),
            ),
          ),
      ]),
    );
  }
}
