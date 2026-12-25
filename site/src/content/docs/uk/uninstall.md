---
title: Видалення
description: Видаліть Zembil і, за бажання, усе, що він зберігав.
section: help
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: preview/packaging/homebrew/zembil.rb (zap); docs/v2/accounts.md (keychain items); preview/Sources/LoginItemKit.
Checked in the code (v2-pack9): Quit in the menu bar panel's foot (⌘Q while that panel is open) and "Quit Zembil" in the classic menu;
running commands ask first ("Quitting Zembil stops what’s running.", Quit Anyway); the cask's zap removes Application Support/Zembil and
the Caches, HTTPStorages and Preferences entries of the bundle id and ~/Library/Logs/Zembil, but not the keychain items; Application Support/Zembil also
holds Session, the tabs to bring back and what they showed (RestoreKit/SessionStore.swift); keychain items use
the service and label works.halil.zembil.accounts (AccountVault.standardService, SystemKeychain); removing an account deletes its item;
Remove Account is only in the menu of a card in Settings → Claude accounts (AccountCardView; the dashboard's cards until feat/acct-settings), the accounts panel's card has Rename only (PanelListCard);
menubar.log is turned over at 64 KB into menubar.1.log (MenuBarTrace.fileLimit);
Open at login and Open Login Items… in Settings → General (LoginItemKit). The bundle id is filled in at release (@BUNDLE_ID@ in the cask),
so the page tells the reader how to read it rather than naming it.
-->

## Вийти з Zembil

Клацніть значок Zembil на смузі меню й виберіть **Вийти** внизу панелі або натисніть <kbd>⌘</kbd><kbd>Q</kbd>, поки ця панель відкрита. Також можна клацнути значок правою кнопкою або з натиснутою Control і вибрати **Вийти з Zembil**.

У Zembil немає меню програми, тож <kbd>⌘</kbd><kbd>Q</kbd> на панелі термінала не закриває його.

Якщо у вкладках ще працюють команди, Zembil спершу перепитає, бо вихід їх зупинить. Виберіть **Усе одно вийти** або **Скасувати**, щоб дати їм завершитися.

## Вимкнути відкриття під час входу

Якщо ви ввімкнули **Відкривати під час входу**, вимкніть це в Параметри → **Загальні**, перш ніж видаляти програму. Якщо програми вже немає, відкрийте Системні параметри → Загальні → Обʼєкти входу та розширення й вилучіть Zembil там. **Відкрити «Обʼєкти входу»…** у параметрах Zembil відкриває те саме місце.

## Видалити програму

Перетягніть Zembil з папки «Програми» в Смітник.

Якщо ви встановили його через Homebrew, натомість виконайте:

```sh
brew uninstall --cask zembil
```

В обох випадках ваші параметри, індекс панелі агентів, збережені облікові записи Claude і ваші вкладки з текстом, який вони показували під час останнього виходу, залишаються на вашому Mac, тож Zembil підхопить їх, якщо ви встановите його пізніше. Щоб не залишити ні вкладок, ні тексту, вимкніть **Відновлювати вкладки під час відкриття Zembil** у Параметри → **Загальні**, перш ніж востаннє вийти.

## Видалити все, що зберігав Zembil

Homebrew може видалити й дані Zembil:

```sh
brew uninstall --cask --zap zembil
```

Це переміщує в Смітник таке:

| Де | Що |
|---|---|
| `~/Library/Application Support/Zembil` | Індекс панелі агентів, назви, адреси пошти, параметри й історія ваших збережених облікових записів Claude (без входів), а також ваші вкладки з текстом, який вони показували під час останнього виходу |
| `~/Library/Preferences/<bundle id>.plist` | Ваші параметри |
| `~/Library/Caches/<bundle id>` і `~/Library/HTTPStorages/<bundle id>` | Завантажені оновлення й те, що зберігають перевірки оновлень |
| `~/Library/Logs/Zembil` | Невеликий журнал ваших клацань по значках Zembil на смузі меню (щонайбільше два файли по 64 КБ), що зберігається для звітів про помилки |

`<bundle id>` — це ідентифікатор Zembil. Його показує ця команда (якщо ви вже перемістили Zembil у Смітник, напишіть `~/.Trash/Zembil.app` замість `/Applications/Zembil.app`):

```sh
plutil -extract CFBundleIdentifier raw /Applications/Zembil.app/Contents/Info.plist
```

Якщо ви не користувалися Homebrew, перемістіть ці самі папки й файли в Смітник самостійно. У Finder виберіть **Перейти → Перейти до папки…** і введіть шлях.

`--zap` не чіпає **ваших збережених входів Claude**. Вони у вашій звʼязці ключів входу, а не у файлі. Якщо хочете їх позбутися, видаліть їх вручну: див. нижче.

## Видалити збережені входи Claude

Коли ви користуєтеся [обліковими записами Claude](/docs/claude-accounts/), Zembil зберігає у вашій звʼязці ключів копію входу кожного збереженого облікового запису, а також копію будь-якого знайденого входу, що не належав жодному збереженому обліковому запису, щоб ніколи не загубити жоден.

- **Поки Zembil ще встановлено:** у Параметри → **Акаунти Claude** клацніть картку облікового запису правою кнопкою, виберіть **Вилучити обліковий запис**, а потім **Вилучити**. Його копія у звʼязці ключів теж зникне.
- **Згодом:** відкрийте «Доступ до звʼязки ключів» (знайдіть через Spotlight), знайдіть `works.halil.zembil.accounts` і видаліть знайдені обʼєкти. Так видаляться й копії входів, що не належали жодному збереженому обліковому запису.

> [!NOTE]
> Видалення Zembil не виводить вас із Claude Code. Claude Code залишається в обліковому записі, яким користувався востаннє.
