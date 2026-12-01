새총 서바이벌 2.5D - MultiKit 멀티플레이 실행 가이드

1. 중계 서버 실행 (Node.js 22 이상 권장):
   cd server
   node relay.js
   (기본 포트: 47800)

2. 게임 클라이언트 실행:
   index.html을 브라우저로 열거나 로컬 웹 서버(예: npx serve .)로 접속합니다.
   - three.js 는 CDN(cdnjs)에서 받습니다. Tailwind CSS 는 index.html 안에 미리 빌드되어 들어 있습니다.
   - 페이지를 https 로 올리면 브라우저가 ws:// 연결을 막습니다. 이때는 중계 서버를 TLS(wss://)로 열어야 합니다.
     주소에 스킴을 적지 않으면 https 페이지에서는 자동으로 wss://주소:47800 으로 접속합니다.
     리버스 프록시(443) 뒤에 둔 경우에는 wss://도메인 처럼 스킴까지 적으세요 (포트를 붙이지 않음).

3. 멀티플레이 연결:
   - 방장: 중계 서버 주소에 127.0.0.1:47800 (또는 서버 공인 IP:47800) 입력 후 [방 만들기] 클릭
   - 참가자: 동일한 중계 서버 주소와 방장이 받은 방 코드(4자리) 입력 후 [방 참가] → [준비 완료]
   - 모두 준비하면 방장이 [매치 시작하기]. 빈 자리는 봇으로 채워집니다 (사람 + 봇 = 11명).
   - 매치가 진행 중일 때는 새로 참가할 수 없습니다. 끝난 뒤 대기실에서 참가하세요.
     (연결이 잠깐 끊긴 참가자는 20초 안에 자동으로 다시 들어옵니다)
   - 매치가 끝나면 [대기실로 돌아가기] → 다시 [준비 완료] → 방장이 다음 매치 시작
   - 혼자 테스트: [전장 투입하기 (봇 10명)] 클릭

4. 조작:
   WASD / Space 이동·점프 · 마우스 시점 · 좌클릭 차징 발사 · 우클릭 정조준
   Shift / C 구르기 · 1~4 탄 선택 · V 근접 · F 줍기·강하 · H 구급상자 · Q/E 피킹 · M 지도

5. 안드로이드 앱 (APK):
   - 빌드:  ./android/build.sh   →  android/build/slingshot-survival.apk
     필요 도구 (Ubuntu/Debian):  sudo apt install android-sdk-platform-23 aapt dalvik-exchange zipalign apksigner
     (JDK 11 이상 필요. Gradle·Android Studio 없이 빌드됩니다)
   - 설치: 폰 설정에서 '출처를 알 수 없는 앱 설치'를 허용하고 APK 를 열거나,  adb install -r android/build/slingshot-survival.apk
   - 안드로이드 7.0(API 24) 이상, 가로 화면 전체화면. 게임 파일(three.js 포함)이 앱 안에 있어 혼자 하기는 인터넷 없이 됩니다.
     멀티플레이는 중계 서버 주소를 입력해 접속합니다 (ws:// 주소 허용).
   - 서명 키: 처음 빌드할 때 android/debug.keystore 를 만들어 씁니다 (저장소에는 올리지 않음).
     폰에 설치된 앱을 업데이트하려면 같은 키로 서명해야 하니 이 파일을 잘 보관하세요.
     배포용 키:  KEYSTORE=내키.jks KS_PASS=... KEY_ALIAS=... KEY_PASS=... ./android/build.sh
   - 버전 올리기:  VERSION_CODE=2 VERSION_NAME=1.0.1 ./android/build.sh
   - 구글 플레이에 올리려면 AAB 형식과 최신 targetSdk 가 필요해 Android Studio(Gradle) 프로젝트로 옮겨야 합니다.

6. 개발 메모:
   - 멀티 동기화 규칙 버전 2: 이전 index.html 과는 같은 방에서 플레이할 수 없습니다.
   - 게임 판정(피해·아이템·자기장·봇)은 방장 기기에서만 돌고, 참가자는 입력을 보내고 결과를 받습니다.
   - HTML 의 Tailwind 클래스를 바꿨다면 CSS 를 다시 만드세요:  node tools/build-css.mjs
   - 3D 모델(캐릭터·무기·아이템·상자·수송기)은 모두 코드로 만듭니다 (외부 모델 파일 없음).
     부위별 조각을 정점 색으로 칠해 한 덩어리로 합치고, 모든 캐릭터가 같은 지오메트리·머티리얼을 같이 씁니다.
   - 카툰식 렌더링: 툰 재질(3단 명암) + 검은 외곽선(뒷면을 법선 방향으로 부풀려 그림).
     외곽선 굵기·색은 index.html 의 OUTLINE_KINDS, 명암 단계는 toonGradient() 에서 바꿀 수 있습니다.
     움직이지 않는 장식(나무·가로등·차량·건물 장식·덤불)은 60m 구역별로 한 메시로 합쳐 그리기 호출을 줄입니다.
