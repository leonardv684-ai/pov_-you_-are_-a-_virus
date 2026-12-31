---
tags: [system, aktualne]
---
# Walka w nosie

Level z 5 fazami w [[02 Nos|nosie]]. Rusza, gdy gracz wejdzie na podest przy wylocie rury. Wrogowie wychodzą z 14 komór („iglo”). W historii gry to **dobre bakterie**, które bronią ciała, dlatego licznik pokazuje „5 good bacteria left”.

**Początek:** gdy gracz wejdzie pierwszy raz, przez 11 sekund widzi kartę „THE GOOD BACTERIA WILL TRY TO STOP YOU! You need to win against them” z czterema krokami: strzelaj, zbieraj potki, pokonaj 5 faz, weź wykałaczkę. Faza 1 czeka, aż karta zniknie (`WSTEP` w `NosWalkaDane`). Skrypt: `NosInstrukcja`.

**Muzyka:** podczas walki grają na zmianę trzy lekkie, spokojne utwory (APM Music, darmowe w Roblox), a po wygranej cichną. Każdy słyszy je tylko, gdy sam jest w nosie. Skrypt: `NosMuzyka`, głośność: `GLOSNOSC`.

| Faza | Wróg | HP | Obrażenia | Ile |
| --- | --- | --- | --- | --- |
| 1 | turkusowe pałeczki | 20 | 4 | 20 |
| 2 | żółte dwoinki (dwie kulki) | 40 | 7 | 22 |
| 3 | pomarańczowe, zgięte, z wiciami | 60 | 8 | 24 |
| 4 | fioletowe w kształcie Y (jak bifidobakterie) | 80 | 10 | 24 |
| 5 | dziesięć najmocniejszych: grube czerwone pałeczki z wieloma wiciami | 110 | 11 | 10 |

Wyglądają jak prawdziwe bakterie pod mikroskopem: przezroczysta błona, w środku DNA i ziarenka, na zewnątrz rzęski i wici. Z twarzy mają tylko wąskie, świecące, groźne oczy. Bez hełmów, pięści i min (ta wersja odrzucona). Buduje je `ServerStorage.BudowaWirusow`. Poprzednie modele: `ServerStorage."Stare bakterie (kopia)"`.

## Atak gracza
- Zielony przycisk **ATTACK** na ekranie. Na komputerze też klawisz F albo lewy przycisk myszy, gdy nic nie jest w ręce. Na padzie R2.
- Wirus pluje strumieniem zielonej wody: 10 obrażeń, co 0,4 s. Po przejściu nosa (brązowy wirus) 20 obrażeń. Strumień sam celuje w wirusa blisko kursora, a na telefonie w najbliższego przed kamerą.
- Po przejściu [[Level w oczach|oczu]] plucie jest **czerwone, zawsze podwójne i trochę mocniejsze**: strzał to 36 obrażeń (wcześniej średnio ok. 31). Tylko ono rozwala ścianę z brzucha do jelit.
- Działa w całej grze, od samego początku. Poza nosem trafia każdego wroga z HP, na przykład zielonego wirusa i komórki w krwiobiegu.

## Żeby dało się przejść
- Kto zginie, wraca na podest w nosie, a faza trwa dalej od tego samego miejsca.
- Co 15 s pojawia się na podłodze jedna z naszych [[Potki|potek]], najwyżej 2 naraz, z napisem POTION. Lecząca wypada 2× częściej.
- Każdy następny gracz to +50% wrogów.
- W symulacji w edytorze (prosty bot, bez Play) całość trwa ok. 8 minut, słabym botem ok. 12. Faza 5 trwa ok. 1,5 minuty, a bot ginie w niej 2–6 razy.
- Przez wirusy nie da się przejść: odpychają gracza.

## Nagroda
- **Nowy wygląd:** wirus gracza robi się brązowy, ma buzię i +10% HP: [[Postać wirusa]]. Przez 5 sekund widać napis „YOUR VIRUS GOT AN UPGRADE! +10% HEALTH” (`skrypty/wirus/UlepszenieKlient.lua`), a „NOSE CLEARED!” pojawia się zaraz po nim.
- **Potki:** po wygranej wszystkie potki znikają (z ekwipunku i z podłogi nosa), a obok wykałaczki leżą 2 losowe, różne potki poziomu 1 na każdego walczącego. Trzeba je podnieść. Są jednorazowe i wspólne: kto pierwszy, ten bierze.
- **Toothpick:** podnosi i zamyka język, droga do płuc: [[Narzędzia]], [[Język]].
- Zostaje na miejscu, każdy gracz bierze swoją. Po wygranej walka zaczyna się od nowa, gdy do nosa wejdzie ktoś, kto jej jeszcze nie przeszedł. Kto ma już nagrodę, nie dostaje jej drugi raz i nie traci potek (31.12.2026).

## Gdzie to jest
- Wszystkie liczby: `ReplicatedStorage.NosWalkaDane`. Trudność zmienia się tylko tam.
- Wygląd strumienia (liczba kropel, grubość): tabela `STRUMIEN` w `NosWalkaKlient`. Nie zmienia obrażeń.
- Skrypty: `NosWalkaSerwer`, `NosWalkaKlient`, zmieniony `WykalaczkaSerwer`. Kopie: `skrypty/nos/`, `skrypty/wykalaczka/`.
- Modele: `ReplicatedStorage.NosWzory` (1–5). Nieużywany model zbroi leży w `ServerStorage."Lekka zbroja (kopia)"`.

## Do sprawdzenia w grze
- [ ] Cała walka od fazy 1 do 5, sam i we dwóch
- [ ] Przycisk ATTACK na komputerze i telefonie, też w ustach i krwiobiegu
- [ ] Wygląd plucia: strumień zielonej wody, plusk przy trafieniu, plucie w biegu
- [ ] Nowa, spokojna muzyka: głośność i czy pasuje
- [ ] Karta z instrukcją przed fazą 1, też na telefonie
- [ ] Powrót na podest po śmierci
- [ ] Wykałaczka przy języku
- [ ] Po wygranej stare potki znikają, a 2 nowe leżą obok wykałaczki
- [ ] Nowe bakterie i +10% HP po wygranej
- [ ] Napis o ulepszeniu wirusa przez 5 sekund
- [ ] Brązowy wirus z oczami po wygranej i po śmierci

## Do potwierdzenia (wybrał Claude)
Wygląd i liczby wrogów, napisy faz.
