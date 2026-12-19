---
title: Klawisz globalny
description: Pokazuj i ukrywaj Zembila z dowolnej aplikacji klawiszem F1 albo wybierz inny klawisz.
section: start
order: 3
---

Zembil ma jeden klawisz, który działa wszędzie: <kbd>F1</kbd>. Naciśnij go w dowolnej aplikacji, a panel terminalu zjedzie z góry ekranu. Naciśnij ponownie, a panel zniknie.

## Naciśnij F1

<kbd>F1</kbd> pokazuje panel, gdy jest ukryty, i ukrywa go, gdy jest widoczny. Działa niezależnie od tego, która aplikacja jest na wierzchu.

Klawisz nie wymaga żadnych uprawnień: Zembil nie prosi o dostęp do Dostępności ani Monitorowania wprowadzania. Działa też wtedy, gdy inna aplikacja ma otwarte pole hasła i macOS ukrywa klawiaturę przed większością aplikacji.

Panel na pasku menu przypomina o klawiszu pod nazwą Zembila („**F1** pokazuje i ukrywa”), a klasyczne menu pokazuje go po pozycji **Pokaż panel**, np. „Pokaż panel (F1)”. Zobacz [Pasek menu](/docs/menu-bar/).

> [!NOTE]
> Dopóki <kbd>F1</kbd> jest klawiszem Zembila, aplikacja na wierzchu go nie dostaje. Niektóre aplikacje używają <kbd>F1</kbd> do otwierania pomocy. Jeśli potrzebujesz go tam, wybierz inny klawisz (patrz niżej).

## F1 zmienia jasność zamiast otwierać Zembila

Na wielu klawiaturach Maca górny rząd steruje jasnością, głośnością itp., a klawisze F wymagają <kbd>fn</kbd>. Możesz zrobić jedno z dwojga:

- Naciśnij <kbd>fn</kbd><kbd>F1</kbd>. Na nowszych klawiaturach <kbd>fn</kbd> to klawisz z globusem.
- Albo ustaw górny rząd tak, by wysyłał klawisze F: Ustawienia systemowe → Klawiatura → **Skróty klawiszowe…** → **Klawisze funkcyjne** i włącz **Używaj klawiszy F1, F2 itd. jako standardowych klawiszy funkcyjnych**.

Gdy twój Mac wymaga <kbd>fn</kbd>, ustawienia Zembila mówią o tym pod klawiszem: „Na tym Macu naciśnij go z klawiszem fn”.

## Wybierz inny klawisz

1. Otwórz ustawienia: <kbd>⌘</kbd><kbd>,</kbd>, gdy panel jest opuszczony, albo **Ustawienia** w panelu na pasku menu.
2. Przejdź do sekcji **Skróty**.
3. W części **Pokaż i ukryj panel** kliknij duży klawisz („Kliknij, aby zmienić”).
4. Gdy pojawi się „Naciśnij nowy skrót”, naciśnij wybrane klawisze.

Nowy klawisz działa od razu i zostaje zapamiętany.

![Sekcja Skróty w ustawieniach: duży klawisz F1 pod Pokaż i ukryj panel, a pod nim lista skrótów samej aplikacji](/img/docs/pl/settings-shortcuts.webp "Ustawienia → Skróty")

Jakich klawiszy możesz użyć:

- **Od F1 do F20** działają same albo z <kbd>⌘</kbd>, <kbd>⌥</kbd>, <kbd>⌃</kbd> lub <kbd>⇧</kbd>.
- **Każdy inny klawisz** wymaga <kbd>⌘</kbd>, <kbd>⌥</kbd> lub <kbd>⌃</kbd>, np. <kbd>⌃</kbd><kbd>⌥</kbd><kbd>Space</kbd>. Klawisz taki jak litera czy <kbd>Space</kbd>, sam albo tylko z <kbd>⇧</kbd>, przestałby wszędzie wpisywać swój znak, więc Zembil go odrzuca, np.: „Spacja nie zadziała sam; dodaj ⌘, ⌥ lub ⌃”.

Gdy Zembil czeka na nowy klawisz, stary nic nie robi. Aby przerwać bez zmian, naciśnij <kbd>Esc</kbd>, kliknij **Anuluj** albo ponownie kliknij duży klawisz.

Jeśli wybrałeś inny klawisz, przycisk **Użyj F1** nad dużym klawiszem przywraca ustawienie domyślne.

Jeśli macOS odrzuci klawisz, Zembil napisze o tym pod klawiszem, np. „Nie można zarejestrować ⌃⌥Spacja (błąd -50). Wypróbuj inny klawisz.”, i dalej czeka na inny.

Lista w części **W aplikacji** pokazuje pozostałe skróty Zembila. Tych nie można zmienić; wszystkie znajdziesz na stronie [Skróty klawiszowe](/docs/shortcuts/).

## Gdy inna aplikacja już używa tego klawisza

macOS pozwala dwóm aplikacjom zająć ten sam klawisz. Naciśnięcie może wtedy otworzyć obie aplikacje albo tylko tę drugą. Dlatego zanim Zembil zajmie swój klawisz, sprawdza, czy nie trzyma go już inna aplikacja.

Jeśli tak, Zembil i tak zajmuje klawisz, żeby działał tam, gdzie się da, i informuje cię o tym:

- **Na notchu**, przez 30 sekund: „F1 jest używany przez inną aplikację”, z przyciskami **Użyj F2** i **Zmień skrót…**. Kliknięcie karty otwiera ustawienia skrótu.
- **W Ustawieniach → Skróty**: to samo zdanie na pomarańczowo pod klawiszem, z tymi samymi dwoma przyciskami.
- **W panelu na pasku menu**: ostrzeżenie zamiast „F1 pokazuje i ukrywa”, z tymi samymi dwoma przyciskami. Klasyczne menu pokazuje „F1 jest używany przez inną aplikację; wybierz inny skrót…”.

Przyciski:

- **Użyj F2** od razu przełącza na <kbd>F2</kbd> i go zapamiętuje. Zembil proponuje go tylko wtedy, gdy nie wiadomo o żadnej innej aplikacji trzymającej <kbd>F2</kbd>.
- **Zmień skrót…** otwiera Ustawienia → Skróty i czeka na nowy klawisz.

Dopóki klawisz jest współdzielony, Zembil nie pokazuje go w swoich menu ani na notchu, bo może nie robić tego, co obiecuje. Gdy druga aplikacja zakończy działanie, Zembil ponownie prosi o klawisz. Jeśli jest już wolny, ostrzeżenia znikają, a klawisz wraca do menu.

Jeśli notch nie może pokazać ostrzeżenia (wyłączyłeś **Pokazuj stan, gdy panel jest ukryty** w Ustawieniach → **Wycięcie** albo twój ekran nie ma notcha, a kapsuła na pasku menu jest wyłączona), panel wyświetli je raz na górze terminalu, gdy następnym razem zjedzie.

> [!NOTE]
> Zembil widzi tylko aplikacje, które zajmują klawisz jako skrót w zwykły sposób. Nie widzi aplikacji, która obserwuje klawiaturę w inny sposób, i nie wie, czy górny rząd twojej klawiatury jest ustawiony na sterowanie jasnością (patrz wyżej). Jeśli klawisz otwiera też coś innego, a Zembil nic nie mówi, wybierz inny klawisz w Ustawieniach → Skróty.

## Gdy Zembil startuje z F2

Przy pierwszym uruchomieniu Zembil próbuje zająć <kbd>F1</kbd>. Jeśli <kbd>F1</kbd> ma już inna aplikacja, Zembil bierze <kbd>F2</kbd>, zapamiętuje go i mówi o tym raz na notchu: „Zembil używa F2” i „Inna aplikacja używa F1”, z przyciskiem **Zmień skrót…**. Jeśli <kbd>F2</kbd> też jest zajęty, Zembil zostaje przy współdzielonym <kbd>F1</kbd> i proponuje tylko **Zmień skrót…**.

Wczesne wersje próbne Zembila używały <kbd>F2</kbd>. Pierwsze uruchomienie wersji z <kbd>F1</kbd> jednorazowo zamienia samo <kbd>F2</kbd> na <kbd>F1</kbd>. Każdy inny wybrany przez ciebie klawisz zostaje bez zmian. Jeśli chcesz wrócić do <kbd>F2</kbd>, wybierz go w ustawieniach: ta zamiana już się nie powtórzy. Jeśli w tym momencie <kbd>F1</kbd> trzyma inna aplikacja, Zembil zostaje przy <kbd>F2</kbd> i mówi „Zembil zostaje przy F2”.
