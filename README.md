# macOS 키보드 설정

## 설치 및 업데이트

[Karabiner-Elements](karabiner/karabiner.json)가 키 매핑을, [Hammerspoon](hammerspoon/init.lua)이 앱별 영어 전환과 선택 기능을 담당한다.

1. 처음 설치할 때는 `brew install --cask karabiner-elements hammerspoon`을 실행한다. Karabiner-Elements에서 안내하는 드라이버와 권한을 허용한다.
2. 시스템 설정 → 키보드 → 키보드 단축키 → 보조 키에서 사용하는 키보드마다 **Caps Lock 키**를 **Caps Lock**으로 설정한다. **동작 없음(No Action)**이면 Hyper가 작동하지 않을 수 있다.
3. 기존 Hammerspoon 버전에서 처음 전환할 때만 Console에서 `require("modules.caps_mapping").remove()`를 실행해 이 저장소가 추가한 Caps Lock → F18 매핑을 해제한다. 이미 새 설정을 설치했다면 Mac을 재시작해도 된다.
4. 사용자 지정 경로를 쓴다면 설치 전에 아래 **설정 경로**를 확인한다. Hammerspoon과 시스템 설정을 종료한 뒤 저장소 루트에서 실행한다. 설치기는 Python 3을 사용하며 macOS의 다음 입력 소스 단축키를 **Shift + Space**로 설정한다.

   ```sh
   ./install.sh
   open -a Karabiner-Elements
   open -a Hammerspoon
   ```

5. 설치와 업데이트 후 Karabiner-Elements의 **Devices**에서 사용할 키보드가 활성화되어 있는지 확인한다. 프로필 교체 시 기기별 설정도 초기화된다.
6. 시스템 설정 → 개인정보 보호 및 보안 → 손쉬운 사용에서 Hammerspoon을 허용하고 **Launch Hammerspoon at login**을 켠다.

### 설정 경로

기본 경로는 `~/.config/karabiner/karabiner.json`이다. 셸에서만 `XDG_CONFIG_HOME`을 설정했다면 `env -u XDG_CONFIG_HOME ./install.sh`로 기본 경로에 설치한다. 사용자 지정 경로로 옮기려면 [Karabiner 환경 변수 설정](https://karabiner-elements.pqrs.org/docs/help/advanced-topics/set-environment-variables/)에 따라 서비스와 셸에 같은 경로를 설정하고 Karabiner 사용자 프로세스를 재시작한 뒤 설치한다.

## 복구

설치기는 기존 설정을 날짜와 시간이 붙은 `~/.macos-settings.backup.YYYY-MM-DD_HH-MM-SS.XXXXXXXX/`에 백업한다. 기존 Karabiner 프로필은 저장소의 프로필로 교체되며 `assets`는 유지된다.

두 앱을 종료하고 현재 설정을 따로 옮긴 뒤, 설치 시 출력된 백업에서 필요한 항목을 복원한다.

| 백업 항목 | 복원 위치 |
| --- | --- |
| `config/` | `~/.hammerspoon/` |
| `karabiner.json` | `~/.config/karabiner/karabiner.json` |

`XDG_CONFIG_HOME`을 지정한 경우 Karabiner 경로는 `$XDG_CONFIG_HOME/karabiner/karabiner.json`이다.

## Shift + Space로 다음 입력 소스 선택

macOS가 입력 메뉴 순서대로 전환한다. **이전 입력 소스 선택**에 같은 키가 지정된 경우에만 해당 단축키를 비활성화한다. 설치와 복원 시 `activateSettings -u`로 단축키 변경을 즉시 반영한다. 명령이 없거나 실행에 실패해도 설정은 저장된다. 로그아웃 안내가 나오면 다시 로그인한다.

### 입력 소스 단축키만 복원

설치기가 단축키를 변경한 경우에만 백업 폴더에 `input-source.plist`가 생긴다. 설치할 때 출력된 해당 폴더 경로로 아래 예시를 바꿔 실행한다.

```sh
./install.sh --restore-input-source "$HOME/.macos-settings.backup.YYYY-MM-DD_HH-MM-SS.XXXXXXXX"
```

복원은 해당 설치에서 바꾼 단축키에만 적용된다. 이후 `./install.sh`를 다시 실행하면 Shift + Space가 다시 설정된다.

## Caps Lock을 Hyper 키로 사용

**Caps Lock + F**는 **⌃⌥⇧⌘ + F**로 입력된다. 다른 키에도 같은 조합이 적용된다.

Homerow에서 단축키 등록이 안 되면 실제 **Control + Option + Shift + Command + F**로 등록한 뒤 **Caps Lock + F**로 실행한다.

## Tab을 누른 채 숫자 입력

Tab을 누른 채 **N M , . J K L U I O**를 차례로 누르면 한영 입력 상태와 관계없이 **0123456789**가 입력된다.

| 키 | N | M | , | . | J | K | L | U | I | O |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 숫자 | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 |

Tab만 누르면 손을 뗄 때 한 번 입력된다. Tab을 떼기 전에 A 같은 일반 키를 누르면 Tab이 먼저 입력된다. ⌘ + Tab과 Shift + Tab은 그대로 동작한다.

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

Karabiner가 WoW의 번들 ID를 확인하므로 별도 프로필 전환은 필요 없다. macOS에서 **F1, F2 등의 키를 표준 기능 키로 사용**은 꺼둔다.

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
python3 tests/karabiner.py
(cd hammerspoon && lua ../tests/hammerspoon.lua)  # Lua 5.4
```

[원본 Hammerspoon 설정](https://github.com/b6pzeusbc54tvhw5jgpyw8pwz2x6gs/.hammerspoon/tree/77f3fc4817d39df6b8bfc9915ba3033804dd03ea)에는 별도 LICENSE 파일이 없다. [스킬 출처](hammerspoon/skills-lock.json)

</details>
