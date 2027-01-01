---
tags: [system]
---
# Level w brzuchu: „The Gum”

Zbudowany 22.12.2026, przerabiany po testach. Zespół przeszedł cały level w ok. 25 minut i czas jest dobry. **Ostatnie poprawki czekają na test.** Miejsce: [[06 Żołądek]].

**Cel (decyzja zespołu):** chcemy zarazić jelita, ale połknięta guma do żucia blokuje przejście. Napis na początku to mówi. Trzeba zrobić super kwas i rozpuścić gumę. Level ma trwać ok. 25 minut.

## Przebieg
1. **4 rundy po 3 kwasy.** Kwasy są w 35 małych kałużach schowanych za garbami przy ścianach (`BrzuchLevel.Kaluze`). Kolory losują się w każdej rundzie, każdy ma 2 kałuże w 2 różnych pokojach. Widać tylko kałuże do obecnego przepisu (6 naraz, w 35 możliwych miejscach). Garby stoją zawsze, więc nie zdradzają, gdzie jest kwas. Oddany kolor znika, a nowe kałuże pojawiają się z kolejnym przepisem. Przepis na ekranie pokazuje tylko kolory. Po 2 minutach bez nowego kwasu najbliższa kałuża każdego brakującego koloru się podświetla (słup światła i napis widoczny przez ściany).
2. **Kwas bierze się do buzi**, tylko jeden naraz, i wypluwa do dużego jeziora (`05 jezioro kwasu`): przyciskiem przy jeziorze albo zwykłym pluciem. Daje to pełne HP.
3. **Po każdej rundzie jezioro wrze 60 s** i trzeba przetrwać: więcej wirusów (4, 5, 5 i 6 naraz w kolejnych rundach, normalnie 3) i dalej spada jedzenie.
4. **Guma:** raz nabierasz super kwasu z jeziora i raz wylewasz go na gumę (przycisk „Pour the super stomach acid” albo zwykłe plucie). Guma rozpuszcza się 4 s i spływa. Nie jest zła, niczym nie rzuca i nie ma paska HP. Przy niej są najwyżej 2 bakterie naraz, nowa co 12 s (`GUMA.Naraz`, `GUMA.Wychodzi`). Zwykłe plucie bez super kwasu nic jej nie robi.
5. Guma znika i otwiera się korytarz do [[15 Jelita|jelit]], ale na jego końcu stoi ściana (najpierw [[11 Oczy|oczy]]), a Dental Scraper dostaje poziom 2 ([[Kamień nazębny]]). **W tej samej chwili** każdy gracz w brzuchu (także ten, kto akurat zginął) zmienia się w wirusa z rogami i dostaje +15% HP i +15% obrażeń ([[Postać wirusa]]). Kto przyszedł później, dostaje to samo zaraz za miejscem po gumie. Miecz nie rani gumy: wcześniej mógł ją zepsuć na zawsze. Na ścianie jest napis „GO BACK TO THE NOSE!”, a dla kogoś po oczach „SPIT HERE!”. **Ścianę rozwala tylko czerwone plucie**, nagroda za [[Level w oczach|oczy]]: ok. 5 sekund strzelania (`ZAPORA_HP` = 400 w `BrzuchDane`, liczbę wybrał Claude). Kto przeszedł oczy, widzi nad nią pasek „WALL: 343 / 400 HP”. Każde trafienie odrywa kawałek: lecą odłamki, zostaje dziura z pęknięciami, a ściana robi się cieńsza i czerwieńsza. Po ok. 12 podwójnych strzałach pęka i droga jest otwarta dla całego serwera. Miecz i zielone plucie nic jej nie robią. Napis o ulepszeniu skrobaka widać 4 s, o ulepszeniu wirusa 5 s, a o powrocie do nosa 6 s (trzecia liczba w `BrzuchDane.TEKST`); czekają na siebie w kolejce.

Żadnych innych przedmiotów do noszenia nie ma. Duże baseny są tylko ozdobą.

## Wydarzenia (co 25–38 s)
Każda runda ma swoją grupę w losowej kolejności (`Dane.GRUPY`). Czego gracze nie zdążą zobaczyć, przepada razem z rundą.
- Wydarzenie zaczyna się razem z napisem, bez czekania.
- Runda 1: obiad, czkawka, bąble, popcorn. Runda 2: woda, lód, beknięcie, sen. Runda 3: papryczki, tabletka, rój, mleko. Runda 4: bieganie, cukierki, woda, papryczki, mleko. Guma: obiad, beknięcie, lód, bieganie, mleko.
- **Deszcz burgerów** zaczyna się zawsze w 3. rundzie, zaraz po oddaniu pierwszego kwasu, i przerywa inne wydarzenie. Trwa 40 s. W jego czasie są najwyżej 2 wrogowie naraz.

| Nazwa | Co się dzieje |
| --- | --- |
| `woda` | zalana podłoga, wolniejszy krok, wodospady z sufitu |
| `napoj` | bąble wybuchają pod nogami i wyrzucają w górę |
| `chili` | spadają papryczki i zostawiają ogień |
| `bekniecie` | wiatr rzuca graczem |
| `czkawka` | wszyscy podskakują |
| `tabletka` | wielka tabletka w dużej sali truje wirusy, trzeba ją rozwalić pluciem. 50% szansy, że wypadnie z niej [[Bandaż]] |
| `rojowisko` | dużo wirusów naraz |
| `obiad` | dużo jedzenia naraz |
| `lod` | kostki lodu spowalniają |
| `popcorn` | popcorn po upadku strzela i wyrzuca w górę |
| `bieganie` | człowiek biegnie, brzuch rzuca graczem na boki |
| `sen` | robi się ciemno, gracz trochę świeci, wychodzi więcej bakterii |
| `cukierki` | gracz biega 1,4 raza szybciej, spadają cukierki |
| `mleko` | dobre wydarzenie: pod białym strumieniem wraca HP |

Obrażenia: woda 7, bąble 5, papryczki 8 (ogień 3 co pół sekundy), lód 7, popcorn 5, cukierki 5, tabletka 3 co 3 s. Mleko leczy 8 do trzech razy na strumień.

## Wrogowie i jedzenie
- Wirusy 2 i 3 są trochę wolniejsze od gracza (14 i 14,5, gracz 16), ale z bliska rzucają się i trafiają. Mają 40 i 60 HP, zabierają 5 i 8. Trójka jest co ósma.
- **Dobra bakteria brzucha** (`zoladkowy`, dawniej wirus żołądkowy): zielona, skręcona, z rzęskami i wiciami, w tym samym stylu co [[Walka w nosie|bakterie z nosa]]. Kształt nr 6 w `BudowaWirusow`. Pluje 2 kulami kwasu, pierwsza leci tam, gdzie gracz zaraz będzie.
- Jedzenie jest duże, spada szybko i **bez cienia**, ok. 35% leci prosto w gracza, trafienie zabiera 8 HP. Rozpada się na kawałki.

## Potki
Na cały level jest **5 potek**: po jednej w przepisach 1, 2 i 3, a w czwartym dwie (decyzja zespołu). Pojawiają się koło losowego gracza, 1–2 minuty od początku przepisu. Rodzaj ([[Potki|Speed, Jump albo Health]]) jest losowy. **Cztery są poziomu 2, a jedna poziomu 3** (decyzja zespołu), w losowej kolejności. Gdy się pojawi, gracze w brzuchu widzą przez 6 s napis z rodzajem, poziomem i pokojem, w którym leży. Niepodniesiona nie znika. Kto skończy przepis szybciej, dostaje zaległą w następnym. Liczby: `BrzuchDane.POTKI`.

## Śmierć
- Rundy i oddane kwasy zostają. Kwas w buzi też zostaje i wraca po odrodzeniu.
- Gracz odradza się w tym samym pokoju. Gdy gra sam, wirusy w pobliżu znikają, a nowe czekają 10 s.

## Wygląd pełnej buzi
Tak samo widać zwykłe kwasy i super kwas (jasnozielony). Modele `BuziaBrazowa` i `BuziaZielona` w `BrzuchWzory` (robi je `LevelBudowa2`): kwas za kłami, wypchane policzki w kolorze skóry, strużki na brodzie i kapanie.

## Skrypty (`skrypty/brzuch`)
- `BrzuchDane`: wszystkie liczby, miejsca i teksty. **Trudność zmienia się tylko tutaj.**
- `BrzuchSerwer`, `BrzuchKlient`: działanie i wygląd.
- `LevelBudowa`, potem `LevelBudowa2` (jedzenie, tabletka, kałuże): uruchamia się w Studio. `LevelBudowa` kasuje kałuże, więc zawsze trzeba puścić też `LevelBudowa2`.
- `NosWalkaSerwer`: model z atrybutem `TylkoSuper` rani tylko super kwas.
- Panel twórcy, SKIP ROOM / PHASE: kończy rundę, potem wrzenie, na końcu gumę.
- W korytarzu za gumą nic nie spada (`KORYTARZ` w `BrzuchSerwer`).
- Guma nie odrasta sama. Level zaczyna się od nowa tylko wtedy, gdy do pustego brzucha wchodzi gracz, który jeszcze jej nie rozpuścił (`PoziomSkrobaka` < 2). Gdy wszyscy na serwerze mają to za sobą, gumy nie ma.

## Naprawiony błąd: kałuże za ścianą
19 z 35 kałuż stało za ścianami żołądka i nie dało się do nich dojść. Mają nowe miejsca. Wszystkie 35 sprawdzone w Studio przejściem kratka po kratce od wejścia. Nowe miejsca kałuż zawsze trzeba tak sprawdzić.

## Naprawione: rzeczy w ścianach
- Garby znikających kałuż były niewidzialne, ale dalej blokowały drogę. Teraz stoją zawsze.
- Jedzenie, wodospady i bąble odsuwają się od ścian i garbów, w ciasnym miejscu jedzenie jest mniejsze.
- Wirusy nie wchodzą bokiem w ściany i omijają garby.
- Garby i kałuże odsunięte od ścian, fałdy nie nakładają się idealnie (migotały).

## Do sprawdzenia w grze
- [ ] 125 HP i mocniejsze plucie po gumie, także po śmierci
- [ ] Czy potek nie jest za dużo albo za mało
- [ ] Podświetlenie kałuż po 2 minutach
- [x] Ile naprawdę trwa level: ok. 25 minut
- [ ] Czy kałuże da się znaleźć, branie do buzi i wypluwanie
- [ ] Czy kałuże pojawiają się i znikają razem z przepisem
- [ ] Czy trudność jest dobra: trochę trudniej niż w pierwszej wersji, ale da się przejść
- [ ] Śmierć z kwasem w buzi: ten sam pokój, kwas dalej w buzi
- [ ] Wygląd pełnej buzi w ruchu
- [ ] Spadające jedzenie bez cienia
- [ ] Każde z 14 wydarzeń, start razem z napisem, wyrzucanie w górę i wiatr
- [ ] Burgery w 3. rundzie po pierwszym kwasie
- [ ] Czy przy gumie nie ma za dużo bakterii
- [ ] Super kwas widać w buzi od nabrania do wylania
- [ ] Guma: jedno wylanie, rozpuszczanie i tunel
- [ ] Telefon i gra we dwóch

## Do potwierdzenia (wybrał Claude)
Lista wydarzeń, podział na rundy, 12 kolorów kwasów, wszystkie liczby, wygląd dobrej bakterii brzucha, 5 nowych wydarzeń (popcorn, bieganie, sen, cukierki, mleko).
