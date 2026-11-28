# 멍냥캐슬 (df-mungnyang)

반려동물 전용 앱. 니즈콕(90mkr/df-uridongne)의 반려동물 테마에서 2026-11-28 떼어 낸 **완전 독립 앱**입니다 (대표님 결정).

- 대표님께는 한국어로만, 「대표님」이라고 부릅니다.
- 화면: `lib/features/pet/` (칸마다 전문 화면) · 틀: `lib/core/` (하단 메뉴 `shell.dart`, 우리 동네 정하기 `town_pick.dart`)
- 올리기 전 `git push origin HEAD:check` 로 코드 점검(초록) → `main`. 커밋 글에 `[화면]` 을 넣으면 화면 사진이 `shots-check` 갈래에 올라옵니다.
- main 에 올리면 크롬 미리보기(https://90mkr.github.io/df-mungnyang/)와 안드로이드 설치 파일(releases/latest)이 자동으로 만들어집니다.
- 반려동물 자료(가게·같이 갈 곳·영상·가이드)는 니즈콕이 모아 둔 것을 함께 받습니다 (`lib/core/data.dart` 의 `dataBase`·`storeBase`). 이 앱만의 서버 설정은 `web/data/app.json`.
- 로그인·소통방은 콕플·니즈콕과 같은 파이어베이스(kokple). 저장 칸 이름은 그대로 `dn_…`.
- 니즈콕 저장소는 이 방에서 고치지 않습니다.
