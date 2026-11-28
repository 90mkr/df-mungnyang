"""멍냥캐슬 화면 사진 (휴대폰 390x844 · 태블릿 가로 1180x820). 사용: shot.py 주소 저장폴더"""
import json
import os
import sys
import time

from playwright.sync_api import sync_playwright

URL, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)
log = []
HOME = {"id": "home_a_songdo", "n": "송도", "a": "인천 송도", "ar": "songdo", "y": 37.3925, "x": 126.6400}
TABS = ["홈", "소통방", "지도", "우리 아이", "내 정보"]


def run(b, tag, W, H, home=True):
    ctx = b.new_context(viewport={"width": W, "height": H}, device_scale_factor=2, locale="ko-KR")
    if home:
        ctx.add_init_script("localStorage.setItem('flutter.complex', %s);" % json.dumps(json.dumps(json.dumps(HOME, ensure_ascii=False))))
    pg = ctx.new_page()
    pg.on("console", lambda m: log.append(f"[{tag} 콘솔] {m.text}"[:300]) if m.type == "error" else None)
    pg.goto(URL, wait_until="networkidle", timeout=90000)
    time.sleep(9)
    pg.screenshot(path=f"{OUT}/{tag}_01_첫화면.png")
    if not home:
        ctx.close()
        return
    pg.mouse.move(W / 2, H * 0.6)
    pg.mouse.wheel(0, 700)
    time.sleep(2)
    pg.screenshot(path=f"{OUT}/{tag}_02_홈아래.png")
    pg.mouse.wheel(0, 900)
    time.sleep(2)
    pg.screenshot(path=f"{OUT}/{tag}_03_홈끝.png")
    # 하단 메뉴 다섯 칸을 차례로 (칸 가운데를 누름)
    cw = min(W, 100000) / 5
    for i, name in enumerate(TABS[1:], start=1):
        pg.mouse.click(cw * i + cw / 2, H - 33)
        time.sleep(5)
        pg.screenshot(path=f"{OUT}/{tag}_{i + 3:02d}_{name.replace(' ', '')}.png")
    ctx.close()


with sync_playwright() as p:
    b = p.chromium.launch()
    for tag, W, H, home in (("phone", 390, 844, True), ("small", 360, 640, True), ("tablet", 1180, 820, True), ("first", 390, 844, False)):
        try:
            run(b, tag, W, H, home)
        except Exception as e:
            log.append(f"[{tag}] 오류: {e}")
    b.close()
open(f"{OUT}/log.txt", "w", encoding="utf-8").write("\n".join(log))
print("\n".join(log))
