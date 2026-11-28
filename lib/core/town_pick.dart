// 우리 동네 정하기 — 멍냥캐슬은 전국 앱이라 아파트 단지가 아니라 「우리 집 둘레」를 기준으로 삼는다
// 1) 지금 있는 곳으로 (가장 정확)  2) 시·도 → 동네 고르기 (그 동네 가운데 기준)
import 'package:flutter/material.dart';

import 'data.dart';
import 'icons.dart';
import 'theme.dart';
import 'ui.dart';

Future<Complex?> pickTown(BuildContext context, {bool first = false}) =>
    Navigator.of(context).push<Complex>(MaterialPageRoute(builder: (_) => TownPickPage(first: first)));

class TownPickPage extends StatefulWidget {
  final bool first;
  const TownPickPage({super.key, this.first = false});
  @override
  State<TownPickPage> createState() => _TownPickPageState();
}

class _TownPickPageState extends State<TownPickPage> {
  bool loading = true, busy = false;
  String sido = '';
  final q = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadAreas().whenComplete(() {
      if (!mounted) return;
      setState(() {
        loading = false;
        sido = complex.value?.area?.sido ?? '';
      });
    });
  }

  @override
  void dispose() {
    q.dispose();
    super.dispose();
  }

  void _done(Complex c) {
    setComplex(c);
    Navigator.pop(context, c);
  }

  Future<void> _here() async {
    setState(() => busy = true);
    final p = await myLocation();
    if (!mounted) return;
    setState(() => busy = false);
    if (p == null) return toast(context, '위치를 알 수 없어요. 휴대폰 위치 사용을 켜 주세요');
    final a = areaAt(p);
    final town = a == null ? '' : a.name.split('/').first;
    _done(Complex(id: 'home_${DateTime.now().millisecondsSinceEpoch}', name: town.isEmpty ? '우리 집' : '우리 집 ($town)', addr: a == null ? '' : '${a.sido} ${a.name}', areaId: a?.id ?? '', lat: p.latitude, lng: p.longitude));
  }

  void _area(Area a) => _done(Complex(id: 'home_a_${a.id}', name: a.name.replaceAll('/', ' '), addr: '${a.sido} ${a.name}', areaId: a.id, lat: a.lat, lng: a.lng));

  @override
  Widget build(BuildContext context) {
    final sidos = <String>[];
    for (final a in areas) {
      if (!sidos.contains(a.sido)) sidos.add(a.sido);
    }
    final t = q.text.trim();
    final list = t.isNotEmpty ? areas.where((a) => '${a.sido} ${a.name} ${a.gu}'.contains(t)).take(60).toList() : areas.where((a) => a.sido == sido).toList();
    return DetailPage(
      title: '우리 동네 정하기',
      body: ListView(padding: const EdgeInsets.fromLTRB(kPad, 16, kPad, 30), children: [
        if (widget.first) ...[
          const MixTitle('어느 동네에', '사시나요?', size: 19),
          const SizedBox(height: 4),
          const Text('우리 동네 기준으로 산책 날씨·동물병원·이웃 소통방을 보여 드려요. 언제든 바꿀 수 있어요', style: T.small),
          const SizedBox(height: 16),
        ],
        Btn(busy ? '위치를 찾고 있어요' : '지금 있는 곳으로 정하기', icon: 'loc', primary: true, onTap: busy ? null : _here),
        const SizedBox(height: 18),
        const MixTitle('동네', '직접 고르기', size: 15),
        const SizedBox(height: 10),
        TextField(controller: q, onChanged: (_) => setState(() {}), textInputAction: TextInputAction.search, style: const TextStyle(fontSize: 14.5), decoration: inputDeco('구·시·군 이름으로 찾기 (예: 연수구)')),
        const SizedBox(height: 12),
        if (loading)
          const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator(strokeWidth: 1.6, color: kPoint)))
        else ...[
          if (t.isEmpty) ...[
            Wrap(spacing: 8, runSpacing: 8, children: [for (final s in sidos) ChoiceChipBox(s, on: s == sido, onTap: () => setState(() => sido = s))]),
            const SizedBox(height: 14),
          ],
          if (list.isEmpty)
            Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: Text(t.isEmpty ? '시·도를 먼저 골라 주세요' : '「$t」 동네를 찾지 못했어요', style: T.small))
          else
            Container(
              decoration: cardBox(),
              child: Column(children: [
                for (var i = 0; i < list.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: Color(0xFFF1EADC)),
                  InkWell(
                    onTap: () => _area(list[i]),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Row(children: [
                        const LineIcon('home', size: 22),
                        const SizedBox(width: 10),
                        Expanded(child: Text(t.isEmpty ? list[i].name.replaceAll('/', ' ') : '${list[i].sido} ${list[i].name.replaceAll('/', ' ')}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
                        const Icon(Icons.chevron_right_rounded, size: 19, color: kMute),
                      ]),
                    ),
                  ),
                ],
              ]),
            ),
        ],
      ]),
    );
  }
}
