// 다이어리 틀 — 가죽 표지 + 종이 한 장 + 오른쪽 색인 탭
// 대표님 11-29 (2): 왼쪽 고리는 산만하고 오른쪽으로 쏠려 보여 없앰 — 종이가 왼쪽 화면 밖까지 이어진 것처럼(글 쓰는 자리가 넓게),
// 대표님 11-29 (3): 종이 안 좌우 여백을 2배로(16→32) — 가운데는 좁아져도 덜 답답하게.
//   오른쪽 세로 탭으로 그 아이에 관한 것을 한 권 안에서 오가게 한다 (탭 없는 화면에 틀만 씌우지 않는다).
// 대표님 11-29: 「내 정보에 관련된 화면」(아이 등록·수첩, 회원 가입·로그인, 내 정보)은 모두 이 다이어리 모양을 쓴다.
//   그 밖의 일반 정보 화면(지도·목록 등)은 자리가 좁아지니 지금처럼 화면 전체를 쓴다.
import 'dart:math' as math;

import 'package:flutter/material.dart';

const kDiaryBrown = Color(0xFF5B3418);
const _leather = Color(0xFFB9723D);
const _leatherDark = Color(0xFF9A5A2C);
const _paper = Color(0xFFFFF8EA);
const _tabOn = Color(0xFFFFF3D6);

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

const kDiaryTabs = <(String, IconData, Color)>[
  ('일정', Icons.calendar_today_outlined, Color(0xFFFFE7A0)),
  ('메모', Icons.edit_outlined, Color(0xFFFFD2D6)),
  ('건강', Icons.favorite_border_rounded, Color(0xFFE4D4F4)),
  ('관리', Icons.fact_check_outlined, Color(0xFFD5EBC9)),
  ('사진', Icons.image_outlined, Color(0xFFCDE7F4)),
  ('기록', Icons.star_border_rounded, Color(0xFFEBDAF6)),
  ('정보', Icons.badge_outlined, Color(0xFFFFDDBF)),
];
const kDiaryInfoTab = 6;


/// 종이 오른쪽 아래 둥근 단추
class DiaryFab extends StatelessWidget {
  final IconData icon;
  final bool big;
  final VoidCallback onTap;
  const DiaryFab({super.key, required this.icon, required this.onTap, this.big = true});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFA0602E), Color(0xFF6E3A17)]),
            boxShadow: [BoxShadow(color: const Color(0xFF603818).withValues(alpha: 0.35), blurRadius: 10)],
          ),
          child: Icon(icon, color: Colors.white, size: big ? 32 : 24),
        ),
      );
}

class DiaryFrame extends StatelessWidget {
  final Widget child; // 종이 안에 들어갈 내용 (안에서 위아래로 밀림)
  final List<(String, IconData, Color)> tabs; // 비우면 색인 탭 없이 종이를 넓게
  final int tab;
  final ValueChanged<int>? onTab;
  final Widget? fab;
  const DiaryFrame({super.key, required this.child, this.tabs = const [], this.tab = 0, this.onTab, this.fab});

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: const Color(0xFFFBEEDD),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: LayoutBuilder(builder: (ctx, box) {
              final h = box.maxHeight;
              final hasTabs = tabs.isNotEmpty;
              final tabH = hasTabs ? ((h - 110) / tabs.length - 6).clamp(46.0, 80.0) : 0.0;
              final bleed = MediaQuery.of(ctx).size.width < 600; // 휴대폰: 종이·표지가 왼쪽 화면 밖으로 이어짐
              return Padding(
                padding: EdgeInsets.fromLTRB(bleed ? 0 : 10, 8, hasTabs ? 6 : 10, 12),
                child: Stack(clipBehavior: Clip.none, children: [
                  Positioned.fill(left: bleed ? -40 : 0, right: hasTabs ? 6 : 0, child: CustomPaint(painter: _Cover())),
                  // 색인 탭 (종이 뒤에서 오른쪽으로 삐져나옴)
                  if (hasTabs)
                    Positioned(
                      right: 0,
                      top: 44,
                      child: Column(children: [
                        for (var i = 0; i < tabs.length; i++)
                          GestureDetector(
                            onTap: () => onTab?.call(i),
                            child: Container(
                              width: 64,
                              height: tabH,
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.only(left: 18),
                              decoration: BoxDecoration(
                                // 대표님 11-29 (3): 고른 탭은 진한 바탕 + 밝은 글 (크기는 그대로)
                                color: tab == i ? kDiaryBrown : tabs[i].$3,
                                borderRadius: const BorderRadius.horizontal(right: Radius.circular(16)),
                                boxShadow: [BoxShadow(color: const Color(0xFF603818).withValues(alpha: 0.14), blurRadius: 4)],
                              ),
                              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                Icon(tabs[i].$2, size: tabH < 60 ? 17 : 21, color: tab == i ? _tabOn : kDiaryBrown),
                                const SizedBox(height: 2),
                                Text(tabs[i].$1, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: tab == i ? _tabOn : kDiaryBrown, letterSpacing: -0.3)),
                              ]),
                            ),
                          ),
                      ]),
                    ),
                  // 종이
                  Positioned(
                    left: bleed ? -30 : 14,
                    top: 13,
                    right: hasTabs ? 46 : 14,
                    bottom: 13,
                    child: Container(
                      decoration: BoxDecoration(color: _paper, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: const Color(0xFF603818).withValues(alpha: 0.3), blurRadius: 10)]),
                      child: CustomPaint(
                        painter: _PaperEdge(),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: SingleChildScrollView(padding: EdgeInsets.fromLTRB(bleed ? 62 : 40, 18, 32, fab != null ? 84 : 26), child: child),
                        ),
                      ),
                    ),
                  ),
                  if (fab != null) Positioned(right: hasTabs ? 62 : 30, bottom: 28, child: fab!),
                ]),
              );
            }),
          ),
        ),
      );
}
