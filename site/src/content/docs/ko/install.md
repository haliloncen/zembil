---
title: Zembil 설치하기
description: GitHub나 Homebrew로 Zembil을 받고 처음으로 열어 봅니다.
section: start
order: 1
---

## 필요한 것

macOS 26 이상이 설치된 Apple 실리콘 Mac. Zembil은 무료 오픈 소스입니다.

## 디스크 이미지 다운로드

1. [GitHub Releases](https://github.com/haliloncen/zembil/releases/latest)에서 `Zembil-<version>.dmg`를 다운로드합니다.
2. 파일을 열고 창 안의 Zembil을 응용 프로그램 폴더로 드래그합니다.
3. 디스크 이미지를 추출합니다.

Zembil은 Developer ID로 서명되고 Apple의 공증을 받았기 때문에 다른 Mac 앱처럼 열립니다. 처음 열 때 macOS가 인터넷에서 다운로드한 앱을 열지 물어볼 수 있습니다. **열기**를 선택하세요.

## Homebrew로 설치하기

```sh
brew install --cask haliloncen/tap/zembil
```

Homebrew는 GitHub에서 같은 디스크 이미지를 받아 Zembil을 응용 프로그램 폴더에 넣습니다.

> [!NOTE]
> Zembil은 스스로 업데이트하므로, `--greedy`를 붙이지 않으면 `brew upgrade`는 Zembil을 건드리지 않습니다. [업데이트](/docs/updates/)를 참고하세요.

## Zembil 열기

응용 프로그램 폴더나 Spotlight에서 Zembil을 엽니다. 처음에는 패널이 화면 위쪽에서 내려오고 짧은 둘러보기가 시작됩니다. [처음 실행과 둘러보기](/docs/first-launch/)를 참고하세요.

그다음부터는 <kbd>F1</kbd>을 눌러 패널을 보이거나 가립니다. 키보드 맨 윗줄이 밝기와 음량을 조절한다면 <kbd>fn</kbd><kbd>F1</kbd>을 누르거나 다른 키를 고르세요. [전역 키](/docs/global-key/)를 참고하세요.

Zembil은 한 번에 하나만 실행됩니다. 실행 중에 다시 열면 패널이 내려옵니다.

## Zembil이 있는 곳

Zembil은 Dock 아이콘도 없고 앱 전환기에 나타나는 윈도우도 없습니다. 대신 메뉴 막대에 있으며, 박쥐를 클릭하면 Zembil 메뉴 막대 패널이 열립니다. 노치에서는 각 탭이 무엇을 하고 있는지 보여 줍니다. [메뉴 막대](/docs/menu-bar/)와 [노치와 마스코트](/docs/notch/)를 참고하세요.

## 권한

Zembil은 특별한 권한을 요청하지 않습니다. 전역 키는 손쉬운 사용이나 입력 모니터링 권한 없이도 동작하며, 암호 입력란이 키보드를 차지하고 있을 때도 계속 동작합니다.

Zembil에서 실행한 명령이 데스크탑, 문서, 다운로드 폴더, 이동식 디스크나 네트워크 디스크, 로컬 네트워크, 마이크, 카메라에 접근하거나 다른 앱을 제어하려고 하면, 명령이 Zembil 안에서 실행되므로 macOS가 Zembil의 이름으로 물어봅니다. 질문에는 "터미널에서 실행한 명령이 …에 접근하려고 합니다."라고 표시됩니다. 다른 터미널과 마찬가지로, 한 번 답하면 Zembil에서 실행하는 모든 명령에 적용됩니다.

## 로그인 시 시작

설정 → **일반**에서 **로그인 시 열기**를 켜기 전까지는 로그인할 때 Zembil이 저절로 시작되지 않습니다. [설정](/docs/settings/)을 참고하세요.
