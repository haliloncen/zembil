---
title: Konta Claude
description: Przechowuj kilka kont Claude, przełączaj się między nimi i sprawdzaj, ile zostało z każdego limitu.
section: agents
order: 3
---

Zembil może przechowywać logowania kilku kont Claude i przełączać między nimi Claude Code, ręcznie albo samodzielnie, zanim zostanie osiągnięty limit użycia. Pokazuje, ile wykorzystano z 5-godzinnego i tygodniowego limitu każdego konta: na pasku menu, w notchu i w oknie ustawień.

## Włączanie

Domyślnie ta funkcja jest wyłączona, a dopóki jest wyłączona, Zembil nie odczytuje na jej potrzeby żadnego logowania, żadnego pliku Claude ani niczego z sieci.

Otwórz Ustawienia (<kbd>⌘</kbd><kbd>,</kbd>) → **Konta Claude** i włącz **Przełączanie kont**. Niżej, pod kartami kont, przełącznik **Pokaż na pasku menu** (domyślnie włączony) daje kontom własny element na pasku menu.

Po włączeniu konta pojawiają się w trzech miejscach:

- **Element na pasku menu**: kliknij go, aby otworzyć panel kont.
- **Okno ustawień**: w Ustawieniach → **Konta Claude**, tuż pod **Przełączanie kont**, karta dla każdego konta, a pod nimi **Zachowaj obecne logowanie** i **Zaloguj inne konto**. **Pokaż na pasku menu** i karta **Automatyczne przełączanie** są pod kartami kont; przewiń w dół, aby je zobaczyć. **Pokaż konta…** w menu notcha otwiera tę sekcję.
- **Notch**: zatrzymaj wskaźnik nad wyspą, a aktywne konto będzie na dole jej listy. Kliknij ten wiersz, aby otworzyć menu ze wszystkimi kontami oraz pozycjami **Automatyczne przełączanie**, **Pokaż konta…** i **Reguły i kolejność…**.

![Sekcja Konta Claude w oknie ustawień: Przełączanie kont, karta dla każdego z trzech kont z planem, użyciem 5-godzinnym i tygodniowym oraz W auto-przełączaniu, a dalej Zachowaj obecne logowanie, Zaloguj inne konto, Zmień kolejność… i Pokaż na pasku menu](/img/docs/en/settings-accounts.webp "Ustawienia → Konta Claude")

## Dodawanie kont

- **Zachowaj obecne logowanie** zapisuje konto, na które Claude Code jest teraz zalogowany.
- **Zaloguj inne konto** otwiera nową kartę, w której logowanie Claude Code działa w osobnym, tymczasowym folderze, więc twoje obecne logowanie pozostaje nietknięte. Zembil nie pozwala, by przeglądarka otworzyła się sama: otwórz łącze wypisane w karcie w tej przeglądarce, w której jesteś zalogowany na wybrane konto. Gdy logowanie się zakończy, Zembil zapisze nowe konto i usunie kopię tymczasową.

Jeśli Claude Code jest zalogowany na konto, którego nie zapisałeś, panel o tym informuje i proponuje **Zachowaj**.

Przełączać można tylko logowania Claude. Jeśli Claude Code używa klucza API, Zembil cię o tym informuje i nic nie zmienia.

## Przełączanie

Kliknij **Przełącz** na karcie konta (w panelu najpierw otwórz kartę) albo wybierz konto w menu notcha. Od tej chwili Claude Code używa tego konta.

![Panel kont: aktywne konto na górze z jego użyciem, a pod nim cztery konta w kolejności priorytetu; pierwsze jest rozwinięte ze szczegółami](/img/docs/pl/accounts-list.webp "Panel kont")

Przełączenie, ręczne lub automatyczne, następuje od razu, także gdy Claude odpowiada. Claude Code przejmuje nowe konto w ciągu około 30 sekund i działa dalej; nie trzeba go restartować.

Co robi przełączenie, krok po kroku:

1. Zembil najpierw sprawdza, czy na wybrane konto nadal można się zalogować: odnawia jego logowanie w Anthropic. Jeśli Anthropic je odrzuci, nic się nie zmienia, a konto pokazuje **Zaloguj ponownie**.
2. Zakłada te same blokady, których Claude Code używa dla swojego logowania, więc oba programy nigdy nie zapisują w tym samym czasie.
3. Zapisuje obecne logowanie w kopii tego konta w twoim pęku kluczy. Logowanie, które nie należy do żadnego zapisanego konta, też zostaje zachowane, nigdy nie przepada.
4. Umieszcza logowanie wybranego konta tam, gdzie Claude Code je przechowuje, i zmienia tylko wpis konta w `~/.claude.json`. Każdy inny bajt tego pliku pozostaje bez zmian.
5. Odczytuje oba z powrotem. Jeśli coś się nie powiedzie, przywraca stare logowanie.

Zembil nigdy nie odnawia logowania aktywnego konta; Claude Code robi to sam, a dwa programy odnawiające to samo logowanie wzajemnie by się unieważniały.

Po przełączeniu notch przez kilka sekund pokazuje **Przełączono na …**. Kliknij, aby otworzyć Ustawienia → **Konta Claude**.

> [!NOTE]
> Jeśli działa claude-swap, Zembil w ogóle nie przełącza i mówi **Kontami zarządza claude-swap**. Zakończ claude-swap, aby Zembil mógł przełączać.

## Przełączanie samodzielne

Włącz **Automatyczne przełączanie** w panelu, na karcie **Automatyczne przełączanie** w Ustawieniach → **Konta Claude** albo w menu notcha (domyślnie jest wyłączone). Gdy aktywne konto osiągnie swój próg, Zembil przełącza na następne konto, które:

- ma włączone **Używaj w auto-przełączaniu** (na kartach w oknie ustawień **W auto-przełączaniu**; każde konto ma to na początku włączone),
- jest zalogowane, a jego logowanie nie wygasło,
- ma świeży odczyt i
- ma wyraźnie więcej zapasu niż aktywne konto.

Reguły są w oknie ustawień: Ustawienia → **Konta Claude**, na karcie **Automatyczne przełączanie**. **Reguły ›** w panelu kont otwiera je tam. **Reguły i kolejność…** w menu notcha i **Zmień kolejność…** pod kartami w oknie ustawień (gdy kont jest co najmniej dwa) otwierają panel kont, w którym ustawiasz też kolejność.

| Reguła | Domyślnie | Co robi |
|---|---|---|
| **Próg 5 godzin** | 90% | Opuszcza konto, gdy jego użycie w 5 godzinach osiągnie ten próg (od 50 do 99%). |
| **Próg tygodniowy** | 95% | Opuszcza konto, gdy jego użycie tygodniowe osiągnie ten próg (od 50 do 99%). |
| **Następne konto** | **Według priorytetu** | **Według priorytetu** wybiera najwyższe konto na liście, które ma zapas. **Największy zapas** wybiera konto z największym zapasem. |
| **Wracaj według priorytetu** | Wł. | Gdy wyższe konto się zresetuje i znów ma zapas, wraca do niego. |

W części **Więcej**:

| Reguła | Domyślnie | Co robi |
|---|---|---|
| **Minimalny zysk** | 10 punktów | Następne konto musi mieć co najmniej tyle punktów więcej zapasu (od 0 do 30). |
| **Przerwa między przełączeniami** | 5 min | Co najmniej tyle czasu między dwoma automatycznymi przełączeniami, chyba że konto jest na limicie (od braku przerwy do 30 minut). |
| **Odczyty ważne przez** | 20 min | Starszy odczyt liczy się jako nieznany, dopóki konto nie zostanie odczytane ponownie (od 5 do 60 minut). |

Panel mówi też, co stałoby się dalej, np. „Przełączy na Prywatne przy 95% tygodnia”. Karta **Automatyczne przełączanie** w ustawieniach mówi to samo.

Kilka rzeczy, które warto wiedzieć:

- **Priorytet to kolejność na liście.** Przeciągnij kartę konta w górę lub w dół w panelu, aby ją zmienić.
- **Próg dotyczy tylko limitów, które konto ma.** Niektóre konta nie mają limitu 5-godzinnego albo tygodniowego; zamiast paska pokazują **Brak limitu 5-godzinnego** albo **Brak limitu tygodniowego**.
- **Powrót następuje tylko po automatycznym przełączeniu i tylko przy Według priorytetu.** Gdy przełączysz ręcznie albo sam zalogujesz się w Claude Code na inne konto, Zembil zostawia cię tam.
- **Gdy wszystkie konta są na limicie**, Zembil zostaje tam, gdzie jest, i mówi o tym w notchu, podając, za ile pierwsze konto znów będzie miało zapas.

### Gdy konta nie można użyć

Przed przełączeniem Zembil sprawdza logowanie konta w Anthropic, więc automatyczne przełączanie nigdy nie przestawi Claude Code na logowanie, które już nie działa.

- **Logowanie konta wygasło:** Zembil od razu przechodzi do następnego pasującego konta i informuje cię: „Przełączono na Personal · Work wymaga ponownego logowania”.
- **Sprawdzenie nie udaje się z innego powodu**, np. przez brak połączenia albo przeciążony serwer: po dwóch sekundach Zembil próbuje jeszcze raz z tym samym kontem, a potem przechodzi do następnego. Do pominiętego konta wraca później: najpierw po 30 sekundach, potem po coraz dłuższej przerwie, najwyżej 10 minut.
- **Logowanie używanego konta wygasa lub przestaje działać:** Zembil opuszcza też to konto, nie czekając, aż dojdzie ono do progu. Gdy wszystkie inne konta przekroczyły swój próg, wybiera spośród tych, które nie są jeszcze na limicie, to z największym zapasem. Jeśli sam wylogujesz się poleceniem `/logout`, Zembil niczego nie zmienia.
- **Nie można użyć żadnego innego konta:** Zembil zostaje tam, gdzie jest, i mówi **Nie udało się użyć żadnego innego konta**.

## Jak długo działa logowanie

Logowanie Claude wygasa około 30 dni po zalogowaniu. Używanie Claude Code go nie przedłuża; robi to tylko ponowne zalogowanie ([Anthropic wyjaśnia to tutaj](https://code.claude.com/docs/en/authentication#check-when-a-stored-login-ends)).

Dlatego karta każdego konta, w oknie ustawień i w panelu kont, mówi, jak długo jego logowanie będzie jeszcze działać, na przykład **Logowanie: jeszcze 24 dni**. Zatrzymaj wskaźnik na tym wierszu, aby zobaczyć datę. Claude może zakończyć logowanie kilka dni wcześniej. Jeśli nie wiadomo, kiedy logowanie się kończy, karta mówi **Logowanie: koniec nieznany**; data pojawi się po następnym zalogowaniu.

- **W ostatnich 3 dniach** wiersz zmienia się w ostrzeżenie z przyciskiem **Odnów logowanie…**. (Na liście w panelu otwórz kartę konta, aby zobaczyć przycisk). Otwiera on nową kartę terminalu z logowaniem na to konto, tak samo jak **Zaloguj inne konto**. Notch też ci o tym powie, jeden raz: **Logowanie: jeszcze 3 dni**, z nazwą konta. Nie mówi nic o koncie, które nie jest w użyciu i ma wyłączone **Używaj w auto-przełączaniu**.
- **Możesz też zalogować się wcześniej.** Kliknij kartę konta w oknie ustawień prawym przyciskiem i wybierz **Odnów logowanie…**. Jeśli to konto jest w użyciu, Zembil od razu przekazuje nowe logowanie do Claude Code.
- **Gdy logowanie wygasło**, karta mówi **Logowanie wygasło** i pokazuje **Zaloguj ponownie**. Dopóki się nie zalogujesz, nie możesz przełączyć na to konto.

Gdy wygaśnie logowanie używanego konta, **Automatyczne przełączanie** przechodzi na konto, którego logowanie jeszcze działa. Jeśli żadne konto nie może go zastąpić, notch mówi **Logowanie wygasło; brak innego wolnego konta**. Jeśli **Automatyczne przełączanie** jest wyłączone, mówi **Logowanie wygasło; wymaga ponownego logowania**.

## Historia

Panel kont prowadzi historię tego, co działo się z twoimi kontami: po nocy, w której pracowali agenci, widzisz, co zrobiło automatyczne przełączanie. Kliknij zegar na końcu wiersza **Reguły ›** w panelu kont; **Wstecz** lub <kbd>Esc</kbd> wraca do kont. Gdy nie ma zapisanego konta, zegar jest na górze panelu.

**Historia** pokazuje, od najnowszych, pod nagłówkami **Dzisiaj**, **Wczoraj** i wcześniejszymi datami:

- każde przełączenie, **Ręcznie** albo **Automatycznie**, z powodem (na przykład „limit 5-godzinny: 95%”) i użyciem 5-godzinnym i tygodniowym kont w tamtej chwili,
- nieudane przełączenia i ich przyczynę,
- logowania zmienione poza Zembil, na przykład `/login` w terminalu (**Zmiana poza Zembil**),
- dodane lub usunięte konta, odrzucone logowania i chwile, w których każde konto było na limicie.

![Strona Historia w panelu kont: ręczne i automatyczne przełączenia pod Dzisiaj, Wczoraj i wcześniejszym dniem, każde z godziną, dwoma kontami, powodem i użyciem w tamtej chwili; na dole Przechowywana 30 dni, do 1000 wpisów i Wyczyść…](/img/docs/pl/accounts-history.webp "Historia")

Wpisy są przechowywane 30 dni, do 1000; najstarsze znikają pierwsze. Widać pierwsze 100, a **Pokaż starsze** dodaje kolejne 100. **Wyczyść…** na dole strony pyta na samej stronie, a potem usuwa całą historię.

## Element na pasku menu

Element kont pokazuje postać w pierścieniu; podświetlona część pierścienia to użycie aktywnego konta. W opcji **Pasek menu pokazuje** w panelu wybierasz, co pojawia się obok:

| Wybór | Co pokazuje element |
|---|---|
| **Auto** (domyślnie) | To, co ma konto: obie wartości jedna nad drugą albo ten jeden limit, który ma |
| **5 godz.** | Wartość 5-godzinną |
| **Tydzień** | Wartość tygodniową |
| **5 godz. + tydzień** | Obie wartości jedna nad drugą |
| **Paski** | Mały pasek dla każdego limitu |
| **Ikona** | Samą ikonę |

**Pokaż nazwę konta** umieszcza nazwę aktywnego konta przed wartościami; konto, którego nigdy nie przemianowałeś, pokazuje tam swoje inicjały. Element robi się bursztynowy, gdy aktywne konto osiągnie swój próg, i czerwony przy 100% albo gdy jego logowanie wygasło. W panelu użycie robi się bursztynowe 15 punktów przed progiem i koralowe na progu.

![Element kont na pasku menu w każdym z wariantów](/img/docs/pl/accounts-menubar.webp "Element na pasku menu")

Aby ukryć element, wyłącz **Pokaż na pasku menu** w Ustawieniach → **Konta Claude**. Wszystko nadal jest dostępne z notcha i okna ustawień. **Pasek menu pokazuje** i **Pokaż nazwę konta** też są w tej sekcji.

## Nazwy

Na początku konto nosi nazwę wziętą z adresu e-mail, z części przed @. Aby nadać mu nazwę, którą rozpoznasz, kliknij jego kartę w panelu lub w oknie ustawień prawym przyciskiem i wybierz **Zmień nazwę** (albo kliknij ołówek obok adresu e-mail w rozwiniętej karcie w panelu) lub kliknij dwukrotnie nazwę na karcie w oknie ustawień. Wpisz nazwę i naciśnij <kbd>↩</kbd>. Pusta nazwa przywraca domyślną.

Aby usunąć konto, kliknij jego kartę w Ustawieniach → **Konta Claude** prawym przyciskiem, wybierz **Usuń konto**, a potem **Usuń**. Jego kopia w pęku kluczy zostanie usunięta razem z nim.

## Jak często Zembil odczytuje limity

**Odstęp odczytów** w panelu ustawia, jak często odczytywane jest użycie aktywnego konta: 3 (domyślnie), 5, 10 albo 15 minut. Anthropic odpowiada tylko na około 30 zapytań o użycie na konto na godzinę, więc Zembil nigdy nie odczytuje częściej niż co 3 minuty. **Odśwież** odczytuje ponownie, ale nie wcześniej niż po tym samym odstępie. Konta, których nie używasz, są odczytywane rzadziej, chyba że automatyczne przełączanie potrzebuje ich świeżego odczytu.

Jeśli Anthropic odpowie „zbyt wiele zapytań”, Zembil sam poczeka dłużej, zanim zapyta ponownie. Konto, którego logowanie wygasło, pokazuje **Zaloguj ponownie** i nie jest odczytywane, dopóki tego nie zrobisz.

## Gdzie są dane

- **Logowania**: Zembil przechowuje swoje kopie w twoim pęku kluczy logowania, po jednym własnym elemencie na zapisane konto, i nigdy we własnym pliku.
- **Wszystko inne** (nazwy, adresy e-mail, plany, ostatnie odczyty, terminy wygaśnięcia logowań, kolejność i stan reguł) jest w `~/Library/Application Support/Zembil/accounts.json`, czytelnym tylko dla ciebie. Nie zawiera żadnego tokenu ani hasła.
- **Historia** jest w `~/Library/Application Support/Zembil/accounts-history.json`, czytelnym tylko dla ciebie: nazwy kont, godziny, procenty i powody. Nie zawiera żadnego tokenu ani hasła.
- **Eksportowane pliki ustawień** zawierają przełącznik włączenia i reguły, nigdy konta.
- **Sieć**: Zembil pyta Anthropic o użycie i plan każdego zapisanego konta i odnawia logowanie zapisanego konta, gdy je odczytuje albo na nie przełącza. Nic więcej.

Więcej w sekcji [Prywatność](/docs/privacy/).
