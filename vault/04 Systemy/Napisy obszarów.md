---
tags: [system]
---
# Napisy obszarów

Duży napis z nazwą miejsca, po angielsku. Robi go `StarterPlayerScripts.ObszaryKlient` (kopia: `skrypty/obszary/ObszaryKlient.lua`).

| Kiedy | Napis |
| --- | --- |
| Start gry, [[01 Usta]] | YOU START HERE / THE MOUTH |
| Wejście do zamkniętego naczynia, [[04 Krwiobieg]] | NEW AREA UNLOCKED! / THE BLOODSTREAM |
| Wejście na podest w nosie, [[02 Nos]] | NEW AREA UNLOCKED! / THE NOSE |
| Wpadnięcie do płuca, [[03 Płuca]] | NEW AREA UNLOCKED! / THE LUNGS |

- Każdy napis pokazuje się raz na wejście do gry. Śmierć go nie powtarza, ponowne dołączenie do gry tak.
- Stoi 3,5 sekundy, poniżej środka ekranu, bo u góry są napisy faz z [[Walka w nosie]].
- To sam napis: niczego nie blokuje i nic nie zapisuje.
- Nos rozpoznaje po atrybucie gracza `WNosie`, krwiobieg po trasie z `KrwiobiegDane`, a płuca po prostopadłościanie wpisanym w skrypcie. Po przesunięciu płuc trzeba poprawić `PLUCA_MIN` i `PLUCA_MAX`.
- Nowy obszar: dopisać go w tabeli `OBSZARY` i w funkcji `obszar`.
