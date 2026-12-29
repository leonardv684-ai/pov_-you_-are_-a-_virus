---
tags: [system, level]
status: zbudowany, czeka na test
---
# Level w oczach: „Make them see things”

Miejsce: [[11 Oczy]]. Zespół wybrał pomysł 23.12.2026: ekran, kradzież kolorów, mruganie i łzy na koniec, do tego nowa dobra bakteria oka oraz bakterie poziomu 3 i czasem 4.

## Przebieg
Ma trwać ok. 15 minut (zespół, 23.12.2026).
1. **Czerwone czopki:** 5 sztuk, każdy w innym, losowym pokoju. Trzeba przytrzymać „Rip out”. Po ostatnim ten kolor znika ze świata.
2. **Misja „Make the human dizzy”:** gracz bierze świecący obraz z jednego oka i wkłada go do gniazda w drugim, 3 razy. Po każdym człowiekowi kręci się w głowie i oko się kołysze, a po trzecim się przewraca. Po śmierci obraz wraca do oka.
3. **Zielone czopki:** 5 sztuk.
4. **Misja „Eye drops”:** przez 80 s z góry spadają krople. Kółko na podłodze pokazuje, gdzie.
5. **Niebieskie czopki:** 5 sztuk, potem świat jest szary.
6. **Misja „The eye guardian”:** wielka bakteria oka w prawym oku, z paskiem HP. Gryzie i co 3,6 s robi 3 czerwone kółka, które wybuchają.
7. **Straszenie:** w obu gałkach zapala się światło ze źrenicy. Kto w nim stoi, rzuca na ekran czarny cień wirusa z rogami. Cień i pasek „Scare the human” rosną przez 12 s, a gdy nikt nie stoi w świetle, powoli maleją. Przy 1/3 i 2/3 człowiek się wzdryga i lekko trzęsie okiem. Bakterie dalej atakują. Pełny pasek = człowiek płacze (`STRASZENIE`).
8. **Łzy:** woda niesie wszystkich przez kanał łzowy do nosa.
9. **Koniec:** gracz dostaje atrybut `PrzeszedlOczy`, potki i czerwone plucie. Ścianę z brzucha do [[15 Jelita|jelit]] rozwala nim sam: [[Level w brzuchu]].

- **Ekran** na tylnej ścianie obu gałek pokazuje do góry nogami to, na co patrzy człowiek.
- **Podpowiedzi:** u góry widać, w którym pokoju jest najbliższy czopek, a po 40 s bez postępu znacznik widać przez ściany.
- Po śmierci w oczach gracz wraca do sali nerwów z tarczą na 6 s.

## Wydarzenia
Każde wydarzenie to odpowiedź oka na kradzież. Rusza 5 s po wyrwaniu czopka, zawsze w tej kolejności, w każdym kolorze (między wydarzeniami jest co najmniej 20 s, więc przy szybkim zbieraniu jedno może wypaść). Po piątym czopku jest misja albo strażnik.

| Wydarzenie | Co się dzieje |
| --- | --- |
| po 1. czopku oko szczypie: mrugnięcie | na ok. sekundę robi się ciemno, bakterie uciekają i przez 8 s jest spokój. Gracz zostaje w miejscu |
| po 2. oko swędzi: tarcie | człowiek trze oko: 6 razy wciska się z góry wielki palec (14 HP). Trzeba uciec spod cienia. Palec zgniata też bakterie |
| po 3. człowiek gorzej widzi: rozgląda się | oko się obraca i wszyscy zjeżdżają raz w jedną, raz w drugą stronę |
| po 4. oko łzawi | przez 12 s podłogę zalewa płytka woda: zmywa bakterie, a gracz ślizga się po niej dużo szybciej do ostatniego czopka (`fala`) |

## Potki na podłodze
Pierwsza po 30 s, potem co 60–100 s, w pobliżu gracza. Napis mówi, jaka i w którym pokoju. Naraz leżą najwyżej 3. Poziom 2: 62%, 3: 24%, 4: 11%, 5: 3%. Speed i Jump mają 25% szansy na dłuższy czas, najczęściej 20 s (`POTKI` w `OczyLevelDane`).

## Nagroda
- **Czerwone plucie:** każdy strzał jest podwójny, czerwony i mocniejszy ([[Walka w nosie]]). Napis: „YOUR SPIT GOT AN UPGRADE!”.
Raz na gracza, prosto do ekwipunku. Stare potki zostają.
- 2 potki poziomu 3 i 1 poziomu 4 (zespół). Każda innej mocy: Speed, Jump, Health.
- 3% szansy, że zamiast poziomu 4 jest poziom 5 (zespół).
- Każda potka Speed i Jump może być wersją z dłuższym czasem (zespół). Szansa 25%, a najczęściej trafia się 20 s, najrzadziej 60 s (wybrał Claude).

## Wrogowie
| Bakteria | HP | Obrażenia | Jak często (na 8) |
| --- | --- | --- | --- |
| poziom 3 | 60 | 8 | 4 |
| oka (`oczowa`), nowa | 50 | 6 i na chwilę rozmazuje obraz | 3 |
| poziom 4 | 80 | 10 | 1 |

Naraz najwyżej 3 (w trzecim etapie 4), za każdego następnego gracza o 1 więcej.

## Do potwierdzenia (wybrał Claude)
- Kolejność i powody wydarzeń, kręcenie się w głowie po zamianie obrazu, procenty i częstość potek na podłodze, utwór muzyki.
- Tarcie oczu zamiast lekarza.
- Czerwone plucie zadaje 36 na strzał, średnio ok. 17% więcej niż przed oczami (29.12.2026, wcześniej 57,5, za mocno). Liczba: `PoOczach` w `NosWalkaDane`.
- Cień rosnący 12 s, ślizganie po łzach, miejsce i wygląd dwóch zamkniętych przejść.
Liczby, teksty, po 5 czopków na kolor, trzy misje, wydarzenia, siła strażnika, szansa na dłuższą potkę, rozmazanie obrazu po ugryzieniu, wygląd bakterii oka i to, że mrugnięcie przegania bakterie.

## Gdzie co jest
- `ReplicatedStorage.OczyLevelDane`: wszystkie liczby i teksty.
- `ServerScriptService.OczySerwer`, `StarterPlayerScripts.OczyKlient`, atrybuty w `ReplicatedStorage.OczyStan`.
- `Workspace.OczyLevel`: ekrany i światła, a w grze także czopki. Bakteria: `ReplicatedStorage.NosWzory.oczowa`. Buduje je `skrypty/oczy/LevelOczuBudowa.lua`.
- `skrypty/oczy/DrzwiGalki.lua` poprawia kolizję wejść do gałek. Uruchomić po każdym `BudowaOczu`.

## Błędy naprawione 29.12.2026
- Kto odrodził się w czasie fali łez, nie dostawał nagrody ani czerwonego plucia.
- Skończony level nie zaczynał się od nowa dla nowej osoby, jeśli w oczach stał ktoś inny.
- Po śmierci i teleporcie do oczu przez chwilę nie było ścian. Teraz powieki są zamknięte, aż się wczytają (2,5–7 s).
- Postać zbierała animacje do limitu 64 i zasypywała konsolę błędami, w całej grze: pusty skrypt `Animate` ([[Postać wirusa]]).

## Żeby wszystko się pojawiało
Mapa wczytuje się kawałkami (StreamingEnabled). `NosWalkaKlient` czeka na część bakterii tylko 10 s, więc bakteria utworzona daleko od gracza mogła zostać niewidzialna na zawsze. Tutaj ekrany, czopki i bakterie mają `ModelStreamingMode = Persistent`, czyli są u każdego od razu. W nosie i brzuchu tego jeszcze nie ma.

## Sprawdzone bez gry
Cały serwer przeszedł 5 prób na sucho z udawanym graczem, od wejścia do nagrody, bez błędów. Gracz, który nie robi uników, potrzebował ok. 18 minut (potem strażnik dostał jeszcze mniej HP: 1700). 20 000 losowań nagrody: poziom 5 w 2,8%, moce się nie powtarzają. Obejrzane w edytorze: ekran, czopek, bakterie, strażnik i stanowiska z obrazami. Nie sprawdzone: skrypt gracza w działaniu (napisy, kółka, zjeżdżanie, światło lekarza).
