---
title: 제거하기
description: Zembil을 제거하고, 원하면 Zembil이 보관한 모든 것도 지웁니다.
section: help
order: 3
---

## Zembil 종료하기

메뉴 막대의 Zembil 아이콘을 클릭하고 패널 아래쪽의 **종료**를 선택하거나, 그 패널이 열려 있을 때 <kbd>⌘</kbd><kbd>Q</kbd>를 누르세요. 아이콘을 오른쪽 클릭하거나 Control-클릭하고 **Zembil 종료**를 선택해도 됩니다.

Zembil에는 앱 메뉴가 없으므로, 터미널 패널에서 <kbd>⌘</kbd><kbd>Q</kbd>를 눌러도 종료되지 않습니다.

탭에서 아직 명령이 실행 중이면, 종료하면 명령이 멈추므로 Zembil이 먼저 물어봅니다. **강제 종료**를 고르거나, 명령이 끝나도록 **취소**를 고르세요.

## 로그인 시 열리지 않게 하기

**로그인 시 열기**를 켜 두었다면 앱을 제거하기 전에 설정 → **일반**에서 끄세요. 앱을 이미 지웠다면 시스템 설정 → 일반 → 로그인 항목 및 확장 프로그램을 열고 그곳에서 Zembil을 제거하세요. Zembil 설정의 <strong>로그인 항목 열기…</strong>도 같은 곳을 엽니다.

## 앱 제거하기

응용 프로그램 폴더에서 Zembil을 휴지통으로 드래그하세요.

Homebrew로 설치했다면 대신 다음을 실행하세요.

```sh
brew uninstall --cask zembil
```

어느 방법이든 설정, 에이전트 대시보드 색인, 저장된 Claude 계정, 그리고 탭과 마지막으로 종료할 때 탭에 보이던 텍스트는 Mac에 남으므로, 나중에 다시 설치하면 Zembil이 그대로 이어받습니다. 탭과 텍스트를 남기지 않으려면 마지막으로 종료하기 전에 설정 → **일반**에서 **Zembil을 열 때 탭 복원**을 끄세요.

## Zembil이 보관한 모든 것 지우기

Homebrew로 Zembil의 데이터도 지울 수 있습니다.

```sh
brew uninstall --cask --zap zembil
```

이 명령은 다음을 휴지통으로 옮깁니다.

| 어디 | 무엇 |
|---|---|
| `~/Library/Application Support/Zembil` | 에이전트 대시보드 색인, 저장된 Claude 계정의 이름, 이메일 주소, 설정, 기록(로그인은 없음), 그리고 탭과 마지막으로 종료할 때 탭에 보이던 텍스트 |
| `~/Library/Preferences/<bundle id>.plist` | 설정 |
| `~/Library/Caches/<bundle id>`와 `~/Library/HTTPStorages/<bundle id>` | 다운로드된 업데이트와 업데이트 확인이 보관하는 것 |
| `~/Library/Logs/Zembil` | Zembil 메뉴 막대 아이콘 클릭에 대한 작은 로그(최대 64KB 파일 두 개). 버그 보고에 도움이 되도록 보관합니다 |

`<bundle id>`는 Zembil의 식별자입니다. 다음 명령으로 확인할 수 있습니다(Zembil을 이미 휴지통으로 옮겼다면 `/Applications/Zembil.app` 대신 `~/.Trash/Zembil.app`을 쓰세요).

```sh
plutil -extract CFBundleIdentifier raw /Applications/Zembil.app/Contents/Info.plist
```

Homebrew를 쓰지 않았다면 같은 폴더와 파일을 직접 휴지통으로 옮기세요. Finder에서 <strong>이동 → 폴더로 이동…</strong>을 선택하고 경로를 입력하면 됩니다.

`--zap`은 **저장된 Claude 로그인**을 지우지 않습니다. 파일이 아니라 로그인 키체인에 있기 때문입니다. 지우고 싶다면 직접 지우세요. 방법은 아래를 참고하세요.

## 저장된 Claude 로그인 지우기

[Claude 계정](/docs/claude-accounts/)을 쓰면 Zembil은 저장된 각 계정의 로그인 사본을 키체인에 보관하며, 저장된 어느 계정에도 속하지 않는 로그인을 찾으면 그 사본도 보관해 절대 잃어버리지 않게 합니다.

- **Zembil이 아직 설치되어 있을 때:** 설정 → **Claude 계정**에서 계정 카드를 오른쪽 클릭하고 **계정 제거**를 선택한 다음 **제거**를 누르세요. 키체인 사본도 함께 지워집니다.
- **제거한 뒤에는:** 키체인 접근(Spotlight로 찾으세요)을 열고 `works.halil.zembil.accounts`를 검색해 찾은 항목을 지우세요. 저장된 어느 계정에도 속하지 않던 로그인 사본도 함께 지워집니다.

> [!NOTE]
> Zembil을 제거해도 Claude Code에서 로그아웃되지 않습니다. Claude Code는 마지막으로 쓰던 계정으로 로그인된 채로 남습니다.
