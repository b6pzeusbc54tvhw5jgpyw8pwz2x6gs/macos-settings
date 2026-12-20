# macOS 키보드 설정

## 설치 및 업데이트

1. 처음 설치할 때는 `brew install --cask hammerspoon`을 실행하고 macOS에 사용할 입력 소스를 추가한다.
2. Caps Lock과 Shift + Space에 겹치는 단축키가 없는지 확인한다. Hammerspoon을 종료하고 저장소 루트에서 실행한다.

   ```sh
   ./install-hammerspoon.sh
   open -a Hammerspoon
   ```

3. 시스템 설정 → 개인정보 보호 및 보안 → 손쉬운 사용에서 Hammerspoon을 허용한다. Hammerspoon 설정에서 **Launch Hammerspoon at login**을 켠다.

## 복구

설치기는 기존 `~/.hammerspoon` 전체를 백업한 뒤 새 설정으로 교체한다. 백업 폴더 이름에는 Mac의 현지 날짜와 시간, 중복 방지용 임의 문자열이 들어간다(예: `~/.hammerspoon.backup.2026-12-20_17-30-05.SBuX7Ovl`). 복구하려면 Hammerspoon을 종료하고 현재 폴더를 다른 이름으로 옮긴 뒤 설치 시 출력된 백업의 `config` 폴더를 `~/.hammerspoon`으로 옮긴다.

이 설정으로 추가한 Caps Lock → F18 매핑만 제거하려면 Hammerspoon Console에서 `require("modules.caps_mapping").remove()`를 실행한다. 다시 로드하면 매핑이 복원되므로 종료 후 이전 설정으로 돌아가거나 `modules.caps_hyper`를 비활성화한다. 이 모듈을 끄면 Shift + Space 전환도 꺼진다.

## Shift + Space로 다음 입력 소스 선택

**Shift + Space**를 누르면 macOS 입력 메뉴의 다음 입력 소스로 전환한다. 길게 눌러도 한 번만 바뀐다.

기본 단축키 **Control + Option + Space**가 꺼져 있거나 변경된 경우에는 키보드 레이아웃과 입력기 순으로 순환한다. 단축키 설정을 바꾼 뒤에는 **Reload Config**를 실행한다.

## Caps Lock을 Hyper 키로 사용

**Caps Lock + F**는 **⌃⌥⇧⌘ + F**로 입력된다. 다른 키에도 같은 조합이 적용된다.

- Homerow에서 단축키를 등록할 때는 실제 **Control + Option + Shift + Command + F**를 누른다. 등록 후에는 **Caps Lock + F**로 실행할 수 있다.
- Hammerspoon이 시작할 때 `hidutil`로 Caps Lock을 F18에 매핑한다. 키보드 재연결 후 Hyper가 작동하지 않으면 **Reload Config**를 실행한다.

## Tab을 누른 채 숫자 입력

Tab을 누른 채 **N M , . J K L U I O**를 차례로 누르면 한영 입력 상태와 관계없이 **0123456789**가 입력된다.

| 키 | N | M | , | . | J | K | L | U | I | O |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 숫자 | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 |

Tab만 누르면 손을 뗄 때 한 번 입력된다. ⌘ + Tab과 Shift + Tab은 그대로 동작한다.

## Fn + H/J/K/L로 커서 이동

Fn을 누른 채 Vim 방향키를 사용한다. Shift를 함께 누르면 텍스트를 선택할 수 있다.

| 키 | H | J | K | L |
| --- | --- | --- | --- | --- |
| 방향 | ← | ↓ | ↑ | → |

## 명령어로 설정 변경

터미널에서 필요한 명령만 실행한 뒤 로그아웃하고 다시 로그인한다.

```sh
# 커서 옆 한영 툴팁 끄기 (macOS 버전에 따라 적용되지 않을 수 있음)
defaults write kCFPreferencesAnyApplication TSMLanguageIndicatorEnabled -bool false
# 툴팁을 기본값으로 되돌리려면 아래 명령의 주석을 해제
# defaults delete kCFPreferencesAnyApplication TSMLanguageIndicatorEnabled

# 키 반복 속도를 가장 빠르게
defaults write -g KeyRepeat -int 2

# 키를 누른 뒤 반복이 시작될 때까지의 시간을 가장 짧게
defaults write -g InitialKeyRepeat -int 15

# 마우스 포인터 이동 속도를 가장 빠르게
defaults write -g com.apple.mouse.scaling -float 3
```

## 영어 입력으로 자동 전환

| 동작 | 결과 |
| --- | --- |
| iTerm2 창으로 이동 | 입력 소스를 ABC로 전환 |
| iTerm2, VS Code, IntelliJ IDEA, Obsidian, Cursor에서 **Ctrl + C** | ABC로 전환한 뒤 앱에 Ctrl + C 전달 |

## WoW에서 F1~F12 사용

WoW 창이 활성화되면 Magic Keyboard 상단 키를 **Fn 없이 F1~F12**로 쓸 수 있다. 다른 앱으로 전환하면 밝기·음량 조절 등 원래 기능으로 돌아간다.

기본 방식은 Hammerspoon의 `hs.eventtap`이다. 기존 Karabiner 프로필(`wow`, `Default profile`)을 쓰려면 [init.lua](hammerspoon/init.lua)에서 `wow.start()`를 `wow.start("karabiner")`로 바꾼다.

<details>
<summary>선택 기능</summary>

[init.lua](hammerspoon/init.lua)에서 원하는 모듈의 주석을 풀고 다시 설치한다.

- 입력 언어 표시 — 화면 위아래 녹색 띠, 창 전환 시 국기, Hyper + 0으로 국기 확인
- 창 개수 알림 — Chrome 7개 이상, iTerm2 6개 이상
- 단축키 오버레이 — Hyper, Option, ⌘⇧ 조합 표시
- WoW Typeless 채팅 — 버튼 좌표 설정 필요. ⌘⇧A로 변경된 클립보드 내용을 채팅에 자동 전송하므로 전송 중 다른 내용을 복사하지 않는다.

</details>

<details>
<summary>테스트와 출처</summary>

```sh
bash tests/install.sh
(cd hammerspoon && lua ../tests/hammerspoon.lua)  # Lua 5.4
```

[원본 Hammerspoon 설정](https://github.com/b6pzeusbc54tvhw5jgpyw8pwz2x6gs/.hammerspoon/tree/77f3fc4817d39df6b8bfc9915ba3033804dd03ea)에는 별도 LICENSE 파일이 없다. [스킬 출처](hammerspoon/skills-lock.json)

</details>
