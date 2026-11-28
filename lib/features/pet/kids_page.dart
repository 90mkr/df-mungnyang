// 우리 아이 수첩 — 화면 (반려동물 테마 방)
// 아이마다: 이름·종류·생일(나이)·몸무게·다니는 병원 + 챙길 것(심장사상충·구충·접종…) 다음 날짜와 D-day, 「오늘 했어요」
import 'package:flutter/material.dart';


import '../../core/icons.dart';
import '../../core/notify.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import 'deco.dart';
import 'kids.dart';

class PetKidsPage extends StatefulWidget {
  const PetKidsPage({super.key});
  @override
  State<PetKidsPage> createState() => _PetKidsPageState();
}

class _PetKidsPageState extends State<PetKidsPage> {
  @override
  void initState() {
    super.initState();
    loadKids().whenComplete(() {
      if (mounted) setState(() {});
    });
  }

  Future<void> _edit([Kid? k]) async {
    final r = await Navigator.of(context).push<Kid?>(MaterialPageRoute(builder: (_) => _KidForm(kid: k)));
    if (r == null) return;
    final list = List.of(kids.value);
    final i = list.indexWhere((x) => x.id == r.id);
    if (r.name.isEmpty) {
      if (i >= 0) list.removeAt(i); // 지우기
    } else if (i >= 0) {
      list[i] = r;
    } else {
      list.add(r);
    }
    await askNotePermission();
    await saveKids(list);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => DetailPage(
        title: '우리 아이 수첩',
        icon: 'book',
        white: false,
        actions: [TextButton(onPressed: () => _edit(), child: const Text('아이 등록', style: TextStyle(fontWeight: FontWeight.w700)))],
        body: ValueListenableBuilder<List<Kid>>(
          valueListenable: kids,
          builder: (_, list, __) => list.isEmpty
              ? _Empty(onAdd: () => _edit())
              : ListView(padding: const EdgeInsets.fromLTRB(kPad, 16, kPad, 30), children: [
                  for (final k in list) ...[_KidCard(kid: k, onEdit: () => _edit(k), onChanged: () => setState(() {})), const SizedBox(height: 14)],
                  const Text('휴대폰을 바꿔도 로그인하면 그대로 돌아와요. 날짜가 다가오면 사흘 전과 당일 아침 9시에 알려 드려요.', style: T.tiny),
                ]),
        ),
      );
}

class _Empty extends StatelessWidget {
  final VoidCallback onAdd;
  const _Empty({required this.onAdd});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (ctx, box) {
        final w = box.maxWidth;
        final art = (w * 0.74).clamp(220.0, 360.0);
        return Stack(children: [
          // 아래 언덕 · 옅은 발바닥 무늬
          Positioned(left: 0, right: 0, bottom: 0, height: (box.maxHeight * 0.2).clamp(90.0, 180.0), child: CustomPaint(painter: HillsPainter())),
          const Positioned(left: 34, top: 26, child: PawMark(size: 46, turn: -0.4)),
          Positioned(right: 28, top: box.maxHeight * 0.18, child: const PawMark(size: 34, turn: 0.4)),
          Positioned(right: 34, bottom: box.maxHeight * 0.17, child: const PawMark(size: 30, turn: 0.3)),
          Positioned(right: 86, bottom: box.maxHeight * 0.13, child: const PawMark(size: 24, turn: -0.2)),
          Positioned.fill(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(28, (box.maxHeight * 0.1).clamp(24.0, 110.0), 28, 40),
              child: Column(children: [
                Image.asset('assets/art/pet_kids_hello.png', width: art, filterQuality: FilterQuality.medium),
                const SizedBox(height: 22),
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Hilite('우리 아이', size: 25),
                    Text('를 등록해 주세요', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w400, letterSpacing: -0.9, height: 1.25)),
                  ]),
                ),
                const SizedBox(height: 12),
                const Text('심장사상충·구충·접종 날짜를 기억해 두었다가\n때가 되면 알려 드려요', style: TextStyle(fontSize: 13.5, color: kSub, height: 1.5), textAlign: TextAlign.center),
                const SizedBox(height: 26),
                ConstrainedBox(constraints: const BoxConstraints(maxWidth: 320), child: RoundBtn('아이 등록하기', icon: Icons.pets, onTap: onAdd)),
              ]),
            ),
          ),
        ]);
      });
}

String ddayText(int n) => n == 0 ? '오늘' : (n > 0 ? 'D-$n' : '${-n}일 지남');

class _KidCard extends StatelessWidget {
  final Kid kid;
  final VoidCallback onEdit, onChanged;
  const _KidCard({required this.kid, required this.onEdit, required this.onChanged});

  Future<void> _done(BuildContext context, Care c) async {
    c.last = DateTime.now();
    await saveKids(kids.value);
    onChanged();
    if (context.mounted) toast(context, '${careById(c.id).name} 기록했어요 · 다음은 ${c.next.month}월 ${c.next.day}일');
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final cares = List.of(kid.cares)..sort((a, b) => a.next.compareTo(b.next));
    final info = [kid.kind, if (kid.breed.isNotEmpty) kid.breed, if (kid.ageText.isNotEmpty) kid.ageText, if (kid.weight > 0) '${kid.weight}kg'].join(' · ');
    return Container(
      decoration: cardBox(),
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const LineIcon('pet', size: 34),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(kid.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
              Text(info, style: T.small),
            ]),
          ),
          TextButton(onPressed: onEdit, child: const Text('고치기', style: TextStyle(fontSize: 12.5))),
        ]),
        if (kid.hosp.isNotEmpty) ...[
          const SizedBox(height: 4),
          Row(children: [
            Text('다니는 병원  ', style: T.small),
            Expanded(child: Text(kid.hosp, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600))),
            if (kid.hospTel.isNotEmpty) IconButton(visualDensity: VisualDensity.compact, onPressed: () => callTel(kid.hospTel), icon: const LineIcon('phone', size: 22)),
          ]),
        ],
        const SizedBox(height: 6),
        if (cares.isEmpty)
          const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Text('챙길 것을 「고치기」에서 골라 주세요', style: T.small))
        else
          for (final c in cares)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: const BoxDecoration(border: Border(top: BorderSide(color: kLine))),
              child: Row(children: [
                SizedBox(
                  width: 56,
                  child: Text(ddayText(dayDiff(c.next, now)),
                      style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: -0.3, color: dayDiff(c.next, now) <= 3 && c == cares.first ? kPoint : kInk)),
                ),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(careById(c.id).name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    Text('다음 ${c.next.month}월 ${c.next.day}일 · 마지막 ${c.last.month}월 ${c.last.day}일', style: T.tiny),
                  ]),
                ),
                TextButton(
                  onPressed: () => _done(context, c),
                  child: const Text('오늘 했어요', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ]),
            ),
      ]),
    );
  }
}

/// 화면 확인용: 아이 등록 양식 바로 열기
class PetKidFormPage extends StatelessWidget {
  const PetKidFormPage({super.key});
  @override
  Widget build(BuildContext context) => const _KidForm();
}

// ---------------- 등록·고치기 ----------------
class _KidForm extends StatefulWidget {
  final Kid? kid;
  const _KidForm({this.kid});
  @override
  State<_KidForm> createState() => _KidFormState();
}

class _KidFormState extends State<_KidForm> {
  late final name = TextEditingController(text: widget.kid?.name ?? '');
  late final breed = TextEditingController(text: widget.kid?.breed ?? '');
  late final weight = TextEditingController(text: (widget.kid?.weight ?? 0) > 0 ? '${widget.kid!.weight}' : '');
  late final hosp = TextEditingController(text: widget.kid?.hosp ?? '');
  late final hospTel = TextEditingController(text: widget.kid?.hospTel ?? '');
  late String kind = widget.kid?.kind ?? '강아지';
  late DateTime? birth = widget.kid?.birth;
  late final Map<String, Care> cares = {for (final c in widget.kid?.cares ?? <Care>[]) c.id: Care(c.id, c.last, c.days)};

  String _d(DateTime d) => '${d.year}. ${d.month}. ${d.day}.';

  Future<DateTime?> _pick(DateTime? init, {DateTime? last}) => showDatePicker(
        context: context,
        initialDate: init ?? DateTime.now(),
        firstDate: DateTime(1995),
        lastDate: last ?? DateTime.now(),
      );

  void _save() {
    if (name.text.trim().isEmpty) {
      toast(context, '이름을 적어 주세요');
      return;
    }
    Navigator.of(context).pop(Kid(
      id: widget.kid?.id ?? DateTime.now().millisecondsSinceEpoch,
      name: name.text.trim(),
      kind: kind,
      breed: breed.text.trim(),
      birth: birth,
      weight: double.tryParse(weight.text.trim()) ?? 0,
      hosp: hosp.text.trim(),
      hospTel: hospTel.text.trim(),
      cares: [for (final c in kCares) if (cares[c.id] != null) cares[c.id]!],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final list = kCares.where((c) => !(c.dogOnly && kind != '강아지') && !(c.catOnly && kind != '고양이')).toList();
    return DetailPage(
      title: widget.kid == null ? '아이 등록' : '${widget.kid!.name} 고치기',
      icon: 'pet',
      actions: [
        if (widget.kid != null)
          TextButton(
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  content: Text('${widget.kid!.name}의 수첩을 지울까요?'),
                  actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('그대로 두기')), TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('지우기'))],
                ),
              );
              if (ok == true && context.mounted) Navigator.of(context).pop(Kid(id: widget.kid!.id, name: ''));
            },
            child: const Text('지우기', style: TextStyle(color: kSub)),
          ),
      ],
      white: false,
      body: ListView(padding: const EdgeInsets.only(bottom: 30), children: [
        // 그림 배너 (대표님 시안 11-28)
        AspectRatio(
          aspectRatio: 821 / 188,
          child: Stack(fit: StackFit.expand, children: [
            Image.asset('assets/art/pet_form_banner.png', fit: BoxFit.cover, alignment: Alignment.centerRight, filterQuality: FilterQuality.medium),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: kPad + 18),
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: BannerText(top: widget.kid == null ? '우리 아이 정보를' : '${widget.kid!.name} 정보를', hot: widget.kid == null ? '등록해' : '고쳐', rest: ' 주세요'),
                  ),
                ),
              ),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(kPad, 14, kPad, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const IconLabel(Icons.person_outline_rounded, '이름', need: true),
            Field('', name, hint: '예: 콩이', max: 20),
            const IconLabel(Icons.pets_outlined, '종류'),
            Row(children: [
              Expanded(child: FaceChip('강아지', img: 'assets/icons/pet.png', on: kind == '강아지', wide: true, onTap: () => setState(() => kind = '강아지'))),
              const SizedBox(width: 8),
              Expanded(child: FaceChip('고양이', img: 'assets/art/pet_face_cat.png', on: kind == '고양이', wide: true, onTap: () => setState(() => kind = '고양이'))),
              const SizedBox(width: 8),
              Expanded(child: FaceChip('그 밖', icon: Icons.pets, on: kind == '그 밖', wide: true, onTap: () => setState(() => kind = '그 밖'))),
            ]),
            const SizedBox(height: 16),
            const IconLabel(Icons.workspace_premium_outlined, '품종'),
            Field('', breed, hint: '예: 말티즈 (몰라도 괜찮아요)', max: 30),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const IconLabel(Icons.calendar_month_outlined, '생일'),
                  InkWell(
                    onTap: () async {
                      final d = await _pick(birth);
                      if (d != null) setState(() => birth = d);
                    },
                    child: InputDecorator(
                      decoration: inputDeco(''),
                      child: Row(children: [
                        Expanded(child: Text(birth == null ? '고르기' : _d(birth!), style: TextStyle(fontSize: 14.5, color: birth == null ? kMute : kInk))),
                        const Icon(Icons.expand_more_rounded, size: 19, color: kMute),
                      ]),
                    ),
                  ),
                ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const IconLabel(Icons.monitor_weight_outlined, '몸무게 (kg)'),
                  Field('', weight, hint: '예: 4.2', type: const TextInputType.numberWithOptions(decimal: true), max: 6),
                ]),
              ),
            ]),
            const IconLabel(Icons.local_hospital_outlined, '다니는 병원'),
            Field('', hosp, hint: '예: 송도 ○○동물병원', max: 30),
            const IconLabel(Icons.call_outlined, '병원 전화'),
            Field('', hospTel, hint: '032-000-0000', type: TextInputType.phone, max: 20),
          ]),
        ),
        // 챙길 것: 옅은 노랑 판 위에 흰 목록
        Container(
          margin: const EdgeInsets.fromLTRB(12, 4, 12, 0),
          padding: const EdgeInsets.fromLTRB(10, 16, 10, 10),
          decoration: BoxDecoration(color: const Color(0xFFFFF1D6), borderRadius: BorderRadius.circular(20)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                Icon(Icons.assignment_outlined, size: 24, color: kGold),
                SizedBox(width: 7),
                Text('챙길 것', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
                SizedBox(width: 8),
                Flexible(child: Text('마지막으로 한 날을 골라 주세요', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: kInk, letterSpacing: -0.3))),
              ]),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(8, 5, 8, 12),
              child: Text('주기는 일반적인 기준이에요. 병원에서 다르게 말하면 바꿔 주세요.', style: T.tiny),
            ),
            Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: kShadow),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(children: [for (var i = 0; i < list.length; i++) _careRow(list[i], last: i == list.length - 1)]),
            ),
          ]),
        ),
        Padding(padding: const EdgeInsets.fromLTRB(kPad, 22, kPad, 0), child: RoundBtn('저장', onTap: _save)),
      ]),
    );
  }

  static const _careIcons = <String, IconData>{
    'heart': Icons.vaccines_outlined,
    'flea': Icons.bug_report_outlined,
    'worm': Icons.medication_outlined,
    'vacc': Icons.health_and_safety_outlined,
    'rabies': Icons.shield_outlined,
    'check': Icons.monitor_heart_outlined,
    'scale': Icons.auto_awesome_outlined,
    'groom': Icons.content_cut_rounded,
  };

  Widget _careRow(CareKind ck, {bool last = false}) {
    final c = cares[ck.id];
    Future<void> toggle(bool? v) async {
      if (v != true) {
        setState(() => cares.remove(ck.id));
        return;
      }
      final d = await _pick(DateTime.now());
      if (d != null) setState(() => cares[ck.id] = Care(ck.id, d, ck.days));
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(border: last ? null : const Border(bottom: BorderSide(color: kLine))),
      child: Row(children: [
        Checkbox(value: c != null, visualDensity: VisualDensity.compact, activeColor: kPoint, side: const BorderSide(color: Color(0xFFC9B9A0), width: 1), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)), onChanged: toggle),
        Icon(_careIcons[ck.id] ?? Icons.pets_outlined, size: 26, color: kGold),
        const SizedBox(width: 10),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => toggle(c == null),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(ck.name, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, letterSpacing: -0.3)),
              Text(c == null ? ck.desc : '마지막 ${_d(c.last)}', style: T.small),
            ]),
          ),
        ),
        if (c == null) const Padding(padding: EdgeInsets.only(right: 6), child: Icon(Icons.chevron_right_rounded, size: 20, color: kMute)),
        if (c != null)
          DropdownButton<int>(
            value: [30, 60, 90, 180, 365].contains(c.days) ? c.days : null,
            hint: Text('${c.days}일마다', style: const TextStyle(fontSize: 12.5)),
            underline: const SizedBox.shrink(),
            style: const TextStyle(fontSize: 12.5, color: kInk),
            items: const [
              DropdownMenuItem(value: 30, child: Text('매달')),
              DropdownMenuItem(value: 60, child: Text('두 달마다')),
              DropdownMenuItem(value: 90, child: Text('석 달마다')),
              DropdownMenuItem(value: 180, child: Text('반년마다')),
              DropdownMenuItem(value: 365, child: Text('해마다')),
            ],
            onChanged: (v) => setState(() => c.days = v ?? c.days),
          ),
      ]),
    );
  }
}
