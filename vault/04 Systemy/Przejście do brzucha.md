---
tags: [system, aktualne]
---
# Przejście do brzucha

Droga z [[03 Płuca|płuc]] do [[06 Żołądek|żołądka]]. Na dole jest jedno otwarte wejście z napisem „STOMACH”, a za nim 10 pokoi żołądka. Wszystko to prawdziwe przejścia, **bez teleportów**.

## Jak to działa
Przełyk biegnie między płucami jako pionowy szyb.
1. Na początku otwarte jest tylko płuco 1. Rura z gardła do płuca 2 jest zatkana (napis „LOCKED”).
2. Po zakażeniu płuca 1 kichnięcie rozrywa ścianę w pokoju 5. Gracz wchodzi w dziurę i trafia do szybu, a po przytrzymaniu przycisku wiatr niesie go do holu płuca 2 („UP TO LUNG 2”). Otwiera się też rura z gardła do płuca 2. Dziura w holu płuca 2 otwiera się tylko na czas tego lotu, u lecącego gracza, i zaraz się zamyka. Dno szybu jest wtedy cały czas zamknięte.
3. Po zakażeniu płuca 2 przychodzi największe kichnięcie. Dziura w pokoju 5 prowadzi do tego samego szybu, ale jego dno już pękło, więc spada się prosto na dół, przed wejście do żołądka. Niczego nie trzeba szukać.
4. Na dół prowadzi jedna droga, przez płuco 2. Kto wrócił do góry, wchodzi dziurą w holu płuca 2 (napis „TO THE STOMACH”). Otwiera się ona na stałe dopiero po zakażeniu płuca 2 i zostaje otwarta do końca działania serwera. Otwór w holu płuca 1 zostaje zamknięty.
5. Szyb łączy się z rurą gardła prawdziwym otworem (`zejscie`). Otwiera się tylko w czasie lotu do ust, u lecącego gracza.

- Powrót: smuga „WAY OUT” (przytrzymać przycisk) z boku dolnej komory niesie szybem w górę do ust.
- Kto zginie w szybie, wraca na jego dno, a po otwarciu drogi do dolnej komory.
- Zamki są wspólne dla całego serwera: gdy ktoś zakazi płuco 1, płuco 2 otwiera się dla wszystkich.

## Żołądek
Stoi w `Workspace.Brzuch`, w miejscu dawnej pustej sali: [[06 Żołądek]].

## Gdzie to jest
- `Workspace.Przelyk`: `przelyk` (zjazd), `szyb` (szyb i 4 tunele), `dno` (pęka po obu płucach).
- `Workspace.Pluca.level`: `wyjscie 1/2`, `wyrwa 1/2` (otwory zakryte częścią `blona`), `rura 2 zamknieta`, `zejscie` (otwór między szybem a rurą gardła). Otwory są wycięte w ścianach `puco 1/2`.
- Skrypty: `PlucaSerwer` (`ustawZamki`, `ustawZatyczke`), `PlucaKlient`, miejsca w `PlucaDane`.
- Do testu bez przechodzenia płuc: Esophagus w zakładce Teleport w [[Panel admina|panelu admina]].

## Do sprawdzenia w grze
- [ ] Rura do płuca 2: zamknięta na początku, gracz zsuwa się do płuca 1 i nie blokuje się na zatyczce
- [ ] Płuco 1 → dziura → wiatr → płuco 2
- [ ] Dziura w holu płuca 2: zamknięta po przylocie, otwarta po zakażeniu płuca 2
- [ ] Płuco 2 → dziura → zejście na dół, bez zacinania
- [ ] Powrót do ust i odrodzenie

## Do potwierdzenia (wybrał Claude)
Kichnięcie jako powód otwarcia, przełyk jako droga, napisy, otwory w holach.
