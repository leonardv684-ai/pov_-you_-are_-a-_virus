---
tags: [system]
---
# Zęby i sklep

**Zęby (Teeth)** to waluta. Zbiera się je w ciele (`TeethCollect`, +1) i zapisuje w DataStore `Teeth`.

## Losowe ząbki w ciele
Ząbek nie leży już zawsze w tym samym miejscu. Na starcie serwera każde miejsce losuje osobno, czy ma ząbek (najwyżej jeden) i gdzie on leży.

| Miejsce | Szansa | Punktów |
| --- | --- | --- |
| Usta | 15% | 14 (jeden to stare miejsce) |
| Stare miejsca haka (usta) | 15% **każde osobno** | 11 |
| Krwiobieg | 15% | 13 |
| Nos | 15% | 15 |
| Płuco 1 | 10% | 11 |
| Płuco 2 | 10% | 11 |

- W 11 miejscach, gdzie kiedyś leżał [[Kamień nazębny|hak dentystyczny]], każde losuje osobno, więc wychodzi średnio 1–2 ząbki. Użytkownik podał tu najpierw 25%. Punkty z kulek i spod sufitu są lekko przesunięte (do 9 studów).
- Użytkownik podał najpierw 25% na początku gry, a potem poprosił o trochę mniejsze szanse. **Dokładne liczby to propozycja Claude'a.** Usta zmienione z 20% na 15% na prośbę użytkownika (1.01.2027).
- Ząbek jest wspólny: dostaje go ten, kto pierwszy go dotknie. Zebrany nie wraca, dopóki działa ten serwer.
- Szanse i punkty: `ServerScriptService.ZebySerwer`, tabela `MIEJSCA` (kopia: `skrypty/zeby/ZebySerwer.lua`). Wzór ząbka: `ServerStorage.TeethCollect`.

### Event z ząbkami (1.01.2027)
Admin włącza go w panelu, zakładka Events: [[Panel admina]]. Po kliknięciu ząbki w trwającej grze losują się od nowa, **jakby gra dopiero się zaczęła**, tylko że każda szansa z tabeli wyżej (10%, 15%) zmienia się na **20%**. Zasady są te same co na starcie: usta, krwiobieg, nos i każde płuco dają najwyżej jeden ząbek, a stare miejsca haka losują każde osobno. Losuje się średnio około 3 ząbków na grę, zanim zadziała odejmowanie i dokładanie opisane niżej.
- 20% zostaje w tej grze do zatrzymania eventu. Po zatrzymaniu (Events → Stop Event) ząbki z mapy znikają i wszystkie miejsca losują od nowa ze zwykłą szansą z tabeli, a zebrane zostają u graczy.
- Ząbki leżące na mapie znikają i wszystkie miejsca losują od nowa. To, co gracz już zebrał, zostaje mu.
- To jedno losowanie na jedno kliknięcie.
- **Podniesione nie wracają:** na starcie eventu od wylosowanych odejmuje się tyle ząbków, ile gracze podnieśli w tej grze od jej początku. Gdy zostaje mniej niż 4, gra dopełnia do 4 w losowych wolnych miejscach, żeby event nie był pusty. Od 4 w górę nic nie dokłada. Liczba: `NAJMNIEJ_W_EVENCIE` w `ZebySerwer`.
- **Koniec eventu:** losowanie ze zwykłymi szansami, też minus wszystkie podniesione (sprzed eventu i z eventu). Tu nic się nie dokłada, więc może nie zostać żaden ząbek.
- Odejmowanie i dokładanie sprawdzone w Play w Studio 1.01.2027 na setkach losowań.
- **Everyone działa też na gry, które ruszą później:** od razu losują z 20%, bez losowania ze zwykłą szansą. `ZebySerwer` czeka na starcie na odczyt (najwyżej 15 s). Kończy to Stop Event → Everyone. Przy Some Players nowe gry mają zwykłe szanse.
- Sprawdzone w Play w Studio 1.01.2027: start, znikanie starych, zebrany ząbek zostaje, nowa gra od razu z 20%, STOP. Inne serwery czekają na test po publikacji.
- Szansa: `SZANSA_EVENTU` w `ZebySerwer`.
- Gracze nie dostają na razie żadnego napisu ani efektu. Wygląd zespół zrobi później.

### Do sprawdzenia w grze
- [ ] Event z panelu: czy ząbki się pojawiają, w tej grze i w innych
- [ ] Czy ząbek się pojawia, daje +1 i gra dźwięk
- [ ] Czy do każdego miejsca da się dojść
- [ ] Czy szanse nie są za małe

## Tooth Rain: deszcz ząbków w lobby (1.01.2027)
Event z panelu admina: [[Panel admina]]. Co kilka minut przez środek lobby leci worek i wysypują się z niego ząbki, a gracze ścigają się, kto zbierze więcej.
- Worek (ten sam model co w sklepie, dwa razy większy) leci w prostej, płaskiej linii od ściany do ściany, nad zielonym wirusem na środku podłogi. Lot trwa 6 sekund. Ząbki wypadają mniej więcej w równych odstępach na całej trasie, także gdy jest ich tylko kilka. Co do milimetra być nie musi.
- Admin wpisuje, ile ząbków wysypuje się z jednego worka, co ile minut i ile razy. Pierwszy worek leci od razu po starcie.
- Ząbek dostaje ten, kto pierwszy go dotknie (+1). Niezebrane leżą do końca eventu, a z następnych worków dochodzą nowe.
- **Koniec eventu:** pusty worek leci jeszcze raz tą samą trasą i po kolei wciąga ząbki, które zostały na podłodze. Tak samo, gdy admin sam wyłączy event. Dopóki worek nie doleci do ząbka, gracz może go jeszcze zabrać. Gdy nic nie leży, worek nie przylatuje. Sprawdzone w Play w Studio 1.01.2027.
- Po upadku ząbek wstaje korzonkami w dół i zachowuje się tak jak ząbek w ciele: unosi się o 1 stud w górę i w dół, kręci się, a przy podniesieniu znika z tym samym dźwiękiem (`TeethCollect.Zebranie`). Nie blokuje gracza.
- Gracz dojdzie do każdego ząbka: pod trasą jest sama podłoga, a ząbek, który odturla się dalej niż 9 studów od niej, wraca bliżej trasy.
- Propozycje Claude, do dopracowania: ząbki dwa razy większe niż wzór, najwyżej 500 w jednym worku i 600 leżących naraz, prędkość i wysokość lotu worka.
- Skrypt: `ServerScriptService.DeszczZabkow`, tylko w lobby (kopia: `skrypty/zeby/DeszczZabkow.lua`). Unoszenie ząbków robi `StarterPlayerScripts.ZabkiUnoszenie`, też tylko w lobby (kopia: `skrypty/zeby/ZabkiUnoszenie.lua`). Wzór ząbka: `ServerStorage.ToothTemplate` w lobby, wzór worka: `ReplicatedStorage.ShopAssets.Sack`.

## Sklep za Robux (lobby)

| Pakiet | Zęby | Robux |
| --- | --- | --- |
| Handful | 100 | 199 |
| Pouch | 250 | 499 |
| Sack | 300 | 599 |
| Big Sack | 600 | 1199 |
| Sack Pile | 1000 | 1999 |
| Tooth Vault | 1200 | 2399 |

Każdy pakiet kosztuje około 2 Robux za ząb, więc duże pakiety nie dają zniżki.

## Klasy za zęby
Budka „I sell CLASSES for teeth” już stoi. Nie znaleźliśmy jednak skryptu ani listy klas. Zobacz [[Pytania otwarte]].

## Zapis
Całą logikę trzyma moduł `ServerStorage.TeethData`, **identyczny w lobby i w „ludzkim ciele”**. Kopia jest w repo: `skrypty/TeethData.lua`. Zmieniasz w jednym miejscu, zmień też w drugim.
- Zęby nadal dodaje się zwyczajnie: `leaderstats.Teeth.Value += 1`.
- Zakupy dodaje się przez `TeethData.grant(player, ile)`.
