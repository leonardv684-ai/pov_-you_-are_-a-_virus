---
tags: [system]
---
# Panel admina

Panel jest w obu miejscach, w lobby i w „ludzkim ciele”: `ServerScriptService.AdminPanel`. Otwiera się klawiszem F2 albo przyciskiem na górnym pasku.

## Panel w lobby (23.12.2026)
Czeka na test.

- **Działa:** Main (Fly, Noclip, Invisibility, God Mode, Heal), Bans, Admin, Give (tylko ząbki), Messages, Voting, Players i Games. Z Games można wejść z lobby do trwającej gry.
- **Nie ma:** SKIP PHASE, SKIP ORGAN i zakładki Teleport oraz narzędzi i potek w Give, bo levele i przedmioty są tylko w ciele.
- **Bany są wspólne:** ban z lobby działa w ciele i na odwrót. Role też są wspólne.
- Lobby samo nie pojawia się na liście Games. Tylko ją czyta.
- Przy Invisibility admin widzi w lobby całego siebie lekko, bo gracz jest tam zwykłą postacią, a nie wirusem.
- Gracze w lobby widzą też licznik FPS i ping, bo rysuje je ten sam skrypt co wiadomości.
- Kod jest jeden dla obu miejsc (`skrypty/admin-panel`). Lobby rozpoznaje po `Config.LobbyPlaceId`. **Zmieniasz w jednym miejscu, zmień też w drugim.**
- Od 24.12.2026 oba miejsca mają w Studio identyczny kod panelu.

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

**Nick nad głową (29.12.2026):** każdy gracz ma nad głową biały nick (nazwa wyświetlana z Robloxa), a osoby z rolą mają nad nim napis roli. Oba są tej samej wielkości i robi je `applyTag` w `AdminService`. Domyślny nick Robloxa w lobby jest wyłączony, żeby nie było dwóch. Czeka na test.

## Przełączniki (zakładka Main, prawy dolny róg)
Każdy ma z boku ON albo OFF. Klika się w dowolne miejsce wiersza: nazwę, tło albo samo ON/OFF. Nie mają klawiszy do włączania (decyzja na razie). Czeka na test.

- **Fly:** WSAD leci tam, gdzie patrzy kamera, spacja w górę, Shift w dół, 60 studów na sekundę (`FLY_SPEED`). Na telefonie i padzie działa drążek, a w górę leci się, patrząc w górę. Na czas lotu serwer wyłącza Shift Lock (`flyshift` w `AdminService`), żeby Shift nie blokował kamery. LocalScript nie może tego zmienić, bo zgłasza błąd. Ściany zatrzymują.
- **Noclip:** gracz przechodzi przez ściany. Z Fly daje latanie przez ściany.
- **Invisibility:** inni gracze nie widzą nic: ani wirusa, ani jego światła, narzędzia w ręce, nazwy, ani podpisu roli. Robi to serwer (`selfinvisible` w `AdminService`). Tylko admin, na swoim ekranie, widzi siebie lekko (`GHOST_TRANSPARENCY` = 0,7) z białym obrysem, żeby wiedzieć, co robi. Obrys ma tylko korpus, a oprócz niego lekko widać narzędzie w ręce, bo obrys całego ulepszonego wirusa lagował ([[Postać wirusa]]). Czeka na test w 2 osoby.
- **Nick i napis roli przy Invisibility** (29.12.2026): znikają wszystkim, także adminom i moderatorom. Widzą je dalej tylko Ownerzy (poziom 3), i to samą tabliczkę, bez wirusa. Serwer wyłącza tabliczkę wszystkim, a panel Ownera włącza ją z powrotem tylko na jego ekranie. Niewidzialny widzi swoją zawsze. Czeka na test w 2 osoby.
- **Atak przy Invisibility** (24.12.2026): plucie i miecz ranią potwory jak zawsze, ale inni widzą tylko, że potworowi spada życie. `NosWalkaSerwer` nie wysyła im strzału, a dźwięk miecza gra tylko u admina (`SwordClient`). Admin widzi swój strumień lekko, z białym obrysem, jak siebie. Niewidzialny nie rani mieczem innych graczy. Wylanie kwasu z buzi do jeziora i na gumę w brzuchu inni nadal widzą.
- **Potwory nie widzą niewidzialnego** (24.12.2026): wychodzą i zostają na mapie jak zawsze, także po włączeniu Invisibility, ale go nie gonią, a ich ataki i kałuże go nie ranią. Nie patrzą też na niego. Gdy obok jest tylko niewidzialny, najpierw od niego odlatują, a potem krążą po okolicy i patrzą tam, gdzie lecą (`Ruch.krazy` w `BakterieRuch`, atrybut modelu `Krazy` czyta `NosWalkaKlient`). Gdy znowu kogoś widzą, wracają do ataku. Makrofag w płucach wraca na swoją trasę. Skrypty leveli sprawdzają atrybut postaci `AdminInvisible`, nowy potwór też musi. To, co robi człowiek (jedzenie, krople, kaszel, kwas), rani dalej, przed tym chroni God Mode.
- **God Mode:** Nic nie zabiera HP, włączenie leczy do pełna, a pasek HP znika z ekranu. Robi to serwer (`selfgod` w `AdminService`) niewidzialną tarczą `ForceField`, która blokuje `TakeDamage`, czyli wszystkie obrażenia w grze. Wrogowie dalej atakują i odpychają. Reset postaci i spadnięcie pod mapę nadal zabijają. Czeka na test.
- **No Death Screen** (1.01.2027, nazwę wymyślił Claude na prośbę użytkownika): przełącznik pod God Mode. Gdy jest ON, admin po śmierci odradza się po 3 sekundach i nie widzi YOU DIED. Dotyczy tylko jego, inni dalej mają ekran śmierci. Włączony już na ekranie śmierci od razu go zamyka i odradza. Zostaje włączony po śmierci, wyłącza się po wyjściu z gry. W lobby go nie ma, bo tam każdy się odradza. Akcja `selfnodeath` w `AdminService` ustawia graczowi atrybut `AdminNoDeathScreen`, a resztę robi `SmiercSerwer`: [[Ekran śmierci]].
- **Heal** (29.12.2026): przycisk pod No Death Screen, bez ON i OFF. Jedno kliknięcie od razu daje pełne HP temu, kto kliknął. Martwego nie ożywia. Akcja `selfheal` w `AdminService`, w lobby też działa. Czeka na test.

Śmierć wyłącza wszystkie oprócz No Death Screen. Fly nie włączy się, gdy gracza niesie wiatr w płucach.

## SKIP PHASE i SKIP ORGAN (zakładka Main, lewy dolny róg)
Pomijają to, gdzie admin akurat stoi. Widzi je Admin i Owner. Czeka na test.

- **SKIP PHASE:** kończy fazę dla wszystkich na serwerze. Nos: faza walki, płuca: pokój, brzuch: runda, wrzenie albo guma, oczy: etap, jelita: odjazd, jazda albo zadanie na przystanku (3 kliknięcia na przystanek), usta: najpierw hak, potem kamień. W krwiobiegu i przełyku nie ma faz, panel to wtedy napisze.
- **SKIP ORGAN:** tylko ten admin dostaje nagrody za organ i idzie do następnego, reszta gra dalej. Płuco 1 i płuco 2 liczą się osobno. Jelita są na razie ostatnie. Po nosie gra zabiera stare potki i daje nowe, jak po zwykłym przejściu.
- Robi to `TeleportSerwer` (`ORGANY`, `FAZY`), panel prosi go przez `ServerStorage.PanelSkip`. Nowy level trzeba tam dopisać ([[Teleport do leveli]]).

## Zakładka Bans
W oknie jest dziewięć zakładek: **Main** (przełączniki), **Bans**, **Admin**, **Give**, **Messages**, **Voting**, **Servers** (w środku Players, Games i Create Game), **Teleport** i **Events** (eventy z ząbkami). Czeka na test w opublikowanej grze.

- Po kliknięciu **Bans** pod spodem pokazują się dwie zakładki: **Ban** i **Unban**. W zakładce Main ich nie widać. Każda ma swoje pole na nick i swój przycisk.
- Wpisuje się nick gracza (nazwę konta, nie wyświetlaną) i klika **BAN** albo **UNBAN**. Gracz nie musi być online.
- Pod nickiem jest **Time** z trzema tikami, zaznaczony może być jeden: **Days** (ile dni), **Months** (ile miesięcy, miesiąc to 30 dni) i **Till unban** (do ręcznego odbanowania, zaznaczone na starcie). Dzień to równe 24 godziny: ban o 12:00 na 1 dzień kończy się następnego dnia o 12:00. Najwięcej 3650 dni albo 120 miesięcy.
- **Co się dzieje:** ban od razu wyrzuca gracza ze wszystkich serwerów, a potem nie wpuszcza go nigdzie, nawet do lobby. Przy próbie wejścia widzi okienko Robloxa z tekstem **YOU ARE BANNED** (`BAN_TEXT` w `AdminService`). Wyglądu okienka nie da się zmienić.
- To oficjalny system Robloxa (`Players:BanAsync`), działa na całą grę. Dotyczy tylko tego jednego konta, a końca bana pilnuje Roblox.
- Nie da się zbanować siebie ani innego admina (poziom 2 i wyższy, też offline), Ownera ani twórcy gry. Moderatora i role ozdobne (VIP, Helper) można. Zakładkę widzi poziom 2 (Admin) i wyższy.
- **Ban zrobiony w teście w Studio nie działa w prawdziwej grze.** Panel sam o tym przypomina.
- Własna lista banów i czarny ekran w grze były tu przez chwilę 23.12.2026 i zostały usunięte, bo zbanowany mógł wejść do lobby.

## Zakładka Admin
Od 29.12.2026 ma pod spodem dwie zakładki: **Give** (nadawanie admina, opis niżej) i **Take** (zabieranie wszystkiego). Wcześniej nazywała się Give Admin. Przycisk w środku dalej ma napis GIVE ADMIN.
W lewym górnym rogu wpisuje się nick gracza (nazwę konta, nie wyświetlaną) albo kilka po przecinku, do 10. Obok jest **CHOOSE PLAYERS** (31.12.2026), to samo okno z wyszukiwarką co w Give i Messages. Pod spodem jest przycisk **GIVE ADMIN**, który daje admina albo tę samą rolę wszystkim wpisanym. Panel wysyła nicki po kolei, a serwer sprawdza każdy osobno (`sendToAll` w `AdminPanelClient`). Take ma dalej jeden nick. Gracz nie musi być online. Czeka na test.

- Gracz dostaje rolę Admin (poziom 2): panel z zakładkami Main, Bans i Players oraz podpis „⚔️ Admin” nad głową. Jeśli jest na tym samym serwerze, panel pojawia się od razu, a na innym po ponownym wejściu.
- Zapisuje się na stałe (`AdminPanelRoles_v1`), akcja `giveadmin` w `AdminService`.
- Zakładkę widzi tylko poziom 3 (Owner). Ownerzy są wpisani w `Config.Admins`: CapibaraAnarchia (Leonard, twórca gry), Aderto267 i KeewinekTheDev (Kevinek, od 29.12.2026). Żadna z tych trzech osób nie może zbanować pozostałych, zabrać im admina ani zmienić im roli, także gdy Roblox nie wczyta zapisanych ról. Dzięki temu nowi admini nie rozdają admina dalej (wybrał Claude, do potwierdzenia).
- **Role** (24.12.2026): po zaznaczeniu tiku **Role** wpisuje się własną nazwę (do 20 znaków, sprawdza ją filtr Robloxa). Nad głową i w zakładce Players widać wtedy sam ten tekst, biały, bez ikonki. Po prawej są tiki **What can they use?**: Main, Skip (SKIP PHASE i SKIP ORGAN), Bans, Give, Messages, Voting, Players, Games, Teleport. Osoba widzi w panelu tylko zaznaczone zakładki, a serwer pilnuje tego samego.
- Napis widać też w ciele, nad wirusem. Wirus nie ma części `Head`, więc napis trzyma się `HumanoidRootPart` (`applyTag` w `AdminService`). Przy Invisibility widzą go tylko Ownerzy i sam niewidzialny.
- Bez żadnego tiku jest sam napis nad głową, bez panelu. Taką osobę można zbanować, a osoby z choć jednym tikiem nie.
- Ponowne nadanie zmienia rolę: można poprawić nazwę i tiki albo bez tiku **Role** zrobić z osoby zwykłego Admina. Ownerów i siebie zmienić się nie da.
- Bez zakładki Games nie ma przycisku CHOOSE TEAMS w Messages i Voting, a bez Main wejście przez Games nie włącza Invisibility i God Mode.
- Własna rola to wpis `person:<UserId>` w `AdminPanelRoles_v1` z listą `tabs`. Nowa zakładka: dopisz ją do `TABS` w `AdminService` i `AdminPanelClient`.
- **Take** (29.12.2026): wpisuje się nick i klika **TAKE EVERYTHING**. Gracz traci wszystko, co dostał w Give: panel, rolę, zaznaczone zakładki i napis nad głową, także offline. Gasną mu też włączone Fly, Noclip, Invisibility i God Mode. Inne serwery dowiadują się od razu (temat `AdminPanelTake`). Ownerom i sobie zabrać się nie da. Ząbków, narzędzi i potek z zakładki Give nie zabiera. Akcja `takeadmin` w `AdminService`. Czeka na test.

## Zakładka Give
Są dwie zakładki, **Some Players** i **Everyone** (opis niżej). W obu pod spodem jest ta sama przewijana lista: jeden pasek na rodzaj przedmiotu (miecz, wykałaczka, hak dentystyczny, bandaż, potki Speed, Jump i Health). Gdy przedmiot ma poziomy, po kliknięciu obok pokazują się numery do wyboru: hak 1–3 (2 = złoty, 3 = błękitny), potki 1–5. Otwarty jest tylko jeden pasek naraz, a numery powstają dopiero po kliknięciu. Kliknięcie działa dokładnie tak jak podniesienie z ziemi: gracz dostaje kopię, a przedmiot na mapie zostaje. Narzędzie trafia od razu do ręki, a potka do ekwipunku. Widzi ją Admin i Owner. Czeka na test.

- **Some Players** (31.12.2026): nicki po przecinku (do 10, puste pole = Ty) albo **CHOOSE TEAMS**, czyli zaznaczanie całych gier, tak samo jak w Messages i Voting. Nick trzeba wpisać cały.
- **CHOOSE PLAYERS** (31.12.2026), obok CHOOSE TEAMS, w Give i w Messages, a także w Admin → Give: okno z listą graczy do zaznaczania, najpierw z tego serwera, potem z innych gier (z numerem gry jak w Games). Do 10 naraz. Nad listą jest wyszukiwarka: zostają gracze, których nick albo nazwa zaczyna się od wpisanych liter, a zaznaczeni wcześniej dalej się liczą. **DONE** wpisuje ich nicki w pole i kasuje wybór drużyn, **CANCEL** nic nie zmienia. Graczy z innych gier widzi tylko ten, kto ma zakładkę Games. Sprawdzone w Play, inne gry na udawanej liście (`choosePlayers` w `AdminPanelClient`).
- **Everyone** (31.12.2026): rzecz dostają od razu, bez pytania, wszyscy na wszystkich serwerach, razem z adminem.
- Na inne serwery idzie to tym samym tematem co wiadomości (`give` w `AdminPanelMessage`). Rzecz dostaje tylko ten, kto teraz gra i żyje, a panel nie wie, kto na innym serwerze ją dostał. Gracze w lobby dostają tylko ząbki, bo narzędzi i potek tam nie ma. Sprawdzone w Play na jednym graczu, inne serwery czekają na test w opublikowanej grze.
- **Ząbki (Teeth)** są pierwsze na liście. Po kliknięciu obok pojawia się pole na liczbę i przycisk **GIVE**. Naraz da się dodać do 12 cyfr, a klikać można dowolnie wiele razy. Ząbki zapisują się tak samo jak zebrane ([[Zęby i sklep]]), więc zostają graczowi na stałe. Akcja `giveteeth` w `AdminService`.
- Hak innego poziomu zastępuje ten, który gracz ma. Postęp gracza (`PoziomSkrobaka`) się nie zmienia, a po śmierci hak z panelu wypada na ziemię (od 1.01.2027, [[Upuszczanie przedmiotów]]). Kto odblokował poziom 2 w brzuchu, zawsze dostaje złoty.
- Narzędzie można mieć jedno każdego rodzaju, a potek dowolnie dużo ([[Narzędzia]], [[Potki]]).
- Potki panel bierze z `Workspace."Boksy z potkami"` i `Workspace.Potki`, tak jak `PotkiSerwer`. Nowy poziom sam pojawi się na liście, a dłuższych wersji (20–60 s) na niej nie ma. Nowe narzędzie i liczbę jego poziomów trzeba dopisać w `AdminService` i w skrypcie, który je daje. Do 29.12.2026 potki z panelu nie trafiały do ekwipunku, bo panel nie przekazywał, o którą chodzi. Naprawione, wszystkie 15 sprawdzone w Play.
- Przedmiot robi zawsze skrypt gry, nie panel: `KamienSerwer` (hak), `WykalaczkaSerwer`, `SwordService` i `PotkiSerwer` odpowiadają na funkcje w `ServerStorage.PanelDaj` (tworzy je `AdminService`). Panel ma w Robloxie włączony tryb `Sandboxed`, więc wszystko, co sam sklonuje, też jest ograniczone. Przez to hak z panelu nie skrobał (naprawione 23.12.2026).

## Zakładka Messages
Wiadomość od admina na ekranie graczy. Pod spodem są dwie zakładki: **Some Players** (wybrani gracze, do 10 nicków po przecinku) i **Everyone** (wszyscy na wszystkich serwerach). Widzi ją Admin i Owner. Czeka na test.

- **Wybór drużyn zamiast nicków:** przycisk **CHOOSE TEAMS** w Some Players otwiera zakładkę Games z tikami. Zaznacza się dowolne gry (do 50) i klika **DONE**. Wiadomość dostają wtedy wszyscy gracze z tych gier, a nicki się nie liczą. **CLEAR** wraca do nicków. Gra, która się skończyła, sama znika z zaznaczonych przy następnym wybieraniu. Akcja `msggames` w `AdminService`.
- Napis to duże, zwykłe litery na samej górze ekranu, bez ramki i tła. U góry nick tego, kto wysłał, z dwukropkiem (żółty), pod nim tekst (biały), oba z czarnym brzegiem. Litery mają zawsze jedną wielkość, a najdłuższa wiadomość mieści się w górnej połowie ekranu. Widać go 6–15 sekund, zależnie od długości, a kilka wiadomości pokazuje się po kolei.
- Do 200 znaków. Tekst sprawdza filtr Robloxa: gdy coś zablokuje, wiadomość nie idzie i trzeba ją zmienić.
- Między wiadomościami i głosowaniami nie trzeba czekać (od 29.12.2026, wcześniej minuta). Napisy pokazują się u graczy po kolei, jeden po drugim. **Ryzyko:** Roblox zaleca 60 sekund przerwy między tekstami pisanymi przez gracza. Gdy uzna, że w grze trwają tak rozmowy, może na co najmniej dobę ograniczyć teksty w całej grze ([Temporary limits](https://create.roblox.com/docs/ui/temporary-limits)). Wtedy trzeba przywrócić przerwę i opublikować grę.
- Na inne serwery wiadomość idzie przez `MessagingService`. **W Studio to nie działa**, tam widać ją tylko na serwerze testowym.
- Dociera też do graczy w lobby, gdy lobby z panelem jest opublikowane.
- Akcje `msgsome` i `msgall` w `AdminService`, napis rysuje `AnnouncementClient`. Nazwy zakładek i wygląd wybrał Claude, do oceny.

## Zakładka Voting (głosowanie)
Osobna zakładka obok Messages. Pod spodem ma tak samo **Some Players** (nicki albo drużyny z CHOOSE TEAMS) i **Everyone**. Czeka na test.

- Admin wpisuje pytanie (do 100 znaków), od 2 do 4 odpowiedzi (do 30 znaków) i wybiera czas: 15, 30 albo 60 sekund.
- Graczom z prawej strony wyjeżdża karta z nickiem admina, pytaniem i odpowiedziami do kliknięcia. Głos można zmienić do końca czasu. Kto zagłosował, od razu widzi na paskach, ile procent głosów ma każda odpowiedź, na żywo. Kto jeszcze nie głosował, procentów nie widzi. Potem karta pokazuje wynik w procentach przez 8 sekund i znika. Liczby głosów widzi tylko admin w panelu.
- Admin widzi głosy na żywo pod przyciskiem. Po przejściu na inny serwer panel już ich nie pokaże.
- Każdy serwer liczy swoich graczy i zapisuje wynik w `MemoryStoreService` (`AdminPanelVote_…`). Akcje `votestart` i `votestatus` w `AdminService`, kartę rysuje `AnnouncementClient`.
- Wygląd, czasy i liczbę odpowiedzi wybrał Claude, do oceny.

## Zakładka Servers
Od 29.12.2026 zbiera w jednym miejscu trzy zakładki: **Players**, **Games** (obie bez zmian) i **Create Game**. Nazwy Servers i Create Game wybrał Claude, do oceny. Każdą z trzech można osobno zaznaczyć w roli.

### Create Game
Wpisuje się liczbę graczy (1-5000). Wtedy pojawia się tabelka z tyloma wierszami, ilu ma być graczy: jeden nick w jednym okienku. Enter albo spacja przenosi do następnego okienka, a wklejona lista sama rozkłada się na wiersze. Długą tabelkę się przewija. Obok tabelki jest **CHOOSE PLAYERS** (1.01.2027), to samo okno co w Give: po **DONE** panel sam wpisuje zaznaczonych do tabelki. Można zaznaczyć tylu, ile tabelka ma wierszy. Kto już był w tabelce, zostaje w swoim wierszu, odznaczony znika, a nowi wchodzą w pierwsze puste wiersze. Okno pokazuje graczy z tego serwera i z trwających gier. Graczy z innych lobby nie pokazuje, trzeba ich wpisać ręcznie. Sprawdzone w Play na udawanych grach. **CREATE GAME** zabiera te osoby z lobby i z trwających gier i tworzy im nową, prywatną grę. Widzi ją Admin i Owner. Czeka na test.

- **W jednej grze mieści się 60 osób**, bo tyle ma `Max Players` ciała (`GameSize` w `Config`, trzeba zmieniać razem). Większa lista dzieli się po kolei na kilka gier po 60, panel pokazuje ile.
- Zabiera tylko tych, którzy teraz grają. Panel pisze, ilu znalazł i kogo nie ma.
- Wpisany gracz nie jest pytany o zgodę i wychodzi z gry, w której był.
- Nicków nie może być więcej niż wpisana liczba, może być mniej.
- Akcja `creategame` w `AdminService`: serwery dostają nicki przez `MessagingService` (temat `AdminPanelGather`) i same wysyłają swoich graczy na wspólny `ReservedServerId`. Nieudany teleport ponawiają do 3 razy. W Studio teleport nie działa.

## Zakładka Players
Lista wszystkich graczy na tym samym serwerze, a obok każdego liczba jego ząbków. Na środku paska jest ranga: 👑 Owner (ta sama korona co w ikonce panelu), ⚔️ Admin albo 🛡️ Moderator, a u zwykłego gracza puste miejsce (atrybut `AdminLevel`, ustawia go `AdminService`). Zmienia się na żywo, także gdy ktoś wejdzie albo wyjdzie. Liczba pochodzi z `leaderstats.Teeth`, czyli z tej samej wartości, którą gra zapisuje ([[Zęby i sklep]]). Zakładkę widzi każdy admin.

- **Teleport do gracza** (29.12.2026): kliknięcie w gracza pokazuje na środku panelu pytanie „Teleport to …?” z YES i NO, takie samo jak przy grach. YES przenosi admina obok tego gracza. Działa w ciele i w lobby, tylko na tym samym serwerze. Czeka na test z drugim graczem.
- **Invisibility i God Mode włączają się same**, tuż przed przeniesieniem, tak jak przy wejściu do gry. Można je wyłączyć w Main. Kto ma rolę bez zakładki Main, przenosi się bez nich.
- Admin staje 6 studów od gracza, tam gdzie nie ma ściany i jest podłoga, bo gracze się nawzajem popychają. Gdy nie ma takiego miejsca, 5 studów nad nim. Akcja `tpplayer` w `AdminService`.

## Zakładka Games
Przewijana lista wszystkich gier, które teraz trwają. Każda grupa z windy trafia na osobny prywatny serwer ([[Lobby i windy]]), więc jedna grupa to jeden wiersz. Przy grze widać liczbę graczy, ich nicki i ile minut już trwa, a u góry sumę gier i graczy. Własna gra ma jasną ramkę i „you are here”. Widzi ją każdy admin. Czeka na test.

- Najstarsza gra jest pierwsza. Lista odświeża się sama co 10 sekund, gdy jest otwarta, albo przyciskiem **REFRESH**.
- Każdy serwer sam zgłasza się do wspólnej listy w `MemoryStoreService` (`AdminPanelGames_v1`): 3 sekundy po wejściu lub wyjściu gracza i co 30 sekund. Serwer, który padł, znika po 90 sekundach.
- **W Studio widać tylko grę testową**, bo Roblox oddziela dane Studia od prawdziwej gry.
- Nie ma tu graczy, którzy stoją w lobby, bo lobby nie jest grą.
- **Wejście do gry:** kliknięcie w grę pokazuje na środku panelu pytanie „Teleport to Game …?” z YES i NO. YES przenosi admina do tej gry i zabiera go z obecnej. Gdy gra jest pełna albo już się skończyła, panel to napisze.
- **Po wejściu Invisibility i God Mode włączają się same.** Niewidzialność działa od pierwszej chwili, więc gracze nie widzą admina na mapie. Można je wyłączyć w Main, a po śmierci wyłączają się jak zawsze. Dotyczy przejścia z Games i teleportu do gracza z Players, nie wejścia z lobby ani zakładki Teleport.
- Do prywatnego serwera wchodzi się przez jego `PrivateServerId` (`ReservedServerId` w `TeleportOptions`). Zna go tylko serwer, gracze go nie dostają. W Studio nie da się tego sprawdzić, bo nie widać tam innych gier.
- Akcje `games` i `joingame` w `AdminService`. Nicki, czas i wygląd dodał Claude, do oceny.

## Zakładka Teleport
Przenosi Ciebie na początek levelu: Mouth (zwykły spawn), Bloodstream (za kamieniem nazębnym), Nose, Lung 1, Lung 2, Esophagus, Stomach, Eyes, Intestines. Widzi ją każdy admin. Czeka na test.

- Miejsca są w tabeli `LEVELE` w `TeleportSerwer` ([[Teleport do leveli]]). Panel admina prosi go przez `ServerStorage.PanelTeleport`.
- Nowy level: dopisać w `TeleportSerwer` i w `LEVELS` w `AdminPanelClient`.
- Teleport niczego nie zalicza i nie daje nagród.

## Zakładka Events
Pod spodem ma dwie zakładki, **Some Players** i **Everyone**, tak jak Messages i Voting. Widzi ją Admin i Owner, a przy własnej roli można ją zaznaczyć w Admin. Zakładkę buduje `fillEvents` w `AdminPanelClient`.

**Jak się włącza (1.01.2027):** tik **Event** działa jak Role w Admin. Po zaznaczeniu z boku pojawia się lista eventów, wybiera się jeden i klika START EVENT.
- **Some Players:** najpierw jest tylko CHOOSE TEAMS (lista Games z tikami). Tik Event pojawia się dopiero po wybraniu drużyn. Działa na całą grę, nie na pojedynczych graczy.
- **Everyone:** event we wszystkich trwających grach i w każdej, która ruszy później, aż do zatrzymania. Tik Event jest od razu.
- **Stop Event** (trzecia zakładka, ma w środku swoje Some Players i Everyone):
  - Tik **Stop Events** pokazuje z boku listę eventów, które teraz trwają. Można zaznaczyć jeden, kilka albo wszystkie, a STOP EVENTS kończy tylko zaznaczone. Gdy nic nie trwa, jest „No events are running.”.
  - **Everyone:** eventy ze wszystkich gier, także te włączone dla nowych gier. Po zatrzymaniu nowe gry ruszają bez nich.
  - **Some Players:** najpierw CHOOSE TEAMS, potem pojawia się tik. Lista i zatrzymanie dotyczą tylko wybranych gier. Event włączony dla Everyone działa dalej w pozostałych i w nowych grach.
  - Każda gra dopisuje swoje eventy (`events`) do wspólnej listy gier, tej samej co w Games. Lista odświeża się co 5 s, a zmiana w innej grze pokazuje się po kilku, najwyżej kilkunastu sekundach. Pyta o nią akcja `runningevents`.
  - Sprawdzone w Play w Studio 1.01.2027 na jednym evencie i jednym serwerze. Kilka eventów naraz i inne gry czekają na test.
- **Running Event** (czwarta zakładka): po lewej każdy event z liczbą gier, w których teraz trwa. Po kliknięciu z prawej widać te gry: numer jak w Games, liczbę graczy i nicki. Gdy event ma ustawiony czas, przy grze jest też, ile minut zostało („5 min left”). Kliknięcie w grę pyta „End Tooth Rush in Game 1?”, a YES kończy event tylko tam (akcja `stopevent`). Event włączony dla Everyone zostaje wtedy zapisany dla nowych gier, więc do końca wyłącza go dopiero Stop Event → Everyone. Lista odświeża się co 5 s. Akcja `eventgames`.
- Włączony event jest zapisany w DataStore `AdminPanelEvents_v1`, klucz `everyone`. Studio ma osobny klucz `studio`, więc testy nie ruszają prawdziwej gry.
- **Time:** tik obok Event. Po zaznaczeniu wpisuje się minuty (1–1440) i event sam się kończy po tym czasie, także w innych grach. Bez tiku trwa, aż ktoś go zatrzyma. W zapisie zamiast `true` jest wtedy czas końca.
- **Nie da się włączyć dwa razy:** gdy event już trwa, panel pisze na czerwono „You can't start it: this event is already running!”. Przy kilku wybranych grach włącza się tylko tam, gdzie jeszcze nie trwa. Everyone jest zablokowane, gdy event dla Everyone już trwa; gry, w których trwa z Some Players, zachowują swój czas. Żeby zmienić czas, trzeba event zatrzymać i włączyć od nowa.
- **Napis na ekranie:** gracze w grze z eventem widzą dużą nazwę i „This event has started!”, przy Time także „This event will end in 10 minutes.”, a na końcu „This event has ended!” albo, gdy zatrzymał go admin, „Admin has turned off this event.” Kto wejdzie w trakcie, też widzi napis o starcie, z pozostałym czasem. W lobby widać tylko napisy o Tooth Rain. Pokazuje je `AnnouncementClient` przez zdarzenie `AdminEvent`.
- Sprawdzone w Play w Studio 1.01.2027: napisy, koniec po 1 minucie, gra, która rusza w trakcie eventu. Inne serwery czekają na test.
- **Event 1, Tooth Rush** (nazwę wymyślił Claude na prośbę użytkownika): wszystkie ząbki losują się od nowa jak na starcie gry, a każda szansa zmienia się na 20%: [[Zęby i sklep]].
- **Odliczanie:** przez cały event gracz widzi w prawym dolnym rogu jego nazwę i ile zostało: „Tooth Rush ends in 12m”, a w ostatniej minucie „Tooth Rush ends in 45s”. Event bez Time pokazuje „Tooth Rush is on” (ten tekst wybrał Claude). Widzi to też gracz, który dołączył w trakcie. Każdy event ma swoją linijkę. W ciele pokazuje to licznik potek (`PotkiKlient`), w lobby `AnnouncementClient`. Dane wpisuje `markEvent` w `AdminService` w atrybuty `AdminEvent`. Czeka na test. Na iPadzie i telefonie napis stoi na samym dole ekranu, pod przyciskiem skoku, żeby się z nim nie zderzał (na telefonie mniejszymi literami).
- **Event 2, Tooth Rain** (1.01.2027, pomysł użytkownika): ząbki wysypują się w lobby z lecącego worka: [[Zęby i sklep]]. Działa **tylko w lobby**, więc jest tylko w Everyone i obejmuje wszystkie lobby. W Some Players go nie ma, bo tam wybiera się gry, a nie lobby. W ciele da się go wybrać w Everyone, ale START EVENT odmawia: „You can't start it here: Tooth Rain is only in the lobby.” Zatrzymać można go z obu miejsc.
  - Po wybraniu sam zaznacza się Time i pojawiają się trzy pola, wszystkie obowiązkowe: How many teeth fall (1–500 na jeden raz), Every how many minutes, How many times. Time liczy się sam: co ile minut × ile razy, najwyżej 1440. Nie da się go wpisać ani odznaczyć.
  - Jest w Stop Event → Everyone i w Running Event, gdzie zamiast gier widać „Lobby 1”, „Lobby 2”. Lobby dopisuje się do wspólnej listy tylko na czas eventu, a zakładka Games go nie pokazuje.
  - Sprawdzone w Play w lobby w Studio 1.01.2027. Nie sprawdzone: kilka lobby naraz i kilku graczy.
- Nowy event dopisuje się do `EVENTS` w `fillEvents` (`AdminPanelClient`) oraz do `EVENT_NAMES` i `eventsHere` (`AdminService`).
- Działa też z lobby. Po kliknięciu panel pisze „Event started.”, a gdy Roblox nie przekaże eventu do innych gier, dopisuje to.
- Akcja `startevent` w `AdminService`, inne serwery dostają ją tym samym tematem co wiadomości. Ząbki stawia `ZebySerwer` przez `ServerStorage.PanelZabki`. Czeka na publikację obu miejsc i test.

## Kopia sprzed zmian
Pełna wersja z 23.12.2026 jest w commicie `4f533c1` („Panel admina: kopia przed zmianami”), folder `skrypty/admin-panel/`. Wszystkie 4 skrypty zgadzały się wtedy z oryginałem ze Studia co do bajta. W samym folderze leży teraz obecna wersja.

**Jak cofnąć zmiany:** wziąć pliki z commita `4f533c1` i wkleić ich treść do skryptów o tych samych nazwach w `ServerScriptService.AdminPanel`.

Kopia nie obejmuje danych zapisanych na serwerach Robloxa: banów, nadanych ról i wyglądu panelu (`AdminPanelBans_v1`, `AdminPanelRoles_v1`, `AdminPanelPrefs_v1`).
