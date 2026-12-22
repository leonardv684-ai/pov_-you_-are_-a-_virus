---
tags: [region]
numer: 01
id: Mouth
typ: główna
status: w budowie
---
# 01 Usta

**Skąd:** start gry
**Dokąd:** [[02 Nos]] (boczne przejście w górę), [[03 Płuca]] (zjazd gardłem)
**Wysokość podłogi w planie AI:** Y = 868 (stopy = 0, czubek głowy ≈ 1000)

## Co było w planie AI
- Jama ustna z dwoma rzędami po 12 zębów i językiem, na który wchodzi się rampami.
- Boczne przejście do nosa: krótka rampa w górę, potem mostek nad policzkiem.
- **Deski** blokujące przejście do nosa, do rozbicia.

## Stan w naszej grze
Zbudowane i grywalne, dużo lepsze niż w planie: 18 zębów, ruchomy język, [[Kulki]] jako podłoże i sufit, [[Kamień nazębny]] do zdrapania hakiem dentystycznym. Szczegóły: [[Przebieg rozgrywki]], [[Język]].

**Muzyka:** w ustach gra „Sneaky Peek”, ta sama co w [[03 Płuca|płucach]], a po wyjściu cichnie. Każdy słyszy ją tylko u siebie. Utwór i głośność (0,3): `StarterPlayerScripts.UstaMuzyka`, kopia w `skrypty/usta/`. „I Spy” odrzucone po teście (dziwne „oi oi”).

**Podłoga:** `Workspace.glowna podloga` to jedna duża unia. W grze było widać dziurę pod miejscem startu, choć gracz na niej stał: bryła jest pełna, więc prawdopodobnie gra gubiła jej trójkąty przy uproszczonym rysowaniu (błędu nie udało się wywołać w edytorze). Dlatego unia ma `RenderFidelity = Precise`, a w środku niej leżą 4 zwykłe płyty z tą samą teksturą (`Workspace.Plyty podlogi`, bez kolizji, otwór gardła zostaje wolny). Czeka na test.

## Nasze pomysły
- _(dopisujemy tutaj)_

Powiązane: [[Mapa ciała]] · [[Ściana w nosie]] · [[Kulki]] · [[Tekstura ciała]]
