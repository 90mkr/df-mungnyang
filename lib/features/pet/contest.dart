// 이달의 댕냥이 — 사진 콘테스트 (대표님 11-28 「시작해」)
// ─ 참가: 로그인한 분만 · 한 아이당 한 달에 사진 한 장 (한 사람 세 아이까지)
// ─ 하트: 한 아이에게 하루 한 번 · 한 달 동안 모은 하트로 순위
// ─ 순위: 강아지·고양이 따로 · 우리 구 / 전국
//
// 저장: 소통방과 같은 파이어베이스 dn_posts 를 그대로 씀 (규칙을 새로 올리지 않아도 됨)
//   cid = 'ct_<연>-<월>' (소통방 'p_…'·게시판과 섞이지 않음) · cat = 'free' · t = 아이 이름 · b = 'dog' | 'cat'
//   th = [사진 한 장(작게 줄인 것)] · ph = [] · n = 받은 하트 수
//   하트 한 번 = 댓글 칸(cm)에 '<내 번호>_<날짜>' 이름으로 한 줄 → 같은 날 두 번은 서버가 막음
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart' as fs;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/data.dart';
import '../../core/fb.dart';
import '../../core/me.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import 'calc.dart';
import 'kids.dart';
import 'kids_page.dart';
import 'places.dart';
import 'trip.dart';
import 'walk.dart';
import 'talk.dart' show Emo, talkName, dongOf;

const _heart = Color(0xFFFF6B57); // 하트: 코랄
const _gold = Color(0xFF9A6B00);

class ContestEntry {
  final String id, name, kind, uid, owner, area;
  final DateTime at;
  final Uint8List? pic;
  final String? emo; // 보기용(시연) 그림
  int n;
  ContestEntry(this.id, this.name, this.kind, this.uid, this.owner, this.area, this.at, this.pic, this.n, {this.emo});
  bool get mine => me?.uid == uid;
  bool get dog => kind != 'cat';
  String get gu => area.split('_').first;

  static ContestEntry? of(String id, Map<String, dynamic> d) {
    try {
      final th = d['th'] as List? ?? const [];
      final ph = d['ph'] as List? ?? const [];
      final src = th.isNotEmpty ? '${th.first}' : (ph.isNotEmpty ? '${ph.first}' : '');
      return ContestEntry(
        id,
        '${d['t'] ?? ''}'.trim(),
        '${d['b'] ?? ''}'.trim() == 'cat' ? 'cat' : 'dog',
        '${d['uid'] ?? ''}',
        '${d['name'] ?? ''}',
        '${d['area'] ?? ''}',
        (d['at'] is fs.Timestamp) ? (d['at'] as fs.Timestamp).toDate() : DateTime.now(),
        src.isEmpty ? null : base64Decode(src),
        (d['n'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }
}

String contestKey([DateTime? d]) {
  final t = d ?? DateTime.now();
  return 'ct_${t.year}-${t.month.toString().padLeft(2, '0')}';
}

String _day() {
  final t = DateTime.now();
  return '${t.year}${t.month.toString().padLeft(2, '0')}${t.day.toString().padLeft(2, '0')}';
}

final contestTick = ValueNotifier<int>(0);
List<ContestEntry>? _cache;
String _cacheKey = '';
DateTime _cacheAt = DateTime(2000);
final _hearted = <String>{}; // 오늘 내가 하트를 준 아이 (이 휴대폰 기억 — 서버도 따로 막음)
bool _heartedLoaded = false;
bool _demoOpened = false;

// 시연(화면 확인)용: 주소 뒤에 ?demo=contest 를 붙이면 보기 자료로 화면을 보여 줌 (서버에 쓰지 않음)
bool get contestDemo => kIsWeb && Uri.base.queryParameters['demo'] == 'contest';
List<ContestEntry> _demo() {
  final now = DateTime.now();
  const rows = [
    ('초코', 'dog', 'd_love', 128, 'songdo'), ('보리', 'dog', 'd_party', 97, 'songdo'), ('콩이', 'dog', 'd_lol', 84, 'x'),
    ('두부', 'dog', 'd_cool', 61, 'songdo'), ('호두', 'dog', 'd_yum', 40, 'x'), ('밤이', 'dog', 'd_shy', 22, 'songdo'), ('몽실', 'dog', 'd_wow', 9, 'x'),
    ('나비', 'cat', 'c_love', 110, 'songdo'), ('모찌', 'cat', 'c_cool', 73, 'x'), ('치즈', 'cat', 'c_party', 51, 'songdo'), ('까미', 'cat', 'c_shy', 18, 'x'),
  ];
  return [for (var i = 0; i < rows.length; i++) ContestEntry('demo$i', rows[i].$1, rows[i].$2, 'u$i', '${rows[i].$1}네', rows[i].$5, now, null, rows[i].$4, emo: rows[i].$3)];
}

Future<void> _loadHearted() async {
  if (_heartedLoaded) return;
  _heartedLoaded = true;
  final s = await prefGet('contest.heart.${_day()}');
  if (s != null && s.isNotEmpty) _hearted.addAll(s.split(','));
}

/// 이번 달 참가한 아이들 (하트 많은 순). 로그인 전이면 빈 목록.
Future<List<ContestEntry>> contestEntries({bool force = false}) async {
  if (contestDemo) return _cache ??= _demo();
  if (me == null || !await fbReady()) return const [];
  final key = contestKey();
  if (!force && _cache != null && _cacheKey == key && DateTime.now().difference(_cacheAt).inSeconds < 60) return _cache!;
  try {
    await _loadHearted();
    final q = await db.collection('dn_posts').where('cid', isEqualTo: key).limit(150).get();
    final list = <ContestEntry>[];
    for (final d in q.docs) {
      final e = ContestEntry.of(d.id, d.data());
      if (e != null && e.name.isNotEmpty) list.add(e);
    }
    _sort(list);
    _cache = list;
    _cacheKey = key;
    _cacheAt = DateTime.now();
    return list;
  } catch (e) {
    debugPrint('콘테스트 읽기 실패: $e');
    return _cache ?? const [];
  }
}

void _sort(List<ContestEntry> l) => l.sort((a, b) => b.n != a.n ? b.n.compareTo(a.n) : a.at.compareTo(b.at));

Future<String?> contestJoin(Complex c, {required String name, required String kind, required Uint8List pic}) async {
  final u = me;
  if (u == null) return '로그인이 필요해요';
  if (!await fbReady()) return '서버에 연결하지 못했어요';
  final mineNow = (await contestEntries(force: true)).where((e) => e.uid == u.uid).toList();
  if (mineNow.any((e) => e.name == name)) return '$name은(는) 이번 달에 이미 참가했어요';
  if (mineNow.length >= 3) return '한 달에 세 아이까지 참가할 수 있어요';
  try {
    await db.collection('dn_posts').add({
      'cid': contestKey(),
      'area': c.areaId,
      'cat': 'free',
      't': name.length < 2 ? '$name ' : name, // 저장 규칙: 제목 두 글자 이상
      'b': kind,
      'uid': u.uid,
      'name': talkName(),
      'at': fs.FieldValue.serverTimestamp(),
      'n': 0,
      'done': false,
      'ph': <String>[],
      'th': [base64Encode(pic)],
    });
    _cacheAt = DateTime(2000);
    contestTick.value++;
    return null;
  } catch (e) {
    debugPrint('콘테스트 참가 실패: $e');
    return '올리지 못했어요. 잠시 뒤 다시 해 주세요';
  }
}

bool heartedToday(ContestEntry e) => _hearted.contains(e.id);

/// 하트 주기 — 한 아이에게 하루 한 번. 잘 됐으면 null.
Future<String?> contestHeart(ContestEntry e) async {
  if (contestDemo) {
    if (!_hearted.add(e.id)) return '오늘은 이미 하트를 줬어요. 내일 또 눌러 주세요';
    e.n++;
    contestTick.value++;
    return null;
  }
  final u = me;
  if (u == null) return '로그인이 필요해요';
  if (heartedToday(e)) return '오늘은 이미 하트를 줬어요. 내일 또 눌러 주세요';
  try {
    final ref = db.collection('dn_posts').doc(e.id);
    final mark = ref.collection('cm').doc('${u.uid}_${_day()}');
    if ((await mark.get()).exists) {
      _remember(e);
      return '오늘은 이미 하트를 줬어요. 내일 또 눌러 주세요';
    }
    await mark.set({'b': '♥', 'uid': u.uid, 'name': talkName(), 'at': fs.FieldValue.serverTimestamp()});
    await ref.update({'n': fs.FieldValue.increment(1)});
    e.n++;
    _remember(e);
    final c = _cache;
    if (c != null) _sort(c);
    contestTick.value++;
    return null;
  } catch (err) {
    debugPrint('하트 실패: $err');
    return '하트를 보내지 못했어요. 잠시 뒤 다시 해 주세요';
  }
}

void _remember(ContestEntry e) {
  _hearted.add(e.id);
  prefSet('contest.heart.${_day()}', _hearted.join(','));
}

Future<bool> contestDelete(ContestEntry e) async {
  try {
    await db.collection('dn_posts').doc(e.id).delete();
    _cache?.removeWhere((x) => x.id == e.id);
    contestTick.value++;
    return true;
  } catch (_) {
    return false;
  }
}

Future<bool> contestReport(ContestEntry e, String why) async {
  final u = me;
  if (u == null || !await fbReady()) return false;
  try {
    await db.collection('dn_post_reports').add({'pid': e.id, 'cid': contestKey(), 'why': why, 'uid': u.uid, 'at': fs.FieldValue.serverTimestamp()});
    return true;
  } catch (_) {
    return false;
  }
}

Future<void> _push(BuildContext context, Widget page) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

void contestRules(BuildContext context) => showSheet(
      context,
      (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(kPad, 18, kPad, 18),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const MixTitle('이달의 댕냥이', '이렇게 뽑아요', size: 17),
          const SizedBox(height: 12),
          for (final t in const [
            ('사진 한 장', '우리 아이 사진을 올리면 바로 참가예요. 한 아이당 한 달에 한 장'),
            ('하루 한 번 하트', '마음에 드는 아이에게 하루 한 번씩 하트를 줄 수 있어요'),
            ('한 달 동안', '그달에 모은 하트로 겨루고, 다음 달 1일에 새로 시작해요'),
            ('강아지·고양이 따로', '우리 구 순위와 전국 순위를 함께 보여 드려요'),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 112, child: Text(t.$1, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: -0.3))),
                Expanded(child: Text(t.$2, style: const TextStyle(fontSize: 13, color: kSub, height: 1.4))),
              ]),
            ),
          const SizedBox(height: 10),
          Btn('알겠어요', primary: true, onTap: () => Navigator.pop(ctx)),
        ]),
      ),
    );

// ───────── 사진 한 칸 ─────────
class _Photo extends StatelessWidget {
  final ContestEntry e;
  final double r;
  const _Photo(this.e, {this.r = 14});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(r),
        child: e.pic != null
            ? Image.memory(e.pic!, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFFFFF3D6)))
            : ColoredBox(
                color: e.dog ? const Color(0xFFFFEFC4) : const Color(0xFFFFE3DC),
                child: LayoutBuilder(builder: (_, b) => Center(child: Emo(e.emo ?? (e.dog ? 'd_love' : 'c_love'), size: b.maxWidth * 0.62))),
              ),
      );
}

class _HeartCount extends StatelessWidget {
  final int n;
  final bool on;
  final double size;
  const _HeartCount(this.n, {this.on = false, this.size = 12});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(on ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: size + 2, color: _heart),
        const SizedBox(width: 3),
        Text('$n', style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: kInk, letterSpacing: -0.2)),
      ]);
}

// ───────── 메인 화면 카드 ─────────
class ContestCard extends StatefulWidget {
  final Complex complex;
  const ContestCard({super.key, required this.complex});
  @override
  State<ContestCard> createState() => _ContestCardState();
}

class _ContestCardState extends State<ContestCard> {
  List<ContestEntry> list = const [];

  @override
  void initState() {
    super.initState();
    contestTick.addListener(_load);
    authTick.addListener(_load);
    _load();
    // 화면 확인용: 주소 뒤 ?demo=<이름> 으로 안쪽 화면을 바로 엶
    final demo = kIsWeb ? (Uri.base.queryParameters['demo'] ?? '') : '';
    if (demo.isNotEmpty && !_demoOpened) {
      _demoOpened = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final c = widget.complex;
        final Widget? page = switch (demo) {
          'contest' => ContestPage(complex: c),
          'kids' => const PetKidsPage(),
          'diary' => const PetKidsPage(),
          'login' => null,
          'kidform' => const PetKidFormPage(),
          'calc' => const PetCalcPage(),
          'trip' => PetTripPage(complex: c),
          'night' => PetEmergencyPage(complex: c),
          'walk' => PetWalkPage(complex: c),
          _ => null,
        };
        if (demo == 'login') openLogin(context);
        if (page != null) _push(context, page);
      });
    }
  }

  @override
  void dispose() {
    contestTick.removeListener(_load);
    authTick.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final l = await contestEntries();
    if (mounted) setState(() => list = l);
  }

  void _open() => _push(context, ContestPage(complex: widget.complex));

  @override
  Widget build(BuildContext context) {
    final m = DateTime.now().month;
    final top = list.take(3).toList();
    final sub = list.isEmpty ? '첫 주인공을 기다려요' : '지금 ${list.length}마리가 겨루고 있어요';
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: _open,
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFF6DC), Color(0xFFFFE9B8)]),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFF3DDA0)),
          ),
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$m월 콘테스트', style: const TextStyle(fontSize: 11.5, color: _gold, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  const Text.rich(TextSpan(children: [
                    TextSpan(text: '이달의 ', style: TextStyle(fontWeight: FontWeight.w300)),
                    TextSpan(text: '댕냥이', style: TextStyle(fontWeight: FontWeight.w800)),
                  ]), style: TextStyle(fontSize: 22, letterSpacing: -0.8, height: 1.15, color: Color(0xFF3A2A00))),
                  const SizedBox(height: 4),
                  Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: Color(0xFF7A5A10), fontWeight: FontWeight.w500)),
                ]),
              ),
              SizedBox(
                width: 156,
                height: 92,
                child: Stack(clipBehavior: Clip.none, children: [
                  Positioned(left: 0, bottom: 0, child: _MiniPodium('2', top.length > 1 ? top[1] : null, 'c_wow', 26)),
                  Positioned(left: 53, bottom: 0, child: _MiniPodium('1', top.isNotEmpty ? top[0] : null, 'd_party', 40)),
                  Positioned(left: 106, bottom: 0, child: _MiniPodium('3', top.length > 2 ? top[2] : null, 'c_shy', 18)),
                ]),
              ),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => contestRules(context),
                  behavior: HitTestBehavior.opaque,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Text('어떻게 뽑나요 ›', maxLines: 1, style: TextStyle(fontSize: 11.5, color: Color(0xFF7A5A10), fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
              _PillBtn('순위 보기', onTap: _open, light: true),
              const SizedBox(width: 8),
              _PillBtn('참가하기', onTap: () => contestOpenJoin(context, widget.complex)),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _PillBtn extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final bool light;
  const _PillBtn(this.text, {required this.onTap, this.light = false});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
          decoration: BoxDecoration(color: light ? Colors.white.withValues(alpha: 0.8) : const Color(0xFF3A2A00), borderRadius: BorderRadius.circular(20)),
          child: Text(text, style: TextStyle(fontSize: 12, color: light ? const Color(0xFF3A2A00) : Colors.white, fontWeight: FontWeight.w700)),
        ),
      );
}

class _MiniPodium extends StatelessWidget {
  final String rank, emo;
  final ContestEntry? e;
  final double h;
  const _MiniPodium(this.rank, this.e, this.emo, this.h);
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 50,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (e != null)
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white, width: 1), boxShadow: kShadow),
              child: _Photo(e!, r: 11),
            )
          else
            Emo(emo, size: 42),
          const SizedBox(height: 3),
          Container(
            height: h,
            width: 50,
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: 2),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.75), borderRadius: const BorderRadius.vertical(top: Radius.circular(8))),
            child: Text(rank, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: _gold)),
          ),
        ]),
      );
}

/// 참가 화면 열기 (로그인 먼저)
Future<void> contestOpenJoin(BuildContext context, Complex c) async {
  if (!contestDemo) {
    await fbReady();
    if (me == null) {
      if (!context.mounted) return;
      toast(context, '참가하려면 먼저 로그인해 주세요');
      await openLogin(context);
      if (me == null) return;
    }
  }
  if (!context.mounted) return;
  await _push(context, ContestJoinPage(complex: c));
}

// ───────── 순위 화면 ─────────
class ContestPage extends StatefulWidget {
  final Complex complex;
  const ContestPage({super.key, required this.complex});
  @override
  State<ContestPage> createState() => _ContestPageState();
}

class _ContestPageState extends State<ContestPage> {
  List<ContestEntry>? all;
  String kind = kids.value.isNotEmpty && kids.value.first.kind == '고양이' ? 'cat' : 'dog';
  bool local = false; // 우리 구만

  @override
  void initState() {
    super.initState();
    contestTick.addListener(_load);
    authTick.addListener(_reload);
    _load();
  }

  @override
  void dispose() {
    contestTick.removeListener(_load);
    authTick.removeListener(_reload);
    super.dispose();
  }

  void _reload() => _load(force: true);

  Future<void> _load({bool force = false}) async {
    final l = await contestEntries(force: force);
    if (mounted) setState(() => all = l);
  }

  String get _gu => widget.complex.areaId.split('_').first;
  String get _guName {
    final g = widget.complex.area?.gu ?? '';
    return g.isNotEmpty ? g : '우리 구';
  }

  List<ContestEntry> get _list => [
        for (final e in all ?? const <ContestEntry>[])
          if (e.kind == kind && (!local || e.gu == _gu)) e
      ];

  Future<void> _heartIt(ContestEntry e) async {
    if (!contestDemo && me == null) {
      await openLogin(context);
      if (me == null) return;
    }
    final err = await contestHeart(e);
    if (!mounted) return;
    toast(context, err ?? '${e.name}에게 하트를 보냈어요');
  }

  void _detail(ContestEntry e, int rank) => showSheet(context, (ctx) => _Detail(e: e, rank: rank, onHeart: () => _heartIt(e)));

  @override
  Widget build(BuildContext context) {
    final m = DateTime.now().month;
    final loggedOut = !contestDemo && me == null;
    final list = _list;
    final w = MediaQuery.of(context).size.width.clamp(0.0, 720.0);
    final cols = w >= 600 ? 4 : (w >= 430 ? 3 : 2);
    return DetailPage(
      title: '이달의 댕냥이',
      icon: 'pet',
      white: false,
      actions: [
        TextButton(onPressed: () => contestRules(context), child: const Text('뽑는 방법', style: TextStyle(fontSize: 13, color: kSub, fontWeight: FontWeight.w600))),
      ],
      body: Stack(children: [
        RefreshIndicator(
          color: kPoint,
          onRefresh: () => _load(force: true),
          child: ListView(padding: const EdgeInsets.fromLTRB(kPad, 16, kPad, 110), children: [
            Text.rich(
              TextSpan(children: [
                TextSpan(text: '$m월 ', style: const TextStyle(fontWeight: FontWeight.w300)),
                TextSpan(text: kind == 'dog' ? '멍멍이' : '야옹이', style: const TextStyle(fontWeight: FontWeight.w800)),
                const TextSpan(text: ' 순위', style: TextStyle(fontWeight: FontWeight.w300)),
              ]),
              style: const TextStyle(fontSize: 22, letterSpacing: -0.8, height: 1.2),
            ),
            const SizedBox(height: 4),
            const Text('마음에 드는 아이에게 하루 한 번 하트를 눌러 주세요', style: T.small),
            const SizedBox(height: 14),
            Row(children: [
              _Seg(const ['강아지', '고양이'], kind == 'dog' ? 0 : 1, (i) => setState(() => kind = i == 0 ? 'dog' : 'cat')),
              const Spacer(),
              _Seg(['전국', _guName], local ? 1 : 0, (i) => setState(() => local = i == 1)),
            ]),
            const SizedBox(height: 18),
            if (loggedOut)
              _Empty(
                emo: 'd_shy',
                title: '로그인하면 순위가 보여요',
                sub: '참가한 아이들 사진과 하트는\n로그인한 분께만 보여 드려요',
                btn: '로그인하기',
                onTap: () async {
                  await openLogin(context);
                  _load(force: true);
                },
              )
            else if (all == null)
              const Padding(padding: EdgeInsets.only(top: 60), child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: kPoint))))
            else if (list.isEmpty)
              _Empty(
                emo: kind == 'dog' ? 'd_party' : 'c_party',
                title: local ? '$_guName 첫 주인공을 기다려요' : '첫 주인공을 기다려요',
                sub: '지금 올리면 바로 1위예요',
                btn: '우리 아이 참가하기',
                onTap: () => contestOpenJoin(context, widget.complex),
              )
            else ...[
              _Top3(list.take(3).toList(), onTap: _detail, onHeart: _heartIt),
              if (list.length > 3) ...[
                const SizedBox(height: 22),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, crossAxisSpacing: 10, mainAxisSpacing: 14, childAspectRatio: 0.78),
                  itemCount: list.length - 3,
                  itemBuilder: (_, i) => _Tile(list[i + 3], i + 4, onTap: () => _detail(list[i + 3], i + 4), onHeart: () => _heartIt(list[i + 3])),
                ),
              ],
            ],
          ]),
        ),
        if (!loggedOut)
          Positioned(
            left: kPad,
            right: kPad,
            bottom: 16,
            child: Container(
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), boxShadow: [BoxShadow(color: const Color(0xFF6B4A1E).withValues(alpha: 0.18), blurRadius: 14)]),
              child: Btn('우리 아이 참가하기', icon: 'pet', primary: true, h: 50, onTap: () => contestOpenJoin(context, widget.complex)),
            ),
          ),
      ]),
    );
  }
}

// 둘 중 하나 고르기 (붙은 알약 모양)
class _Seg extends StatelessWidget {
  final List<String> items;
  final int on;
  final ValueChanged<int> onTap;
  const _Seg(this.items, this.on, this.onTap);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: kLine)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < items.length; i++)
            GestureDetector(
              onTap: () => onTap(i),
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
                decoration: BoxDecoration(color: i == on ? kPoint : Colors.transparent, borderRadius: BorderRadius.circular(19)),
                child: Text(items[i], style: TextStyle(fontSize: 12.5, fontWeight: i == on ? FontWeight.w700 : FontWeight.w500, color: i == on ? Colors.white : kSub, letterSpacing: -0.3)),
              ),
            ),
        ]),
      );
}

class _Empty extends StatelessWidget {
  final String emo, title, sub, btn;
  final VoidCallback onTap;
  const _Empty({required this.emo, required this.title, required this.sub, required this.btn, required this.onTap});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 36),
        child: Column(children: [
          Emo(emo, size: 96),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
          const SizedBox(height: 6),
          Text(sub, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: kSub, height: 1.4)),
          const SizedBox(height: 18),
          SizedBox(width: 200, child: Btn(btn, primary: true, onTap: onTap)),
        ]),
      );
}

// 1·2·3위 시상대: 가운데 1위가 크고 높게
class _Top3 extends StatelessWidget {
  final List<ContestEntry> top;
  final void Function(ContestEntry, int) onTap;
  final void Function(ContestEntry) onHeart;
  const _Top3(this.top, {required this.onTap, required this.onHeart});

  Widget _one(ContestEntry? e, int rank, double lift) {
    final big = rank == 1;
    return Expanded(
      flex: big ? 12 : 10,
      child: Padding(
        padding: EdgeInsets.only(top: lift),
        child: e == null
            ? const SizedBox.shrink()
            : GestureDetector(
                onTap: () => onTap(e, rank),
                child: Column(children: [
                  Stack(clipBehavior: Clip.none, children: [
                    AspectRatio(
                      aspectRatio: 1,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(big ? 22 : 18),
                          border: Border.all(color: big ? const Color(0xFFFFC94D) : Colors.white, width: 1),
                          boxShadow: [BoxShadow(color: const Color(0xFF6B4A1E).withValues(alpha: big ? 0.16 : 0.09), blurRadius: big ? 18 : 12)],
                        ),
                        child: _Photo(e, r: big ? 21 : 17),
                      ),
                    ),
                    Positioned(
                      left: -4,
                      top: -8,
                      child: Container(
                        width: big ? 30 : 25,
                        height: big ? 30 : 25,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: big ? const Color(0xFFFFC94D) : Colors.white, borderRadius: BorderRadius.circular(9), border: Border.all(color: big ? const Color(0xFFFFC94D) : kLine), boxShadow: kShadow),
                        child: Text('$rank', style: TextStyle(fontSize: big ? 15 : 12.5, fontWeight: FontWeight.w800, color: big ? const Color(0xFF3A2A00) : _gold)),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  Text(e.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: big ? 15.5 : 13.5, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
                  const SizedBox(height: 4),
                  GestureDetector(
                    onTap: () => onHeart(e),
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: heartedToday(e) ? _heart.withValues(alpha: 0.5) : kLine)),
                      child: _HeartCount(e.n, on: heartedToday(e), size: big ? 13 : 12),
                    ),
                  ),
                ]),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _one(top.length > 1 ? top[1] : null, 2, 26),
        const SizedBox(width: 12),
        _one(top.isNotEmpty ? top[0] : null, 1, 0),
        const SizedBox(width: 12),
        _one(top.length > 2 ? top[2] : null, 3, 34),
      ]);
}

class _Tile extends StatelessWidget {
  final ContestEntry e;
  final int rank;
  final VoidCallback onTap, onHeart;
  const _Tile(this.e, this.rank, {required this.onTap, required this.onHeart});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Stack(fit: StackFit.expand, children: [
              Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), boxShadow: kShadow), child: _Photo(e, r: 16)),
              Positioned(
                left: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(10)),
                  child: Text('$rank위', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: kSub)),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 7),
          Row(children: [
            Expanded(child: Text(e.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, letterSpacing: -0.4))),
            GestureDetector(
              onTap: onHeart,
              behavior: HitTestBehavior.opaque,
              child: Padding(padding: const EdgeInsets.fromLTRB(8, 2, 0, 2), child: _HeartCount(e.n, on: heartedToday(e))),
            ),
          ]),
        ]),
      );
}

// 사진 크게 보기 + 하트
class _Detail extends StatefulWidget {
  final ContestEntry e;
  final int rank;
  final Future<void> Function() onHeart;
  const _Detail({required this.e, required this.rank, required this.onHeart});
  @override
  State<_Detail> createState() => _DetailState();
}

class _DetailState extends State<_Detail> {
  bool busy = false;

  Future<void> _report() async {
    final ok = await contestReport(widget.e, '콘테스트 사진 신고');
    if (!mounted) return;
    Navigator.pop(context);
    toast(context, ok ? '신고를 보냈어요. 담당자가 확인할게요' : '신고를 보내지 못했어요');
  }

  Future<void> _delete() async {
    final ok = await contestDelete(widget.e);
    if (!mounted) return;
    Navigator.pop(context);
    toast(context, ok ? '참가를 취소했어요' : '지우지 못했어요');
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.e;
    final dong = dongOf(e.area);
    final on = heartedToday(e);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(kPad, 16, kPad, 18),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: AspectRatio(aspectRatio: 1, child: _Photo(e, r: 18)))),
        const SizedBox(height: 14),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Flexible(child: Text(e.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.6))),
          const SizedBox(width: 8),
          Padding(padding: const EdgeInsets.only(bottom: 3), child: Text('${e.dog ? '강아지' : '고양이'} ${widget.rank}위', style: const TextStyle(fontSize: 12.5, color: _gold, fontWeight: FontWeight.w700))),
          const Spacer(),
          Padding(padding: const EdgeInsets.only(bottom: 2), child: _HeartCount(e.n, on: on, size: 15)),
        ]),
        const SizedBox(height: 3),
        Text([e.owner, if (dong.isNotEmpty) dong].join(' · '), style: T.small),
        const SizedBox(height: 16),
        Btn(
          busy ? '보내는 중…' : (on ? '오늘 하트를 보냈어요' : '하트 보내기'),
          primary: !on,
          h: 50,
          onTap: busy || on
              ? null
              : () async {
                  setState(() => busy = true);
                  await widget.onHeart();
                  if (mounted) setState(() => busy = false);
                },
        ),
        const SizedBox(height: 6),
        Center(
          child: TextButton(
            onPressed: e.mine || isAdmin ? _delete : _report,
            child: Text(e.mine ? '참가 취소하기' : (isAdmin ? '관리자: 이 사진 지우기' : '이 사진 신고하기'), style: const TextStyle(fontSize: 12, color: kMute)),
          ),
        ),
      ]),
    );
  }
}

// ───────── 참가하기 ─────────
const _photoCh = MethodChannel('dongne/photo');

class ContestJoinPage extends StatefulWidget {
  final Complex complex;
  const ContestJoinPage({super.key, required this.complex});
  @override
  State<ContestJoinPage> createState() => _ContestJoinPageState();
}

class _ContestJoinPageState extends State<ContestJoinPage> {
  late final name = TextEditingController(text: kids.value.isNotEmpty ? kids.value.first.name.trim() : '');
  String kind = kids.value.isNotEmpty && kids.value.first.kind == '고양이' ? 'cat' : 'dog';
  Uint8List? pic;
  bool busy = false;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1200, maxHeight: 1200, imageQuality: 80);
      if (x == null) return;
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        try {
          final m = await _photoCh.invokeMapMethod<String, dynamic>('prep', {'path': x.path, 'full': 560, 'thumb': 320});
          if (m != null && m['full'] is Uint8List) {
            setState(() => pic = m['full'] as Uint8List);
            return;
          }
        } catch (_) {}
      }
      final b = await x.readAsBytes();
      if (b.length > 180 * 1024) {
        if (mounted) toast(context, '사진이 커요. 조금 작은 사진을 골라 주세요');
        return;
      }
      setState(() => pic = b);
    } catch (_) {
      if (mounted) toast(context, '사진을 가져오지 못했어요');
    }
  }

  Future<void> _save() async {
    final n = name.text.trim();
    if (n.isEmpty) {
      toast(context, '아이 이름을 적어 주세요');
      return;
    }
    if (n.length > 12) {
      toast(context, '이름은 12자까지 적을 수 있어요');
      return;
    }
    final p = pic;
    if (p == null) {
      toast(context, '사진을 한 장 골라 주세요');
      return;
    }
    if (contestDemo) {
      Navigator.pop(context);
      toast(context, '보기 화면에서는 올라가지 않아요');
      return;
    }
    setState(() => busy = true);
    final e = await contestJoin(widget.complex, name: n, kind: kind, pic: p);
    if (!mounted) return;
    setState(() => busy = false);
    if (e != null) {
      toast(context, e);
    } else {
      Navigator.pop(context);
      toast(context, '$n, 참가했어요! 하트를 모아 보세요');
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = DateTime.now().month;
    final ks = kids.value;
    return DetailPage(
      title: '콘테스트 참가',
      icon: 'pet',
      body: ListView(padding: const EdgeInsets.fromLTRB(kPad, 18, kPad, 30), children: [
        Text.rich(
          TextSpan(children: [
            TextSpan(text: '$m월 ', style: const TextStyle(fontWeight: FontWeight.w300)),
            const TextSpan(text: '이달의 댕냥이', style: TextStyle(fontWeight: FontWeight.w800)),
          ]),
          style: const TextStyle(fontSize: 20, letterSpacing: -0.7, height: 1.2),
        ),
        const SizedBox(height: 4),
        const Text('제일 예쁘게 나온 사진 한 장이면 돼요', style: T.small),
        const SizedBox(height: 16),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: AspectRatio(
              aspectRatio: 1,
              child: GestureDetector(
                onTap: _pick,
                child: Container(
                  decoration: BoxDecoration(color: const Color(0xFFFFF6DC), borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFF3DDA0))),
                  clipBehavior: Clip.antiAlias,
                  child: pic != null
                      ? Image.memory(pic!, fit: BoxFit.cover, gaplessPlayback: true)
                      : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Emo(kind == 'dog' ? 'd_wow' : 'c_wow', size: 84),
                          const SizedBox(height: 10),
                          const Text('여기를 눌러 사진 고르기', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFF7A5A10))),
                          const SizedBox(height: 3),
                          const Text('네모나게 잘려 보여요', style: TextStyle(fontSize: 11.5, color: _gold)),
                        ]),
                ),
              ),
            ),
          ),
        ),
        if (pic != null) Center(child: TextButton(onPressed: _pick, child: const Text('다른 사진 고르기', style: TextStyle(fontSize: 12.5, color: kSub)))),
        const SizedBox(height: 16),
        const Text('아이 이름', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        const SizedBox(height: 7),
        TextField(
          controller: name,
          maxLength: 12,
          style: const TextStyle(fontSize: 14.5),
          decoration: InputDecoration(
            hintText: '예: 초코',
            counterText: '',
            isDense: true,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: kLine)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: kPoint)),
          ),
        ),
        if (ks.length > 1) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final k in ks)
              if (k.name.trim().isNotEmpty)
                ChoiceChipBox(k.name.trim(), on: name.text.trim() == k.name.trim(), onTap: () => setState(() {
                      name.text = k.name.trim();
                      kind = k.kind == '고양이' ? 'cat' : 'dog';
                    })),
          ]),
        ],
        const SizedBox(height: 16),
        const Text('어느 쪽으로 겨룰까요', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        const SizedBox(height: 7),
        Row(children: [
          ChoiceChipBox('강아지', on: kind == 'dog', onTap: () => setState(() => kind = 'dog')),
          const SizedBox(width: 10),
          ChoiceChipBox('고양이', on: kind == 'cat', onTap: () => setState(() => kind = 'cat')),
        ]),
        const SizedBox(height: 24),
        Btn(busy ? '올리는 중…' : '참가하기', primary: true, h: 50, onTap: busy ? null : _save),
        const SizedBox(height: 10),
        const Text('한 아이당 한 달에 한 장 · 남의 사진이나 불쾌한 사진은 지워질 수 있어요', textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: kMute, height: 1.4)),
      ]),
    );
  }
}
