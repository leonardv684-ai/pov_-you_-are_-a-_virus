---
tags: [system, aktualne]
---
# Bakterie w ustach

Gdy gracz szuka haka dentystycznego w [[01 Usta|ustach]], przeszkadzają mu dobre bakterie z nosa ([[Walka w nosie]]). Ten sam wygląd, HP i obrażenia.

| Bakteria | HP | Obrażenia | Jak często |
| --- | --- | --- | --- |
| niebieska (poziom 1) | 20 | 4 | zwykle |
| żółta (poziom 2) | 40 | 7 | co 4–6 sztuk, najwyżej jedna naraz |

## Jak to działa
- Pierwsza wychodzi z podłogi ok. 6 s po starcie, następne co 4 s, najwyżej 4 naraz. Każdy następny gracz szukający haka to +50%.
- Wychodzą 18–38 studów od gracza, w miejscu, z którego go widać, i omijają kulki, zęby i ściany.
- Zabija się je przyciskiem ATTACK.
- Kto znalazł hak, ma spokój do końca, także po śmierci. Gdy nikt już nie szuka albo [[Kamień nazębny]] jest zdrapany, pozostałe bakterie pękają.
- Po odrodzeniu jest 6 s spokoju.

## Gdzie to jest
- Liczby: `ReplicatedStorage.NosWalkaDane`, tabela `SKROBAK`. HP i obrażenia są wspólne z nosem (`WIRUSY`).
- Skrypty: `SkrobakBakterieSerwer`, `BakterieRuch` w ServerScriptService. Kopie: `skrypty/usta/`. Wygląd rysuje `NosWalkaKlient`.

## Do sprawdzenia w grze
- [ ] Czy bakterii nie jest za dużo ani za mało
- [ ] Czy żółte pojawiają się od czasu do czasu
- [ ] Czy znikają po podniesieniu haka
- [ ] Czy nie przechodzą przez kulki i zęby
- [ ] We dwóch: jeden ma hak, drugi jeszcze szuka

## Do potwierdzenia (wybrał Claude)
Liczba bakterii, przerwy, częstość żółtych i to, że znikają po znalezieniu haka.
