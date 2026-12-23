# Skate Rush

Dart와 Flutter로 만든 모바일 우선 3레인 스케이트보드 엔드리스 러너입니다. Android, iOS, 웹에서 같은 게임 로직과 화면을 사용합니다.

## 플레이

[웹 버전](https://kimgeuntae.github.io/skate-rush/)

| 입력 | 동작 |
| --- | --- |
| 화면 왼쪽 / 오른쪽 탭 | 한 레인 이동 |
| 위로 스와이프 | 올리 |
| 아래로 스와이프 | 크라우치 |
| 방향키 또는 WASD | 이동, 올리, 크라우치 |
| Space | 올리 |
| P / Esc | 일시 정지 및 재개 |

낮은 상자는 올리로 넘고, 높은 게이트는 크라우치로 통과합니다. 레인을 바꿔 피할 수도 있습니다. 진행할수록 속도가 증가하며, 장애물 행마다 최소 한 레인이 열려 있습니다.

## 로컬 실행

Flutter 3.50.4와 해당 플랫폼의 개발 환경이 필요합니다.

```sh
flutter pub get
flutter run -d chrome
flutter test
flutter analyze
```

Android와 iOS는 각각 Android SDK와 Xcode가 설치된 환경에서 실행합니다.

```sh
flutter devices
flutter run -d <device-id>
flutter build appbundle
flutter build ios --release
```

iOS 배포에는 Apple 개발자 계정과 서명 설정이 필요합니다. Android 출시용 서명도 별도로 설정해야 합니다.

## 웹 배포

`main`에 푸시하면 GitHub Actions가 분석과 테스트를 실행하고 GitHub Pages에 배포합니다. Pages의 배포 소스는 GitHub Actions입니다. 저장소의 Actions 탭에서 진행 상황을 확인할 수 있습니다.

동일한 경로로 로컬 릴리스 빌드를 만들려면 다음 명령을 사용합니다.

```sh
flutter build web --release --base-href /skate-rush/
```

## 구조

- `lib/game.dart` — 프레임 독립 게임 시뮬레이션과 충돌 판정
- `lib/scene.dart` — 원근 도로, 장애물, 스케이트보더 애니메이션
- `lib/main.dart` — 터치, 키보드, 게임 메뉴와 일시 정지
- `test/` — 게임 로직과 화면 테스트
- `tools/generate_icons.py` — 앱 아이콘 재생성
