// 멍냥캐슬 — 시작점
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/nmap.dart';
import 'core/remote.dart';
import 'core/shell.dart';
import 'core/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initNaverMap(); // 휴대폰: 네이버 지도 준비 (웹은 아무것도 안 함)
  await loadRemote(); // 서버 설정 — 지난 설정 먼저, 새로 받기는 3초까지만
  runApp(const CastleApp());
}

class CastleApp extends StatelessWidget {
  const CastleApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: '$kAppName – 우리 아이와 함께하는 반려 생활',
        debugShowCheckedModeBanner: false,
        theme: dongneTheme(),
        // 달력·시간 고르기 등 기본 창을 한국어로 (대표님 11-28)
        locale: const Locale('ko', 'KR'),
        supportedLocales: const [Locale('ko', 'KR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        // 휴대폰 글자 크기를 아주 크게 해 둔 분도 화면이 깨지지 않게 조금만 따라감
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          final s = mq.textScaler.scale(1).clamp(0.9, 1.15);
          // 휴대폰 아래 단추 줄(뒤로·홈·최근 앱)에 화면이 가려지지 않게 앱 전체를 그 높이만큼 올린다
          final nav = mq.padding.bottom;
          return ColoredBox(
            color: Colors.white,
            child: Padding(
              padding: EdgeInsets.only(bottom: nav),
              child: MediaQuery(
                data: mq.copyWith(
                  textScaler: TextScaler.linear(s),
                  padding: mq.padding.copyWith(bottom: 0),
                  viewPadding: mq.viewPadding.copyWith(bottom: (mq.viewPadding.bottom - nav).clamp(0, double.infinity)),
                ),
                child: child!,
              ),
            ),
          );
        },
        home: const Shell(),
      );
}
