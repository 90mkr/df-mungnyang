// 댕냥 다이어리 — 우리 아이 수첩을 「가죽 다이어리」 모양으로 (대표님 시안 11-29)
// 가죽 표지 + 고리 + 종이 한 장, 오른쪽 색인 탭 여섯 개:
//   일정(주간 달력·그날 챙길 것·할 일) · 메모(붙임쪽지) · 건강(몸무게·병원) · 관리(접종·구충 D-day) · 사진(한 장) · 기록(한 일)
// 아이 자료·챙길 것은 kids.dart 그대로, 다이어리만의 것(할 일·메모·기록)은 휴대폰 기억 칸 'pet.diary',
// 사진은 아이마다 'pet.kidphoto.<번호>' (작게 줄인 한 장 — 대표님 11-26: 수첩 사진은 증명사진처럼 한 장만)
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/data.dart';
import '../../core/fb.dart';
import '../../core/me.dart' show openLogin;
import '../../core/notify.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import 'calc.dart' show loadWeights, saveWeights, WeightChart, PetCalcPage, rer, lifeFactor, Life;
import 'deco.dart';
import 'family.dart';
import 'kids.dart';

const _leather = Color(0xFFB9723D);
const _leatherDark = Color(0xFF9A5A2C);
const _paper = Color(0xFFFFF8EA);
const _brown = Color(0xFF5B3418);

String _key(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);
const _wk = ['일', '월', '화', '수', '목', '금', '토'];
String _md(DateTime d) => '${d.month}월 ${d.day}일';

bool get diaryDemo => kIsWeb && Uri.base.queryParameters['demo'] == 'diary';

class DiaryData {
  Map<String, List<List<dynamic>>> todo = {}; // 날짜 → [[할 일, 했나(0·1)], …]
  List<(DateTime, String)> memo = []; // 최근이 앞
  List<(DateTime, int, String)> log = []; // (날짜, 아이 번호, 한 일) 최근이 앞
  Map<String, List<List<dynamic>>> rec = {}; // 날짜 → [[아이 번호, 종류, '시:분', 덧붙임], …] 데일리 기록 (밥·간식·물·배변·산책)

  static Future<DiaryData> load() async {
    final d = DiaryData();
    try {
      final j = jsonDecode(await prefGet('pet.diary') ?? '{}');
      if (j is Map) {
        (j['todo'] as Map?)?.forEach((k, v) {
          if (v is List) d.todo['$k'] = [for (final e in v) if (e is List && e.length >= 2) ['${e[0]}', e[1] == 1 ? 1 : 0]];
        });
        (j['rec'] as Map?)?.forEach((k, v) {
          if (v is List) d.rec['$k'] = [for (final e in v) if (e is List && e.length >= 3) [(e[0] as num).toInt(), '${e[1]}', '${e[2]}', e.length > 3 ? '${e[3]}' : '']];
        });
        for (final e in (j['memo'] as List? ?? const [])) {
          final t = e is List && e.length >= 2 ? DateTime.tryParse('${e[0]}') : null;
          if (t != null) d.memo.add((t, '${e[1]}'));
        }
        for (final e in (j['log'] as List? ?? const [])) {
          final t = e is List && e.length >= 3 ? DateTime.tryParse('${e[0]}') : null;
          if (t != null) d.log.add((t, (e[1] as num?)?.toInt() ?? 0, '${e[2]}'));
        }
      }
    } catch (_) {}
    return d;
  }

  Future<void> save() => prefSet(
      'pet.diary',
      jsonEncode({
        'todo': todo,
        'rec': {for (final k in (rec.keys.toList()..sort()).reversed.take(120)) k: rec[k]},
        'memo': [for (final m in memo.take(100)) [_key(m.$1), m.$2]],
        'log': [for (final l in log.take(300)) [_key(l.$1), l.$2, l.$3]],
      }));

  void addLog(int kid, String text) => log.insert(0, (_day(DateTime.now()), kid, text));
}

void _dash(Canvas c, Path p, Paint paint, {double dash = 6, double gap = 5}) {
  for (final m in p.computeMetrics()) {
    var d = 0.0;
    while (d < m.length) {
      c.drawPath(m.extractPath(d, math.min(d + dash, m.length)), paint);
      d += dash + gap;
    }
  }
}

// 가죽 표지: 둥근 갈색 판 + 가장자리 바느질
class _Cover extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final r = RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(30));
    canvas.drawRRect(r.shift(const Offset(0, 3)), Paint()..color = const Color(0x33603818)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    canvas.drawRRect(r, Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFC98347), _leather, _leatherDark]).createShader(Offset.zero & s));
    final st = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFF1CFA0);
    _dash(canvas, Path()..addRRect(r.deflate(6)), st, dash: 7, gap: 5);
  }

  @override
  bool shouldRepaint(_Cover o) => false;
}

// 종이 안쪽 점선 테두리
class _PaperEdge extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final r = RRect.fromRectAndRadius((Offset.zero & s).deflate(7), const Radius.circular(18));
    _dash(
        canvas,
        Path()..addRRect(r),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0xFFE6D3B4),
        dash: 5,
        gap: 4);
  }

  @override
  bool shouldRepaint(_PaperEdge o) => false;
}

// 금빛 고리 하나
class _Ring extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final r = RRect.fromRectAndRadius(Rect.fromLTWH(0, 1, s.width, s.height - 2), Radius.circular(s.height / 2));
    canvas.drawRRect(r.shift(const Offset(0, 2)), Paint()..color = const Color(0x40603818)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));
    canvas.drawRRect(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5
          ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFF7DFA6), Color(0xFFD9A54A), Color(0xFFB98432)]).createShader(Offset.zero & s));
    canvas.drawRRect(
        r.deflate(1.2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0x99FFF3D0));
  }

  @override
  bool shouldRepaint(_Ring o) => false;
}

const _tabs = [
  ('일정', Icons.calendar_today_outlined, Color(0xFFFFE7A0)),
  ('메모', Icons.edit_outlined, Color(0xFFFFD2D6)),
  ('건강', Icons.favorite_border_rounded, Color(0xFFE4D4F4)),
  ('관리', Icons.fact_check_outlined, Color(0xFFD5EBC9)),
  ('사진', Icons.image_outlined, Color(0xFFCDE7F4)),
  ('기록', Icons.star_border_rounded, Color(0xFFEBDAF6)),
];

class PetDiary extends StatefulWidget {
  final List<Kid> list;
  final void Function(Kid? k) onEdit;
  const PetDiary({super.key, required this.list, required this.onEdit});
  @override
  State<PetDiary> createState() => _PetDiaryState();
}

class _PetDiaryState extends State<PetDiary> {
  int tab = 0, kidAt = 0;
  DateTime day = _day(DateTime.now());
  DiaryData data = DiaryData();
  Map<int, List<(DateTime, double)>> weights = {};
  final photos = <int, Uint8List>{};

  Kid get kid => widget.list[kidAt.clamp(0, widget.list.length - 1)];

  // 가족 공유
  FamLink? fam;
  List<FamEvent> famEv = const [];
  StreamSubscription<List<FamEvent>>? _sub;
  final _seen = <String>{};
  bool _firstSnap = true;

  String _recName(String type) => _recKinds.firstWhere((k) => k.$1 == type, orElse: () => _recKinds.first).$2;

  Future<void> _watch() async {
    await _sub?.cancel();
    _sub = null;
    _seen.clear();
    _firstSnap = true;
    final l = diaryDemo ? null : await famOf(kid.id);
    if (!mounted) return;
    setState(() {
      fam = l;
      famEv = const [];
    });
    if (l == null || me == null || !await fbReady()) return;
    _sub = famWatch(l).listen((ev) {
      if (!mounted) return;
      final fresh = [for (final e in ev) if (!_seen.contains(e.id) && !e.mine) e];
      _seen.addAll(ev.map((e) => e.id));
      if (!_firstSnap && fresh.isNotEmpty) {
        final e = fresh.first;
        final msg = '${e.name}님이 ${kid.name} ${_recName(e.type)} 기록을 남겼어요';
        toast(context, msg);
        scheduleNote(790000 + kid.id % 1000, DateTime.now().add(const Duration(seconds: 2)), '${kid.name} · ${_recName(e.type)}', msg);
      }
      _firstSnap = false;
      setState(() => famEv = ev);
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _joinByCode() async {
    final c = await _ask('초대 코드', '여섯 글자');
    if (c == null || c.isEmpty) return;
    final err = await famJoin(c);
    if (mounted) toast(context, err ?? '가족 아이를 수첩에 넣었어요');
  }

  Future<void> _family() async {
    if (me == null) {
      toast(context, '가족과 함께 보려면 먼저 로그인해 주세요');
      await openLogin(context);
      if (me == null || !mounted) return;
    }
    await showSheet<void>(
        context,
        (ctx) => StatefulBuilder(builder: (ctx, set) {
              final l = fam;
              final others = [for (final e in famEv) if (!e.mine) e];
              return Padding(
                padding: const EdgeInsets.fromLTRB(kPad, 8, kPad, 18),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const MixTitle('가족과', '함께 보기', size: 16),
                  const SizedBox(height: 4),
                  Text('초대 코드를 가족에게 알려 주면 ${kid.name}의 밥·물·산책 기록을 서로 볼 수 있어요.', style: T.small),
                  const SizedBox(height: 14),
                  if (l == null)
                    RoundBtn('초대 코드 만들기', h: 48, onTap: () async {
                      final r = await famCreate(kid);
                      if (r.$1 == null) {
                        if (ctx.mounted) toast(ctx, r.$2 ?? '만들지 못했어요');
                        return;
                      }
                      await _watch();
                      if (ctx.mounted) set(() {});
                    })
                  else ...[
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                      decoration: BoxDecoration(color: const Color(0xFFFFF4DC), borderRadius: BorderRadius.circular(16)),
                      child: Row(children: [
                        const Text('초대 코드', style: T.small),
                        const SizedBox(width: 12),
                        Expanded(child: Text(l.code, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: 3, color: _brown))),
                        TextButton(
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: l.code));
                              toast(ctx, '초대 코드를 복사했어요');
                            },
                            child: const Text('복사', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF8A4A1E)))),
                      ]),
                    ),
                    const SizedBox(height: 8),
                    const Text('가족은 멍냥캐슬에 로그인한 뒤 「우리 아이」에서\n「초대 코드로 들어가기」에 이 코드를 적으면 돼요.', style: T.tiny),
                    if (others.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      for (final e in others.take(5))
                        Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text('${e.day.substring(5).replaceAll('-', '. ')}. ${e.time}  ${e.name} · ${_recName(e.type)}${e.extra.isEmpty ? '' : ' ${e.extra}'}', style: const TextStyle(fontSize: 12.5, color: _brown))),
                    ],
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                          onPressed: () async {
                            await famLeave(kid.id);
                            await _watch();
                            if (ctx.mounted) Navigator.pop(ctx);
                          },
                          child: const Text('함께 보기 그만하기', style: TextStyle(fontSize: 12, color: kMute))),
                    ),
                  ],
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _joinByCode();
                        },
                        child: const Text('초대 코드로 가족 아이 들어가기 ›', style: TextStyle(fontSize: 12.5, color: Color(0xFF8A4A1E), fontWeight: FontWeight.w600))),
                  ),
                ]),
              );
            }));
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final d = await DiaryData.load();
    final w = await loadWeights();
    for (final k in widget.list) {
      try {
        final s = await prefGet('pet.kidphoto.${k.id}');
        if (s != null && s.isNotEmpty) photos[k.id] = base64Decode(s);
      } catch (_) {}
    }
    if (diaryDemo && d.todo.isEmpty && d.memo.isEmpty) {
      d.todo[_key(day)] = [['아침 산책하기', 1], ['간식 사 오기', 0]];
      d.memo.add((day, '오늘도 산책하면서\n신나게 뛰어놀았어요!'));
      d.log.add((day, kid.id, '몸무게 5.2kg'));
    }
    if (mounted) {
      setState(() {
        data = d;
        weights = w;
      });
      _watch();
    }
  }

  Future<String?> _ask(String title, String hint, {bool number = false, int lines = 1}) {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
        content: TextField(
          controller: c,
          autofocus: true,
          maxLines: lines,
          maxLength: lines > 1 ? 120 : 30,
          keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
          decoration: inputDeco(hint),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('취소', style: TextStyle(color: kSub))),
          TextButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('저장', style: TextStyle(fontWeight: FontWeight.w800))),
        ],
      ),
    );
  }

  Future<void> _addTodo() async {
    final t = await _ask('${_md(day)} 할 일', '예: 아침 산책하기');
    if (t == null || t.isEmpty) return;
    setState(() => (data.todo[_key(day)] ??= []).add([t, 0]));
    await data.save();
  }

  Future<void> _addMemo() async {
    final t = await _ask('메모', '오늘 있었던 일을 적어 보세요', lines: 4);
    if (t == null || t.isEmpty) return;
    setState(() => data.memo.insert(0, (_day(DateTime.now()), t)));
    await data.save();
  }

  Future<void> _addWeight() async {
    final t = await _ask('${kid.name} 몸무게 (kg)', '예: 4.2', number: true);
    final v = double.tryParse(t ?? '');
    if (v == null || v <= 0 || v > 120) return;
    final today = _day(DateTime.now());
    final l = List.of(weights[kid.id] ?? const <(DateTime, double)>[])..removeWhere((e) => _day(e.$1) == today);
    l.add((today, v));
    weights[kid.id] = l;
    kid.weight = v;
    data.addLog(kid.id, '몸무게 ${v}kg');
    setState(() {});
    if (diaryDemo) return;
    await saveWeights(weights);
    await saveKids(kids.value);
    await data.save();
  }

  Future<void> _careDone(Care c) async {
    c.last = DateTime.now();
    data.addLog(kid.id, careById(c.id).name);
    setState(() {});
    if (!diaryDemo) {
      await saveKids(kids.value);
      await data.save();
    }
    if (mounted) toast(context, '${careById(c.id).name} 기록했어요 · 다음은 ${_md(c.next)}');
  }

  Future<void> _pickPhoto() async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1000, maxHeight: 1000, imageQuality: 80);
      if (x == null) return;
      Uint8List? b;
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        try {
          final m = await const MethodChannel('dongne/photo').invokeMapMethod<String, dynamic>('prep', {'path': x.path, 'full': 520, 'thumb': 320});
          if (m != null && m['full'] is Uint8List) b = m['full'] as Uint8List;
        } catch (_) {}
      }
      b ??= await x.readAsBytes();
      if (b.length > 200 * 1024) {
        if (mounted) toast(context, '사진이 커요. 조금 작은 사진을 골라 주세요');
        return;
      }
      setState(() => photos[kid.id] = b!);
      await prefSet('pet.kidphoto.${kid.id}', base64Encode(b));
    } catch (_) {
      if (mounted) toast(context, '사진을 가져오지 못했어요');
    }
  }

  void _fab() {
    switch (tab) {
      case 0:
        _addTodo();
      case 1:
        _addMemo();
      case 2:
        _addWeight();
      case 3:
        widget.onEdit(kid);
      case 4:
        _pickPhoto();
    }
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: const Color(0xFFFBEEDD),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: LayoutBuilder(builder: (ctx, box) {
              final h = box.maxHeight;
              final tabH = ((h - 110) / 6 - 6).clamp(46.0, 80.0);
              final ringGap = (h - 120) / 5;
              return Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 6, 12),
                child: Stack(clipBehavior: Clip.none, children: [
                  Positioned.fill(right: 6, child: CustomPaint(painter: _Cover())),
                  // 색인 탭 (종이 뒤에서 오른쪽으로 삐져나옴)
                  Positioned(
                    right: 0,
                    top: 44,
                    child: Column(children: [
                      for (var i = 0; i < _tabs.length; i++)
                        GestureDetector(
                          onTap: () => setState(() => tab = i),
                          child: Container(
                            width: 64,
                            height: tabH,
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.only(left: 18),
                            decoration: BoxDecoration(
                              color: _tabs[i].$3,
                              borderRadius: const BorderRadius.horizontal(right: Radius.circular(16)),
                              boxShadow: [BoxShadow(color: const Color(0xFF603818).withValues(alpha: tab == i ? 0.28 : 0.14), blurRadius: tab == i ? 8 : 4)],
                              border: tab == i ? Border.all(color: _brown.withValues(alpha: 0.55)) : null,
                            ),
                            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                              Icon(_tabs[i].$2, size: tabH < 60 ? 17 : 21, color: _brown),
                              const SizedBox(height: 2),
                              Text(_tabs[i].$1, style: TextStyle(fontSize: 12, fontWeight: tab == i ? FontWeight.w800 : FontWeight.w500, color: _brown, letterSpacing: -0.3)),
                            ]),
                          ),
                        ),
                    ]),
                  ),
                  // 종이
                  Positioned(
                    left: 22,
                    top: 13,
                    right: 46,
                    bottom: 13,
                    child: Container(
                      decoration: BoxDecoration(color: _paper, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: const Color(0xFF603818).withValues(alpha: 0.3), blurRadius: 10)]),
                      child: CustomPaint(
                        painter: _PaperEdge(),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(30, 18, 16, 84), child: _page()),
                        ),
                      ),
                    ),
                  ),
                  // 고리
                  for (var i = 0; i < 6; i++) Positioned(left: -4, top: 62 + ringGap * i, child: SizedBox(width: 48, height: 15, child: CustomPaint(painter: _Ring()))),
                  if (tab != 5)
                    Positioned(
                      right: 62,
                      bottom: 28,
                      child: GestureDetector(
                        onTap: _fab,
                        child: Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFA0602E), Color(0xFF6E3A17)]),
                            boxShadow: [BoxShadow(color: const Color(0xFF603818).withValues(alpha: 0.35), blurRadius: 10)],
                          ),
                          child: Icon(tab == 3 ? Icons.edit_outlined : (tab == 4 ? Icons.photo_camera_outlined : Icons.add_rounded), color: Colors.white, size: tab >= 3 ? 24 : 32),
                        ),
                      ),
                    ),
                ]),
              );
            }),
          ),
        ),
      );

  Widget _page() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (widget.list.length > 1) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (var i = 0; i < widget.list.length; i++) ...[
                FaceChip(widget.list[i].name, img: widget.list[i].kind == '고양이' ? 'assets/art/pet_face_cat.png' : 'assets/icons/pet.png', on: kidAt == i, onTap: () {
                  setState(() => kidAt = i);
                  _watch();
                }),
                const SizedBox(width: 6),
              ],
            ]),
          ),
          const SizedBox(height: 12),
        ],
        switch (tab) { 0 => _plan(), 1 => _memo(), 2 => _health(), 3 => _care(), 4 => _photo(), _ => _log() },
      ]);

  Widget _title(String a, String b) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(a, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: _brown, letterSpacing: -0.7)),
          const SizedBox(width: 6),
          Flexible(child: Padding(padding: const EdgeInsets.only(bottom: 2), child: Text(b, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: kSub, letterSpacing: -0.3)))),
        ]),
      );

  Widget _hint(String t) => Padding(padding: const EdgeInsets.symmetric(vertical: 18), child: Text(t, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: kSub, height: 1.5)));

  // ───── 일정 ─────
  List<Care> _dueOn(DateTime d) {
    final today = _day(DateTime.now());
    return [
      for (final c in kid.cares)
        if (_day(c.next) == d || (d == today && _day(c.next).isBefore(today))) c
    ];
  }

  Widget _plan() {
    final today = _day(DateTime.now());
    final start = day.subtract(Duration(days: day.weekday % 7));
    final todos = data.todo[_key(day)] ?? const [];
    final due = _dueOn(day);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(visualDensity: VisualDensity.compact, onPressed: () => setState(() => day = day.subtract(const Duration(days: 7))), icon: const Icon(Icons.chevron_left_rounded, color: Color(0xFFB8742A), size: 28)),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text('${day.year}년 ${day.month}월', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: _brown, letterSpacing: -0.7))),
        IconButton(visualDensity: VisualDensity.compact, onPressed: () => setState(() => day = day.add(const Duration(days: 7))), icon: const Icon(Icons.chevron_right_rounded, color: Color(0xFFB8742A), size: 28)),
      ]),
      const SizedBox(height: 6),
      Container(
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
        decoration: BoxDecoration(color: const Color(0xFFFBEFDD), borderRadius: BorderRadius.circular(20)),
        child: Row(children: [
          for (var i = 0; i < 7; i++)
            Expanded(child: Builder(builder: (_) {
              final d = start.add(Duration(days: i));
              final on = d == day;
              final mark = _dueOn(d).isNotEmpty || (data.todo[_key(d)]?.isNotEmpty ?? false) || (data.rec[_key(d)]?.any((e) => e[0] == kid.id) ?? false);
              final col = i == 0 ? const Color(0xFFD9502E) : (i == 6 ? const Color(0xFF3A4FB8) : _brown);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => day = d),
                child: Column(children: [
                  Text(_wk[i], style: TextStyle(fontSize: 12.5, color: col)),
                  SizedBox(height: 12, child: mark ? const Icon(Icons.pets, size: 10, color: Color(0xFFF08A2E)) : null),
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: on ? const Color(0xFFFFD766) : null, border: !on && d == today ? Border.all(color: const Color(0xFFFFD766)) : null),
                    child: Text('${d.day}', style: TextStyle(fontSize: 15, fontWeight: on ? FontWeight.w800 : FontWeight.w500, color: on ? _brown : col)),
                  ),
                ]),
              );
            })),
        ]),
      ),
      const SizedBox(height: 18),
      Row(children: [
        Text('${_md(day)} (${_wk[day.weekday % 7]})', style: const TextStyle(fontSize: 18.5, fontWeight: FontWeight.w800, color: _brown, letterSpacing: -0.6)),
        const SizedBox(width: 7),
        if (day == today)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
            decoration: BoxDecoration(color: const Color(0xFFFFC43D), borderRadius: BorderRadius.circular(12)),
            child: const Text('오늘', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white)),
          ),
        const Spacer(),
        Image.asset('assets/art/pet_sky.png', width: 36, filterQuality: FilterQuality.medium),
      ]),
      const SizedBox(height: 10),
      _daily(),
      const SizedBox(height: 12),
      Container(
        decoration: BoxDecoration(color: const Color(0xFFFFFBF2), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFEBDCC2))),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: due.isEmpty && todos.isEmpty
            ? _hint('이날 챙길 것이 없어요.\n아래 ＋ 로 할 일을 적어 보세요')
            : Column(children: [
                for (final c in due) _check(careById(c.id).name, false, Icons.medical_services_outlined, () => _careDone(c), sub: _day(c.next).isBefore(today) ? '${dayDiff(today, c.next)}일 지남' : null),
                for (var i = 0; i < todos.length; i++)
                  _check('${todos[i][0]}', todos[i][1] == 1, Icons.pets, () async {
                    setState(() => todos[i][1] = todos[i][1] == 1 ? 0 : 1);
                    await data.save();
                  }, onLong: () async {
                    setState(() => todos.removeAt(i));
                    await data.save();
                  }),
              ]),
      ),
      const SizedBox(height: 20),
      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Expanded(flex: 11, child: Transform.rotate(angle: -0.06, child: _polaroid(onTap: () => setState(() => tab = 4)))),
        const SizedBox(width: 10),
        Expanded(
          flex: 10,
          child: Transform.rotate(
            angle: 0.035,
            child: GestureDetector(
              onTap: () => setState(() => tab = 1),
              child: _sticky(data.memo.isEmpty ? '오늘 있었던 일을\n메모로 남겨 보세요' : data.memo.first.$2, lines: 5),
            ),
          ),
        ),
      ]),
    ]);
  }

  // ───── 데일리 기록: 밥·간식·물·배변·산책 원터치 (대표님 11-29 1차) ─────
  static const _recKinds = [
    ('meal', '밥', 'assets/art/pet_bowl.png', null),
    ('snack', '간식', null, Icons.cookie_outlined),
    ('water', '물', 'assets/art/pet_water.png', null),
    ('poop', '배변', null, Icons.grass_rounded),
    ('walk', '산책', null, Icons.directions_walk_rounded),
  ];
  static const _poopColors = ['갈색', '짙은 갈색', '노란빛', '초록빛', '붉은빛', '검은빛', '흰빛'];
  static const _poopShapes = ['단단함', '보통', '무름', '묽음'];

  List<List<dynamic>> _recOf(DateTime d) => [
        for (final e in data.rec[_key(d)] ?? const <List<dynamic>>[])
          if (e[0] == kid.id) e,
        for (final e in famEv)
          if (!e.mine && e.day == _key(d)) [kid.id, e.type, e.time, e.extra, e.name], // 가족이 남긴 기록
      ];

  Future<void> _addRec(String type) async {
    var extra = '';
    if (type == 'poop') {
      String? col, shape;
      final ok = await showSheet<bool>(
          context,
          (ctx) => StatefulBuilder(
              builder: (ctx, set) => Padding(
                    padding: const EdgeInsets.fromLTRB(kPad, 8, kPad, 20),
                    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const MixTitle('배변', '기록', size: 16),
                      const SizedBox(height: 4),
                      const Text('색과 모양만 적어 두는 칸이에요. 병원에 갈 때 보여 주면 도움이 돼요.', style: T.small),
                      const SizedBox(height: 14),
                      const IconLabel(Icons.palette_outlined, '색'),
                      Wrap(spacing: 8, runSpacing: 8, children: [for (final c in _poopColors) FaceChip(c, on: col == c, onTap: () => set(() => col = c))]),
                      const SizedBox(height: 14),
                      const IconLabel(Icons.category_outlined, '모양'),
                      Wrap(spacing: 8, runSpacing: 8, children: [for (final c in _poopShapes) FaceChip(c, on: shape == c, onTap: () => set(() => shape = c))]),
                      const SizedBox(height: 20),
                      RoundBtn('기록하기', onTap: () => Navigator.pop(ctx, true)),
                    ]),
                  )));
      if (ok != true) return;
      extra = [if (col != null) col!, if (shape != null) shape!].join('·');
    }
    final now = DateTime.now();
    final t = day == _day(now) ? '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}' : '';
    setState(() => (data.rec[_key(day)] ??= []).add([kid.id, type, t, extra]));
    if (!diaryDemo) await data.save();
    final l = fam;
    if (l != null && !diaryDemo) famPost(l, type, _key(day), t, extra); // 가족에게도 알림
  }

  Future<void> _undoRec(String type) async {
    final l = data.rec[_key(day)];
    if (l == null) return;
    final i = l.lastIndexWhere((e) => e[0] == kid.id && e[1] == type);
    if (i < 0) return;
    setState(() => l.removeAt(i));
    if (!diaryDemo) await data.save();
    if (mounted) toast(context, '마지막 기록 하나를 지웠어요');
  }

  Widget _daily() {
    final recs = _recOf(day);
    int n(String t) => recs.where((e) => e[1] == t).length;
    final cat = kid.kind == '고양이';
    final w = kid.weight;
    final young = kid.birth != null && DateTime.now().difference(kid.birth!).inDays < 365;
    final kcal = w > 0 ? rer(w) * lifeFactor(young ? Life.puppy : Life.neutered, cat) : 0.0;
    return Container(
      decoration: BoxDecoration(color: const Color(0xFFFFF4DC), borderRadius: BorderRadius.circular(20)),
      padding: const EdgeInsets.fromLTRB(6, 12, 6, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          for (final k in _recKinds)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _addRec(k.$1),
                onLongPress: () => _undoRec(k.$1),
                child: Column(children: [
                  Stack(clipBehavior: Clip.none, children: [
                    Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: kShadow, border: n(k.$1) > 0 ? Border.all(color: const Color(0xFFFFB932)) : null),
                      child: k.$3 != null ? Image.asset(k.$3!, width: 30, height: 30, filterQuality: FilterQuality.medium) : Icon(k.$4, size: 25, color: kGold),
                    ),
                    if (n(k.$1) > 0)
                      Positioned(
                        right: -5,
                        top: -5,
                        child: Container(
                          constraints: const BoxConstraints(minWidth: 19),
                          height: 19,
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: const Color(0xFF7A3F1C), borderRadius: BorderRadius.circular(10)),
                          child: Text('${n(k.$1)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white)),
                        ),
                      ),
                  ]),
                  const SizedBox(height: 5),
                  Text(k.$2, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _brown, letterSpacing: -0.3)),
                ]),
              ),
            ),
        ]),
        if (recs.isNotEmpty) ...[
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Wrap(spacing: 6, runSpacing: 6, children: [
              for (final e in recs)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(11)),
                  child: Text([e.length > 4 ? '${e[4]}' : null, '${e[2]}'.isEmpty ? null : '${e[2]}', _recKinds.firstWhere((k) => k.$1 == e[1], orElse: () => _recKinds.first).$2, '${e[3]}'.isEmpty ? null : '${e[3]}'].whereType<String>().join(' '),
                      style: const TextStyle(fontSize: 11.5, color: _brown, letterSpacing: -0.2)),
                ),
            ]),
          ),
        ],
        const SizedBox(height: 9),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PetCalcPage())),
            child: Row(children: [
              Expanded(
                child: Text(
                    w > 0 && kid.kind != '그 밖' ? '하루 대략 · 사료 ${(kcal / 370 * 100).round()}g · 물 ${(w * (cat ? 50 : 55)).round()}ml' : '누르면 한 번 기록 · 길게 누르면 하나 지워요',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, color: kSub, letterSpacing: -0.2)),
              ),
              const Text('계산기 ›', style: TextStyle(fontSize: 11.5, color: Color(0xFF8A4A1E), fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
        Container(height: 1, margin: const EdgeInsets.fromLTRB(8, 9, 8, 0), color: const Color(0xFFF3E1BC)),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _family,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 9, 8, 0),
            child: Row(children: [
              const Icon(Icons.group_outlined, size: 17, color: kGold),
              const SizedBox(width: 6),
              Expanded(child: Text(fam == null ? '가족과 함께 보기' : '가족과 함께 보는 중 · 코드 ${fam!.code}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: _brown, fontWeight: FontWeight.w600, letterSpacing: -0.2))),
              const Icon(Icons.chevron_right_rounded, size: 18, color: kGold),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _check(String text, bool done, IconData icon, VoidCallback onTap, {VoidCallback? onLong, String? sub}) => InkWell(
        onTap: onTap,
        onLongPress: onLong,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFF1E4CC)))),
          child: Row(children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(color: done ? const Color(0xFFFFB932) : Colors.white, borderRadius: BorderRadius.circular(6), border: Border.all(color: done ? const Color(0xFFFFB932) : const Color(0xFFCDB592))),
              child: done ? const Icon(Icons.check_rounded, size: 17, color: Colors.white) : null,
            ),
            const SizedBox(width: 11),
            Flexible(
              child: Text(text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14.5, letterSpacing: -0.3, color: done ? kMute : _brown, decoration: done ? TextDecoration.lineThrough : null, decorationColor: kMute)),
            ),
            const SizedBox(width: 7),
            Icon(icon, size: 15, color: done ? const Color(0xFFD9B98A) : const Color(0xFFE5703C)),
            if (sub != null) ...[const Spacer(), Text(sub, style: const TextStyle(fontSize: 11, color: Color(0xFFD9502E), fontWeight: FontWeight.w600))],
          ]),
        ),
      );

  Widget _polaroid({VoidCallback? onTap}) {
    final b = photos[kid.id];
    return GestureDetector(
      onTap: onTap,
      child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
        Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 22),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4), boxShadow: [BoxShadow(color: const Color(0xFF603818).withValues(alpha: 0.2), blurRadius: 9)]),
          child: AspectRatio(
            aspectRatio: 1,
            child: b != null
                ? Image.memory(b, fit: BoxFit.cover, gaplessPlayback: true)
                : ColoredBox(color: const Color(0xFFFFF1D6), child: Padding(padding: const EdgeInsets.all(6), child: Image.asset('assets/art/pet_kids_hello.png', fit: BoxFit.contain, filterQuality: FilterQuality.medium))),
          ),
        ),
        Positioned(top: -7, child: Transform.rotate(angle: -0.05, child: Container(width: 58, height: 16, color: const Color(0xCCFFE3A3)))), // 종이테이프
      ]),
    );
  }

  Widget _sticky(String text, {int lines = 6, String? date}) => Container(
        padding: const EdgeInsets.fromLTRB(13, 12, 12, 14),
        decoration: BoxDecoration(color: const Color(0xFFFFF3C2), borderRadius: const BorderRadius.only(topLeft: Radius.circular(3), topRight: Radius.circular(3), bottomLeft: Radius.circular(3), bottomRight: Radius.circular(18)), boxShadow: [BoxShadow(color: const Color(0xFF603818).withValues(alpha: 0.14), blurRadius: 7)]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          if (date != null) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(date, style: const TextStyle(fontSize: 11, color: Color(0xFFB8742A), fontWeight: FontWeight.w700))),
          Text(text, maxLines: lines, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, height: 1.5, color: _brown, letterSpacing: -0.3)),
          const SizedBox(height: 6),
          const Row(children: [Icon(Icons.pets, size: 13, color: Color(0xFFD9A54A)), SizedBox(width: 4), Icon(Icons.favorite_rounded, size: 13, color: Color(0xFFFFC43D))]),
        ]),
      );

  // ───── 메모 ─────
  Widget _memo() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _title('메모', '붙임쪽지 · 길게 누르면 지워요'),
        if (data.memo.isEmpty)
          _hint('아직 메모가 없어요.\n아래 ＋ 로 첫 메모를 남겨 보세요')
        else
          for (var i = 0; i < data.memo.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Transform.rotate(
                angle: i.isEven ? -0.012 : 0.014,
                child: GestureDetector(
                  onLongPress: () async {
                    setState(() => data.memo.removeAt(i));
                    await data.save();
                  },
                  child: _sticky(data.memo[i].$2, lines: 8, date: '${_md(data.memo[i].$1)} (${_wk[data.memo[i].$1.weekday % 7]})'),
                ),
              ),
            ),
      ]);

  // ───── 건강 ─────
  Widget _health() {
    final hist = weights[kid.id] ?? const <(DateTime, double)>[];
    final info = [kid.kind, if (kid.breed.isNotEmpty) kid.breed, if (kid.ageText.isNotEmpty) kid.ageText].join(' · ');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _title(kid.name, info),
      Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        decoration: BoxDecoration(color: const Color(0xFFFFFBF2), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFEBDCC2))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const IconLabel(Icons.monitor_weight_outlined, '몸무게'),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(kid.weight > 0 ? '${kid.weight}' : '-', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: _brown, letterSpacing: -1, height: 1.1)),
            const Padding(padding: EdgeInsets.only(bottom: 4, left: 3), child: Text('kg', style: TextStyle(fontSize: 14, color: kSub))),
            const Spacer(),
            if (hist.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('마지막 ${_md(hist.last.$1)}', style: T.tiny)),
          ]),
          const SizedBox(height: 8),
          if (hist.length >= 2) SizedBox(height: 110, child: CustomPaint(size: Size.infinite, painter: WeightChart(hist))) else const Text('몸무게를 두 번 넘게 적으면\n변화 그림이 나와요. (아래 ＋)', style: T.tiny),
        ]),
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 12),
        decoration: BoxDecoration(color: const Color(0xFFFFFBF2), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFEBDCC2))),
        child: Row(children: [
          Image.asset('assets/art/pet_hosp.png', width: 38, height: 38, filterQuality: FilterQuality.medium),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('다니는 병원', style: T.tiny),
              Text(kid.hosp.isEmpty ? '아직 적지 않았어요' : kid.hosp, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kid.hosp.isEmpty ? kMute : _brown, letterSpacing: -0.4)),
              if (kid.hospTel.isNotEmpty) Text(kid.hospTel, style: T.small),
            ]),
          ),
          if (kid.hospTel.isNotEmpty) IconButton(tooltip: '전화', onPressed: () => callTel(kid.hospTel), icon: const Icon(Icons.call_outlined, color: Color(0xFFB8742A))),
        ]),
      ),
      const SizedBox(height: 10),
      Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => widget.onEdit(kid), child: const Text('아이 정보 고치기 ›', style: TextStyle(fontSize: 12.5, color: Color(0xFF8A4A1E), fontWeight: FontWeight.w600)))),
    ]);
  }

  // ───── 관리 ─────
  Widget _care() {
    final now = DateTime.now();
    final cares = List.of(kid.cares)..sort((a, b) => a.next.compareTo(b.next));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _title('관리', '접종·구충 · 때가 되면 알려 드려요'),
      if (cares.isEmpty)
        _hint('챙길 것을 아직 고르지 않았어요.\n아래 연필 단추로 골라 주세요')
      else
        Container(
          decoration: BoxDecoration(color: const Color(0xFFFFFBF2), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFEBDCC2))),
          padding: const EdgeInsets.fromLTRB(14, 2, 4, 2),
          child: Column(children: [
            for (var i = 0; i < cares.length; i++)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(border: i == cares.length - 1 ? null : const Border(bottom: BorderSide(color: Color(0xFFF1E4CC)))),
                child: Row(children: [
                  Container(
                    width: 58,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: dayDiff(cares[i].next, now) <= 3 ? const Color(0xFFFFE1D6) : const Color(0xFFFFF1D6), borderRadius: BorderRadius.circular(11)),
                    child: Text(_dday(dayDiff(cares[i].next, now)), maxLines: 1, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: -0.3, color: dayDiff(cares[i].next, now) <= 3 ? const Color(0xFFC2401E) : _brown)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(careById(cares[i].id).name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _brown, letterSpacing: -0.3)),
                      Text('다음 ${_md(cares[i].next)}\n마지막 ${_md(cares[i].last)}', style: T.tiny),
                    ]),
                  ),
                  TextButton(onPressed: () => _careDone(cares[i]), child: const Text('했어요', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF8A4A1E)))),
                ]),
              ),
          ]),
        ),
      const SizedBox(height: 12),
      const Text('날짜가 다가오면 사흘 전과 당일 아침 9시에 알려 드려요.\n휴대폰을 바꿔도 로그인하면 그대로 돌아와요.', style: T.tiny),
      if (_plan0().isNotEmpty) ...[const SizedBox(height: 16), _autoPlan()],
    ]);
  }

  // 생일·종류로 본 일반적인 접종 일정 (병원마다 다를 수 있음 — 안내 문구 꼭 표시)
  List<(String id, String name, DateTime at, int every)> _plan0() {
    final b = kid.birth;
    if (b == null || kid.kind == '그 밖') return const [];
    final cat = kid.kind == '고양이';
    DateTime wk(int w) => _day(b.add(Duration(days: w * 7)));
    final today = _day(DateTime.now());
    final out = <(String, String, DateTime, int)>[];
    final doses = cat ? [8, 11, 14] : [6, 9, 12, 15];
    final lastDose = wk(doses.last);
    if (!today.isAfter(lastDose)) {
      for (var i = 0; i < doses.length; i++) {
        out.add(('vacc', '종합 백신 ${i + 1}차', wk(doses[i]), 21));
      }
    } else {
      var n = lastDose.add(const Duration(days: 365));
      while (n.isBefore(today)) {
        n = n.add(const Duration(days: 365));
      }
      out.add(('vacc', '종합 백신 추가 접종', n, 365));
    }
    final rab = wk(14);
    if (!cat) {
      var r = rab;
      while (r.isBefore(today)) {
        r = r.add(const Duration(days: 365));
      }
      out.add(('rabies', r == rab ? '광견병 접종' : '광견병 추가 접종', r, 365));
    }
    final heart = wk(8);
    out.add(('heart', '심장사상충 예방 (매달)', heart.isBefore(today) ? today : heart, 30));
    out.sort((a, b) => a.$3.compareTo(b.$3));
    return out;
  }

  Future<void> _applyPlan() async {
    final today = _day(DateTime.now());
    var added = 0;
    for (final id in ['vacc', 'rabies', 'heart']) {
      if (kid.cares.any((c) => c.id == id)) continue; // 이미 직접 적어 둔 것은 건드리지 않음
      final next = _plan0().where((p) => p.$1 == id && !p.$3.isBefore(today)).firstOrNull;
      if (next == null) continue;
      kid.cares.add(Care(id, next.$3.subtract(Duration(days: next.$4)), next.$4));
      added++;
    }
    setState(() {});
    if (!diaryDemo) await saveKids(kids.value);
    if (mounted) toast(context, added == 0 ? '이미 모두 알림에 들어 있어요' : '$added가지를 알림에 넣었어요. 날짜는 언제든 고칠 수 있어요');
  }

  Widget _autoPlan() {
    final today = _day(DateTime.now());
    final plan = _plan0();
    final all = ['vacc', 'rabies', 'heart'].where((id) => plan.any((p) => p.$1 == id)).every((id) => kid.cares.any((c) => c.id == id));
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(color: const Color(0xFFFFF4DC), borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Row(children: [
          Icon(Icons.cake_outlined, size: 20, color: kGold),
          SizedBox(width: 7),
          Text('생일로 본 접종 일정', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _brown, letterSpacing: -0.4)),
        ]),
        const SizedBox(height: 8),
        for (final p in plan)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              SizedBox(width: 78, child: Text('${p.$3.year % 100}. ${p.$3.month}. ${p.$3.day}.', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.$3.isBefore(today) ? kMute : _brown))),
              Expanded(child: Text(p.$2, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: p.$3.isBefore(today) ? kMute : _brown, letterSpacing: -0.3))),
              Text(p.$3.isBefore(today) ? '지남' : _dday(dayDiff(p.$3, today)), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.$3.isBefore(today) ? kMute : const Color(0xFF8A4A1E))),
            ]),
          ),
        const SizedBox(height: 8),
        const Text('일반적인 기준으로 계산한 날짜예요.\n실제 일정은 다니는 병원과 상의해 주세요.', style: TextStyle(fontSize: 11, color: kSub, height: 1.45)),
        if (!all) ...[
          const SizedBox(height: 10),
          RoundBtn('이 일정으로 알림 받기', h: 44, onTap: _applyPlan),
        ],
      ]),
    );
  }

  String _dday(int n) => n == 0 ? '오늘' : (n > 0 ? 'D-$n' : '${-n}일 지남');

  // ───── 사진 ─────
  Widget _photo() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _title('사진', '${kid.name}의 대표 사진 한 장'),
        const SizedBox(height: 6),
        Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 280), child: Transform.rotate(angle: -0.03, child: _polaroid(onTap: _pickPhoto)))),
        const SizedBox(height: 18),
        Text(photos[kid.id] == null ? '아래 사진기 단추로 사진을 골라 주세요.' : '사진을 누르면 다른 사진으로 바꿀 수 있어요.', textAlign: TextAlign.center, style: T.small),
      ]);

  // ───── 기록 ─────
  Widget _log() {
    final l = [for (final e in data.log) if (e.$2 == kid.id) e];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _title('기록', '${kid.name}에게 해 준 일'),
      if (l.isEmpty)
        _hint('아직 기록이 없어요.\n접종·구충을 「했어요」로 표시하거나\n몸무게를 적으면 여기에 쌓여요')
      else
        for (final e in l.take(60))
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFF1E4CC)))),
            child: Row(children: [
              const Icon(Icons.star_rounded, size: 16, color: Color(0xFFFFC43D)),
              const SizedBox(width: 8),
              SizedBox(width: 74, child: Text('${e.$1.month}. ${e.$1.day}. (${_wk[e.$1.weekday % 7]})', style: const TextStyle(fontSize: 12, color: kSub))),
              Expanded(child: Text(e.$3, style: const TextStyle(fontSize: 14, color: _brown, fontWeight: FontWeight.w600, letterSpacing: -0.3))),
            ]),
          ),
    ]);
  }
}
