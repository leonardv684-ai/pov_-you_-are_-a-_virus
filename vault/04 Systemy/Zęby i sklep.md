---
tags: [system]
---
# Zęby i sklep

**Zęby (Teeth)** to waluta. Zbiera się je w ciele (`TeethCollect`, +1) i zapisuje w DataStore `Teeth`.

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
