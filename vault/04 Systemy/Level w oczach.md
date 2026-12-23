---
tags: [system, level]
status: zbudowany, czeka na test
---
# Level w oczach: „Make them see things”

Miejsce: [[11 Oczy]]. Zespół wybrał pomysł 23.12.2026: ekran, kradzież kolorów, mruganie i łzy na koniec, do tego nowa dobra bakteria oka oraz bakterie poziomu 3 i czasem 4.

## Przebieg
1. **Kradzież kolorów:** 4 czerwone czopki, potem 4 zielone, potem 4 niebieskie, każdy w innym, losowym pokoju. Trzeba przytrzymać „Rip out”. Po każdym etapie ten kolor znika ze świata, a na końcu wszystko jest szare.
2. **Straszenie:** w obu gałkach zapala się światło ze źrenicy. Kto w nie wejdzie, na ekranie pojawia się jego cień jako potwór.
3. **Łzy:** woda się podnosi i niesie wszystkich przez kanał łzowy do nosa.
4. **Koniec:** znika `Workspace.Brzuch."zapora do jelit"`, czyli droga do [[15 Jelita|jelit]] jest otwarta dla całego serwera. Gracz dostaje atrybut `PrzeszedlOczy`.

- **Ekran** na tylnej ścianie obu gałek pokazuje do góry nogami to, na co patrzy człowiek.
- **Mrugnięcie** co 45–65 s, tylko w czasie szukania czopków: napis ostrzega 3 s wcześniej, robi się ciemno i każdy ląduje w innym pokoju. Bakterie wtedy znikają.
- **Podpowiedzi:** u góry widać, w którym pokoju jest najbliższy czopek, a po 40 s bez postępu znacznik widać przez ściany.
- Po śmierci w oczach gracz wraca do sali nerwów z tarczą na 6 s.

## Wrogowie
| Bakteria | HP | Obrażenia | Jak często (na 8) |
| --- | --- | --- | --- |
| poziom 3 | 60 | 8 | 4 |
| oka (`oczowa`), nowa | 50 | 6 i na chwilę rozmazuje obraz | 3 |
| poziom 4 | 80 | 10 | 1 |

Naraz najwyżej 3 (w trzecim etapie 4), za każdego następnego gracza o 1 więcej.

## Do potwierdzenia (wybrał Claude)
Liczby, teksty, po 4 czopki na kolor, rozmazanie obrazu po ugryzieniu, wygląd bakterii oka i to, że mrugnięcie przenosi gracza.

## Gdzie co jest
- `ReplicatedStorage.OczyLevelDane`: wszystkie liczby i teksty.
- `ServerScriptService.OczySerwer`, `StarterPlayerScripts.OczyKlient`, atrybuty w `ReplicatedStorage.OczyStan`.
- `Workspace.OczyLevel`: ekrany i światła, a w grze także czopki. Bakteria: `ReplicatedStorage.NosWzory.oczowa`. Buduje je `skrypty/oczy/LevelOczuBudowa.lua`.
- `skrypty/oczy/DrzwiGalki.lua` poprawia kolizję wejść do gałek. Uruchomić po każdym `BudowaOczu`.
- SKIP z panelu twórcy kończy po kolei etapy: [[Teleport do leveli]].

## Żeby wszystko się pojawiało
Mapa wczytuje się kawałkami (StreamingEnabled). `NosWalkaKlient` czeka na część bakterii tylko 10 s, więc bakteria utworzona daleko od gracza mogła zostać niewidzialna na zawsze. Tutaj ekrany, czopki i bakterie mają `ModelStreamingMode = Persistent`, czyli są u każdego od razu. W nosie i brzuchu tego jeszcze nie ma.

## Sprawdzone bez gry
Cały serwer przeszedł próbę na sucho z udawanym graczem, od wejścia do otwarcia jelit. Do wszystkich 88 miejsc czopków, świateł i przednich komór da się dojść. Nie sprawdzone: wygląd i skrypt gracza w działaniu.
