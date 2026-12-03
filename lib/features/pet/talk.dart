// 우리 구 멍냥 소통방 (대표님 11-26) — 반려동물 테마 방
// 구(시·군·구) 단위 이웃 반려인끼리: 자랑·수다 · 질문 · 병원·가게 후기 · 나눔 · 실종·목격
// 냥이·멍이 3D 스티커(28개, assets/art/pet_emo_*)를 글쓴이 캐릭터와 댓글 스티커로 씀
//
// 저장: 게시판과 같은 파이어베이스 dn_posts (규칙 그대로 — 로그인 회원만 읽고 씀, 신고는 dn_post_reports)
//   cid = 'p_<구 id>' (동네 게시판 'a_…'·단지 게시판과 섞이지 않음), area = 단지의 동네 id (동 이름 표시용)
//   cat 은 규칙에 있는 값만 써서 말머리를 나타냄: free 자랑·수다 / news 질문 / rec 병원·가게 후기 / share 나눔 / lost 실종·목격
//   스티커 댓글은 본문을 ':emo:<스티커 id>:' 로 저장 → 화면에서 그림으로
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart' as fs;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/data.dart';
import '../../core/fb.dart';
import '../../core/mydata.dart' show needLogin;
import '../../core/theme.dart';
import '../../core/ui.dart';
import 'kids.dart';

// ---------------- 스티커 ----------------

const kEmoNames = ['wow', 'lol', 'love', 'omg', 'cool', 'hmm', 'idea', 'sad', 'angry', 'sleepy', 'sick', 'shy', 'yum', 'party'];
const kEmoLabel = {
  'wow': '신나요', 'lol': '웃겨요', 'love': '사랑해요', 'omg': '놀라워요', 'cool': '최고예요', 'hmm': '궁금해요', 'idea': '좋은 생각',
  'sad': '슬퍼요', 'angry': '화나요', 'sleepy': '졸려요', 'sick': '아파요', 'shy': '부끄러워요', 'yum': '맛있어요', 'party': '축하해요',
};
final kEmoIds = [for (final k in ['c', 'd']) for (final n in kEmoNames) '${k}_$n'];
String emoAsset(String id) => 'assets/art/pet_emo_$id.png';

class Emo extends StatelessWidget {
  final String id;
  final double size;
  const Emo(this.id, {super.key, this.size = 40});
  @override
  Widget build(BuildContext context) => Image.asset(emoAsset(kEmoIds.contains(id) ? id : 'c_wow'), width: size, height: size, filterQuality: FilterQuality.medium);
}

/// 글쓴이 캐릭터 — 사람마다 늘 같은 스티커 (냥이·멍이 28개 중)
String avatarOf(String uid) {
  var h = 0;
  for (final c in uid.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return kEmoIds[h % kEmoIds.length];
}

// ---------------- 프로필 그림 (12-03 대표님: 니즈콕처럼 골라서 씀) ----------------
// 동물 친구 16개(니즈콕과 같은 그림) + 냥이·멍이 스티커 28개 중에서 고름 · 이 휴대폰에 저장
// 글·댓글을 쓸 때 'av' 칸에 함께 저장 → 다른 이웃 화면에도 같은 그림
const kAvAnimals = 16;
final kAvIds = [for (var i = 0; i < kAvAnimals; i++) 'av_${i.toString().padLeft(2, '0')}', ...kEmoIds];
bool isAv(String id) => kAvIds.contains(id);
final myAvTick = ValueNotifier<String>('');
Future<String> myAv() async {
  if (myAvTick.value.isNotEmpty) return myAvTick.value;
  final v = await prefGet('talk.av') ?? '';
  if (isAv(v)) myAvTick.value = v;
  return myAvTick.value;
}

String myFace() => myAvTick.value.isNotEmpty ? myAvTick.value : avatarOf(me?.uid ?? '');
Future<void> setMyAv(String id) async {
  myAvTick.value = id;
  await prefSet('talk.av', id);
}

/// 프로필 그림 한 개 — 동물 친구는 둥근 크림 바탕, 스티커는 그대로
class Face extends StatelessWidget {
  final String id;
  final double size;
  const Face(this.id, {super.key, this.size = 40});
  @override
  Widget build(BuildContext context) => id.startsWith('av_')
      ? Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(color: Color(0xFFFFF6E3), shape: BoxShape.circle),
          clipBehavior: Clip.antiAlias,
          child: Image.asset('assets/art/$id.png', fit: BoxFit.cover, filterQuality: FilterQuality.medium),
        )
      : Emo(id, size: size);
}

/// 내 프로필 그림 (바꾸면 바로 바뀜)
class MyFace extends StatelessWidget {
  final double size;
  const MyFace({super.key, this.size = 30});
  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
        future: myAv(),
        builder: (_, __) => ValueListenableBuilder<String>(valueListenable: myAvTick, builder: (_, __, ___) => Face(myFace(), size: size)),
      );
}

/// 프로필 그림 고르는 창
Future<void> pickAv(BuildContext context) async {
  await myAv();
  if (!context.mounted) return;
  final cur = myFace();
  Widget grid(BuildContext ctx, Iterable<String> ids) => GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 5,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        children: [
          for (final id in ids)
            InkWell(
              customBorder: const CircleBorder(),
              onTap: () {
                setMyAv(id);
                Navigator.pop(ctx);
              },
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: id == cur ? kPoint : Colors.transparent, width: 2)),
                child: LayoutBuilder(builder: (_, b) => Face(id, size: b.maxWidth)),
              ),
            ),
        ],
      );
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
    builder: (ctx) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.78),
      child: SafeArea(
        top: false,
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 18, 20, 16), children: [
          const Text.rich(TextSpan(children: [
            TextSpan(text: '내 ', style: TextStyle(fontWeight: FontWeight.w300)),
            TextSpan(text: '프로필 그림', style: TextStyle(fontWeight: FontWeight.w800)),
          ]), style: TextStyle(fontSize: 18, letterSpacing: -0.5)),
          const SizedBox(height: 3),
          const Text('소통방 글과 댓글 이름 옆에 보여요', style: TextStyle(fontSize: 12.5, color: kSub)),
          const SizedBox(height: 16),
          const Text('동물 친구', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          grid(ctx, kAvIds.take(kAvAnimals)),
          const SizedBox(height: 16),
          const Text('냥이', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          grid(ctx, kEmoIds.where((e) => e.startsWith('c_'))),
          const SizedBox(height: 16),
          const Text('멍이', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          grid(ctx, kEmoIds.where((e) => e.startsWith('d_'))),
        ]),
      ),
    ),
  );
}

// ---------------- 공감 (스티커 다섯 가지 · 서버 규칙에 있는 이름만) ----------------
// 12-03: 그림은 가는 선 평면(ReactIcon) · 앞 다섯은 서버 규칙에 있음, 뒤 셋(귀여워요·고마워요·토닥토닥)은 규칙 게시 뒤 열림
const kReacts = [
  ('like', '좋아요', ''), ('cute', '귀여워요', ''), ('lol', '웃겨요', ''), ('wow', '놀라워요', ''),
  ('thanks', '고마워요', ''), ('hug', '토닥토닥', ''), ('sad', '슬퍼요', ''), ('cheer', '응원해요', ''),
];

String? stickerOf(String body) {
  final m = RegExp(r'^:emo:([cd]_[a-z]+):$').firstMatch(body.trim());
  return m?.group(1);
}

// ---------------- 말머리 ----------------

const kTalkCats = [('free', '자랑·수다'), ('news', '질문'), ('rec', '병원·가게 후기'), ('share', '나눔'), ('lost', '실종·목격')];
String talkCatName(String id) => kTalkCats.firstWhere((c) => c.$1 == id, orElse: () => kTalkCats.first).$2;

// ---------------- 방 (구 단위) ----------------

// 12-03: 「전국 멍냥톡」 — 전국 반려인 모두 (cid 'p_all')
String talkKey(Complex c, {bool nation = false}) => nation ? 'p_all' : 'p_${c.areaId.split('_').first}';
bool hasTalk(Complex c) => c.areaId.isNotEmpty;
String talkRoomName(Complex c) {
  final a = c.area;
  final gu = a?.gu ?? '';
  if (gu.isNotEmpty) return gu;
  final t = c.town;
  return t.isEmpty ? '우리 동네' : t;
}

/// 글 아래 작은 동 이름 (나뉜 동네면 「해운대구/우동」의 뒷부분)
String dongOf(String areaId) {
  final a = areaById(areaId);
  if (a == null) return '';
  final p = a.name.split('/');
  return p.length > 1 ? p[1] : '';
}

/// 글쓴이 이름: 우리 아이가 있으면 「초코네」, 없으면 계정 이름
String talkName() {
  final ks = kids.value;
  if (ks.isNotEmpty && ks.first.name.trim().isNotEmpty) return '${ks.first.name.trim()}네';
  return myName;
}

/// 글 본문 맨 앞 줄의 감정 캐릭터 (':emo:c_love:\n본문')
(String?, String) splitMood(String b) {
  final m = RegExp(r'^:emo:([cd]_[a-z]+):\n?').firstMatch(b);
  if (m == null) return (null, b);
  return (m.group(1), b.substring(m.end));
}

class TalkPost {
  final String id, cat, title, body, uid, name, area;
  String? get mood => splitMood(body).$1;
  String get text => splitMood(body).$2;
  String get face => isAv(av) ? av : (mood ?? avatarOf(uid));
  final DateTime at;
  final List<String> photos, thumbs;
  final int comments;
  final bool done;
  final String av; // 프로필 그림 (12-03)
  final int views;
  final Map<String, int> reacts;
  const TalkPost(this.id, this.cat, this.title, this.body, this.uid, this.name, this.area, this.at, this.photos, this.thumbs, this.comments, this.done,
      {this.av = '', this.views = 0, this.reacts = const {}});
  int get reactTotal => reacts.values.fold(0, (a, b) => a + b);
  int get hot => reactTotal * 3 + comments * 2 + views ~/ 5; // 인기순
  TalkPost copy({bool? done, int? views, Map<String, int>? reacts}) =>
      TalkPost(id, cat, title, body, uid, name, area, at, photos, thumbs, comments, done ?? this.done, av: av, views: views ?? this.views, reacts: reacts ?? this.reacts);
  bool get mine => me?.uid == uid;
  int get photoCount => photos.isNotEmpty ? photos.length : thumbs.length;
  Uint8List photo(int i) => base64Decode(photos.length > i ? photos[i] : thumbs[i]);
  Uint8List thumb(int i) => base64Decode(thumbs.length > i ? thumbs[i] : photos[i]);

  static TalkPost of(String id, Map<String, dynamic> d) => TalkPost(
        id,
        '${d['cat'] ?? 'free'}',
        '${d['t'] ?? ''}',
        '${d['b'] ?? ''}',
        '${d['uid'] ?? ''}',
        '${d['name'] ?? ''}',
        '${d['area'] ?? ''}',
        (d['at'] is fs.Timestamp) ? (d['at'] as fs.Timestamp).toDate() : DateTime.now(),
        [for (final x in (d['ph'] as List? ?? const [])) '$x'],
        [for (final x in (d['th'] as List? ?? const [])) '$x'],
        (d['n'] as num?)?.toInt() ?? 0,
        d['done'] == true,
        av: d['av'] is String ? d['av'] as String : '',
        views: (d['v'] as num?)?.toInt() ?? 0,
        reacts: {for (final e in ((d['r'] as Map?) ?? const {}).entries) '${e.key}': (e.value as num?)?.toInt() ?? 0},
      );
}

class TalkComment {
  final String id, body, uid, name, av;
  final DateTime at;
  const TalkComment(this.id, this.body, this.uid, this.name, this.at, [this.av = '']);
  String get face => isAv(av) ? av : avatarOf(uid);
  bool get mine => me?.uid == uid;
}

String ago(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return '방금';
  if (d.inMinutes < 60) return '${d.inMinutes}분 전';
  if (d.inHours < 24) return '${d.inHours}시간 전';
  if (d.inDays < 7) return '${d.inDays}일 전';
  return '${t.month}.${t.day}';
}

final talkTick = ValueNotifier<int>(0);

Future<List<TalkPost>> talkPosts(Complex c, {bool nation = false}) async {
  if ((!nation && !hasTalk(c)) || me == null || !await fbReady()) return const [];
  try {
    final q = await db.collection('dn_posts').where('cid', isEqualTo: talkKey(c, nation: nation)).limit(300).get();
    return [for (final d in q.docs) TalkPost.of(d.id, d.data())]..sort((a, b) => b.at.compareTo(a.at));
  } catch (e) {
    debugPrint('소통방 읽기 실패: $e');
    return const [];
  }
}

Future<String?> talkWrite(Complex c, {bool nation = false, required String cat, required String title, required String body, required List<Uint8List> photos, required List<Uint8List> thumbs}) async {
  final u = me;
  if (u == null) return '로그인이 필요해요';
  if (!await fbReady()) return '서버에 연결하지 못했어요';
  await myAv();
  try {
    final doc = <String, dynamic>{
      'cid': talkKey(c, nation: nation),
      'area': c.areaId,
      'cat': cat,
      't': title,
      'b': body,
      'uid': u.uid,
      'name': talkName(),
      'at': fs.FieldValue.serverTimestamp(),
      'n': 0,
      'done': false,
      'ph': [for (final p in photos) base64Encode(p)],
      'th': [for (final p in thumbs) base64Encode(p)],
      'av': myFace(),
      'v': 0,
    };
    try {
      await db.collection('dn_posts').add(doc);
    } catch (_) {
      await db.collection('dn_posts').add(doc..remove('av')..remove('v')); // 규칙이 옛 모양일 때
    }
    talkTick.value++;
    return null;
  } catch (_) {
    return '올리지 못했어요';
  }
}

// 조회수: 한 휴대폰에서 한 글은 한 번만
Future<TalkPost> talkView(TalkPost p) async {
  if (me == null) return p;
  final k = 'talk.seen.${p.id}';
  if (await prefGet(k) != null) return p;
  try {
    await db.collection('dn_posts').doc(p.id).update({'v': fs.FieldValue.increment(1)});
    await prefSet(k, '1');
    talkTick.value++;
    return p.copy(views: p.views + 1);
  } catch (_) {
    return p;
  }
}

// 공감: 한 사람이 한 글에 하나 (다른 걸 누르면 바꿈, 같은 걸 다시 누르면 취소)
Future<String> talkMyReact(TalkPost p) async => await prefGet('talk.react.${p.id}') ?? '';
Future<TalkPost?> talkToggleReact(TalkPost p, String key) async {
  if (me == null) return null;
  final old = await talkMyReact(p);
  final r = Map<String, int>.of(p.reacts);
  try {
    final ref = db.collection('dn_posts').doc(p.id);
    if (old.isNotEmpty) {
      await ref.update({'r.$old': fs.FieldValue.increment(-1)});
      r[old] = ((r[old] ?? 1) - 1).clamp(0, 1 << 30);
    }
    if (old != key) {
      await ref.update({'r.$key': fs.FieldValue.increment(1)});
      r[key] = (r[key] ?? 0) + 1;
    }
    await prefSet('talk.react.${p.id}', old == key ? '' : key);
    talkTick.value++;
    return p.copy(reacts: r);
  } catch (_) {
    return null;
  }
}

Future<bool> talkDelete(TalkPost p) async {
  try {
    await db.collection('dn_posts').doc(p.id).delete();
    talkTick.value++;
    return true;
  } catch (_) {
    return false;
  }
}

Future<bool> talkSetDone(TalkPost p, bool v) async {
  try {
    await db.collection('dn_posts').doc(p.id).update({'done': v});
    talkTick.value++;
    return true;
  } catch (_) {
    return false;
  }
}

Future<List<TalkComment>> talkComments(TalkPost p) async {
  try {
    final q = await db.collection('dn_posts').doc(p.id).collection('cm').limit(300).get();
    return [
      for (final d in q.docs)
        TalkComment(d.id, '${d.data()['b'] ?? ''}', '${d.data()['uid'] ?? ''}', '${d.data()['name'] ?? ''}',
            (d.data()['at'] is fs.Timestamp) ? (d.data()['at'] as fs.Timestamp).toDate() : DateTime.now(), d.data()['av'] is String ? d.data()['av'] as String : ''),
    ]..sort((a, b) => a.at.compareTo(b.at));
  } catch (_) {
    return const [];
  }
}

Future<String?> talkComment(TalkPost p, String body) async {
  final u = me;
  if (u == null) return '로그인이 필요해요';
  try {
    final ref = db.collection('dn_posts').doc(p.id);
    await myAv();
    final cm = {'b': body, 'uid': u.uid, 'name': talkName(), 'at': fs.FieldValue.serverTimestamp(), 'av': myFace()};
    try {
      await ref.collection('cm').add(cm);
    } catch (_) {
      await ref.collection('cm').add(cm..remove('av'));
    }
    try {
      await ref.update({'n': fs.FieldValue.increment(1), 'ca': fs.FieldValue.serverTimestamp()});
    } catch (_) {
      await ref.update({'n': fs.FieldValue.increment(1)});
    }
    talkTick.value++;
    return null;
  } catch (_) {
    return '댓글을 남기지 못했어요';
  }
}

Future<bool> talkDeleteComment(TalkPost p, TalkComment c) async {
  try {
    final ref = db.collection('dn_posts').doc(p.id);
    await ref.collection('cm').doc(c.id).delete();
    await ref.update({'n': fs.FieldValue.increment(-1)});
    talkTick.value++;
    return true;
  } catch (_) {
    return false;
  }
}

Future<bool> talkReport(TalkPost p, String why) async {
  final u = me;
  if (u == null || !await fbReady()) return false;
  try {
    await db.collection('dn_post_reports').add({'pid': p.id, 'cid': talkKey0(p), 'why': why, 'uid': u.uid, 'at': fs.FieldValue.serverTimestamp()});
    return true;
  } catch (_) {
    return false;
  }
}

String talkKey0(TalkPost p) => 'p_${p.area.split('_').first}';

// ---------------- 반려동물 첫 화면 띠 ----------------

class PetTalkStrip extends StatefulWidget {
  final Complex complex;
  const PetTalkStrip({super.key, required this.complex});
  @override
  State<PetTalkStrip> createState() => _PetTalkStripState();
}

class _PetTalkStripState extends State<PetTalkStrip> {
  List<TalkPost>? posts;

  @override
  void initState() {
    super.initState();
    authTick.addListener(_load);
    talkTick.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    authTick.removeListener(_load);
    talkTick.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final l = await talkPosts(widget.complex);
    if (mounted) setState(() => posts = l);
  }

  void _open() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PetTalkPage(complex: widget.complex)));

  @override
  Widget build(BuildContext context) {
    final c = widget.complex;
    if (!hasTalk(c)) return const SizedBox.shrink();
    final room = talkRoomName(c);
    final l = (posts ?? const <TalkPost>[]).take(3).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: MixTitle(room, '멍냥 소통방', size: 15)),
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: _open,
          child: const Padding(padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2), child: Text('전체 보기', style: TextStyle(fontSize: 12.5, color: kSub, fontWeight: FontWeight.w600))),
        ),
      ]),
      const SizedBox(height: 10),
      Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(kRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(kRadius),
          onTap: _open,
          child: Ink(
            decoration: cardBox(),
            child: me == null || l.isEmpty ? _Invite(loggedIn: me != null, room: room, onTap: _open) : Column(children: [for (var i = 0; i < l.length; i++) _TalkRow(p: l[i], last: i == l.length - 1, compact: true)]),
          ),
        ),
      ),
    ]);
  }
}

// 로그인 전·첫 글 전: 스티커가 놀고 있는 초대 카드
class _Invite extends StatelessWidget {
  final bool loggedIn;
  final String room;
  final VoidCallback onTap;
  const _Invite({required this.loggedIn, required this.room, required this.onTap});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        child: Row(children: [
          const SizedBox(
            width: 92,
            height: 64,
            child: Stack(children: [
              Positioned(left: 0, top: 6, child: Emo('d_wow', size: 54)),
              Positioned(left: 40, top: 0, child: Emo('c_love', size: 54)),
            ]),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(loggedIn ? '첫 이야기를 남겨 보세요' : '$room 반려인 이웃 이야기', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
              const SizedBox(height: 3),
              Text(loggedIn ? '우리 아이 자랑, 산책 친구, 병원 후기 무엇이든' : '로그인하면 스티커로 답해요', maxLines: 1, overflow: TextOverflow.ellipsis, style: T.small),
            ]),
          ),
          const Icon(Icons.chevron_right, size: 18, color: kMute),
        ]),
      );
}

class _TalkRow extends StatelessWidget {
  final TalkPost p;
  final bool last, compact;
  final VoidCallback? onTap;
  const _TalkRow({required this.p, required this.last, this.compact = false, this.onTap});
  @override
  Widget build(BuildContext context) {
    final dong = dongOf(p.area);
    final row = Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      padding: EdgeInsets.symmetric(vertical: compact ? 10 : 12),
      decoration: BoxDecoration(border: last ? null : const Border(bottom: BorderSide(color: kLine))),
      child: Row(children: [
        Face(p.face, size: compact ? 40 : 46),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(talkCatName(p.cat), style: const TextStyle(fontSize: 11, color: kSub, fontWeight: FontWeight.w700)),
              if (p.done) ...[const SizedBox(width: 5), Text(p.cat == 'lost' ? '찾았어요' : '완료', style: const TextStyle(fontSize: 11, color: kPoint, fontWeight: FontWeight.w700))],
            ]),
            const SizedBox(height: 1),
            Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: -0.3)),
            const SizedBox(height: 2),
            Row(children: [
              Flexible(child: Text([p.name, if (dong.isNotEmpty) dong, ago(p.at)].join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: T.tiny)),
              if (p.views > 0) Text('  조회 ${p.views}', style: T.tiny),
              if (p.reactTotal > 0) ...[const SizedBox(width: 6), const ReactIcon('like', size: 14), Text(' ${p.reactTotal}', style: T.tiny)],
            ]),
          ]),
        ),
        if (p.photoCount > 0) ...[
          const SizedBox(width: 8),
          ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.memory(p.thumb(0), width: compact ? 44 : 52, height: compact ? 44 : 52, fit: BoxFit.cover, gaplessPlayback: true)),
        ],
        if (p.comments > 0) ...[
          const SizedBox(width: 8),
          Column(children: [
            const Icon(Icons.chat_bubble_outline_rounded, size: 15, color: kMute),
            Text('${p.comments}', style: const TextStyle(fontSize: 11, color: kSub, fontWeight: FontWeight.w600)),
          ]),
        ],
      ]),
    );
    return onTap == null ? row : InkWell(onTap: onTap, child: row);
  }
}

// ---------------- 전체 화면 ----------------

class PetTalkPage extends StatefulWidget {
  final Complex complex;
  const PetTalkPage({super.key, required this.complex});
  @override
  State<PetTalkPage> createState() => _PetTalkPageState();
}

class _PetTalkPageState extends State<PetTalkPage> {
  List<TalkPost>? posts;
  List<TalkPost> extra = const []; // 우리 구 글이 적을 때 아래에 잇는 전국 인기 글
  String cat = 'all';
  bool nation = false; // 12-03: 우리 구 · 전국 멍냥톡
  bool hot = false; // 인기순

  @override
  void initState() {
    super.initState();
    authTick.addListener(_load);
    talkTick.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    authTick.removeListener(_load);
    talkTick.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    await loadKids();
    final n = nation;
    final l = await talkPosts(widget.complex, nation: n);
    var ex = <TalkPost>[];
    if (!n && l.length < 8) {
      final since = DateTime.now().subtract(const Duration(days: 14));
      ex = (await talkPosts(widget.complex, nation: true)).where((p) => p.at.isAfter(since)).toList()..sort((a, b) => b.hot.compareTo(a.hot));
      ex = ex.take(5).toList();
    }
    if (mounted && n == nation) {
      setState(() {
        posts = l;
        extra = ex;
      });
    }
  }

  void _scope(bool v) {
    if (nation == v) return;
    setState(() {
      nation = v;
      posts = null;
      extra = const [];
    });
    _load();
  }

  Future<void> _write() async {
    if (!await needLogin(context, why: '소통방 글')) return;
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => _WritePage(complex: widget.complex, nation: nation, cat: cat == 'all' ? 'free' : cat)));
  }

  void _open(TalkPost p) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => _PostPage(complex: widget.complex, post: p)));

  @override
  Widget build(BuildContext context) {
    final c = widget.complex;
    final room = talkRoomName(c);
    final all = posts;
    final l = all == null ? null : (cat == 'all' ? all.toList() : all.where((p) => p.cat == cat).toList());
    if (hot && l != null) l.sort((a, b) => b.hot.compareTo(a.hot));
    return DetailPage(
      title: '멍냥 소통방',
      icon: 'pet',
      white: false,
      actions: [
        if (me != null) IconButton(tooltip: '내 프로필 그림', onPressed: () => pickAv(context), icon: const MyFace(size: 30)),
      ],
      body: Stack(children: [
        RefreshIndicator(
          onRefresh: _load,
          child: ListView(padding: EdgeInsets.fromLTRB(0, 0, 0, 100 + MediaQuery.of(context).viewPadding.bottom), children: [
            // 12-03: 가는 선 가로 탭 (우리 구 · 전국 멍냥톡) — 니즈콕 소통방과 같은 모양
            Container(
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: kLine))),
              child: Row(children: [
                for (final (v, label) in [(false, '$room 멍냥톡'), (true, '전국 멍냥톡')])
                  Expanded(
                    child: InkWell(
                      onTap: () => _scope(v),
                      child: Container(
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: nation == v ? kInk : Colors.transparent))),
                        child: Text(label,
                            style: TextStyle(fontSize: 14.5, letterSpacing: -0.4, fontWeight: nation == v ? FontWeight.w700 : FontWeight.w400, color: nation == v ? kInk : kMute)),
                      ),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 16),
            // 머리: 스티커가 모여 있는 인사
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: kPad),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    MixTitle(nation ? '전국' : room, '반려인 이웃', size: 17),
                    const SizedBox(height: 3),
                    Text(nation ? '전국 멍이·냥이 집사들과 자랑하고 물어봐요' : '자랑도, 질문도, 산책 친구 찾기도 여기서', style: T.small),
                  ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                const SizedBox(
                  width: 118,
                  height: 56,
                  child: Stack(children: [
                    Positioned(left: 0, top: 4, child: Emo('c_party', size: 50)),
                    Positioned(left: 34, top: 0, child: Emo('d_love', size: 52)),
                    Positioned(left: 70, top: 6, child: Emo('c_lol', size: 48)),
                  ]),
                ),
                ]),
              ]),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 34,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: kPad), children: [
                for (final x in [('all', '전체'), ...kTalkCats]) ...[
                  _Chip(x.$2, on: cat == x.$1, onTap: () => setState(() => cat = x.$1)),
                  const SizedBox(width: 6),
                ],
              ]),
            ),
            // 전체 N개 + 최신순 | 인기순 (로그인 전엔 숨김)
            if (me != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(kPad, 10, kPad - 4, 6),
              child: Row(children: [
                Text.rich(TextSpan(children: [
                  TextSpan(text: cat == 'all' ? '전체 ' : '${talkCatName(cat)} '),
                  TextSpan(text: '${l?.length ?? 0}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  const TextSpan(text: '개'),
                ]), style: const TextStyle(fontSize: 12.5, color: kInk)),
                const Spacer(),
                for (final (v, t) in [(false, '최신순'), (true, '인기순')])
                  InkWell(
                    onTap: () => setState(() => hot = v),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      child: Text(t, style: TextStyle(fontSize: 12.5, color: hot == v ? kInk : kMute, fontWeight: hot == v ? FontWeight.w700 : FontWeight.w400)),
                    ),
                  ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: kPad),
              child: me == null
                  ? Container(decoration: cardBox(), child: _Invite(loggedIn: false, room: room, onTap: _write))
                  : l == null
                      ? const Padding(padding: EdgeInsets.all(30), child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))))
                      : l.isEmpty
                          ? Container(
                              decoration: cardBox(),
                              padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
                              child: Column(children: [
                                const Emo('d_hmm', size: 72),
                                const SizedBox(height: 8),
                                Text(cat == 'lost' ? '실종·목격 글이 없어요. 다행이에요!' : '아직 글이 없어요. 첫 이야기를 남겨 주세요.', textAlign: TextAlign.center, style: const TextStyle(fontSize: 13.5, color: kSub)),
                              ]),
                            )
                          : Container(
                              decoration: cardBox(),
                              child: Column(children: [
                                for (var i = 0; i < l.length; i++)
                                  _TalkRow(
                                    p: l[i],
                                    last: i == l.length - 1,
                                    onTap: () => _open(l[i]),
                                  ),
                              ]),
                            ),
            ),
            // 우리 구 글이 적으면 전국 인기 글을 이어서 (빈 방처럼 보이지 않게)
            if (!nation && extra.isNotEmpty && cat == 'all' && me != null) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(kPad, 22, kPad, 8),
                child: Row(children: [
                  const MixTitle('전국 멍냥톡', '인기 글', size: 15),
                  const Spacer(),
                  InkWell(onTap: () => _scope(true), child: const Text('전국 멍냥톡 가기 ›', style: TextStyle(fontSize: 12.5, color: kSub))),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: kPad),
                child: Container(
                  decoration: cardBox(),
                  child: Column(children: [for (var i = 0; i < extra.length; i++) _TalkRow(p: extra[i], last: i == extra.length - 1, onTap: () => _open(extra[i]))]),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: kPad),
              child: Text('${nation ? '전국 반려인' : '$room 이웃'}이 함께 보는 방이에요 · 로그인한 이웃만 볼 수 있어요 · 불편한 글은 글 안에서 신고해 주세요', style: T.tiny),
            ),
          ]),
        ),
        Positioned(
          right: kPad,
          // 휴대폰 아래 단추 줄(내비게이션 바)에 가리지 않게 (대표님 11-26 「너무 밑」)
          bottom: 18 + MediaQuery.of(context).viewPadding.bottom,
          child: Material(
            color: kPoint,
            borderRadius: BorderRadius.circular(26),
            elevation: 2,
            shadowColor: Colors.black26,
            child: InkWell(
              borderRadius: BorderRadius.circular(26),
              onTap: _write,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.edit_rounded, size: 17, color: Colors.white),
                  SizedBox(width: 6),
                  Text('글쓰기', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  final bool on;
  final VoidCallback onTap;
  const _Chip(this.text, {required this.on, required this.onTap});
  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: onTap,
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(17), color: on ? kInk : Colors.white, border: Border.all(color: on ? kInk : kLine)),
          child: Center(widthFactor: 1, child: Text(text, style: TextStyle(fontSize: 12.5, color: on ? Colors.white : kInk, fontWeight: on ? FontWeight.w700 : FontWeight.w500, letterSpacing: -0.3))),
        ),
      );
}

// ---------------- 글 보기 + 댓글·스티커 ----------------

class _PostPage extends StatefulWidget {
  final Complex complex;
  final TalkPost post;
  const _PostPage({required this.complex, required this.post});
  @override
  State<_PostPage> createState() => _PostPageState();
}

class _PostPageState extends State<_PostPage> {
  late TalkPost p = widget.post;
  List<TalkComment>? cms;
  final input = TextEditingController();
  bool sending = false, picker = false;

  @override
  void initState() {
    super.initState();
    _load();
    () async {
      mine = await talkMyReact(p);
      final v = await talkView(p);
      if (mounted) setState(() => p = v);
    }();
  }

  String mine = ''; // 내가 누른 공감

  Future<void> _react(String k) async {
    if (!await needLogin(context, why: '공감')) return;
    HapticFeedback.selectionClick();
    final n = await talkToggleReact(p, k);
    if (n == null) {
      if (mounted) toast(context, const {'cute', 'thanks', 'hug'}.contains(k) ? '이 공감은 곧 열려요. 다른 공감을 눌러 주세요' : '잠시 뒤 다시 눌러 주세요');
      return;
    }
    if (mounted) {
      setState(() {
        p = n;
        mine = mine == k ? '' : k;
      });
    }
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final l = await talkComments(p);
    if (mounted) setState(() => cms = l);
  }

  Future<void> _send(String body) async {
    if (body.trim().isEmpty || sending) return;
    if (!await needLogin(context, why: '댓글')) return;
    setState(() => sending = true);
    final e = await talkComment(p, body.trim());
    if (!mounted) return;
    setState(() {
      sending = false;
      if (e == null) {
        input.clear();
        picker = false;
      }
    });
    if (e != null) {
      toast(context, e);
    } else {
      _load();
    }
  }

  Future<void> _more() async {
    final act = await showSheet<String>(
      context,
      (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(kPad, 16, kPad, 12),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (p.mine && (p.cat == 'lost' || p.cat == 'share'))
            _SheetBtn(p.done ? '다시 진행 중으로' : (p.cat == 'lost' ? '찾았어요로 바꾸기' : '나눔 완료로 바꾸기'), () => Navigator.pop(ctx, 'done')),
          if (p.mine) _SheetBtn('글 지우기', () => Navigator.pop(ctx, 'del')),
          if (!p.mine) _SheetBtn('신고하기', () => Navigator.pop(ctx, 'report')),
        ]),
      ),
    );
    if (!mounted || act == null) return;
    if (act == 'done') {
      if (await talkSetDone(p, !p.done) && mounted) {
        setState(() => p = p.copy(done: !p.done));
      }
    } else if (act == 'del') {
      if (await talkDelete(p) && mounted) Navigator.pop(context);
    } else if (act == 'report') {
      final ok = await talkReport(p, '반려동물 소통방 글 신고');
      if (mounted) toast(context, ok ? '신고했어요. 확인할게요' : '신고하지 못했어요');
    }
  }

  @override
  Widget build(BuildContext context) {
    final dong = dongOf(p.area);
    final l = cms;
    return DetailPage(
      title: talkCatName(p.cat),
      icon: 'pet',
      body: Column(children: [
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(kPad, 18, kPad, 20), children: [
            Row(children: [
              Face(p.face, size: 52),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 1),
                  Text([if (dong.isNotEmpty) dong, ago(p.at)].join(' · '), style: T.tiny),
                ]),
              ),
              IconButton(onPressed: _more, icon: const Icon(Icons.more_horiz_rounded, color: kSub)),
            ]),
            const SizedBox(height: 14),
            if (p.done) ...[Text(p.cat == 'lost' ? '찾았어요' : '완료', style: const TextStyle(fontSize: 12, color: kPoint, fontWeight: FontWeight.w700)), const SizedBox(height: 4)],
            Text(p.title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.6, height: 1.3)),
            const SizedBox(height: 10),
            if (p.text.isNotEmpty) Text(p.text, style: const TextStyle(fontSize: 14, height: 1.55)),
            for (var i = 0; i < p.photoCount; i++) ...[
              const SizedBox(height: 12),
              ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(p.photo(i), fit: BoxFit.cover, gaplessPlayback: true)),
            ],
            const SizedBox(height: 18),
            // 공감 스티커 다섯 (12-03) — 누르면 통통 튐
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              childAspectRatio: 1.15,
              children: [
              for (final (k, label, _) in kReacts)
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _react(k),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: mine == k ? const Color(0xFFFFF3D6) : Colors.transparent,
                      border: Border.all(color: mine == k ? kPoint : Colors.transparent),
                    ),
                    child: Column(children: [
                      AnimatedScale(scale: mine == k ? 1.15 : 1, duration: const Duration(milliseconds: 220), curve: Curves.easeOutBack, child: ReactIcon(k, size: 38, on: mine == k)),
                      const SizedBox(height: 2),
                      Text((p.reacts[k] ?? 0) > 0 ? '${p.reacts[k]}' : label, style: TextStyle(fontSize: 10.5, color: mine == k ? kInk : kSub, fontWeight: mine == k ? FontWeight.w800 : FontWeight.w500)),
                    ]),
                  ),
                ),
            ]),
            const SizedBox(height: 6),
            Text(['조회 ${p.views}', if (p.reactTotal > 0) '공감 ${p.reactTotal}'].join(' · '), textAlign: TextAlign.right, style: T.tiny),
            const SizedBox(height: 12),
            Container(height: 1, color: kLine),
            const SizedBox(height: 14),
            Text(l == null ? '댓글' : '댓글 ${l.length}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            if (l == null)
              const Padding(padding: EdgeInsets.all(16), child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))))
            else if (l.isEmpty)
              Text('첫 댓글이나 스티커를 남겨 보세요', style: T.small)
            else
              for (final cm in l) _CommentRow(cm: cm, onDelete: cm.mine ? () async {
                if (await talkDeleteComment(p, cm)) _load();
              } : null),
          ]),
        ),
        // 스티커 고르기 (냥이 · 멍이)
        if (picker) _StickerPicker(onPick: (id) => _send(':emo:$id:')),
        // 입력 줄
        Container(
          decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: kLine))),
          padding: EdgeInsets.fromLTRB(10, 8, 10, 8 + MediaQuery.of(context).viewPadding.bottom),
          child: Row(children: [
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => setState(() => picker = !picker),
              child: Padding(padding: const EdgeInsets.all(2), child: ReactIcon(picker ? 'wow' : 'lol', size: 32, on: picker)),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(color: const Color(0xFFF7F2E9), borderRadius: BorderRadius.circular(20)),
                alignment: Alignment.centerLeft,
                child: TextField(
                  controller: input,
                  maxLength: 300,
                  onSubmitted: _send,
                  style: const TextStyle(fontSize: 13.5),
                  decoration: const InputDecoration(isDense: true, border: InputBorder.none, counterText: '', hintText: '댓글을 남겨 주세요', hintStyle: TextStyle(fontSize: 13, color: kMute)),
                ),
              ),
            ),
            const SizedBox(width: 6),
            TextButton(onPressed: sending ? null : () => _send(input.text), child: const Text('보내기', style: TextStyle(fontWeight: FontWeight.w700))),
          ]),
        ),
      ]),
    );
  }
}

class _SheetBtn extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  const _SheetBtn(this.text, this.onTap);
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
      );
}

class _CommentRow extends StatelessWidget {
  final TalkComment cm;
  final VoidCallback? onDelete;
  const _CommentRow({required this.cm, this.onDelete});
  @override
  Widget build(BuildContext context) {
    final st = stickerOf(cm.body);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Face(cm.face, size: 34),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(cm.name, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              const SizedBox(width: 6),
              Text(ago(cm.at), style: T.tiny),
              const Spacer(),
              if (onDelete != null) InkWell(onTap: onDelete, child: const Padding(padding: EdgeInsets.all(2), child: Text('지우기', style: TextStyle(fontSize: 11, color: kMute)))),
            ]),
            const SizedBox(height: 3),
            st != null ? Emo(st, size: 92) : Text(cm.body, style: const TextStyle(fontSize: 13.5, height: 1.45)),
          ]),
        ),
      ]),
    );
  }
}

class _StickerPicker extends StatefulWidget {
  final void Function(String id) onPick;
  const _StickerPicker({required this.onPick});
  @override
  State<_StickerPicker> createState() => _StickerPickerState();
}

class _StickerPickerState extends State<_StickerPicker> {
  String kind = 'c';
  @override
  Widget build(BuildContext context) => Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            for (final k in [('c', '냥이'), ('d', '멍이')]) ...[
              _Chip(k.$2, on: kind == k.$1, onTap: () => setState(() => kind = k.$1)),
              const SizedBox(width: 6),
            ],
          ]),
          const SizedBox(height: 8),
          SizedBox(
            height: 150,
            child: GridView.count(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              children: [
                for (final n in kEmoNames)
                  Tooltip(
                    message: kEmoLabel[n] ?? '',
                    child: InkWell(borderRadius: BorderRadius.circular(10), onTap: () => widget.onPick('${kind}_$n'), child: Padding(padding: const EdgeInsets.all(2), child: Emo('${kind}_$n', size: 44))),
                  ),
              ],
            ),
          ),
        ]),
      );
}

// ---------------- 글쓰기 ----------------

const _photoCh = MethodChannel('dongne/photo');

class _Pic {
  final Uint8List full, thumb;
  _Pic(this.full, this.thumb);
}

class _WritePage extends StatefulWidget {
  final Complex complex;
  final String cat;
  final bool nation;
  const _WritePage({required this.complex, required this.cat, this.nation = false});
  @override
  State<_WritePage> createState() => _WritePageState();
}

class _WritePageState extends State<_WritePage> {
  late String cat = widget.cat;
  final title = TextEditingController();
  final body = TextEditingController();
  final pics = <_Pic>[];
  bool busy = false;

  @override
  void dispose() {
    title.dispose();
    body.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    if (pics.length >= 3) return;
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, maxHeight: 1600, imageQuality: 85);
      if (x == null) return;
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        try {
          final m = await _photoCh.invokeMapMethod<String, dynamic>('prep', {'path': x.path, 'full': 960, 'thumb': 320});
          if (m != null && m['full'] is Uint8List && m['thumb'] is Uint8List) {
            setState(() => pics.add(_Pic(m['full'] as Uint8List, m['thumb'] as Uint8List)));
            return;
          }
        } catch (_) {}
      }
      final b = await x.readAsBytes();
      if (b.length > 180 * 1024) {
        if (mounted) toast(context, '사진이 커요. 조금 작은 사진을 골라 주세요');
        return;
      }
      setState(() => pics.add(_Pic(b, b)));
    } catch (_) {}
  }

  Future<void> _save() async {
    final t = title.text.trim();
    if (t.length < 2) {
      toast(context, '제목을 두 글자 이상 써 주세요');
      return;
    }
    setState(() => busy = true);
    final e = await talkWrite(widget.complex, nation: widget.nation, cat: cat, title: t, body: body.text.trim(), photos: [for (final p in pics) p.full], thumbs: [for (final p in pics) p.thumb]);
    if (!mounted) return;
    setState(() => busy = false);
    if (e != null) {
      toast(context, e);
    } else {
      Navigator.pop(context);
      toast(context, '올렸어요');
    }
  }

  @override
  Widget build(BuildContext context) {
    return DetailPage(
      title: '소통방 글쓰기',
      icon: 'pet',
      body: ListView(padding: const EdgeInsets.fromLTRB(kPad, 16, kPad, 30), children: [
        // 12-03: 글쓴이 얼굴 = 내 프로필 그림 (누르면 바꾸기)
        Row(children: [
          InkWell(customBorder: const CircleBorder(), onTap: () => pickAv(context), child: const MyFace(size: 56)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(talkName(), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
              Text(widget.nation ? '전국 반려인 이웃에게 보여요' : '${talkRoomName(widget.complex)} 이웃에게 보여요', style: T.tiny),
            ]),
          ),
          TextButton(onPressed: () => pickAv(context), child: const Text('프로필 그림 바꾸기', style: TextStyle(fontSize: 12, color: kSub))),
        ]),
        const SizedBox(height: 16),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final x in kTalkCats) _Chip(x.$2, on: cat == x.$1, onTap: () => setState(() => cat = x.$1)),
        ]),
        const SizedBox(height: 14),
        Container(
          decoration: cardBox(r: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: TextField(
            controller: title,
            maxLength: 60,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            decoration: InputDecoration(border: InputBorder.none, counterText: '', hintText: cat == 'lost' ? '예: 송도동 공원 앞에서 갈색 푸들 봤어요' : '제목', hintStyle: const TextStyle(fontSize: 14, color: kMute, fontWeight: FontWeight.w500)),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: cardBox(r: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: TextField(
            controller: body,
            maxLength: 1000,
            minLines: 6,
            maxLines: 12,
            style: const TextStyle(fontSize: 14, height: 1.5),
            decoration: const InputDecoration(border: InputBorder.none, counterText: '', hintText: '우리 아이 자랑, 궁금한 것, 다녀온 병원 이야기…\n전화번호 같은 개인 정보는 적지 않는 게 좋아요', hintStyle: TextStyle(fontSize: 13, color: kMute, height: 1.5)),
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          for (var i = 0; i < pics.length; i++) ...[
            Stack(children: [
              ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(pics[i].thumb, width: 78, height: 78, fit: BoxFit.cover)),
              Positioned(
                right: 2,
                top: 2,
                child: InkWell(onTap: () => setState(() => pics.removeAt(i)), child: Container(decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle), padding: const EdgeInsets.all(3), child: const Icon(Icons.close, size: 13, color: Colors.white))),
              ),
            ]),
            const SizedBox(width: 8),
          ],
          if (pics.length < 3)
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: _pick,
              child: Container(
                width: 78,
                height: 78,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: kLine), color: Colors.white),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.add_photo_alternate_outlined, color: kSub, size: 22),
                  const SizedBox(height: 2),
                  Text('사진 ${pics.length}/3', style: T.tiny),
                ]),
              ),
            ),
        ]),
        const SizedBox(height: 20),
        Btn(busy ? '올리는 중…' : '올리기', primary: true, h: 48, onTap: busy ? null : _save),
      ]),
    );
  }
}

// ---------------- 공감 아이콘 (12-03 대표님: 3D 동물은 프로필에만 · 공감은 가는 선 평면 그림, 익살스럽게) ----------------
class ReactIcon extends StatelessWidget {
  final String kind; // like · lol · wow · sad · cheer
  final double size;
  final bool on;
  const ReactIcon(this.kind, {super.key, this.size = 36, this.on = false});
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _ReactPainter(kind, on));
}

class _ReactPainter extends CustomPainter {
  final String kind;
  final bool on;
  _ReactPainter(this.kind, this.on);

  static const _face = Color(0xFFFFE3A0); // 버터 노랑
  static const _faceOn = Color(0xFFFFD36B);
  static const _cheek = Color(0xFFFFB3A0);
  static const _heart = Color(0xFFFFB2A6);
  static const _heartOn = Color(0xFFFF8E7E);

  @override
  void paint(Canvas cv, Size s) {
    final u = s.width / 40; // 40칸 기준으로 그림
    final ln = Paint()
      ..color = kInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * u.clamp(0.6, 1.4)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..style = PaintingStyle.fill;
    Offset o(double x, double y) => Offset(x * u, y * u);

    void face({double cy = 21}) {
      cv.drawCircle(o(20, cy), 15 * u, fill..color = on ? _faceOn : _face);
      cv.drawCircle(o(20, cy), 15 * u, ln);
    }

    void cheeks(double y) {
      cv.drawOval(Rect.fromCenter(center: o(11, y), width: 5 * u, height: 3 * u), fill..color = _cheek);
      cv.drawOval(Rect.fromCenter(center: o(29, y), width: 5 * u, height: 3 * u), fill..color = _cheek);
    }

    switch (kind) {
      case 'like': // 볼 빨간 하트가 윙크
        final h = Path()
          ..moveTo(20 * u, 34 * u)
          ..cubicTo(6 * u, 25 * u, 3 * u, 16 * u, 8 * u, 10 * u)
          ..cubicTo(12 * u, 5 * u, 18 * u, 7 * u, 20 * u, 12 * u)
          ..cubicTo(22 * u, 7 * u, 28 * u, 5 * u, 32 * u, 10 * u)
          ..cubicTo(37 * u, 16 * u, 34 * u, 25 * u, 20 * u, 34 * u)
          ..close();
        cv.drawPath(h, fill..color = on ? _heartOn : _heart);
        cv.drawPath(h, ln);
        cv.drawCircle(o(15, 17), 1.4 * u, fill..color = kInk);
        cv.drawPath(Path()..moveTo(23 * u, 17 * u)..quadraticBezierTo(25 * u, 15 * u, 27 * u, 17 * u), ln); // 윙크
        cv.drawPath(Path()..moveTo(16.5 * u, 22 * u)..quadraticBezierTo(20 * u, 25.5 * u, 23.5 * u, 22 * u), ln);
        // 반짝
        cv.drawLine(o(33, 4), o(35, 2), ln);
        cv.drawLine(o(36, 7), o(38.5, 6), ln);
      case 'lol': // 눈 질끈 + 입 크게 + 눈물 찔끔
        face();
        cv.drawPath(Path()..moveTo(11 * u, 16 * u)..lineTo(15 * u, 18 * u)..lineTo(11 * u, 20 * u), ln);
        cv.drawPath(Path()..moveTo(29 * u, 16 * u)..lineTo(25 * u, 18 * u)..lineTo(29 * u, 20 * u), ln);
        final m = Path()
          ..moveTo(12 * u, 24 * u)
          ..lineTo(28 * u, 24 * u)
          ..quadraticBezierTo(27 * u, 33 * u, 20 * u, 33 * u)
          ..quadraticBezierTo(13 * u, 33 * u, 12 * u, 24 * u)
          ..close();
        cv.drawPath(m, fill..color = Colors.white);
        cv.drawPath(m, ln);
        cv.drawPath(Path()..moveTo(16 * u, 31 * u)..quadraticBezierTo(20 * u, 28 * u, 24 * u, 31 * u), Paint()..color = _cheek);
        for (final x in [4.5, 35.5]) {
          final t = Path()
            ..moveTo(x * u, 15 * u)
            ..quadraticBezierTo((x - 2.5) * u, 19.5 * u, x * u, 20.5 * u)
            ..quadraticBezierTo((x + 2.5) * u, 19.5 * u, x * u, 15 * u);
          cv.drawPath(t, fill..color = const Color(0xFFBFE3F5));
          cv.drawPath(t, ln);
        }
      case 'wow': // 눈 동그랗게 + 눈썹 번쩍 + 입 「오」
        face();
        for (final x in [14.0, 26.0]) {
          cv.drawCircle(o(x, 18), 3.6 * u, fill..color = Colors.white);
          cv.drawCircle(o(x, 18), 3.6 * u, ln);
          cv.drawCircle(o(x, 18.6), 1.5 * u, fill..color = kInk);
        }
        cv.drawPath(Path()..moveTo(10 * u, 11 * u)..quadraticBezierTo(13 * u, 8.5 * u, 17 * u, 10 * u), ln);
        cv.drawPath(Path()..moveTo(23 * u, 10 * u)..quadraticBezierTo(27 * u, 8.5 * u, 30 * u, 11 * u), ln);
        cv.drawOval(Rect.fromCenter(center: o(20, 28.5), width: 5.5 * u, height: 7 * u), fill..color = kInk);
        // 놀람 줄
        cv.drawLine(o(3, 7), o(6, 9), ln);
        cv.drawLine(o(37, 7), o(34, 9), ln);
        cv.drawLine(o(20, 1), o(20, 3.5), ln);
      case 'sad': // 처진 눈썹 + 삐죽 입 + 눈물 줄줄
        face();
        cv.drawLine(o(10, 13.5), o(16, 11.5), ln);
        cv.drawLine(o(30, 13.5), o(24, 11.5), ln);
        cv.drawPath(Path()..moveTo(11 * u, 19 * u)..quadraticBezierTo(14 * u, 17 * u, 17 * u, 19 * u), ln);
        cv.drawPath(Path()..moveTo(23 * u, 19 * u)..quadraticBezierTo(26 * u, 17 * u, 29 * u, 19 * u), ln);
        cv.drawPath(Path()..moveTo(15 * u, 29 * u)..quadraticBezierTo(17.5 * u, 26 * u, 20 * u, 28 * u)..quadraticBezierTo(22.5 * u, 26 * u, 25 * u, 29 * u), ln);
        final t = Path()
          ..moveTo(12 * u, 21 * u)
          ..quadraticBezierTo(8.5 * u, 27 * u, 11 * u, 29.5 * u)
          ..quadraticBezierTo(14.5 * u, 30 * u, 12 * u, 21 * u);
        cv.drawPath(t, fill..color = const Color(0xFFBFE3F5));
        cv.drawPath(t, ln);
      case 'cute': // 별 눈 + 고양이 입(ω) + 볼 빨강
        face();
        for (final x in [14.0, 26.0]) {
          final st = Path();
          for (var i = 0; i < 10; i++) {
            final r = (i.isEven ? 4.2 : 1.8) * u;
            final a = -math.pi / 2 + i * math.pi / 5;
            final pt = Offset(x * u + r * math.cos(a), 17.5 * u + r * math.sin(a));
            i == 0 ? st.moveTo(pt.dx, pt.dy) : st.lineTo(pt.dx, pt.dy);
          }
          st.close();
          cv.drawPath(st, fill..color = _heartOn);
          cv.drawPath(st, ln);
        }
        cheeks(24);
        cv.drawPath(Path()..moveTo(15.5 * u, 26 * u)..quadraticBezierTo(17.75 * u, 29.5 * u, 20 * u, 26 * u)..quadraticBezierTo(22.25 * u, 29.5 * u, 24.5 * u, 26 * u), ln);
        cv.drawLine(o(3, 10), o(5.5, 12), ln);
        cv.drawLine(o(37, 10), o(34.5, 12), ln);
      case 'thanks': // 눈웃음 + 꽃 한 송이 건네기
        face(cy: 20);
        cv.drawPath(Path()..moveTo(11 * u, 18 * u)..quadraticBezierTo(14 * u, 15 * u, 17 * u, 18 * u), ln);
        cv.drawPath(Path()..moveTo(23 * u, 18 * u)..quadraticBezierTo(26 * u, 15 * u, 29 * u, 18 * u), ln);
        cheeks(22);
        cv.drawPath(Path()..moveTo(16 * u, 24 * u)..quadraticBezierTo(20 * u, 27.5 * u, 24 * u, 24 * u), ln);
        cv.drawLine(o(31, 38), o(33, 29), ln);
        for (var i = 0; i < 5; i++) {
          final a = i * math.pi * 2 / 5 - math.pi / 2;
          cv.drawCircle(Offset(33 * u + 2.6 * u * math.cos(a), 26 * u + 2.6 * u * math.sin(a)), 1.9 * u, fill..color = _heart);
        }
        cv.drawCircle(o(33, 26), 1.5 * u, fill..color = _faceOn);
        cv.drawCircle(o(33, 26), 4.4 * u, ln..strokeWidth = ln.strokeWidth * 0.8);
        ln.strokeWidth = ln.strokeWidth / 0.8;
      case 'hug': // 머리 위에서 토닥이는 손
        face(cy: 23);
        cv.drawPath(Path()..moveTo(12 * u, 22 * u)..quadraticBezierTo(15 * u, 24 * u, 18 * u, 22 * u), ln);
        cv.drawPath(Path()..moveTo(22 * u, 22 * u)..quadraticBezierTo(25 * u, 24 * u, 28 * u, 22 * u), ln);
        cheeks(27);
        cv.drawPath(Path()..moveTo(17.5 * u, 29.5 * u)..quadraticBezierTo(20 * u, 31.5 * u, 22.5 * u, 29.5 * u), ln);
        final hand = RRect.fromRectAndRadius(Rect.fromLTWH(13 * u, 3 * u, 14 * u, 7 * u), Radius.circular(3.5 * u));
        cv.drawRRect(hand, fill..color = Colors.white);
        cv.drawRRect(hand, ln);
        cv.drawLine(o(17, 3.5), o(17, 6), ln);
        cv.drawLine(o(20.5, 3.5), o(20.5, 6), ln);
        cv.drawLine(o(31, 5), o(34, 4), ln);
        cv.drawLine(o(31, 8.5), o(34.5, 9), ln);
      case 'cheer': // 고깔 쓰고 「삑」 부는 얼굴
        face(cy: 23);
        final hat = Path()
          ..moveTo(11 * u, 11 * u)
          ..lineTo(18 * u, 1.5 * u)
          ..lineTo(23 * u, 9.5 * u)
          ..close();
        cv.drawPath(hat, fill..color = _heart);
        cv.drawPath(hat, ln);
        cv.drawCircle(o(18, 1.8), 1.8 * u, fill..color = _faceOn);
        cv.drawCircle(o(18, 1.8), 1.8 * u, ln);
        cv.drawPath(Path()..moveTo(12 * u, 20 * u)..quadraticBezierTo(15 * u, 17.5 * u, 18 * u, 20 * u), ln);
        cv.drawPath(Path()..moveTo(22 * u, 20 * u)..quadraticBezierTo(25 * u, 17.5 * u, 28 * u, 20 * u), ln);
        cheeks(25);
        // 피리
        cv.drawLine(o(20, 28), o(30, 31), ln);
        cv.drawPath(Path()..moveTo(30 * u, 31 * u)..quadraticBezierTo(37 * u, 30 * u, 36 * u, 35 * u)..quadraticBezierTo(33 * u, 37 * u, 32 * u, 34 * u), ln);
        // 꽃가루
        cv.drawLine(o(33, 18), o(36, 16), ln);
        cv.drawCircle(o(36, 23), 1.2 * u, fill..color = _heartOn);
        cv.drawCircle(o(4, 21), 1.2 * u, fill..color = _faceOn);
    }
  }

  @override
  bool shouldRepaint(_ReactPainter o) => o.kind != kind || o.on != on;
}
