# cortland_ui

[English](README.md) | 한국어

맥 느낌의 Flutter 부품 모음. 문법은 Flutter를 그대로 따르고, 모양과 동작만 맥처럼 만든다.
Windows, macOS, iOS, Android에서 같은 모양으로 나온다.

> **초기 버전(0.1).** 버전이 바뀔 때 이름과 동작이 달라질 수 있다. 지금까지는 Windows에서만 실행해 봤다.

## 견본 앱 실행

```
cd example
flutter run -d windows
```

위쪽 도구 모음에서 강조색, 터치 크기, 다크 모드를 바꿔 볼 수 있다.

## 앱에서 쓰기

`pubspec.yaml`:

```yaml
dependencies:
  cortland_ui:
    git:
      url: https://github.com/ewanshin/cortland_ui.git
      ref: main
```

pub.dev에는 올리지 않았다. 이름이 아직 바뀔 수 있으므로, 한 버전에 고정하려면 `ref`에 커밋 해시를 적는다.

부품과 앱을 함께 고칠 때는 내려받은 폴더를 가리킨다.

```yaml
dependencies:
  cortland_ui:
    path: ../cortland_ui
```

그다음 import한다.

```dart
import 'package:cortland_ui/cortland_ui.dart';
```

앱 바깥에 테마를 한 번 두고, 화면을 `CortlandSurface`로 감싼다. 기존 `MaterialApp`은 그대로 두고 화면 단위로 옮길 수 있다.

```dart
CortlandTheme(
  data: CortlandThemeData.light(accent: const Color(0xFFE08A1E)),
  child: MaterialApp(home: CortlandSurface(child: ...)),
)

CortlandButton.primary(onPressed: save, child: const Text('저장'))

CortlandComboBox<int>(
  value: minutes,
  items: const [1, 5, 10],
  itemLabel: (m) => '$m분',
  onChanged: setMinutes,
)
```

`onPressed`나 `onChanged`가 null이면 비활성이다.

## 부품

| 부품 | 내용 |
|---|---|
| `CortlandButton` | 보통, `.primary`, `.destructive`, `.plain`. 모두 `small`로 작게 쓸 수 있음 |
| `CortlandIconButton` | 아이콘만 있는 버튼. 도움말이 마우스를 올리면 뜨고 화면 읽기 프로그램이 읽음 |
| `CortlandComboBox` | 고른 항목이 버튼 자리에 겹쳐 열림. 화살표, Home, End, Enter, Esc, 글자로 찾기. 고를 수 없는 묶음 머리(`itemSection`) 선택 |
| `CortlandSwitch` | 켜고 끄기 |
| `CortlandCheckbox` | 켜짐, 꺼짐, 일부만 선택됨. 글자를 함께 붙일 수 있음 |
| `CortlandSegmentedControl` | 모두 보이는 몇 가지 중 하나 고르기. 좌우 화살표 |
| `CortlandRadio` | 여러 개 중 하나 고르기. 글자를 함께 붙일 수 있음. Space나 Enter로 고르기 |
| `CortlandChip` | 거르기나 고르기에 쓰는 작고 둥근 버튼. 지우기 표시를 붙일 수 있음 |
| `CortlandProgressBar`, `CortlandProgressRing` | 진행률을 알 때와 모를 때, 작은 고리 |
| `CortlandTooltip` | 마우스를 올리거나 길게 누르면 뜨는 도움말 |
| `CortlandPopover`, `CortlandPopoverLayout` | 부품 아래에 떠 있는 창. 자리가 없으면 위로 가거나 밀려 들어오고, 키보드·노치를 피함. 바깥 탭·Esc·스크롤이면 닫힘. `groupId`로 다른 탭 영역을 안쪽으로 침 |
| `CortlandCalendar` | 날짜 하나를 고르거나 기간을 보여 주는 한 달 달력. 달·요일 이름은 주어진 로캘의 `intl`, 주는 `firstDayOfWeek`부터. 날짜마다 테스트 Key `dtc_day_yyyy-MM-dd`. intl 날짜 자료는 앱이 불러 둔다(flutter_localizations가 함) |
| `CortlandDateTimeField`, `CortlandTime`, `CortlandDateTimeStyle` | 날짜·시간·둘 다. PC는 부분을 눌러 화살표·숫자로 고치는 한 칸(아래에 달력), 터치는 달력을 여는 칩과 휠을 여는 칩. 이름·순서는 주어진 로캘의 `intl`, 12·24시간제는 앱이 정함 |
| `showCortlandDateRangePopover` | 부품 아래 떠서 달력으로 기간을 고르는 창. 위에 두 끝, 고를 수 있는 빠른 기간, 적용하면 그 기간을 돌려줌 |
| `showCortlandDialog`, `CortlandDialog` | 짧은 질문과 버튼. Esc로 취소 |
| `showCortlandConfirm` | 예·아니오 질문. 확인 버튼이면 true, 취소·Esc면 false. `destructive`면 빨강 |
| `showCortlandTextPrompt` | 한 줄 글자를 묻는다. 검사에 걸리면 창이 남고, 취소면 null |
| `showCortlandSheet`, `CortlandSheet` | 설정이나 입력을 담는 큰 창. Esc로 닫기 |
| `CortlandTextField`, `CortlandSearchField` | 글자 입력(이름, 도움말, 오류 문구, 여러 줄, 입력 서식 선택), 검색 |
| `CortlandTextFormField` | `Form` 안의 `CortlandTextField`. `validate()`가 검사 문구를 도움말 자리에 보임 |
| `CortlandLabeled` | 아무 부품(콤보 상자, 날짜 칸) 위에 이름표, 아래에 도움말이나 오류 문구. 글자 입력칸과 같은 모양 |
| `CortlandAutocomplete` | 치는 동안 아래에 맞는 항목을 보여 주는 입력칸. 화살표, Enter, Esc |
| `CortlandGroupBox`, `CortlandDivider` | 관련된 조작을 제목과 함께 묶는 둥근 상자, 얇은 선 |
| `CortlandCard` | 누르면 무언가를 여는 둥근 상자, 고른 것은 강조 테두리 |
| `CortlandDisclosureGroup` | 누르면 아래 내용을 펴고 접는 제목 |
| `CortlandReorderableList`, `CortlandDragHandle` | 손잡이를 끌어 순서를 바꾸는 목록 |
| `showCortlandActionSheet` | 아래에서 올라오는 몇 가지 동작과 취소 |
| `CortlandSlider` | 범위에서 숫자 고르기. 화살표 키 |
| `CortlandMessages` | 창 아래의 짧은 알림. 동작 단추를 넣을 수 있음. 앱 화면들 위(예: `builder`)에 두면 나중에 열리거나 닫히는 화면에 가려지지 않음. `show(messageKey:)`로 테스트용 Key를 달고, `maybeOf`는 없으면 null |
| `CortlandMessagesClearance` | 창 아래쪽 막대·패널 위로 알림을 올려 띄움. `CortlandTabBar`와 `showCortlandBottomSheet`는 이미 씀 |
| `CortlandExpander` | 눌러서 펼치는 단순한 제목 |
| `CortlandPage`, `CortlandTopBar` | 노치와 키보드를 피하는 화면. 위쪽 막대와 좁은 창용 서랍. 막대 제목은 옆 버튼들이 자리를 남기는 동안 가운데에 있고, `subtitle`은 제목 아래, `bottom`(검색칸 등)은 그 아래 |
| `CortlandSwitchTile` | 스위치가 있는 설정 줄 |
| `CortlandCheckboxTile` | 체크 상자가 있는 목록 줄. 줄 어디를 눌러도 바뀌고, `trailing` 버튼은 따로 눌리며, `indent`로 들여씀 |
| `CortlandColorPicker` | 앱의 색 가운데 하나를 고르는 둥근 색 점(번호로 알림), '없음' 칸은 고를 수 있음 |
| `CortlandListTile`, `CortlandListSection` | 목록의 줄, 설정 화면 같은 둥근 묶음 |
| `CortlandTable`, `CortlandDisclosure` | 행이 많은 표. 트리로도 쓸 수 있음. 화살표, Page Up과 Down, Home, End, Enter |
| `showCortlandMenu` | 오른쪽 클릭 같은 자리에 뜨는 메뉴. 화살표, Enter, Esc |
| `CortlandMenuButton`, `CortlandContextMenu` | 누르면 아래로 열리는 메뉴 버튼, 오른쪽 클릭이나 길게 누르면 뜨는 메뉴. 항목에 체크 표시 가능 |
| `showCortlandBottomSheet` | 휴대폰처럼 아래에서 올라오는 창. Esc, 위쪽 누르기, 아래로 밀기로 닫기 |
| `CortlandBackButton` | 한 화면 뒤로. 화살표와 앞 화면 이름 같은 글을 붙일 수 있음. `CortlandTopBar.leading`에 넣음 |
| `CortlandTabBar`, `CortlandTabItem` | 휴대폰 화면 아래의 페이지 탭. 배지를 붙일 수 있음 |
| `CortlandBadge`, `CortlandActivityIndicator` | 작은 빨간 숫자(밝은 색에서는 글자가 어두움), 불러오는 중에 도는 표시 |
| `CortlandSidebar`, `CortlandSidebarHeader`, `CortlandSidebarItem` | 왼쪽 메뉴 |
| `CortlandTheme`, `CortlandThemeData`, `CortlandMetrics` | 색, 글꼴, 크기(`desktop`, `touch`) |

## 글꼴

애플 기기에서는 시스템 글꼴을, 나머지에서는 `fonts/`의 Pretendard(SIL OFL 1.1)를 쓴다.

`CortlandThemeData.light`와 `.dark`에 `fontFamily`와 `fontFamilyFallback`을 줄 수 있다. 대체 글꼴은 주로 화면을
그림으로 남기는 위젯 테스트에 쓴다. `flutter test`는 없는 글자를 시스템 글꼴에서 찾지 않기 때문이다.

## 라이선스

[MIT](LICENSE). 함께 들어 있는 Pretendard 글꼴은 [SIL Open Font License 1.1](fonts/OFL.txt)을 따른다.

## 테스트

```
flutter test
cd example && flutter test
```

`SHOTS=<폴더>` 환경 변수를 주면 견본 화면을 PNG로 남긴다.

애플과 관련이 없는 독립 프로젝트다. Mac, macOS, iOS는 Apple Inc.의 상표다.
