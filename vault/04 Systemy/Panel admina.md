---
tags: [system]
---
# Panel admina

Gotowy panel w miejscu „ludzkie ciało”: `ServerScriptService.AdminPanel`. Otwiera się klawiszem F2 albo przyciskiem na górnym pasku. W lobby go nie ma (sprawdzone 23.12.2026).

## Z czego się składa

| Element | Typ | Co robi |
| --- | --- | --- |
| `AdminService` | Script | uprawnienia, akcje, bany, role, wydarzenia (okno używa tylko `ban`, `unban`, `selfinvisible`, `selfgod` i `flyshift`) |
| `Config` | ModuleScript | ustawienia |
| `AdminPanelClient` | LocalScript | ikonka i okno panelu, od 23.12.2026 zakładki Main i Bans |
| `AnnouncementClient` | LocalScript | FPS i ping, napis z wiadomością od admina |
| `Tools` | Folder | pusty |

## Stan na 23.12.2026
Wszystkie stare strony i opcje są usunięte. Działa ikonka na górnym pasku, klawisz F2, krzyżyk i przesuwanie okna. Nową zakładkę dodaje `mainTabs.add(nazwa)` w `AdminPanelClient`.

Gdy okno jest otwarte, nie da się wybierać przedmiotów: pasek z przedmiotami i klawisze 1, 2, 3 są wyłączone. Przedmiot trzymany w ręce zostaje. Po zamknięciu okna wszystko wraca. Czeka na test.

Nadal działają rzeczy spoza okna: licznik FPS i ping, podpisy ról nad głowami i sprawdzanie banów przy wejściu.

## Przełączniki (zakładka Main, prawy dolny róg)
Każdy ma z boku ON albo OFF. Klika się w dowolne miejsce wiersza: nazwę, tło albo samo ON/OFF. Nie mają klawiszy do włączania (decyzja na razie). Czeka na test.

- **Fly:** WSAD leci tam, gdzie patrzy kamera, spacja w górę, Shift w dół, 60 studów na sekundę (`FLY_SPEED`). Na telefonie i padzie działa drążek, a w górę leci się, patrząc w górę. Na czas lotu serwer wyłącza Shift Lock (`flyshift` w `AdminService`), żeby Shift nie blokował kamery. LocalScript nie może tego zmienić, bo zgłasza błąd. Ściany zatrzymują.
- **Noclip:** gracz przechodzi przez ściany. Z Fly daje latanie przez ściany.
- **Invisibility:** inni gracze nie widzą nic: ani wirusa, ani jego światła, narzędzia w ręce, nazwy, ani podpisu roli. Robi to serwer (`selfinvisible` w `AdminService`). Tylko admin, na swoim ekranie, widzi siebie lekko (`GHOST_TRANSPARENCY` = 0,7) z białym obrysem, żeby wiedzieć, co robi. Obrys ma tylko korpus, a oprócz niego lekko widać narzędzie w ręce, bo obrys całego ulepszonego wirusa lagował ([[Postać wirusa]]). Wrogowie dalej atakują, a plucie i dźwięki nadal widać i słychać u innych. Czeka na test w 2 osoby.
- **God Mode:** na samym dole listy. Nic nie zabiera HP, włączenie leczy do pełna, a pasek HP znika z ekranu. Robi to serwer (`selfgod` w `AdminService`) niewidzialną tarczą `ForceField`, która blokuje `TakeDamage`, czyli wszystkie obrażenia w grze. Wrogowie dalej atakują i odpychają. Reset postaci i spadnięcie pod mapę nadal zabijają. Czeka na test.

Śmierć wyłącza wszystkie cztery. Fly nie włączy się, gdy gracza niesie wiatr w płucach.

## SKIP PHASE i SKIP ORGAN (zakładka Main, lewy dolny róg)
Pomijają to, gdzie admin akurat stoi. Widzi je Admin i Owner. Czeka na test.

- **SKIP PHASE:** kończy fazę dla wszystkich na serwerze. Nos: faza walki, płuca: pokój, brzuch: runda, wrzenie albo guma, oczy: etap, usta: najpierw hak, potem kamień. W krwiobiegu, przełyku i jelitach nie ma faz, panel to wtedy napisze.
- **SKIP ORGAN:** tylko ten admin dostaje nagrody za organ i idzie do następnego, reszta gra dalej. Płuco 1 i płuco 2 liczą się osobno. Jelita są na razie ostatnie. Po nosie gra zabiera stare potki i daje nowe, jak po zwykłym przejściu.
- Robi to `TeleportSerwer` (`ORGANY`, `FAZY`), panel prosi go przez `ServerStorage.PanelSkip`. Nowy level trzeba tam dopisać ([[Teleport do leveli]]).

## Zakładka Bans
W oknie jest dziewięć zakładek: **Main** (przełączniki), **Bans**, **Give Admin**, **Give**, **Messages**, **Voting**, **Players**, **Games** i **Teleport**. Czeka na test w opublikowanej grze.

- Po kliknięciu **Bans** pod spodem pokazują się dwie zakładki: **Ban** i **Unban**. W zakładce Main ich nie widać. Każda ma swoje pole na nick i swój przycisk.
- Wpisuje się nick gracza (nazwę konta, nie wyświetlaną) i klika **BAN** albo **UNBAN**. Gracz nie musi być online.
- Pod nickiem jest **Time** z trzema tikami, zaznaczony może być jeden: **Days** (ile dni), **Months** (ile miesięcy, miesiąc to 30 dni) i **Till unban** (do ręcznego odbanowania, zaznaczone na starcie). Dzień to równe 24 godziny: ban o 12:00 na 1 dzień kończy się następnego dnia o 12:00. Najwięcej 3650 dni albo 120 miesięcy.
- **Co się dzieje:** ban wyrzuca gracza z gry na każdym serwerze. Gdy wejdzie znowu, nie jest wyrzucany, tylko widzi czarny ekran **YOU ARE BANNED**. Nie ma wtedy postaci, czatu ani panelu admina.
- Od 23.12.2026 to nasza własna lista (`AdminPanelBans_v1`, klucz `Index`), a nie system Robloxa (`Players:BanAsync`), bo tamten w ogóle nie wpuszcza do gry i nie dałoby się pokazać ekranu. Listę sprawdza `checkBan` w `AdminService` przy każdym wejściu, ekran rysuje `AnnouncementClient` (atrybut gracza `AdminBanned`), a inne serwery dowiadują się o banie przez `MessagingService`.
- **Lobby** to osobne miejsce i ma własne skrypty: `BanSerwer` i `BanKlient` (`skrypty/lobby`). Czytają tę samą listę i pokazują ten sam ekran. **Czekają na wgranie do lobby w Studio**, do tego czasu zbanowany może chodzić po lobby.
- Admin może zbanować innego admina. Nie da się zbanować siebie, twórcy gry ani Ownera. Zakładkę widzi poziom 2 (Admin) i wyższy. Zbanowany admin nie może sam się odbanować.
- **Ban zrobiony w teście w Studio liczy się w prawdziwej grze**, bo lista jest wspólna. Ze Studio nie wyrzuca jednak z innych serwerów, ekran pojawi się przy następnym wejściu.
- Po UNBAN gracz, który stoi na ekranie bana, musi wejść jeszcze raz. UNBAN zdejmuje też stare bany w systemie Robloxa.

## Zakładka Give Admin
W lewym górnym rogu wpisuje się nick gracza (nazwę konta, nie wyświetlaną), a pod spodem jest przycisk **GIVE ADMIN**. Gracz nie musi być online. Czeka na test.

- Gracz dostaje rolę Admin (poziom 2): panel z zakładkami Main, Bans i Players oraz podpis „⚔️ Admin” nad głową. Jeśli jest na tym samym serwerze, panel pojawia się od razu, a na innym po ponownym wejściu.
- Zapisuje się na stałe (`AdminPanelRoles_v1`), akcja `giveadmin` w `AdminService`.
- Zakładkę widzi tylko poziom 3 (Owner). Ownerzy są wpisani w `Config.Admins`: CapibaraAnarchia (Leonard, twórca gry) i Aderto267. Dzięki temu nowi admini nie rozdają admina dalej (wybrał Claude, do potwierdzenia).
- W panelu nie ma jeszcze zabierania admina.

## Zakładka Give
W lewym górnym rogu wpisuje się nick gracza z tego samego serwera (puste pole = Ty), a pod spodem jest przewijana lista: jeden pasek na rodzaj przedmiotu (miecz, wykałaczka, hak dentystyczny, potki Speed, Jump i Health). Gdy przedmiot ma poziomy, po kliknięciu obok pokazują się numery do wyboru: hak 1–2 (2 = złoty), potki 1–5. Otwarty jest tylko jeden pasek naraz, a numery powstają dopiero po kliknięciu. Kliknięcie działa dokładnie tak jak podniesienie z ziemi: gracz dostaje kopię, a przedmiot na mapie zostaje. Narzędzie trafia od razu do ręki, a potka do ekwipunku. Widzi ją Admin i Owner. Czeka na test.

- **Ząbki (Teeth)** są pierwsze na liście. Po kliknięciu obok pojawia się pole na liczbę i przycisk **GIVE**. Naraz da się dodać do 12 cyfr, a klikać można dowolnie wiele razy. Ząbki zapisują się tak samo jak zebrane ([[Zęby i sklep]]), więc zostają graczowi na stałe. Akcja `giveteeth` w `AdminService`.
- Hak innego poziomu zastępuje ten, który gracz ma. Postęp gracza (`PoziomSkrobaka`) się nie zmienia, więc po śmierci złoty hak z panelu przepada. Kto odblokował poziom 2 w brzuchu, zawsze dostaje złoty.
- Narzędzie można mieć jedno każdego rodzaju, a potek dowolnie dużo ([[Narzędzia]], [[Potki]]).
- Potki panel bierze z `Workspace."Boksy z potkami"` i `Workspace.Potki`, tak jak `PotkiSerwer`. Nowy poziom sam pojawi się na liście, a dłuższych wersji (20–60 s) na niej nie ma. Nowe narzędzie i liczbę jego poziomów trzeba dopisać w `AdminService` i w skrypcie, który je daje.
- Przedmiot robi zawsze skrypt gry, nie panel: `KamienSerwer` (hak), `WykalaczkaSerwer`, `SwordService` i `PotkiSerwer` odpowiadają na funkcje w `ServerStorage.PanelDaj` (tworzy je `AdminService`). Panel ma w Robloxie włączony tryb `Sandboxed`, więc wszystko, co sam sklonuje, też jest ograniczone. Przez to hak z panelu nie skrobał (naprawione 23.12.2026).

## Zakładka Messages
Wiadomość od admina na ekranie graczy. Pod spodem są dwie zakładki: **Some Players** (wybrani gracze, do 10 nicków po przecinku) i **Everyone** (wszyscy na wszystkich serwerach). Widzi ją Admin i Owner. Czeka na test.

- **Wybór drużyn zamiast nicków:** przycisk **CHOOSE TEAMS** w Some Players otwiera zakładkę Games z tikami. Zaznacza się dowolne gry (do 50) i klika **DONE**. Wiadomość dostają wtedy wszyscy gracze z tych gier, a nicki się nie liczą. **CLEAR** wraca do nicków. Gra, która się skończyła, sama znika z zaznaczonych przy następnym wybieraniu. Akcja `msggames` w `AdminService`.
- Napis to duże, zwykłe litery na samej górze ekranu, bez ramki i tła. U góry nick tego, kto wysłał, z dwukropkiem (żółty), pod nim tekst (biały), oba z czarnym brzegiem. Litery mają zawsze jedną wielkość, a najdłuższa wiadomość mieści się w górnej połowie ekranu. Widać go 6–15 sekund, zależnie od długości, a kilka wiadomości pokazuje się po kolei.
- Do 200 znaków. Tekst sprawdza filtr Robloxa: gdy coś zablokuje, wiadomość nie idzie i trzeba ją zmienić.
- Jeden admin może wysłać jedną wiadomość na minutę. To zasada Robloxa dla tekstów pisanych przez graczy (`COOLDOWN` w `AdminService`).
- Na inne serwery wiadomość idzie przez `MessagingService`. **W Studio to nie działa**, tam widać ją tylko na serwerze testowym.
- **Nie dociera do lobby**, bo panel jest tylko w miejscu „ludzkie ciało”.
- Akcje `msgsome` i `msgall` w `AdminService`, napis rysuje `AnnouncementClient`. Nazwy zakładek i wygląd wybrał Claude, do oceny.

## Zakładka Voting (głosowanie)
Osobna zakładka obok Messages. Pod spodem ma tak samo **Some Players** (nicki albo drużyny z CHOOSE TEAMS) i **Everyone**. Czeka na test.

- Admin wpisuje pytanie (do 100 znaków), od 2 do 4 odpowiedzi (do 30 znaków) i wybiera czas: 15, 30 albo 60 sekund.
- Graczom z prawej strony wyjeżdża karta z nickiem admina, pytaniem i odpowiedziami do kliknięcia. Głos można zmienić do końca czasu. Potem karta pokazuje wynik przez 8 sekund i znika.
- Admin widzi głosy na żywo pod przyciskiem. Po przejściu na inny serwer panel już ich nie pokaże.
- Każdy serwer liczy swoich graczy i zapisuje wynik w `MemoryStoreService` (`AdminPanelVote_…`). Akcje `votestart` i `votestatus` w `AdminService`, kartę rysuje `AnnouncementClient`.
- Minuta przerwy między wysłaniami jest wspólna dla wiadomości i głosowań. Wygląd, czasy i liczbę odpowiedzi wybrał Claude, do oceny.

## Zakładka Players
Lista wszystkich graczy na tym samym serwerze, a obok każdego liczba jego ząbków. Na środku paska jest ranga: 👑 Owner (ta sama korona co w ikonce panelu), ⚔️ Admin albo 🛡️ Moderator, a u zwykłego gracza puste miejsce (atrybut `AdminLevel`, ustawia go `AdminService`). Zmienia się na żywo, także gdy ktoś wejdzie albo wyjdzie. Liczba pochodzi z `leaderstats.Teeth`, czyli z tej samej wartości, którą gra zapisuje ([[Zęby i sklep]]). Tylko pokazuje, niczego nie zmienia. Zakładkę widzi każdy admin. Czeka na test.

## Zakładka Games
Przewijana lista wszystkich gier, które teraz trwają. Każda grupa z windy trafia na osobny prywatny serwer ([[Lobby i windy]]), więc jedna grupa to jeden wiersz. Przy grze widać liczbę graczy, ich nicki i ile minut już trwa, a u góry sumę gier i graczy. Własna gra ma jasną ramkę i „you are here”. Widzi ją każdy admin. Czeka na test.

- Najstarsza gra jest pierwsza. Lista odświeża się sama co 10 sekund, gdy jest otwarta, albo przyciskiem **REFRESH**.
- Każdy serwer sam zgłasza się do wspólnej listy w `MemoryStoreService` (`AdminPanelGames_v1`): 3 sekundy po wejściu lub wyjściu gracza i co 30 sekund. Serwer, który padł, znika po 90 sekundach.
- **W Studio widać tylko grę testową**, bo Roblox oddziela dane Studia od prawdziwej gry.
- Nie ma tu graczy, którzy stoją w lobby, bo panel jest tylko w miejscu „ludzkie ciało”.
- **Wejście do gry:** kliknięcie w grę pokazuje na środku panelu pytanie „Teleport to Game …?” z YES i NO. YES przenosi admina do tej gry i zabiera go z obecnej. Gdy gra jest pełna albo już się skończyła, panel to napisze.
- **Po wejściu Invisibility i God Mode włączają się same.** Niewidzialność działa od pierwszej chwili, więc gracze nie widzą admina na mapie. Można je wyłączyć w Main, a po śmierci wyłączają się jak zawsze. Dotyczy tylko przejścia z Games, nie wejścia z lobby ani zakładki Teleport.
- Do prywatnego serwera wchodzi się przez jego `PrivateServerId` (`ReservedServerId` w `TeleportOptions`). Zna go tylko serwer, gracze go nie dostają. W Studio nie da się tego sprawdzić, bo nie widać tam innych gier.
- Akcje `games` i `joingame` w `AdminService`. Nicki, czas i wygląd dodał Claude, do oceny.

## Zakładka Teleport
Przenosi Ciebie na początek levelu: Mouth (zwykły spawn), Bloodstream (za kamieniem nazębnym), Nose, Lung 1, Lung 2, Esophagus, Stomach, Eyes, Intestines. Widzi ją każdy admin. Czeka na test.

- Miejsca są w tabeli `LEVELE` w `TeleportSerwer` ([[Teleport do leveli]]). Panel admina prosi go przez `ServerStorage.PanelTeleport`.
- Nowy level: dopisać w `TeleportSerwer` i w `LEVELS` w `AdminPanelClient`.
- Teleport niczego nie zalicza i nie daje nagród.

## Kopia sprzed zmian
Pełna wersja z 23.12.2026 jest w commicie `4f533c1` („Panel admina: kopia przed zmianami”), folder `skrypty/admin-panel/`. Wszystkie 4 skrypty zgadzały się wtedy z oryginałem ze Studia co do bajta. W samym folderze leży teraz obecna wersja.

**Jak cofnąć zmiany:** wziąć pliki z commita `4f533c1` i wkleić ich treść do skryptów o tych samych nazwach w `ServerScriptService.AdminPanel`.

Kopia nie obejmuje danych zapisanych na serwerach Robloxa: banów, nadanych ról i wyglądu panelu (`AdminPanelBans_v1`, `AdminPanelRoles_v1`, `AdminPanelPrefs_v1`).
