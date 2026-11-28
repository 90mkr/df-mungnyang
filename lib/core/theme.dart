// 멍냥캐슬 디자인 규칙 (대표님 11-28: 따뜻한 노랑 계통)
// ─ 색: 큰 면은 크림·버터 노랑(kBg·kButter), 글자·단추는 초콜릿 브라운(kInk·kPoint), 코랄(kCoral)은 하트·콘테스트·알림처럼 꼭 짚을 곳에만 조금.
//      노랑 바탕 위 글자는 흰색 금지(안 보임) — 브라운으로.
// ─ 글꼴: Pretendard. 제목은 굵은 말 + 가는 말을 섞는다 (예: 「동네」 굵게 + 「전화번호부」 가늘게).
// ─ 카드: 흰 바탕 + 둥근 모서리 + 1px 옅은 베이지 선 + 아주 옅은 그림자(아래로 처지지 않게 고르게).
// ─ 화면 바탕은 크림색(kBg), 카드는 흰색. 테두리는 1px 넘게 쓰지 않는다.
// ─ 아이콘: 가는 선 + 옅은 면 (icons.dart의 LineIcon). 동그라미 안에 넣지 않는다.
import 'package:flutter/material.dart';

const kPoint = Color(0xFF5B3A1F); // 강조·단추: 초콜릿 브라운
const kButter = Color(0xFFFFD766); // 큰 면: 버터 노랑
const kCoral = Color(0xFFFF7A66); // 포인트: 코랄 (조금만)
const kInk = Color(0xFF2C2019); // 글자·선
const kSub = Color(0xFF75695D);
const kMute = Color(0xFFA69B8E);
const kLine = Color(0xFFEEE4D2);
const kSoft = Color(0xFFFFEFC4); // 아이콘 옅은 면 (노랑 계열)
const kSoftGreen = Color(0xFFE7F6EE);
const kSoftOrange = Color(0xFFFFEFE3);
const kSoftYellow = Color(0xFFFFF4D6);
const kBg = Color(0xFFFFF8E8); // 크림
const kAppName = '멍냥캐슬'; // 앱 이름 (대표님 11-26 확정)

const kRadius = 16.0;
const kPad = 20.0; // 휴대폰 화면 양옆 여백

final kShadow = [BoxShadow(color: const Color(0xFF6B4A1E).withValues(alpha: 0.07), blurRadius: 16, offset: Offset.zero)];

// 기본 카드 모양: 모든 기능 카드는 이걸 쓴다
BoxDecoration cardBox({double r = kRadius, Color color = Colors.white}) => BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(r),
      border: Border.all(color: kLine, width: 1),
      boxShadow: kShadow,
    );

// 글자 크기 (작고 촘촘하게, 크기 차이로 위계)
class T {
  static const h1 = TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.6, height: 1.25);
  static const h2 = TextStyle(fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: -0.4, height: 1.25);
  static const thin = TextStyle(fontWeight: FontWeight.w300);
  static const title = TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, height: 1.25, letterSpacing: -0.3);
  static const body = TextStyle(fontSize: 13, height: 1.4);
  static const small = TextStyle(fontSize: 11.5, color: kSub, height: 1.35);
  static const tiny = TextStyle(fontSize: 10.5, color: kSub, height: 1.3);
}

ThemeData dongneTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Pretendard',
    colorScheme: ColorScheme.fromSeed(seedColor: kPoint, primary: kPoint, surface: Colors.white),
    scaffoldBackgroundColor: kBg,
    splashFactory: NoSplash.splashFactory,
    highlightColor: kPoint.withValues(alpha: 0.04),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: kInk, displayColor: kInk),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      foregroundColor: kInk,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: 'Pretendard', fontSize: 17, fontWeight: FontWeight.w700, color: kInk, letterSpacing: -0.3),
    ),
    // 달력 창: 분홍빛 기본색 대신 흰 바탕 + 브라운
    datePickerTheme: const DatePickerThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      headerBackgroundColor: Color(0xFFFFF3D6),
      headerForegroundColor: kInk,
      dividerColor: kLine,
    ),
    dialogTheme: const DialogThemeData(backgroundColor: Colors.white, surfaceTintColor: Colors.white),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: kInk),
  );
}
