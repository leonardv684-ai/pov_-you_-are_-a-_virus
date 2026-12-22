---
tags: [system, aktualne]
---
# Przejście do brzucha

Droga z [[03 Płuca|płuc]] do [[06 Żołądek|żołądka]]. Samego żołądka jeszcze nie ma, na dole czeka **zamknięta brama**.

## Jak się otwiera
1. Trzeba przejść [[Level w płucach|oba płuca]].
2. Po drugim płucu jest jeszcze jeden, największy kaszel („THE BIGGEST COUGH EVER!”).
3. Kaszel rozrywa ścianę („THE COUGH TORE A HOLE!”). Naczynie w pokoju 5 świeci na pomarańczowo i prowadzi do przełyku, a nie do ust.
4. Świecąca dziura zostaje też w holu obu płuc do końca działania serwera, więc nie trzeba robić płuc jeszcze raz.

## Przełyk
- Zjeżdżalnia (ok. 7 s) kończy się małą komorą z bramą.
- Powrót: smuga „WAY OUT, Jump here!” z boku komory niesie w górę do ust, tak jak w płucach.
- Kto tam zginie, wraca do komory na dole.

## Gdy powstanie żołądek
Usunąć z `Workspace.Przelyk` części o nazwie `brama`, wyciąć za nimi otwór w ścianie `przelyk` i budować dalej w stronę +X.

## Gdzie to jest
- `Workspace.Przelyk`, wzory dziur: `ReplicatedStorage.PlucaWzory` („wyrwa 1”, „wyrwa 2”), liczby: koniec `PlucaDane`.
- Skrypty: `PlucaSerwer` (`otworzDroge`, `uciekl`) i `PlucaKlient`.
- Do testu bez przechodzenia płuc: przycisk WAY TO STOMACH w [[Teleport do leveli|panelu]].

## Do sprawdzenia w grze
- [ ] Drugi kaszel i wejście w świecące naczynie
- [ ] Dziury w holach
- [ ] Zjazd: czy gracz się nie blokuje
- [ ] Powrót do ust i odrodzenie na dole

## Do potwierdzenia (wybrał Claude)
Kaszel jako powód otwarcia, przełyk jako droga, wygląd bramy, napisy, dziury zostające w holach.
