---
tags: [system, aktualne]
---
# Przejście do brzucha

Droga z [[03 Płuca|płuc]] do [[06 Żołądek|żołądka]]. Samego żołądka jeszcze nie ma, na dole czeka **zamknięta brama**. Wszystko to prawdziwe przejścia, **bez teleportów**.

## Jak to działa
Przełyk biegnie między płucami jako pionowy szyb.
1. Na początku otwarte jest tylko płuco 1. Rura z gardła do płuca 2 jest zatkana (napis „LOCKED”).
2. Po zakażeniu płuca 1 kaszel rozrywa ścianę w pokoju 5. Gracz wchodzi w dziurę i trafia do szybu, a po skoku wiatr niesie go do holu płuca 2 („UP TO LUNG 2”). Otwiera się też rura z gardła do płuca 2.
3. Po zakażeniu płuca 2 przychodzi największy kaszel. Dziura w pokoju 5 prowadzi do tego samego szybu, ale jego dno już pękło, więc zjeżdża się do bramy żołądka.
4. Potem otwory w holach obu płuc zostają otwarte do końca działania serwera i też prowadzą w dół, do brzucha.

- Powrót: smuga „WAY OUT, Jump here!” z boku komory z bramą niesie szybem w górę do ust.
- Kto zginie w szybie, wraca na jego dno, a po otwarciu drogi do komory z bramą.
- Zamki są wspólne dla całego serwera: gdy ktoś zakazi płuco 1, płuco 2 otwiera się dla wszystkich.

## Gdy powstanie żołądek
Usunąć z `Workspace.Przelyk` części o nazwie `brama`, wyciąć za nimi otwór w ścianie `przelyk` i budować dalej w stronę +X.

## Gdzie to jest
- `Workspace.Przelyk`: `przelyk` (zjazd), `szyb` (szyb i 4 tunele), `dno` (pęka po obu płucach).
- `Workspace.Pluca.level`: `wyjscie 1/2`, `wyrwa 1/2` (otwory zakryte częścią `blona`), `rura 2 zamknieta`. Otwory są wycięte w ścianach `puco 1/2`.
- Skrypty: `PlucaSerwer` (`ustawZamki`, `ustawZatyczke`), `PlucaKlient`, miejsca w `PlucaDane`.
- Do testu bez przechodzenia płuc: przycisk WAY TO STOMACH w [[Teleport do leveli|panelu]].

## Do sprawdzenia w grze
- [ ] Rura do płuca 2: zamknięta na początku, gracz zsuwa się do płuca 1 i nie blokuje się na zatyczce
- [ ] Płuco 1 → dziura → wiatr → płuco 2
- [ ] Płuco 2 → dziura → zjazd do bramy, bez zacinania
- [ ] Powrót do ust i odrodzenie

## Do potwierdzenia (wybrał Claude)
Kaszel jako powód otwarcia, przełyk jako droga, wygląd bramy, napisy, otwory w holach.
