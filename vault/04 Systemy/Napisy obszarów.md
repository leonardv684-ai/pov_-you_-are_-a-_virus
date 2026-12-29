---
tags: [system]
---
# Napisy obszarów

Duży napis z nazwą miejsca, po angielsku. Robi go `StarterPlayerScripts.ObszaryKlient` (kopia: `skrypty/obszary/ObszaryKlient.lua`).

| Kiedy | Napis |
| --- | --- |
| Start gry, [[01 Usta]] | THE MOUTH / FIND THE DENTAL SCRAPER / WHILE THE TINY GOOD BACTERIA TRY TO HUNT YOU |
| Podniesienie haka | YOU FOUND THE DENTAL SCRAPER! / SCRAPE OFF THE TARTAR / IT BLOCKS THE WAY TO THE BLOODSTREAM |
| Wejście do zamkniętego naczynia, [[04 Krwiobieg]] | NEW AREA UNLOCKED! / THE BLOODSTREAM / GO AGAINST THE FLOW TO REACH THE NOSE |
| Wejście na podest w nosie, [[02 Nos]] | NEW AREA UNLOCKED! / THE NOSE |
| Pierwsza wykałaczka w ekwipunku, żeby gracz wiedział, co dalej | YOU GOT THE TOOTHPICK! / RAISE THE TONGUE / GO BACK TO THE MOUTH AND HOLD THE TOOTHPICK NEXT TO THE TONGUE |
| Wpadnięcie do płuca, [[03 Płuca]] | NEW AREA UNLOCKED! / THE LUNGS |
| Wejście do żołądka, [[06 Żołądek]] | NEW AREA UNLOCKED! / THE STOMACH |
| Tunel za kamieniem na górze nosa, [[11 Oczy]] | NEW AREA UNLOCKED! / THE EYES |

- Każdy napis pokazuje się raz na wejście do gry. Śmierć go nie powtarza, ponowne dołączenie do gry tak.
- Gdy [[Kamień nazębny]] jest już zdrapany, na starcie jest YOU START HERE / THE MOUTH.
- Stoi 3,5 sekundy (zadania 6 sekund), poniżej środka ekranu, bo u góry są napisy faz z [[Walka w nosie]].
- To sam napis: niczego nie blokuje i nic nie zapisuje.
- Nos rozpoznaje po atrybucie gracza `WNosie`, krwiobieg po trasie z `KrwiobiegDane`, a płuca po prostopadłościanie wpisanym w skrypcie. Po przesunięciu płuc trzeba poprawić `PLUCA_MIN` i `PLUCA_MAX`.
- Nowy obszar: dopisać go w tabeli `OBSZARY` i w funkcji `obszar`.
