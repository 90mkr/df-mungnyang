// 내 정보 탭: 로그인 · 우리 동네 · 정책
import 'package:flutter/material.dart';

import 'data.dart';
import 'diary_frame.dart';
import 'fb.dart';
import 'icons.dart';
import 'theme.dart';
import 'ui.dart';
import 'town_pick.dart';

class MeTab extends StatelessWidget {
  const MeTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: authTick,
      builder: (context, _, __) => ValueListenableBuilder(
        valueListenable: complex,
        builder: (context, c, _) {
          final u = me;
          return Scaffold(
            backgroundColor: const Color(0xFFFBEEDD),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: DiaryFrame(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const MixTitle('내', '정보', size: 19),
                    const SizedBox(height: 14),
                    Container(
                      decoration: _paperBox(),
                      padding: const EdgeInsets.all(16),
                      child: Row(children: [
                        const LineIcon('me', size: 40),
                        const SizedBox(width: 12),
                        Expanded(
                          child: u == null
                              ? const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text('로그인하면 기록이 저장돼요', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                                  SizedBox(height: 2),
                                  Text('우리 아이 수첩 · 소통방 글쓰기', style: T.small),
                                ])
                              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(myName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                                  Text(u.email ?? '', style: T.small),
                                ]),
                        ),
                        if (u == null)
                          SizedBox(width: 88, child: Btn('로그인', primary: true, h: 38, onTap: () => openLogin(context)))
                        else
                          TextButton(onPressed: signOut, child: const Text('로그아웃', style: TextStyle(color: kSub))),
                      ]),
                    ),
                    const SizedBox(height: 12),
                    _group([
                      _row('우리 동네', c?.name ?? '정하기', () => pickTown(context)),
                      _row('개인정보처리방침', '', () => openUrl('${kSiteUrl}policy/privacy.html', inApp: true)),
                      _row('이용약관', '', () => openUrl('${kSiteUrl}policy/terms.html', inApp: true)),
                      if (u != null) _row('회원 탈퇴', '', () => openUrl('${kSiteUrl}policy/delete.html', inApp: true)),
                    ]),
                    const SizedBox(height: 20),
                    const Text('멍냥캐슬 · 디자인필', style: T.tiny),
                  ])),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _group(List<Widget> rows) => Container(
        decoration: _paperBox(),
        child: Column(children: [
          for (var i = 0; i < rows.length; i++) ...[if (i > 0) const Divider(height: 1, color: Color(0xFFF1EADC)), rows[i]],
        ]),
      );

  Widget _row(String k, String v, VoidCallback f) => InkWell(
        onTap: f,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(children: [
            Text(k, style: const TextStyle(fontSize: 14)),
            const Spacer(),
            if (v.isNotEmpty) Text(v, style: T.small),
            const Icon(Icons.chevron_right_rounded, size: 19, color: kMute),
          ]),
        ),
      );
}

BoxDecoration _paperBox() => BoxDecoration(color: const Color(0xFFFFFBF2), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFEBDCC2)));

// 로그인·회원 가입: 카카오 · 구글 · 이메일 (콕플과 같은 계정) — 다이어리 한 장으로 (대표님 11-29)
Future<void> openLogin(BuildContext context) => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => const _Login()));

class _Login extends StatefulWidget {
  const _Login();
  @override
  State<_Login> createState() => _LoginState();
}

class _LoginState extends State<_Login> {
  final email = TextEditingController();
  final pass = TextEditingController();
  bool busy = false;
  bool join = false;

  Future<void> run(Future<String?> Function() f) async {
    setState(() => busy = true);
    final err = await f();
    if (!mounted) return;
    setState(() => busy = false);
    if (err == null) {
      Navigator.pop(context);
      toast(context, join ? '가입했어요. 메일의 인증 링크를 눌러 주세요' : '로그인했어요');
    } else {
      toast(context, err);
    }
  }

  @override
  Widget build(BuildContext context) => DetailPage(
      title: join ? '회원 가입' : '로그인',
      icon: 'pet',
      white: false,
      body: DiaryFrame(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: Image.asset('assets/art/pet_kids_hello.png', width: 150, filterQuality: FilterQuality.medium)),
          const SizedBox(height: 10),
          MixTitle('멍냥캐슬', join ? '회원 가입' : '로그인', size: 19),
          const SizedBox(height: 4),
          const Text('로그인하면 우리 아이 수첩과 기록이 저장돼, 앱을 다시 깔거나 휴대폰을 바꿔도 그대로예요', style: T.small),
          const SizedBox(height: 16),
          Material(
            color: const Color(0xFFFEE500),
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: busy ? null : () => run(signInKakao),
              child: const SizedBox(height: 46, child: Center(child: Text('카카오로 계속하기', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF191919))))),
            ),
          ),
          const SizedBox(height: 8),
          Btn('구글로 계속하기', onTap: busy ? null : () => run(signInGoogle)),
          const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Row(children: [Expanded(child: Divider(color: kLine)), Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('또는 이메일', style: T.tiny)), Expanded(child: Divider(color: kLine))])),
          Field('', email, hint: '이메일', type: TextInputType.emailAddress, max: 80),
          Field('', pass, hint: '비밀번호 (6자 넘게)', secret: true, max: 40),
          Btn(join ? '이메일로 가입하기' : '이메일로 로그인', primary: true, onTap: busy ? null : () => run(() => signInEmail(email.text.trim(), pass.text, join: join))),
          TextButton(
            onPressed: () => setState(() => join = !join),
            child: Text(join ? '이미 가입했어요 · 로그인' : '처음이에요 · 이메일로 가입', style: const TextStyle(fontSize: 13, color: kSub)),
          ),
        ]),
      ));
}
