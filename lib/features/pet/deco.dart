// 멍냥캐슬 꾸밈 부품 (대표님 시안 11-28): 주황 선 아이콘 이름표 · 얼굴 그림 고르기 칸 · 강조 낱말 밑줄 · 둥근 큰 단추
import 'package:flutter/material.dart';

import '../../core/theme.dart';

const kGold = Color(0xFFE8922E); // 작은 선 아이콘 색
const kChipOn = Color(0xFFFFF0CC); // 고른 칸 바탕

/// 입력 칸 위 이름표: 주황 선 아이콘 + 굵은 글자
class IconLabel extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool need;
  const IconLabel(this.icon, this.text, {super.key, this.need = false});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 19, color: kGold),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, letterSpacing: -0.3)),
          if (need) const Text(' *', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: kCoral)),
        ]),
      );
}

/// 고르기 칸: 얼굴 그림(또는 아이콘) + 글자, 고르면 노란 바탕 + 브라운 선
class FaceChip extends StatelessWidget {
  final String text;
  final String? img;
  final IconData? icon;
  final bool on;
  final VoidCallback onTap;
  final bool wide; // 칸을 가로로 꽉 채움
  const FaceChip(this.text, {super.key, this.img, this.icon, required this.on, required this.onTap, this.wide = false});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 44,
          padding: EdgeInsets.symmetric(horizontal: wide ? 6 : 14),
          decoration: BoxDecoration(
            color: on ? kChipOn : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: on ? kPoint : kLine),
            boxShadow: on ? null : kShadow,
          ),
          child: Row(mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
            if (img != null) Image.asset(img!, width: 24, height: 24, filterQuality: FilterQuality.medium) else if (icon != null) Icon(icon, size: 19, color: kGold),
            if (img != null || icon != null) const SizedBox(width: 6),
            Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: on ? FontWeight.w700 : FontWeight.w500, color: kInk, letterSpacing: -0.3))),
          ]),
        ),
      );
}

/// 강조 낱말: 굵은 브라운 글자 + 아래 옅은 주황 붓 자국
class Hilite extends StatelessWidget {
  final String text;
  final double size;
  const Hilite(this.text, {super.key, this.size = 22});
  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _Brush(),
        child: Text(text, style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: const Color(0xFF8A4A1E), letterSpacing: -0.8, height: 1.25)),
      );
}

class _Brush extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final r = RRect.fromRectAndRadius(Rect.fromLTWH(-2, s.height * 0.68, s.width + 4, s.height * 0.26), const Radius.circular(6));
    canvas.drawRRect(r, Paint()..color = const Color(0xFFFFC98A).withValues(alpha: 0.55));
  }

  @override
  bool shouldRepaint(_Brush o) => false;
}

/// 둥근 큰 단추 (브라운, 흰 글자)
class RoundBtn extends StatelessWidget {
  final String text;
  final IconData? icon;
  final VoidCallback? onTap;
  final double h;
  const RoundBtn(this.text, {super.key, this.icon, this.onTap, this.h = 54});
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(h / 2), boxShadow: [BoxShadow(color: const Color(0xFF6B4A1E).withValues(alpha: 0.2), blurRadius: 14)]),
        child: Material(
          color: const Color(0xFF7A3F1C),
          borderRadius: BorderRadius.circular(h / 2),
          child: InkWell(
            borderRadius: BorderRadius.circular(h / 2),
            onTap: onTap,
            child: SizedBox(
              height: h,
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (icon != null) ...[Icon(icon, size: 20, color: Colors.white), const SizedBox(width: 8)],
                Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -0.3)),
              ]),
            ),
          ),
        ),
      );
}

/// 화면 아래 언덕 무늬 (옅은 노랑 물결 두 겹)
class HillsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final a = Path()
      ..moveTo(0, s.height * 0.42)
      ..quadraticBezierTo(s.width * 0.22, s.height * 0.18, s.width * 0.46, s.height * 0.5)
      ..quadraticBezierTo(s.width * 0.74, s.height * 0.86, s.width, s.height * 0.3)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawPath(a, Paint()..color = const Color(0xFFFFEFC9));
    final b = Path()
      ..moveTo(0, s.height * 0.78)
      ..quadraticBezierTo(s.width * 0.3, s.height * 0.72, s.width * 0.5, s.height * 0.5)
      ..quadraticBezierTo(s.width * 0.75, s.height * 0.22, s.width, s.height * 0.36)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawPath(b, Paint()..color = const Color(0xFFFFE6B0).withValues(alpha: 0.8));
  }

  @override
  bool shouldRepaint(HillsPainter o) => false;
}

/// 옅은 발바닥 무늬 하나
class PawMark extends StatelessWidget {
  final double size, turn;
  const PawMark({super.key, this.size = 40, this.turn = 0});
  @override
  Widget build(BuildContext context) => Transform.rotate(angle: turn, child: Icon(Icons.pets, size: size, color: const Color(0xFFFFE2A8).withValues(alpha: 0.75)));
}

/// 그림 배너 위 글자: 윗줄(가늘게) + 아랫줄(강조 낱말 + 나머지)
class BannerText extends StatelessWidget {
  final String top, hot, rest;
  final double size;
  const BannerText({super.key, required this.top, required this.hot, required this.rest, this.size = 21});
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(top, maxLines: 1, style: TextStyle(fontSize: size * 0.86, fontWeight: FontWeight.w400, color: const Color(0xFF4A3524), letterSpacing: -0.6, height: 1.25)),
        const SizedBox(height: 2),
        Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
          if (hot.isNotEmpty) Hilite(hot, size: size),
          Flexible(child: Text(rest, maxLines: 1, style: TextStyle(fontSize: size, fontWeight: FontWeight.w400, color: const Color(0xFF4A3524), letterSpacing: -0.8, height: 1.25))),
        ]),
      ]);
}
