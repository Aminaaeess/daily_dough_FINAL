import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../data/fitness_repository.dart';
import '../data/stats.dart';
import '../models/fitness.dart';
import '../services/photos.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/glass.dart';
import 'challenge_detail_page.dart';
import 'challenges_page.dart';

enum CommunityFilter { latest, following, mine }

class CommunityPage extends StatefulWidget {
  const CommunityPage({super.key, required this.filter, required this.onFilterChanged});
  final CommunityFilter filter;
  final ValueChanged<CommunityFilter> onFilterChanged;

  @override
  State<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends State<CommunityPage> {
  final repo = FitnessRepository.instance;
  final _text = TextEditingController();
  bool _sending = false;
  String _imageUrl = '';
  Uint8List? _photo; // picked from the phone, uploaded on send
  bool _attachCard = false;
  late final Stream<List<Post>> _posts = repo.posts();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Map<String, int> _todayCard() {
    final stats = Stats(repo.sessionsVN.value);
    final today = DateTime.now();
    return {'minutes': stats.minutesOn(today), 'kcal': stats.kcalOn(today), 'streak': stats.streak()};
  }

  Future<void> _send() async {
    final t = _text.text.trim();
    if (_sending) return;
    if (t.isEmpty) {
      toast(context, 'Юу хуваалцахаа бичээрэй');
      return;
    }
    setState(() => _sending = true);
    try {
      final photoId = _photo == null ? '' : await Photos.upload(_photo!);
      await repo.addPost(
        t,
        streak: Stats(repo.sessionsVN.value).streak(),
        imageUrl: _imageUrl,
        photoId: photoId,
        card: _attachCard ? _todayCard() : null,
      );
      _text.clear();
      _imageUrl = '';
      _photo = null;
      _attachCard = false;
      if (mounted) FocusScope.of(context).unfocus();
    } catch (_) {
      if (mounted) toast(context, 'Нийтэлж чадсангүй');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _pickImage() async {
    final source = await askPhotoSource(context, withApp: true);
    if (source == null || !mounted) return;
    if (source != 'app') {
      try {
        final b = await Photos.pick(camera: source == 'camera');
        if (b == null || !mounted) return;
        if (b.length > Photos.maxBytes) {
          toast(context, 'Зураг хэт том байна. Өөр зураг сонгоорой.');
          return;
        }
        setState(() {
          _photo = b;
          _imageUrl = '';
        });
      } catch (_) {
        if (mounted) toast(context, 'Зураг нээж чадсангүй');
      }
      return;
    }
    final pictures = <(String, String)>[
      for (final w in repo.workoutsVN.value)
        for (final e in w.exercises)
          if (e.imageUrl.isNotEmpty) (e.imageUrl, e.name),
    ];
    if (pictures.isEmpty) {
      toast(context, 'Зураг алга');
      return;
    }
    final url = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => SizedBox(
        height: MediaQuery.sizeOf(sheet).height * .62,
        child: Column(children: [
          Text('Зураг сонгох', style: Txt.h2),
          SizedBox(height: 12),
          Expanded(
            child: GridView.builder(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 24),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.25),
              itemCount: pictures.length,
              itemBuilder: (_, i) => GestureDetector(
                onTap: () => Navigator.pop(sheet, pictures[i].$1),
                child: Stack(fit: StackFit.expand, children: [
                  MediaBox(url: pictures[i].$1, radius: 16, label: ''),
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: Colors.black.withValues(alpha: .55), borderRadius: BorderRadius.circular(8)),
                      child: Text(pictures[i].$2, style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
    if (url != null) {
      setState(() {
        _imageUrl = url;
        _photo = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AppBackground(
      child: StreamBuilder<List<Post>>(
        stream: _posts,
        builder: (context, snap) {
          return ListenableBuilder(
            listenable: Listenable.merge([repo.profileVN, repo.challengesVN, repo.joinedVN, repo.sessionsVN, DemoData.version]),
            builder: (context, _) {
              final all = [
                ...?snap.data,
                if (DemoData.showPosts) ...DemoData.posts,
              ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
              final following = repo.following;
              final posts = switch (widget.filter) {
                CommunityFilter.latest => all,
                CommunityFilter.following => all.where((p) => following.contains(p.uid)).toList(),
                CommunityFilter.mine => all.where((p) => p.uid == repo.uid).toList(),
              };
              return ListView(
                padding: EdgeInsets.fromLTRB(24, top + 16, 24, 130),
                children: [
                  Row(children: [
                    Expanded(child: Text('Хамт олон', style: Txt.h1)),
                    GlassIconButton(
                      icon: Icons.notifications_none_rounded,
                      label: 'Мэдэгдэл',
                      badge: all.any((p) => p.uid == repo.uid && p.likes.isNotEmpty),
                      onTap: () => _notifications(all),
                    ),
                  ]),
                  if (DemoData.showPosts) ...[
                    SizedBox(height: 18),
                    _activeRow(following),
                  ],
                  SizedBox(height: 18),
                  _composer(),
                  SizedBox(height: 22),
                  _challengeCard(),
                  SizedBox(height: 22),
                  Row(children: [
                    ChoicePill(label: 'Шинэ', selected: widget.filter == CommunityFilter.latest, onTap: () => widget.onFilterChanged(CommunityFilter.latest)),
                    SizedBox(width: 8),
                    ChoicePill(label: 'Дагасан', selected: widget.filter == CommunityFilter.following, onTap: () => widget.onFilterChanged(CommunityFilter.following)),
                    SizedBox(width: 8),
                    ChoicePill(label: 'Миний', selected: widget.filter == CommunityFilter.mine, onTap: () => widget.onFilterChanged(CommunityFilter.mine)),
                  ]),
                  SizedBox(height: 18),
                  if (snap.hasError && all.isEmpty)
                    Glass(child: Text('Постуудыг ачаалж чадсангүй. firestore.rules-ээ deploy хийсэн эсэхээ шалгана уу.', style: Txt.body))
                  else if (!snap.hasData && all.isEmpty)
                    Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator(color: AppTheme.ink)))
                  else if (posts.isEmpty)
                    Glass(
                      child: Text(
                        widget.filter == CommunityFilter.following
                            ? 'Та одоогоор хэнийг ч дагаагүй байна. Дээрх гишүүд дээр дарж дагаарай.'
                            : 'Пост алга. Эхнийхийг нь та бичээрэй!',
                        style: Txt.body,
                      ),
                    )
                  else
                    for (final p in posts) Padding(padding: EdgeInsets.only(bottom: 16), child: PostCard(post: p)),
                ],
              );
            },
          );
        },
      ),
    );
  }

  /// Story-like row of active members with their streaks; tap to follow.
  Widget _activeRow(List<String> following) {
    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: DemoData.activeMembers.length,
        separatorBuilder: (_, _) => SizedBox(width: 14),
        itemBuilder: (_, i) {
          final (uid, streak) = DemoData.activeMembers[i];
          final name = DemoData.demoUsers[uid]!;
          final follows = following.contains(uid);
          return Semantics(
            button: true,
            label: follows ? '$name-г дагахаа болих' : '$name-г дагах',
            child: GestureDetector(
              onTap: () async {
                await repo.setFollowing(uid, !follows);
                if (mounted) toast(context, follows ? '$name-г дагахаа болилоо' : '$name-г дагалаа');
              },
              child: Column(children: [
                Stack(clipBehavior: Clip.none, children: [
                  Container(
                    padding: EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: follows
                          ? LinearGradient(colors: [AppTheme.yellow, AppTheme.red], begin: Alignment.topLeft, end: Alignment.bottomRight)
                          : null,
                      color: follows ? null : AppTheme.grayDark,
                    ),
                    child: InitialAvatar(name, size: 60, color: i.isEven ? AppTheme.yellow : AppTheme.yellowLight),
                  ),
                  Positioned(
                    right: -4,
                    bottom: -2,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.contrastBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.cream, width: 2),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.local_fire_department_rounded, size: 12, color: AppTheme.yellow),
                        Text('$streak', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.contrastFg)),
                      ]),
                    ),
                  ),
                ]),
                SizedBox(height: 6),
                Text(name, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.ink)),
              ]),
            ),
          );
        },
      ),
    );
  }

  Widget _composer() {
    return Glass(
      radius: 26,
      padding: EdgeInsets.fromLTRB(18, 6, 8, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: TextField(
              controller: _text,
              minLines: 1,
              maxLines: 4,
              maxLength: 500,
              style: TextStyle(color: AppTheme.ink),
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              decoration: InputDecoration(
                border: InputBorder.none,
                counterText: '',
                hintText: 'Өнөөдрийн амжилтаа хуваалцаарай…',
                hintStyle: TextStyle(color: AppTheme.muted),
              ),
            ),
          ),
          _sending
              ? Padding(padding: EdgeInsets.all(14), child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.ink)))
              : AccentCircleButton(icon: Icons.arrow_upward_rounded, label: 'Нийтлэх', size: 44, onTap: _send),
        ]),
        if (_imageUrl.isNotEmpty || _photo != null || _attachCard) ...[
          SizedBox(height: 8),
          Padding(
            padding: EdgeInsets.only(right: 10),
            child: Stack(children: [
              _photo != null
                  ? AspectRatio(
                      aspectRatio: 4 / 3,
                      child: ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.memory(_photo!, fit: BoxFit.cover)),
                    )
                  : _imageUrl.isNotEmpty
                  ? AspectRatio(aspectRatio: 16 / 9, child: MediaBox(url: _imageUrl, radius: 16, label: ''))
                  : ResultCard(card: _todayCard(), compact: true),
              Positioned(
                top: 8,
                right: 8,
                child: GlassIconButton(
                  icon: Icons.close_rounded,
                  label: 'Хавсралт хасах',
                  size: 36,
                  onTap: () => setState(() {
                    _imageUrl = '';
                    _photo = null;
                    _attachCard = false;
                  }),
                ),
              ),
            ]),
          ),
        ],
        SizedBox(height: 6),
        Row(children: [
          _attachButton(Icons.image_outlined, 'Зураг', _imageUrl.isNotEmpty || _photo != null, () async {
            await _pickImage();
            if (_imageUrl.isNotEmpty || _photo != null) setState(() => _attachCard = false);
          }),
          SizedBox(width: 8),
          _attachButton(Icons.insert_chart_outlined_rounded, 'Өнөөдрийн дүн', _attachCard, () => setState(() {
                _attachCard = !_attachCard;
                if (_attachCard) {
                  _imageUrl = '';
                  _photo = null;
                }
              })),
        ]),
      ]),
    );
  }

  Widget _attachButton(IconData icon, String label, bool on, VoidCallback onTap) {
    return Material(
      color: on ? AppTheme.yellow : AppTheme.grayLight,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 18, color: on ? AppTheme.onAccent : AppTheme.ink),
            SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: on ? AppTheme.onAccent : AppTheme.ink)),
          ]),
        ),
      ),
    );
  }

  /// Horizontal list of challenges: ones you haven't joined come first.
  Widget _challengeCard() {
    final joined = repo.joinedVN.value;
    final list = [...repo.challengesVN.value]..sort((a, b) {
        final ja = joined.containsKey(a.id) ? 1 : 0, jb = joined.containsKey(b.id) ? 1 : 0;
        return ja != jb ? ja - jb : a.order.compareTo(b.order);
      });
    if (list.isEmpty) return SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader('Сорилтууд · ${list.length}', action: 'Бүгд', onAction: () => push(context, ChallengesPage())),
      SizedBox(height: 10),
      SizedBox(
        height: 176,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          itemCount: list.length,
          separatorBuilder: (_, _) => SizedBox(width: 12),
          itemBuilder: (_, i) => _challengeTile(list[i], joined.containsKey(list[i].id)),
        ),
      ),
    ]);
  }

  Widget _challengeTile(Challenge c, bool joined) {
    final img = c.imageUrl.isNotEmpty ? c.imageUrl : (c.items.isEmpty ? '' : (repo.findWorkout(c.items.first.workoutId)?.imageUrl ?? ''));
    return GestureDetector(
      onTap: () => push(context, ChallengeDetailPage(challenge: c)),
      child: Container(
        width: 250,
        decoration: BoxDecoration(
          color: Color(c.color),
          borderRadius: BorderRadius.circular(26),
          boxShadow: [BoxShadow(color: Color(c.color).withValues(alpha: AppTheme.glow * .7), blurRadius: 20, offset: Offset(0, 8))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          if (img.isNotEmpty)
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: 120,
              child: ShaderMask(
                shaderCallback: (r) => LinearGradient(colors: [Colors.transparent, Colors.black], stops: [0, .5]).createShader(r),
                blendMode: BlendMode.dstIn,
                child: MediaBox(url: img, label: ''),
              ),
            ),
          Padding(
            padding: EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Tag('${c.days} хоног', color: AppTheme.onAccent, textColor: AppTheme.yellow),
              SizedBox(height: 8),
              SizedBox(
                width: 150,
                child: Text(c.title, maxLines: 2, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.15, letterSpacing: -.2, color: AppTheme.onAccent)),
              ),
              SizedBox(height: 2),
              Text('өдөрт ${c.minutesPerDay} мин', style: TextStyle(fontSize: 12, color: AppTheme.onAccent.withValues(alpha: .7))),
              Spacer(),
              PillButton(
                label: joined ? 'Нэгдсэн' : 'Нэгдэх',
                arrow: !joined,
                height: 42,
                expand: false,
                onTap: joined
                    ? () => push(context, ChallengeDetailPage(challenge: c))
                    : () async {
                        try {
                          await repo.joinChallenge(c);
                          if (mounted) toast(context, '"${c.title}" сорилтод нэгдлээ!');
                        } catch (_) {
                          if (mounted) toast(context, 'Нэгдэж чадсангүй');
                        }
                      },
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  void _notifications(List<Post> all) {
    final mine = all.where((p) => p.uid == repo.uid && p.likes.isNotEmpty).toList();
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: mine.isEmpty
            ? Padding(padding: EdgeInsets.fromLTRB(24, 0, 24, 30), child: Text('Шинэ мэдэгдэл алга', style: Txt.item))
            : ListView(
                shrinkWrap: true,
                padding: EdgeInsets.fromLTRB(16, 0, 16, 20),
                children: [
                  for (final p in mine)
                    ListTile(
                      leading: Icon(Icons.favorite_rounded, color: AppTheme.red),
                      title: Text('${p.likes.length} хүн таны постонд дуртай'),
                      subtitle: Text(p.text, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                ],
              ),
      ),
    );
  }
}

/// Yellow "today's result" card attached to a post.
class ResultCard extends StatelessWidget {
  const ResultCard({super.key, required this.card, this.compact = false});
  final Map<String, int> card;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    Widget stat(String v, String unit, IconData icon) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 18, color: AppTheme.onAccent),
            SizedBox(height: 4),
            Text.rich(TextSpan(children: [
              TextSpan(text: v, style: TextStyle(fontSize: compact ? 22 : 28, fontWeight: FontWeight.w700, letterSpacing: -.5, color: AppTheme.onAccent)),
              TextSpan(text: ' $unit', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.onAccent)),
            ])),
          ]),
        );
    return Container(
      padding: EdgeInsets.all(compact ? 14 : 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFFFFE98F), AppTheme.yellow], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Өнөөдрийн дүн', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.onAccent.withValues(alpha: .7))),
        SizedBox(height: compact ? 8 : 12),
        Row(children: [
          stat('${card['minutes'] ?? 0}', 'мин', Icons.timer_outlined),
          stat('${card['kcal'] ?? 0}', 'ккал', Icons.local_fire_department_outlined),
          stat('${card['streak'] ?? 0}', 'өдөр', Icons.bolt_rounded),
        ]),
      ]),
    );
  }
}

class PostCard extends StatelessWidget {
  const PostCard({super.key, required this.post});
  final Post post;

  @override
  Widget build(BuildContext context) {
    final repo = FitnessRepository.instance;
    final liked = post.likes.contains(repo.uid);
    final mine = post.uid == repo.uid;
    final follows = repo.following.contains(post.uid);
    final demo = post.id.startsWith('demo_');
    return Glass(
      radius: 26,
      padding: EdgeInsets.fromLTRB(16, 14, 8, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          post.authorPhoto.isNotEmpty
              ? PhotoBox(post.authorPhoto, size: 42, circle: true)
              : InitialAvatar(post.author, color: mine ? AppTheme.yellow : AppTheme.grayDark),
          SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(post.author, style: Txt.item),
              Text(timeAgo(post.createdAt), style: Txt.sub.copyWith(fontSize: 12)),
            ]),
          ),
          if (post.streak > 0)
            Tag('${post.streak} өдөр', color: AppTheme.red.withValues(alpha: .14), textColor: AppTheme.dark ? AppTheme.red : Color(0xFFC92A2A), icon: Icons.local_fire_department_outlined),
          PopupMenuButton<String>(
            tooltip: 'Бусад',
            icon: Icon(Icons.more_horiz_rounded, color: AppTheme.ink),
            onSelected: (v) async {
              if (v == 'delete') {
                await repo.deletePost(post);
              } else if (v == 'follow') {
                await repo.setFollowing(post.uid, !follows);
                if (context.mounted) toast(context, follows ? '${post.author}-г дагахаа болилоо' : '${post.author}-г дагалаа');
              }
            },
            itemBuilder: (_) => [
              if (mine) PopupMenuItem(value: 'delete', child: Text('Устгах')),
              if (!mine) PopupMenuItem(value: 'follow', child: Text(follows ? 'Дагахаа болих' : 'Дагах')),
            ],
          ),
        ]),
        SizedBox(height: 10),
        Padding(padding: EdgeInsets.only(right: 8), child: Text(post.text, style: Txt.body)),
        if (post.photoId.isNotEmpty) ...[
          SizedBox(height: 12),
          Padding(
            padding: EdgeInsets.only(right: 8),
            child: GestureDetector(
              onDoubleTap: () => _like(repo, demo),
              child: AspectRatio(aspectRatio: 4 / 3, child: PhotoBox(post.photoId, radius: 18)),
            ),
          ),
        ],
        if (post.imageUrl.isNotEmpty) ...[
          SizedBox(height: 12),
          Padding(
            padding: EdgeInsets.only(right: 8),
            child: GestureDetector(
              onDoubleTap: () => _like(repo, demo),
              child: AspectRatio(aspectRatio: 16 / 9, child: MediaBox(url: post.imageUrl, radius: 18, label: '')),
            ),
          ),
        ],
        if (post.card != null) ...[
          SizedBox(height: 12),
          Padding(padding: EdgeInsets.only(right: 8), child: ResultCard(card: post.card!)),
        ],
        SizedBox(height: 4),
        Row(children: [
          TextButton.icon(
            onPressed: () => _like(repo, demo),
            style: TextButton.styleFrom(foregroundColor: AppTheme.ink, padding: EdgeInsets.symmetric(horizontal: 8)),
            icon: Icon(liked ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: liked ? AppTheme.red : AppTheme.ink, size: 20),
            label: Text('${post.likes.length}', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
          FutureBuilder<int>(
            future: demo ? Future.value(DemoData.commentsFor(post.id).length) : repo.commentCount(post.id),
            builder: (_, s) => TextButton.icon(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => CommentsSheet(post: post),
              ),
              style: TextButton.styleFrom(foregroundColor: AppTheme.ink, padding: EdgeInsets.symmetric(horizontal: 8)),
              icon: Icon(Icons.chat_bubble_outline_rounded, size: 19),
              label: Text('${s.data ?? 0} сэтгэгдэл', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        ]),
      ]),
    );
  }

  void _like(FitnessRepository repo, bool demo) => demo ? DemoData.toggleLike(post, repo.uid) : repo.toggleLike(post);
}

class CommentsSheet extends StatefulWidget {
  const CommentsSheet({super.key, required this.post});
  final Post post;

  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  final repo = FitnessRepository.instance;
  final _text = TextEditingController();

  bool get _demo => widget.post.id.startsWith('demo_');
  Stream<List<Comment>> _demoStream() => Stream.value(List.of(DemoData.commentsFor(widget.post.id)));

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final t = _text.text.trim();
    if (t.isEmpty) return;
    _text.clear();
    if (_demo) {
      DemoData.addComment(widget.post.id, repo.uid, repo.displayName, t);
      setState(() {});
      return;
    }
    try {
      await repo.addComment(widget.post.id, t);
    } catch (_) {
      if (mounted) toast(context, 'Илгээж чадсангүй');
    }
  }

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .6,
        child: Column(children: [
          Text('Сэтгэгдэл', style: Txt.h2),
          SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<List<Comment>>(
              stream: _demo ? _demoStream() : repo.comments(widget.post.id),
              builder: (context, snap) {
                final list = snap.data ?? <Comment>[];
                if (list.isEmpty) return Center(child: Text('Анхны сэтгэгдлээ бичээрэй', style: Txt.sub));
                return ListView.builder(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  itemCount: list.length,
                  itemBuilder: (_, i) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: InitialAvatar(list[i].author, size: 36, color: AppTheme.yellowLight),
                    title: Text(list[i].author, style: Txt.label),
                    subtitle: Text(list[i].text, style: TextStyle(fontSize: 14, color: AppTheme.ink)),
                    trailing: Text(timeAgo(list[i].createdAt), style: Txt.sub.copyWith(fontSize: 11)),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 12, 12),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _text,
                    maxLength: 300,
                    style: TextStyle(color: AppTheme.ink),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(hintText: 'Сэтгэгдэл бичих…', counterText: '', border: InputBorder.none),
                  ),
                ),
                AccentCircleButton(icon: Icons.arrow_upward_rounded, label: 'Илгээх', size: 44, onTap: _send),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
