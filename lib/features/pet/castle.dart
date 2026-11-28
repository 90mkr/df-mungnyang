// 멍냥캐슬 메인 화면 칸들 (대표님 11-28: 전용 앱이니 아이콘만 늘어놓지 말고, 바로 쓰거나 설명이 보이게)
// 순서: 우리 아이 인사 → 오늘의 반려 생활 → 이달의 댕냥이 → 오늘의 가이드 → 소통방 → 영상 → 생활 도구 → 우리 동네 업체 → 추모
// 업체 정보만 아이콘 줄, 나머지는 내용이 보이는 카드. 조립은 hub.dart 의 _castle()
import 'package:flutter/material.dart';

import '../../core/data.dart';
import '../../core/icons.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import 'calc.dart';
import 'data.dart';
import 'guide.dart';
import 'kids.dart';
import 'kids_page.dart';
import 'lost.dart';
import 'talk.dart';
import 'trip.dart';

Future<void> _push(BuildContext context, Widget page) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

// 칸 제목 줄 (굵은 말 + 가는 말, 오른쪽 「전체 보기」)
class CastleHead extends StatelessWidget {
  final String bold, thin;
  final String more;
  final VoidCallback? onMore;
  const CastleHead(this.bold, this.thin, {super.key, this.more = '전체 보기', this.onMore});
  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: MixTitle(bold, thin, size: 15)),
        if (onMore != null)
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onMore,
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2), child: Text(more, style: const TextStyle(fontSize: 12.5, color: kSub, fontWeight: FontWeight.w600))),
          ),
      ]);
}

// ───────── 1. 우리 아이 인사 줄 ─────────
// 등록한 아이: 얼굴 스티커 + 이름 + 챙길 날 / 생일 · 없으면 등록 초대
class KidHello extends StatelessWidget {
  final VoidCallback onChanged;
  const KidHello({super.key, required this.onChanged});

  // 다가오는 생일까지 남은 날 (올해 지났으면 내년)
  static int? _birthIn(Kid k, DateTime now) {
    final b = k.birth;
    if (b == null) return null;
    var next = DateTime(now.year, b.month, b.day);
    if (dayDiff(next, now) < 0) next = DateTime(now.year + 1, b.month, b.day);
    return dayDiff(next, now);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<List<Kid>>(
        valueListenable: kids,
        builder: (context, list, _) {
          final now = DateTime.now();
          void open() => _push(context, const PetKidsPage()).then((_) => onChanged());
          if (list.isEmpty) {
            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: open,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  const Emo('d_love', size: 46),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text.rich(TextSpan(children: [
                        TextSpan(text: '우리 아이를 ', style: TextStyle(fontWeight: FontWeight.w800)),
                        TextSpan(text: '소개해 주세요', style: TextStyle(fontWeight: FontWeight.w300)),
                      ]), style: TextStyle(fontSize: 17, letterSpacing: -0.6, height: 1.25)),
                      SizedBox(height: 2),
                      Text('접종·구충 날짜를 기억했다가 알려 드려요', style: T.small),
                    ]),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(color: kPoint, borderRadius: BorderRadius.circular(20)),
                    child: const Text('등록', style: TextStyle(fontSize: 12.5, color: Colors.white, fontWeight: FontWeight.w700)),
                  ),
                ]),
              ),
            );
          }
          final k = list.first;
          final cat = k.kind == '고양이';
          final bd = _birthIn(k, now);
          final due = dueList(now).firstOrNull;
          // 한 줄: 생일이 7일 안이면 생일 먼저, 아니면 챙길 날
          String line;
          var hot = false;
          if (bd != null && bd <= 7) {
            line = bd == 0 ? '오늘은 ${k.name} 생일이에요. 축하해요!' : '${k.name} 생일이 $bd일 남았어요';
            hot = true;
          } else if (due != null) {
            final n = dayDiff(due.$2.next, now);
            final what = careById(due.$2.id).name;
            line = n == 0 ? '${due.$1.name}, 오늘 $what 하는 날이에요' : (n > 0 ? '${due.$1.name}, $what $n일 남았어요' : '${due.$1.name}, $what ${-n}일 지났어요');
            hot = n <= 3;
          } else {
            line = '챙길 날짜를 넣어 두면 미리 알려 드려요';
          }
          final info = [k.kind, if (k.breed.isNotEmpty) k.breed, if (k.ageText.isNotEmpty) k.ageText].join(' · ');
          return InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: open,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                Emo(bd == 0 ? (cat ? 'c_party' : 'd_party') : (cat ? 'c_love' : 'd_love'), size: 48),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Flexible(child: Text(k.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.6, height: 1.2))),
                      const SizedBox(width: 6),
                      Flexible(child: Padding(padding: const EdgeInsets.only(bottom: 2), child: Text(info, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.tiny))),
                      if (list.length > 1) Padding(padding: const EdgeInsets.only(left: 6, bottom: 2), child: Text('외 ${list.length - 1}', style: T.tiny)),
                    ]),
                    const SizedBox(height: 3),
                    Text(line, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: hot ? kPoint : kSub, fontWeight: hot ? FontWeight.w700 : FontWeight.w500, letterSpacing: -0.3)),
                  ]),
                ),
                const Icon(Icons.chevron_right_rounded, size: 20, color: kMute),
              ]),
            ),
          );
        },
      );
}

// ───────── 3. 이달의 댕냥이 (컨테스트) ─────────
// 아직 받기 전: 시상대 초대 화면 + 어떻게 겨루는지 안내 (사진 올리기·좋아요는 다음 단계)
class ContestCard extends StatelessWidget {
  const ContestCard({super.key});

  void _rules(BuildContext context) => showSheet(
        context,
        (ctx) => Padding(
          padding: const EdgeInsets.fromLTRB(kPad, 18, kPad, 18),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const MixTitle('이달의 댕냥이', '이렇게 뽑아요', size: 17),
            const SizedBox(height: 12),
            for (final t in const [
              ('사진 한 장', '우리 아이 사진을 올리면 바로 참가예요'),
              ('7일 동안', '올린 뒤 7일 동안 받은 좋아요로 겨뤄요. 늦게 올려도 공평해요'),
              ('강아지·고양이 따로', '우리 구 순위와 전국 순위를 따로 뽑아요'),
              ('명예의 전당', '1·2·3위는 배지를 받고 다음 달 첫 화면에 걸려요'),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(width: 104, child: Text(t.$1, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: -0.3))),
                  Expanded(child: Text(t.$2, style: const TextStyle(fontSize: 13, color: kSub, height: 1.4))),
                ]),
              ),
            const SizedBox(height: 4),
            const Text('사진 올리기는 곧 열려요. 열리면 이 자리에서 바로 참가할 수 있어요.', style: T.small),
            const SizedBox(height: 14),
            Btn('알겠어요', primary: true, onTap: () => Navigator.pop(ctx)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final m = DateTime.now().month;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _rules(context),
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFF6DC), Color(0xFFFFE9B8)]),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFF3DDA0)),
          ),
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$m월 컨테스트', style: const TextStyle(fontSize: 11.5, color: Color(0xFF9A6B00), fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  const Text.rich(TextSpan(children: [
                    TextSpan(text: '이달의 ', style: TextStyle(fontWeight: FontWeight.w300)),
                    TextSpan(text: '댕냥이', style: TextStyle(fontWeight: FontWeight.w800)),
                  ]), style: TextStyle(fontSize: 22, letterSpacing: -0.8, height: 1.15, color: Color(0xFF3A2A00))),
                  const SizedBox(height: 4),
                  const Text('첫 주인공을 기다려요', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: Color(0xFF7A5A10), fontWeight: FontWeight.w500)),
                ]),
              ),
              // 시상대: 가운데 1위가 높게
              const SizedBox(
                width: 150,
                height: 86,
                child: Stack(clipBehavior: Clip.none, children: [
                  Positioned(left: 0, bottom: 0, child: _Podium('2', 'c_wow', 30, 44)),
                  Positioned(left: 50, bottom: 0, child: _Podium('1', 'd_party', 44, 54)),
                  Positioned(left: 104, bottom: 0, child: _Podium('3', 'c_shy', 22, 42)),
                ]),
              ),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              const Expanded(child: Text('강아지·고양이 따로 · 구·전국 순위', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: Color(0xFF7A5A10)))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(color: const Color(0xFF3A2A00), borderRadius: BorderRadius.circular(20)),
                child: const Text('어떻게 뽑나요', style: TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w700)),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _Podium extends StatelessWidget {
  final String rank, emo;
  final double h, size;
  const _Podium(this.rank, this.emo, this.h, this.size);
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 46,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Emo(emo, size: size > 46 ? 46 : size),
          Container(
            height: h,
            width: 46,
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: 3),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.75), borderRadius: const BorderRadius.vertical(top: Radius.circular(8))),
            child: Text(rank, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF9A6B00))),
          ),
        ]),
      );
}

// ───────── 4. 오늘의 가이드 ─────────
// 우리 아이 종류·나이에 맞는 글: 첫 글은 제목 + 두 줄 설명, 아래 두 편은 제목만
class GuideToday extends StatefulWidget {
  final Complex complex;
  const GuideToday({super.key, required this.complex});
  @override
  State<GuideToday> createState() => _GuideTodayState();
}

class _GuideTodayState extends State<GuideToday> {
  Guide? g;

  @override
  void initState() {
    super.initState();
    kids.addListener(_tick);
    loadGuide().then((v) {
      if (mounted) setState(() => g = v);
    });
  }

  @override
  void dispose() {
    kids.removeListener(_tick);
    super.dispose();
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final guide = g;
    if (guide == null) return const SizedBox.shrink();
    final kid = kids.value.firstOrNull;
    var list = picksFor(guide, kid, n: 9);
    if (list.isEmpty) list = guide.items.take(9).toList();
    if (list.isEmpty) return const SizedBox.shrink();
    // 날마다 다른 글이 맨 위에 오게
    final d = DateTime.now();
    final start = (d.year * 372 + d.month * 31 + d.day) % list.length;
    final show = [for (var i = 0; i < list.length && i < 3; i++) list[(start + i) % list.length]];
    void open(GuideItem x) => _push(context, PetGuideArticle(guide: guide, item: x, complex: widget.complex));
    final top = show.first;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      CastleHead(kid == null ? '오늘의' : '${kid.name}에게 맞는', '가이드', onMore: () => _push(context, PetGuidePage(complex: widget.complex))),
      const SizedBox(height: 10),
      Container(
        decoration: cardBox(),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: Column(children: [
            InkWell(
              onTap: () => open(top),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 15, 14, 14),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Text(guide.catName(top.cat), style: const TextStyle(fontSize: 11.5, color: kPoint, fontWeight: FontWeight.w700)),
                        if (guide.reviewed.contains(top.id)) const Padding(padding: EdgeInsets.only(left: 6), child: Text('수의사 감수', style: TextStyle(fontSize: 11, color: kSub, fontWeight: FontWeight.w600))),
                      ]),
                      const SizedBox(height: 4),
                      Text(top.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, letterSpacing: -0.5, height: 1.3)),
                      if (top.sub.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(top.sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: kSub, height: 1.4)),
                      ],
                    ]),
                  ),
                  const SizedBox(width: 10),
                  Image.asset('assets/art/pet_guide.png', width: 54, height: 54, filterQuality: FilterQuality.medium),
                ]),
              ),
            ),
            for (final x in show.skip(1)) ...[
              const Divider(height: 1, color: kLine, indent: 16, endIndent: 16),
              InkWell(
                onTap: () => open(x),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 11, 12, 11),
                  child: Row(children: [
                    SizedBox(width: 62, child: Text(guide.catName(x.cat), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: kSub, fontWeight: FontWeight.w600))),
                    Expanded(child: Text(x.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, letterSpacing: -0.3))),
                    const Icon(Icons.chevron_right_rounded, size: 18, color: kMute),
                  ]),
                ),
              ),
            ],
          ]),
        ),
      ),
    ]);
  }
}

// ───────── 7. 생활 도구 (설명이 보이는 카드 두 칸씩) ─────────
class ToolGrid extends StatefulWidget {
  final Complex complex;
  const ToolGrid({super.key, required this.complex});
  @override
  State<ToolGrid> createState() => _ToolGridState();
}

class _ToolGridState extends State<ToolGrid> {
  String weight = '', trip = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final w = await loadWeights();
    final k = kids.value.firstOrNull;
    final rec = k == null ? null : w[k.id];
    var wt = '';
    if (rec != null && rec.isNotEmpty) {
      final last = rec.last.$2;
      wt = '${k!.name} ${last.toStringAsFixed(1)}kg';
      if (rec.length > 1) {
        final diff = last - rec[rec.length - 2].$2;
        if (diff.abs() >= 0.05) wt += diff > 0 ? ' · ${diff.toStringAsFixed(1)}kg 늘었어요' : ' · ${(-diff).toStringAsFixed(1)}kg 줄었어요';
      }
    }
    if (mounted) setState(() => weight = wt);
    final t = await tripsNear(widget.complex.pos, km: 15);
    if (mounted && t.isNotEmpty) setState(() => trip = '${t.first.$1.title} · ${distText(t.first.$2)}');
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.complex;
    void go(Widget p) => _push(context, p).then((_) => _load());
    final cards = <_Tool>[
      _Tool('food', '사료·물', '계산', '몸무게로 하루 양 계산', () => go(const PetCalcPage())),
      _Tool('', '몸무게', '기록', weight.isEmpty ? '달마다 변화 보기' : weight, () => go(const PetCalcPage()), art: 'pet_kids', hot: weight.isNotEmpty),
      _Tool('search', '실종·구조', '공고', '보호 중인 아이들', () => go(PetLostPage(complex: c))),
      _Tool('', '같이', '갈 곳', trip.isEmpty ? '함께 가는 여행지·카페' : trip, () => go(PetTripPage(complex: c)), art: 'pet_trip', hot: trip.isNotEmpty),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const CastleHead('생활', '도구'),
      const SizedBox(height: 10),
      LayoutBuilder(builder: (ctx, box) {
        final per = box.maxWidth > 560 ? 4 : 2;
        final w = (box.maxWidth - 10 * (per - 1)) / per;
        return Wrap(spacing: 10, runSpacing: 10, children: [for (final t in cards) SizedBox(width: w, child: t)]);
      }),
    ]);
  }
}

class _Tool extends StatelessWidget {
  final String icon, bold, thin, sub;
  final String? art;
  final bool hot;
  final VoidCallback onTap;
  const _Tool(this.icon, this.bold, this.thin, this.sub, this.onTap, {this.art, this.hot = false});
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(kRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(kRadius),
          onTap: onTap,
          child: Ink(
            decoration: cardBox(),
            padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
            child: SizedBox(
              height: 58,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: MixTitle(bold, ' $thin', size: 14.5)),
                  if (art != null) Image.asset('assets/art/$art.png', width: 30, height: 30, filterQuality: FilterQuality.medium) else LineIcon(icon, size: 28),
                ]),
                const Spacer(),
                Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: hot ? kPoint : kSub, fontWeight: hot ? FontWeight.w600 : FontWeight.w400, height: 1.35, letterSpacing: -0.2)),
              ]),
            ),
          ),
        ),
      );
}

// ───────── 8. 우리 동네 업체 (아이콘 한 줄 + 곳 수) ─────────
class ShopRow extends StatelessWidget {
  final String Function(PetKind) count;
  final void Function(PetKind) onTap;
  const ShopRow({super.key, required this.count, required this.onTap});
  static const _items = [(PetKind.hosp, 'pet_hosp', '동물병원'), (PetKind.groom, 'pet_groom', '미용'), (PetKind.hotel, 'pet_hotel', '호텔·돌봄'), (PetKind.shop, 'pet_shop', '용품'), (PetKind.pharm, 'pet_pharm', '동물약국')];
  @override
  Widget build(BuildContext context) => Container(
        decoration: cardBox(),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Row(children: [
          for (final t in _items)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => onTap(t.$1),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(children: [
                    Image.asset('assets/art/${t.$2}.png', width: 40, height: 40, filterQuality: FilterQuality.medium),
                    const SizedBox(height: 5),
                    FittedBox(fit: BoxFit.scaleDown, child: Text(t.$3, maxLines: 1, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: -0.4))),
                    FittedBox(fit: BoxFit.scaleDown, child: Text(count(t.$1).isEmpty ? ' ' : count(t.$1), maxLines: 1, style: T.tiny)),
                  ]),
                ),
              ),
            ),
        ]),
      );
}

// ───────── 9. 추모 (맨 아래 차분한 띠) ─────────
class MemorialBand extends StatelessWidget {
  final VoidCallback onTap;
  const MemorialBand({super.key, required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xFFF4F1EC),
        borderRadius: BorderRadius.circular(kRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(kRadius),
          onTap: onTap,
          child: const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 12, 14),
            child: Row(children: [
              LineIcon('flower', size: 30, line: Color(0xFF6B6257), fill: Color(0xFFE6DFD3)),
              SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text.rich(TextSpan(children: [
                    TextSpan(text: '무지개다리 ', style: TextStyle(fontWeight: FontWeight.w700)),
                    TextSpan(text: '너머', style: TextStyle(fontWeight: FontWeight.w300)),
                  ]), style: TextStyle(fontSize: 14.5, letterSpacing: -0.4, color: Color(0xFF3F3A33))),
                  SizedBox(height: 2),
                  Text('허가받은 장례식장 안내와 마지막 인사 준비', style: TextStyle(fontSize: 11.5, color: Color(0xFF7C7468))),
                ]),
              ),
              Icon(Icons.chevron_right_rounded, size: 19, color: Color(0xFF9A9186)),
            ]),
          ),
        ),
      );
}
