---
tags: [gra]
---
# Przebieg rozgrywki

Odtworzone z obiektów i skryptów w miejscu „ludzkie ciało”. Kolejność jest wywnioskowana, nie była sprawdzana w teście gry. **Poprawcie, jeśli ma być inna.**

```mermaid
flowchart TD
  L[Lobby i winda] --> U[Usta: start]
  U --> M[Znajdź hak dentystyczny w jednej z 8 schowanych grud kamienia]
  M --> D[Zdrap kamień nazębny]
  D --> S[Podnieś miecz]
  S --> N[Nos: 5 faz wirusów]
  N --> I[Po fazie 5 wypada wykałaczka]
  I --> J[Wykałaczka pozwala podnieść język]
  J --> G[Droga do gardła]
  G --> P[Płuca: niska grawitacja]
```

1. **Hak dentystyczny** (`Dental Scraper`) jest wbity losowo w jedną z 8 schowanych grud kamienia nazębnego. Szukanie utrudniają bakterie: [[Bakterie w ustach]].
2. Hakiem zdrapuje się **kamień nazębny**, który zasłania drogę do krwiobiegu: [[Kamień nazębny]].
3. **Miecz** (`SwordToCollect`) zadaje 25 obrażeń.
4. W nosie jest **5 faz walki**: [[Walka w nosie]]. Zieloną kulką (przycisk ATTACK) gracz pluje w całej grze, od początku.
5. Po fazie 5 wypada **wykałaczka** (`Toothpick`).
6. Z wykałaczką w ręce można **podnieść język** i odsłonić dziurę do gardła, a potem go **zamknąć**.
7. Niżej są `puco 1`, `puco 2` i strefa niskiej grawitacji.

Szczegóły: [[Narzędzia]], [[Wrogowie]], [[Język]].
