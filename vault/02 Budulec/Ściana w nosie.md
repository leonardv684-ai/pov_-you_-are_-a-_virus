---
tags: [budulec, aktualne]
---
# Ściana w nosie

Podstawowy element ścian. Wygięty pionowy płat; postawione obok siebie dają pofałdowaną tkankę.

![[nos-sciany.jpg]]

| Cecha | Wartość |
| --- | --- |
| Nazwa w Studio | `Sciana w nosie` |
| Miejsce | `Workspace.Sciany` |
| Typ | UnionOperation |
| Liczba | 38 |
| Typowy rozmiar | 11,77 × 6,53 × 44,01 (Z bywa od 18,5 do 65,9) |
| Materiał | Ice, kolor RGB 163, 162, 165; przyczepność podniesiona ręcznie (2), bo sam Ice jest śliski |
| Tekstura | [[Tekstura ciała]] na 6 stronach |
| Fizyka | zakotwiczona, koliduje |

## Jak stawiamy łuk
- Kolejne płaty w łuku są obrócone względem siebie o **11°**.
- Wysokość ściany zmieniamy **długością Z**, a przekroju nie ruszamy.
- Cała komora nosa zajmuje mniej więcej X od -214 do -98, Z od 192 do 326.

## Rodzina elementów
- `Zjezdzalnia zyly`: ten sam przekrój jako rynna (18 szt. w `Sciany`) i jako połówki rury naczynia w `Workspace.Krwiobieg`, zobacz [[04 Krwiobieg]].
- `przejscie do gardla` (10 szt.)
- `Podloga w nosie` (1 szt.)
- `InnerBody` (77 szt.): proste płyty z tą samą teksturą, ściany w ustach.

## Na co uważać
- Między płatami widać wąskie szczeliny. Trzeba je zakryć zakładką albo [[Kulki|kulką]].
