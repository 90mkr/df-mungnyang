// 화면 틀: 하단 메뉴 다섯 칸 — 홈 · 소통방 · 지도 · 우리 아이 · 내 정보
import 'package:flutter/material.dart';

import '../features/pet/hub.dart';
import '../features/pet/kids.dart';
import '../features/pet/kids_page.dart';
import '../features/pet/talk.dart';
import 'data.dart';
import 'fb.dart';
import 'feature.dart';
import 'here.dart';
import 'map_tab.dart';
import 'me.dart';
import 'remote.dart';
import 'theme.dart';
import 'town_pick.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  bool booting = true;

  @override
  void initState() {
    super.initState();
    _boot();
    mapAsk.addListener(_toMap);
  }

  @override
  void dispose() {
    mapAsk.removeListener(_toMap);
    super.dispose();
  }

  // 다른 화면의 「지도로 보기」 → 지도 탭으로
  void _toMap() {
    if (mapAsk.value != null && mounted) setState(() => tab = 2);
  }

  Future<void> _boot() async {
    fbReady();
    await Future.wait([loadAreas(), loadSavedComplex(), Future.delayed(const Duration(milliseconds: 1400))]);
    loadKids();
    startHereWatch(); // 「우리 집 | 지금 여기」 기준
    if (!mounted) return;
    setState(() => booting = false);
    // 처음 켜면 우리 동네부터
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && complex.value == null) pickTown(context, first: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (booting) return const _Splash();
    return ValueListenableBuilder(
      valueListenable: complex,
      builder: (context, c, _) {
        final pages = <Widget>[
          c == null ? const _NoTown() : _Based(home: c, builder: (b) => PetHub(complex: b, asHome: true, home: c)),
          c == null ? const _NoTown() : PetTalkPage(key: ValueKey('talk_${c.areaId}'), complex: c),
          const MapTab(),
          const PetKidsPage(),
          const MeTab(),
        ];
        return Scaffold(
          body: IndexedStack(index: tab, children: pages),
          bottomNavigationBar: _nav(),
        );
      },
    );
  }

  // 하단 메뉴: 화면 끝까지 평평하게 · 색 아이콘 · 고른 칸은 옅은 파랑 바탕·파랑 글자·위 파랑 줄
  Widget _nav() {
    const items = [
      ('assets/nav/home.png', '홈'),
      ('assets/art/pet_emo_d_lol.png', '소통방'),
      ('assets/nav/map.png', '지도'),
      ('assets/art/pet_kids.png', '우리 아이'),
      ('assets/nav/me.png', '내 정보'),
    ];
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE3E8F0))),
        boxShadow: [BoxShadow(color: Color(0x0F1C3A6E), blurRadius: 10)],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Row(children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => tab = i),
                  child: Stack(children: [
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: tab == i ? 36 : 0,
                          height: 3,
                          decoration: const BoxDecoration(color: kBlue, borderRadius: BorderRadius.vertical(bottom: Radius.circular(2))),
                        ),
                      ),
                    ),
                    Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        AnimatedScale(
                          scale: tab == i ? 1.06 : 0.94,
                          duration: const Duration(milliseconds: 160),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                            decoration: BoxDecoration(color: tab == i ? const Color(0xFFE3EDFF) : Colors.transparent, borderRadius: BorderRadius.circular(14)),
                            child: Image.asset(items[i].$1, width: 27, height: 27, filterQuality: FilterQuality.medium),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(items[i].$2,
                            maxLines: 1,
                            style: TextStyle(fontSize: 11, fontWeight: tab == i ? FontWeight.w800 : FontWeight.w500, color: tab == i ? kBlue : const Color(0xFF5B6475), letterSpacing: -0.3)),
                      ]),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

// 「우리 집 | 지금 여기」 기준에 따라 홈이 볼 자리를 바꿔 준다
class _Based extends StatelessWidget {
  final Complex home;
  final Widget Function(Complex base) builder;
  const _Based({required this.home, required this.builder});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: baseTick,
        builder: (context, _, __) {
          final b = baseFor(home, 'pet');
          return KeyedSubtree(key: ValueKey(b.id), child: builder(b));
        },
      );
}

// 첫 화면: 파랑 바탕 + 앱 이름 + 강아지·고양이 그림
class _Splash extends StatelessWidget {
  const _Splash();
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF0187FD),
        body: SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
            const Spacer(flex: 3),
            const Text('우리 아이와 함께하는 반려 생활', style: TextStyle(fontSize: 15, color: Color(0xD9FFFFFF), fontWeight: FontWeight.w500, letterSpacing: -0.3)),
            const SizedBox(height: 8),
            const Text.rich(
              TextSpan(children: [
                TextSpan(text: '멍냥', style: TextStyle(fontWeight: FontWeight.w800)),
                TextSpan(text: '캐슬', style: TextStyle(fontWeight: FontWeight.w300)),
              ]),
              style: TextStyle(fontSize: 46, color: Colors.white, letterSpacing: -1.5, height: 1.1),
            ),
            const SizedBox(height: 24),
            const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xB3FFFFFF))),
            const Spacer(flex: 2),
            LayoutBuilder(builder: (ctx, box) {
              final w = [box.maxWidth * 0.78, MediaQuery.of(ctx).size.height * 0.42, 420.0].reduce((a, b) => a < b ? a : b);
              return SizedBox(width: box.maxWidth, child: Center(child: artImage('assets/art/pet_hero.png', width: w, height: w, fit: BoxFit.contain)));
            }),
            const Spacer(flex: 2),
          ]),
        ),
      );
}

class _NoTown extends StatelessWidget {
  const _NoTown();
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: TextButton(onPressed: () => pickTown(context), child: const Text('먼저 우리 동네를 정해 주세요')),
        ),
      );
}
