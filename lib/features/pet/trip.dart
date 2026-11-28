// 같이 갈 수 있는 곳 — 한국관광공사 반려동물 동반여행 (반려동물 테마 방)
// 「우리 동네」(10km) ↔ 「주말 나들이」(60km), 관광지·숙소·식당카페·쇼핑 거르기, 지도 먼저
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/data.dart';
import '../../core/feature.dart';
import '../../core/icons.dart';
import '../../core/map.dart';
import '../../core/nav.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import 'data.dart';
import 'deco.dart';
import 'places.dart';

class PetTripPage extends StatefulWidget {
  final Complex complex;
  const PetTripPage({super.key, required this.complex});
  @override
  State<PetTripPage> createState() => _PetTripPageState();
}

class _PetTripPageState extends State<PetTripPage> {
  bool loading = true, map = false, far = false; // 카드 먼저 (대표님 11-26)
  TripKind kind = TripKind.all;
  List<(Trip, double)> all = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    var v = await tripsNear(widget.complex.pos, km: far ? 60 : 10);
    if (!far && v.length < 4) {
      // 동네에 거의 없으면 바로 나들이 범위로
      far = true;
      v = await tripsNear(widget.complex.pos, km: 60);
    }
    if (!mounted) return;
    setState(() {
      all = v;
      loading = false;
    });
  }

  List<(Trip, double)> get list => kind == TripKind.all ? all : all.where((x) => x.$1.kind == kind).toList();

  @override
  Widget build(BuildContext context) {
    final l = list;
    return DetailPage(
      title: '같이 갈 수 있는 곳',
      icon: 'event',
      white: false,
      actions: [
        if (!loading && all.isNotEmpty)
          TextButton.icon(
            onPressed: () => setState(() => map = !map),
            icon: Icon(map ? Icons.view_agenda_outlined : Icons.location_on_outlined, size: 18, color: kGold),
            label: Text(map ? '목록 보기' : '지도 보기', style: const TextStyle(fontWeight: FontWeight.w700, color: kPoint)),
          ),
      ],
      body: Column(children: [
        // 그림 배너 (대표님 시안 11-28) — 지도일 땐 자리를 아끼려고 숨김
        if (!map)
          AspectRatio(
            aspectRatio: 821 / 184,
            child: Stack(fit: StackFit.expand, children: [
              Image.asset('assets/art/pet_trip_banner.png', fit: BoxFit.cover, alignment: Alignment.centerRight, filterQuality: FilterQuality.medium),
              Align(
                alignment: const Alignment(-1, -0.25),
                child: Padding(
                  padding: const EdgeInsets.only(left: kPad + 12),
                  child: FractionallySizedBox(
                    widthFactor: 0.52,
                    alignment: Alignment.centerLeft,
                    child: const FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: BannerText(top: '댕냥이와 함께', hot: '가볼 만한 곳', rest: '을 찾아요', size: 20)),
                  ),
                ),
              ),
            ]),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(kPad, 12, 0, 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.only(right: kPad),
              child: _Seg(far: far, onChange: (v) {
                far = v;
                _load();
              }),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: kPad),
              child: Row(children: [
                for (final k in kTripKinds) ...[
                  FaceChip(
                      k.$1 == TripKind.all ? k.$2 : '${k.$2} ${all.where((x) => x.$1.kind == k.$1).length}',
                      icon: _kindIcon(k.$1),
                      on: kind == k.$1,
                      onTap: () => setState(() => kind = k.$1)),
                  const SizedBox(width: 8),
                ],
              ]),
            ),
          ]),
        ),
        Expanded(
          child: loading
              ? const PetLoading('반려동물과 갈 수 있는 곳을 모으고 있어요')
              : l.isEmpty
                  ? const PetEmpty('이 범위에는 아직 등록된 곳이 없어요')
                  : map
                      ? DongneMap(
                          key: ValueKey('trip-$far-$kind'),
                          center: widget.complex.pos,
                          zoom: far ? 10 : 13,
                          icon: 'pet',
                          points: [
                            for (final x in l.take(250))
                              MapPoint(
                                  id: 'trip_${x.$1.id}',
                                  name: x.$1.title,
                                  sub: '${x.$1.kindName} · ${distText(x.$2)}',
                                  pos: x.$1.pos,
                                  onTap: (ctx) => showTrip(ctx, x.$1, x.$2)),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(kPad - 4, 2, kPad - 4, 30),
                          itemCount: l.length.clamp(0, 120) + 1,
                          itemBuilder: (ctx, i) => i == l.length.clamp(0, 120)
                              ? const Padding(padding: EdgeInsets.only(top: 14), child: Text('한국관광공사 반려동물 동반여행 자료예요. 동반 조건은 바뀔 수 있으니 가기 전에 확인해 주세요.', style: T.tiny))
                              : _TripRow(t: l[i].$1, m: l[i].$2),
                        ),
        ),
      ]),
    );
  }
}

IconData _kindIcon(TripKind k) => switch (k) {
      TripKind.all => Icons.pets,
      TripKind.spot => Icons.park_outlined,
      TripKind.stay => Icons.hotel_outlined,
      TripKind.food => Icons.restaurant_outlined,
      TripKind.shop => Icons.shopping_bag_outlined,
    };

IconData _typeIcon(Trip t) => switch (t.kind) {
      TripKind.stay => Icons.hotel_outlined,
      TripKind.food => Icons.restaurant_outlined,
      TripKind.shop => Icons.shopping_bag_outlined,
      _ => Icons.park_outlined,
    };

// 「우리 동네 · 주말 나들이」 두 칸 (둥근 큰 단추 둘 — 고른 쪽이 브라운)
class _Seg extends StatelessWidget {
  final bool far;
  final ValueChanged<bool> onChange;
  const _Seg({required this.far, required this.onChange});
  @override
  Widget build(BuildContext context) {
    Widget one(IconData ic, String t, String s, bool on, bool v) => Expanded(
          child: GestureDetector(
            onTap: () => onChange(v),
            child: Container(
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: on ? kPoint : Colors.white, borderRadius: BorderRadius.circular(23), boxShadow: kShadow),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(ic, size: 18, color: on ? Colors.white : kGold),
                const SizedBox(width: 6),
                Text(t, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: on ? Colors.white : kInk, letterSpacing: -0.3)),
                Text('  $s', style: TextStyle(fontSize: 11.5, color: on ? Colors.white70 : kSub)),
              ]),
            ),
          ),
        );
    return Row(children: [one(Icons.location_on_rounded, '우리 동네', '10km', !far, false), const SizedBox(width: 8), one(Icons.landscape_outlined, '주말 나들이', '60km', far, true)]);
  }
}

Widget _thumb(String url, double w, double h) {
  Widget ph() => Container(width: w, height: h, color: const Color(0xFFF6F1E8), alignment: Alignment.center, child: const LineIcon('pet', size: 26));
  if (url.isEmpty) return ph();
  return Image.network(url, width: w, height: h, fit: BoxFit.cover, errorBuilder: (_, __, ___) => ph(),
      webHtmlElementStrategy: kIsWeb ? WebHtmlElementStrategy.prefer : WebHtmlElementStrategy.never);
}

class _TripRow extends StatelessWidget {
  final Trip t;
  final double m;
  const _TripRow({required this.t, required this.m});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => showTrip(context, t, m),
            child: Ink(
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), boxShadow: kShadow, color: Colors.white),
              padding: const EdgeInsets.all(9),
              child: Row(children: [
                ClipRRect(borderRadius: BorderRadius.circular(13), child: _thumb(t.img, 96, 80)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(8, 3, 11, 3),
                      decoration: BoxDecoration(color: const Color(0xFFFFEDC2), borderRadius: BorderRadius.circular(12)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(_typeIcon(t), size: 13, color: const Color(0xFF8A5A12)),
                        const SizedBox(width: 4),
                        Text(t.kindName, style: const TextStyle(fontSize: 11, color: Color(0xFF6B4A1E), fontWeight: FontWeight.w700)),
                      ]),
                    ),
                    const SizedBox(height: 5),
                    Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, letterSpacing: -0.5, height: 1.2)),
                    const SizedBox(height: 4),
                    Row(children: [
                      const Icon(Icons.location_on_outlined, size: 14, color: kGold),
                      const SizedBox(width: 3),
                      Expanded(child: Text('${distText(m)} · ${t.addr}', maxLines: 1, overflow: TextOverflow.ellipsis, style: T.small)),
                    ]),
                  ]),
                ),
                const SizedBox(width: 4),
              ]),
            ),
          ),
        ),
      );
}

Future<void> showTrip(BuildContext context, Trip t, double m) => showSheet(context, (ctx) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(kPad, 14, kPad, 18),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (t.img.isNotEmpty) ...[
            ClipRRect(borderRadius: BorderRadius.circular(12), child: _thumb(t.img, double.infinity, 170)),
            const SizedBox(height: 12),
          ],
          Text(t.kindName, style: const TextStyle(fontSize: 12, color: kPoint, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(t.title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
          const SizedBox(height: 4),
          Text('${distText(m)} · ${t.addr}', style: T.small),
          const SizedBox(height: 12),
          const MixTitle('반려동물', '동반 조건', size: 14.5),
          const SizedBox(height: 4),
          FutureBuilder<List<(String, String)>?>(
            future: tripDetail(t.id),
            builder: (_, s) {
              if (s.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Text('불러오는 중…', style: T.small));
              final d = s.data;
              if (d == null || d.isEmpty) return const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('자세한 동반 조건은 전화로 확인해 주세요.', style: T.small));
              return Column(children: [
                for (final x in d)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      SizedBox(width: 92, child: Text(x.$1, style: T.small)),
                      Expanded(child: Text(x.$2, style: T.body)),
                    ]),
                  ),
              ]);
            },
          ),
          const SizedBox(height: 14),
          Row(children: [
            if (t.tel.isNotEmpty) ...[Expanded(child: Btn('전화', icon: 'phone', onTap: () => callTel(t.tel.split(RegExp(r'[,/]')).first))), const SizedBox(width: 10)],
            Expanded(child: Btn('길안내', icon: 'route', primary: true, onTap: () => startNav(ctx, name: t.title, lat: t.pos.latitude, lng: t.pos.longitude))),
          ]),
          const SizedBox(height: 10),
          const Text('한국관광공사 반려동물 동반여행 자료 · 조건은 바뀔 수 있어요', style: T.tiny),
        ]),
      );
    });
