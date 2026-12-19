---
title: Установлення Zembil
description: Завантажте Zembil з GitHub або встановіть через Homebrew і відкрийте його вперше.
section: start
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/updates.md (DMG, Homebrew cask, signing and notarization); preview/packaging/homebrew/zembil.rb; preview/scripts/release.sh.
Checked in the code (v2-pack9): LSMinimumSystemVersion 26.0 and LSUIElement in preview/bundle/Info.plist; the DMG holds the app and a link to
Applications (release.sh); cask auto_updates true; first ordinary launch shows the panel and the tour's welcome (AppController+Tour);
reopening shows the panel (applicationShouldHandleReopen); one copy per user (UpdateKit/OneCopy); global key through RegisterEventHotKey
(no permission); folder and device questions come from the NS…UsageDescription texts in Info.plist.
-->

## Що потрібно

Mac із чипом Apple і macOS 26 або новішою. Zembil безплатний і має відкритий код.

## Завантаження образу диска

1. Завантажте `Zembil-<version>.dmg` із [GitHub Releases](https://github.com/haliloncen/zembil/releases/latest).
2. Відкрийте його й перетягніть Zembil на папку «Програми» в його вікні.
3. Вийміть образ диска.

Zembil підписано сертифікатом Developer ID і нотаризовано Apple, тож він відкривається, як будь-яка інша програма для Mac. Під час першого відкриття macOS може запитати, чи хочете ви відкрити програму, завантажену з інтернету: виберіть **Відкрити**.

## Установлення через Homebrew

```sh
brew install --cask haliloncen/tap/zembil
```

Homebrew завантажує той самий образ диска з GitHub і кладе Zembil у «Програми».

> [!NOTE]
> Zembil оновлюється сам, тому `brew upgrade` його не чіпає, якщо не додати `--greedy`. Див. [Оновлення](/docs/updates/).

## Відкриття Zembil

Відкрийте Zembil із папки «Програми» або через Spotlight. Першого разу панель опуститься з верхнього краю екрана й почнеться короткий огляд: [Перший запуск і огляд](/docs/first-launch/).

Далі натискайте <kbd>F1</kbd>, щоб показати й сховати панель. Якщо верхній ряд клавіатури керує яскравістю та гучністю, натискайте <kbd>fn</kbd><kbd>F1</kbd> або виберіть іншу клавішу: [Глобальна клавіша](/docs/global-key/).

Одночасно працює лише одна копія Zembil. Якщо відкрити його ще раз, коли він уже працює, панель опуститься.

## Де живе Zembil

У Zembil немає значка в Dock і вікна в перемикачі програм. Він живе на смузі меню, де клацання по кажану відкриває панель Zembil на смузі меню, і у вирізі, який показує, що відбувається у ваших вкладках. Див. [Смуга меню](/docs/menu-bar/) і [Виріз і талісмани](/docs/notch/).

## Дозволи

Zembil не просить жодних особливих дозволів. Глобальна клавіша працює без доступу до «Доступності» чи «Моніторингу введення» і не перестає працювати, навіть коли клавіатуру займає поле пароля.

Коли команда, яку ви запустили в Zembil, хоче отримати доступ до папок «Робочий стіл», «Документи» чи «Завантаження», знімного або мережевого диска, локальної мережі, мікрофона, камери чи керувати іншою програмою, macOS запитує вас і називає Zembil, бо команда працює всередині нього. Запит звучить так: «Команда, яку ви запустили в терміналі, хоче отримати доступ до…». Як і в будь-якому терміналі, ваша відповідь діє для всіх команд, які ви запускаєте в Zembil.

## Запуск під час входу

Zembil не запускається сам під час входу в систему, доки ви не ввімкнете **Відкривати під час входу** в Параметри → **Загальні**. Див. [Параметри](/docs/settings/).
