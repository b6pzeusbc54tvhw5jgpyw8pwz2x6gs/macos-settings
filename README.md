# macos-settings

## Hammerspoon 설치와 갱신

이 저장소의 `hammerspoon/`만으로 동작한다. 다른 설정 저장소나 서브모듈은 필요 없다.

1. Homebrew가 설치된 Mac에서 `brew install --cask hammerspoon`을 실행한다. 시스템 설정 → 키보드 → 텍스트 입력 → 편집에서 **ABC**와 **한국어 두벌식**을 추가한다.
2. 다른 키 매핑 도구와 macOS의 Caps Lock 입력 소스 전환, Shift+Space 단축키가 겹치는지 확인한다. 아래 첫 명령의 결과를 보관한다. 같은 키를 맡은 다른 규칙은 먼저 정리한다.
3. Hammerspoon을 종료한 상태로 Git 체크아웃 루트에서 실행한다. 갱신할 때도 변경 내용을 검토하고 같은 설치 명령을 사용한다.

```sh
hidutil property --get UserKeyMapping
./install-hammerspoon.sh
open -a Hammerspoon
```

설치기는 Git이 추적 중인 `init.lua`와 `modules/`의 현재 파일을 복사한다. 기존 `~/.hammerspoon` 전체는 출력된 `~/.hammerspoon.backup.XXXXXXXX/config`로 옮긴다. 숨김 파일, 개인 모듈, Spoons도 백업에 남으므로 필요한 것만 확인 후 새 설정으로 옮긴다. 대상이 심볼릭 링크면 중단한다.

시스템 설정 → 개인정보 보호 및 보안 → 손쉬운 사용에서 Hammerspoon을 허용한다. 입력 모니터링 요청이 뜨면 해당 권한도 확인한다. Hammerspoon 환경설정에서 **Launch Hammerspoon at login**을 켜고 앱을 다시 열거나 메뉴 막대에서 **Reload Config**를 선택한다. 오류는 **Console**에서 확인한다.

## 동작 확인과 제한

- `hidutil property --get UserKeyMapping`에서 Caps Lock(`30064771129`) → F18(`30064771181`)과 기존 항목을 확인한다. 시작과 Reload Config 때 누락된 매핑을 추가한다. 읽을 수 없는 형식이나 Caps Lock·F18 충돌이 있으면 쓰지 않고 알린다. 다른 도구와 동시에 매핑을 바꾸지 않는다.
- Caps Lock을 누른 채 다른 키를 누르면 Hyper(⌃⌥⇧⌘) 조합으로 입력된다. 손을 뗀 뒤 일반 문자를 확인한다. 물리 F18도 같은 역할을 하며 Caps Lock 본래 기능은 사용할 수 없다. 키 이벤트에만 플래그를 붙이므로 마우스 조합에는 적용되지 않는다.
- Shift+Space로 ABC ↔ 두벌식을 오간다. 길게 눌러도 한 번만 전환된다. 다른 입력 소스에서는 두벌식으로 간다. Hyper+Space나 다른 보조 키가 더해진 경우는 가로채지 않는다. 보안 입력, 잠자기, 이벤트 탭 중단, 30초 초과 또는 종료 시 Hyper 상태를 해제한다. 보안 입력 중에는 단축키가 동작하지 않을 수 있다. 키보드 재연결 후 매핑이 사라지면 Reload Config를 실행한다.
- iTerm2 창에 포커스가 가면 ABC로 전환한다. 이 기능이 hs.window.filter를 사용하므로 windowfilter_guard를 먼저 로드한다. iTerm2, Code, IntelliJ IDEA, Obsidian, Cursor에서 Ctrl+C는 ABC로 바꾸고 원래 키를 전달한다.
- 화면 위아래 녹색 띠, 창 전환 및 Hyper+0 국기 표시, Chrome·iTerm2 창 개수 알림은 기본으로 꺼져 있다.
- 선택 기능은 `hammerspoon/init.lua`의 해당 줄을 주석 해제하고 다시 설치한다. Hyper·Option·⌘⇧ 오버레이는 `modules/hyper_key_overlay/bindings_*.json`을 표시한다. Raycast 내보내기 파일은 저장소 밖에 두고 `python3 hammerspoon/scripts/parse_raycast_config.py 파일.rayconfig`를 실행하면 암호를 묻고 JSON을 갱신한다. 결과의 경로와 라벨을 검토한다.
- WoW 기능키 전환은 기본으로 켜져 있다. WoW가 앞에 있을 때만 `hs.eventtap`이 Magic Keyboard 상단 키를 F1~F12로 변환한다. 같은 이벤트를 보내는 다른 키보드에도 적용된다. 다른 앱으로 전환하면 원래 기능으로 돌아간다.
- 기존 Karabiner-Elements 방식은 `wow`, `Default profile`을 준비하고 시작 호출을 `wow.start("karabiner")`로 바꾸면 사용할 수 있다.
- Typeless는 별도 모듈이다. 좌표를 먼저 조정한다. ⌘⇧A가 전역 예약되며 WoW에서 버튼 클릭 후 변경된 클립보드를 자동 전송하므로 다른 앱으로 전환하거나 복사하지 않는다.

## 키 매핑과 설정 복구

Hammerspoon 종료만으로 hidutil 설정이 즉시 해제되지는 않는다. 설치 전부터 동일한 매핑이 있었다면 그대로 둔다. **Caps Lock → F18만 제거**하려면 Hammerspoon Console에서 아래 Lua를 실행하고 `true`와 터미널의 `hidutil property --get UserKeyMapping` 결과를 확인한다.

```lua
require("modules.caps_mapping").remove()
```

Reload Config 시 다시 적용되므로 앱을 종료하고 `init.lua`의 `require('modules.caps_hyper')`를 주석 처리하거나 이전 설정으로 복구한다. 전체 매핑을 빈 배열로 덮어쓰면 다른 항목도 사라진다. 콘솔을 사용할 수 없다면 로그인 실행을 끄고 재시작한 뒤 기존 도구의 매핑도 확인한다.

백업 복구 시 아래 경로의 XXXXXXXX를 **설치 때 출력된 값**으로 바꾼다. 현재 설정도 따로 보관한다. 백업이 없는 최초 설치라면 현재 폴더만 다른 이름으로 옮기면 된다.

```sh
backup="$HOME/.hammerspoon.backup.XXXXXXXX/config"
test -d "$backup" &&
  saved=$(mktemp -d "$HOME/.hammerspoon.saved.XXXXXXXX") &&
  mv "$HOME/.hammerspoon" "$saved/config" &&
  mv "$backup" "$HOME/.hammerspoon"
```

## 선택 사항 · 커서 옆 macOS 한영 표시 끄기

설치기는 이 설정을 변경하지 않는다. macOS 버전에 따라 무시되거나 동작이 달라질 수 있다. 필요한 명령만 실행하고 변경 후 로그아웃·로그인 또는 재시작한다. Hammerspoon의 국기와 녹색 띠는 별도로 동작한다.

```sh
# 조회 (키가 없으면 시스템 기본값)
defaults read kCFPreferencesAnyApplication TSMLanguageIndicatorEnabled
# 끄기
defaults write kCFPreferencesAnyApplication TSMLanguageIndicatorEnabled -bool false
# 사용자 지정값 삭제 후 시스템 기본값 복원
defaults delete kCFPreferencesAnyApplication TSMLanguageIndicatorEnabled
```

## 개발 검증과 출처

`bash tests/install.sh`는 임시 홈에서 설치와 복구를 검사한다. `(cd hammerspoon && lua ../tests/hammerspoon.lua)`는 Lua 5.4에서 키 입력과 hidutil을 모의 실행한다. 실제 앱 권한과 단축키는 위 절차로 별도 확인한다.

[.hammerspoon 원본 커밋](https://github.com/b6pzeusbc54tvhw5jgpyw8pwz2x6gs/.hammerspoon/tree/77f3fc4817d39df6b8bfc9915ba3033804dd03ea)의 모듈, 스크립트, 숨김 문서와 내부 링크를 포함한다. 해당 커밋에는 별도 LICENSE 파일이 없다. Hammerspoon 스킬 문서의 출처는 `hammerspoon/skills-lock.json`에 기록돼 있다.
