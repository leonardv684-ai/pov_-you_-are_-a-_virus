---
tags: [system, aktualne]
---
# Level w płucach: Make them cough

Level w [[03 Płuca|płucach]], cel to **około 15 minut** solo: dwa płuca po 5 pokoi. Czas trzeba zmierzyć w grze i ewentualnie dodać komórek.

W każdym pokoju gracz zakaża komórki (trzyma przycisk **Infect** przez 1 s, zasięg 14 studów, przy pęcherzykach 24). Przycisk działa tylko dla komórek z pokoju, w którym gracz stoi, więc nic nie da się zakazić przez ścianę. Gdy zakazi wszystkie, otwiera się błona do następnego pokoju. Nie trzeba do tego żadnego narzędzia.

**HP za nowy pokój:** pierwsze wejście do pokoju 2–5 każdego płuca daje pełne HP. Każdy pokój tylko raz na wejście do gry, więc chodzenie tam i z powrotem nic nie daje.

| Pokój | Do zakażenia | Co przeszkadza |
| --- | --- | --- |
| 1. Hol | 5 komórek nisko i 3 wysoko (trzeba podskoczyć) | **Oddech:** wdech ciągnie w dół, na wydechu skacze się wyżej |
| 2. Tętnice | 6 komórek | **Śluz:** niskie skoki i fale, które spychają od drzwi i zabierają HP (5, u palacza 8). **Czerwone włoski** w kępkach kłują (2 HP na sekundę, u palacza 3), można je ominąć albo przeskoczyć |
| 3. Żyły | 5 komórek i 1 wysoko (trzeba podskoczyć) | **Makrofag:** nie do zabicia, słyszy ruch. Zabiera 8 HP (u palacza 12), goni wolniej niż wcześniej, po trafieniu odpoczywa 4 s. Stanąć albo schować się za naczyniem |
| 4. Oskrzeliki | 4 komórki | **Skurcz:** tunel z 3 zwieraczami, otwarty na wydechu |
| 5. Pęcherzyki | 10 pęcherzyków | **Obrońcy:** białe krwinki po 3. i 7. pęcherzyku, po 2 naraz (u palacza 3), bije się je przyciskiem ATTACK |

**Dobre bakterie poziomu 2** (żółte z [[Walka w nosie|nosa]], 40 HP, gryzą za 4) przeszkadzają w pokojach 1–4: najwyżej 1 naraz na gracza, następna co 12 s. Pękają, gdy pokój jest zakażony. W pokoju 5 są już obrońcy.

**Wydarzenia** (`PlucaWydarzenia`, propozycja Claude'a na prośbę zespołu): w pokojach 1, 2 i 5, pierwsze 20 s po wejściu, potem co 25–35 s:
- **Kaszel:** podmuchy pchają w bok.
- **Pył:** kłębki kurzu spadają na kółka na podłodze. U palacza jest to smoła i boli mocniej.
- **Śluz:** bulgocze pod nogami i wybucha.

W pokoju 3 ich nie ma, bo przy makrofagu trzeba stać cicho, a w 4 jest tunel ze zwieraczami. Wydarzenia z brzucha i jelit tu nie docierają.

**Kropki:** żółta to komórka w zasięgu z podłogi, niebieska wymaga skoku.

**Widoczność:** każda komórka i każdy pęcherzyk jest w całości wewnątrz pokoju, nie w ścianie ani za nią. Mają poświatę, która nie świeci przez ściany. Nowe kulki trzeba sprawdzać tak samo: cała kulka w miejscu, do którego gracz może dojść.

**Paski HP** są nad białymi krwinkami.

**Dźwięk:** w płucach i w drodze do brzucha leci muzyka („Sneaky Peek”, w samym brzuchu jest inna), a zakażona komórka pęka z mlaśnięciem. Nagrania i głośność: `PlucaDane` (`MUZYKA`, `KICHNIECIE`, `ROZWALENIE`).

**Koniec płuca:** trzy kichnięcia (dźwięk kichnięcia, nie wybuchu), podmuchy w bok w stronę wyjścia i rozrywa się ściana w pokoju 5. Za dziurą jest prawdziwy tunel, bez teleportu.

- **Kolejność:** najpierw płuco 1, płuco 2 (palacza) jest do tego czasu zamknięte. Z pierwszego dziura prowadzi do drugiego, a z drugiego w dół: [[Przejście do brzucha]].
- **Płuco 2 to płuco palacza:** ciemniej, dym, smoła, mocniejszy oddech i trudniejsi wrogowie.
- **Nagroda za oba płuca:** podwójny skok i ulepszone plucie: co trzeci strzał to dwie plujki naraz, każda z pełnymi obrażeniami (`PodwojneCo` w `NosWalkaDane`). Działa w całej grze do wyjścia z serwera. Najpóźniej dostaje się ją w przejściu z płuc do brzucha, idąc albo lecąc (FLY), nawet gdy ktoś ominął płuca (decyzja zespołu).
- **Drużyna** robi płuca razem, po kolei.
- Kto zginie, wraca do pokoju, w którym zginął. Postęp zostaje, a przez 6 s chroni go tarcza. Serwer pilnuje, żeby nowa postać na pewno wróciła do płuc (do 3 prób).
- Płuco zdrowieje 20 s po tym, jak wyjdzie z niego ostatni gracz (tylko ukończone).
- Oddech nigdy nie jest silniejszy niż grawitacja, a wszystkie podmuchy pchają w bok, więc nic nie wyrzuca gracza w górę.
- **Wyjście w każdej chwili:** w holu pod rurą jest smuga wiatru z napisem „WAY OUT”. Przytrzymanie przycisku (R, na telefonie dotyk) niesie gracza rurą aż do ust (ok. 6 s). Pod językiem wiatr czeka, aż język się podniesie, gracz wylatuje pod jego łukiem na bok, a gdy nikogo pod nim nie ma, język opada z powrotem. Język opuszcza się tylko wtedy, gdy to wiatr go podniósł (nie przeszkadza wykałaczce). Z pokoju 2 do holu i z 4 do 3 wracają takie same smugi („BACK UP”), z 3 do 2 i z 5 do 4 idzie się drzwiami.
- Wiatr ma stałą prędkość i prowadzi po punktach, więc nie wystrzeliwuje. Sam skok nic nie robi, więc można przy nim normalnie grać. Trasa idzie środkiem rur, co najmniej ok. 3 study od ścian. Kamera leci 7 studów za graczem dokładnie po jego śladzie, więc nie wychodzi za ściany. Zatyczki na trasie otwierają się na czas lotu tylko u lecącego gracza.

## Gdzie to jest
- Wszystkie liczby: `ReplicatedStorage.PlucaDane`. Długość levelu zmienia głównie `ZAKAZANIE` (sekundy trzymania przycisku) i liczba komórek.
- Skrypty: `PlucaSerwer`, `PlucaKlient`, ruch bakterii z `BakterieRuch`. Kopie: `skrypty/pluca/`.
- Elementy: `Workspace.Pluca.level` (komórki, błony, tunele, rzęski, wyjścia).
- Wygląd wrogów i kulek: `ReplicatedStorage.PlucaWzory`.

## Do sprawdzenia w grze
- [ ] Wydarzenia: kaszel, pył, smoła i śluz
- [ ] Ile naprawdę trwa całość, solo i we dwóch
- [ ] Czy zakażanie działa w każdym pokoju (naprawione: komórki były za wysoko, a trzymanie trwało 3 s)
- [ ] Wiatr: czy z obu płuc wynosi do ust i czy nie zawraca przy wchodzeniu
- [ ] Język: czy podnosi się przy wylocie i opada, gdy nikogo pod nim nie ma
- [ ] Pełne HP przy pierwszym wejściu do pokoju, drugi raz nic
- [ ] Komórki wysoko (niebieskie kropki): czy w skoku starcza czasu na 1 s trzymania
- [ ] Włoski i fala: czy zabierają HP i czy nie za dużo
- [ ] Trudność po ułatwieniu 22.12.2026: czy da się przejść oba płuca
- [ ] Śmierć w płucach: czy gracz wraca do swojego pokoju i postęp zostaje
- [ ] Bakterie: czy przeszkadzają, ale nie blokują zakażania
- [ ] Śluz: czy fale da się przeskoczyć i czy skok nie jest za niski
- [ ] Makrofag po osłabieniu: czy nie zabija za szybko, czy da się przed nim schować i czy nie blokuje się na naczyniach
- [ ] Tunel: czy zwieracze nie wyrzucają gracza i czy widać, kiedy biec
- [ ] Obrońcy: czy ATTACK ich trafia i czy nie jest za trudno
- [ ] Kaszel, dziura w ścianie i [[Przejście do brzucha]]
- [ ] Poświata komórek i paski HP nad białymi krwinkami
- [ ] Podwójny skok, też czy nie psuje innych części gry
- [ ] Podwójna plujka co trzeci strzał
- [ ] Śmierć w każdym pokoju i powrót
- [ ] Dźwięki i płynność na telefonie

## Do potwierdzenia (wybrał Claude)
Wielkość ułatwienia (liczby). Obrażenia fali i włosków, układ kępek, liczba bakterii i ich brak w pokoju 5. Liczby, wygląd wrogów, napisy, podwójny skok jako nagroda.
