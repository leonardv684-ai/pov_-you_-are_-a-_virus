---
tags: [gra]
---
# Przebieg rozgrywki

Odtworzone z obiektów i skryptów w miejscu „ludzkie ciało”. Kolejność jest wywnioskowana, nie była sprawdzana w teście gry. **Poprawcie, jeśli ma być inna.**

```mermaid
flowchart TD
  L[Lobby i winda] --> U[Usta: start]
  U --> M[Znajdź młotek w jednym z 11 miejsc]
  M --> D[Rozbij deski]
  D --> S[Podnieś miecz]
  S --> N[Nos: walka z wirusem lvl 2]
  N --> I[Wirus upuszcza wykałaczkę]
  I --> J[Wykałaczka pozwala podnieść język]
  J --> G[Droga do gardła]
  G --> P[Płuca: niska grawitacja]
```

1. **Młotek** pojawia się losowo w jednym z 11 punktów (`PozycjeMlotka`).
2. **Deski** (`deska`, 3 sztuki) rozbija się młotkiem.
3. **Miecz** (`SwordToCollect`) zadaje 25 obrażeń.
4. **Wirus lvl 2** w nosie ma 100 HP, czyli 4 trafienia mieczem.
5. Po jego śmierci na miejscu walki wypada **wykałaczka** (`Toothpick`).
6. Z wykałaczką w ręce można **podnieść język** i odsłonić dziurę do gardła, a potem go **zamknąć**.
7. Niżej są `puco 1`, `puco 2` i strefa niskiej grawitacji.

Szczegóły: [[Narzędzia]], [[Wrogowie]], [[Język]].
