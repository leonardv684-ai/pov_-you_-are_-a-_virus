---
tags: [ciało]
---
# Mapa ciała

Układ 20 regionów przejęty z [[Plan ciała AI]]. To punkt wyjścia: kolejność i liczbę regionów możemy dowolnie zmieniać.

## Trasa główna

```mermaid
flowchart TD
  U[01 Usta] -->|boczne przejście| N[02 Nos]
  N -->|zjazd na język| U
  U -->|gardło| P[03 Płuca]
  P --> K[04 Krwiobieg]
  K --> S[05 Serce]
  S --> Z[06 Żołądek]
  Z --> NE[07 Nerki]
  NE --> R[08 Ręce i dłonie]
  R -->|klawisz RUN| L[09 Nogi i stopy]
  L -->|winda w kręgosłupie| M[10 Mózg]
  N -.-> O[11 Oczy]
  N -.-> UW[12 Ucho wewnętrzne]
  Z -.-> W[13 Wątroba]
  Z -.-> T[14 Trzustka]
  Z -.-> J[15 Jelita]
  Z -.-> SL[16 Śledziona]
  L -.-> SK[17 Szpik kostny]
  R -.-> MI[18 Mięśnie]
  R -.-> SO[19 Skóra]
  K -.-> WC[20 Węzły chłonne]
```

Linia ciągła to trasa główna, przerywana to odnogi poboczne z powrotem do tego samego miejsca.

## Regiony

| Nr | Region | Typ | Stan |
| --- | --- | --- | --- |
| 01 | [[01 Usta]] | główna | w budowie |
| 02 | [[02 Nos]] | główna | **aktualna praca** |
| 03 | [[03 Płuca]] | główna | zaczęty |
| 04 | [[04 Krwiobieg]] | główna | osobny poziom AI |
| 05 | [[05 Serce]] | główna | do zrobienia |
| 06 | [[06 Żołądek]] | główna | do zrobienia |
| 07 | [[07 Nerki]] | główna | do zrobienia |
| 08 | [[08 Ręce i dłonie]] | główna | do zrobienia |
| 09 | [[09 Nogi i stopy]] | główna | do zrobienia |
| 10 | [[10 Mózg]] | finał | do zrobienia |
| 11 | [[11 Oczy]] | poboczna | samo wejście |
| 12 | [[12 Ucho wewnętrzne]] | poboczna | do zrobienia |
| 13 | [[13 Wątroba]] | poboczna | do zrobienia |
| 14 | [[14 Trzustka]] | poboczna | do zrobienia |
| 15 | [[15 Jelita]] | poboczna | wnętrze gotowe, bez zadań |
| 16 | [[16 Śledziona]] | poboczna | do zrobienia |
| 17 | [[17 Szpik kostny]] | poboczna | do zrobienia |
| 18 | [[18 Mięśnie]] | poboczna | do zrobienia |
| 19 | [[19 Skóra]] | poboczna | do zrobienia |
| 20 | [[20 Węzły chłonne]] | poboczna | do zrobienia |

## Sposoby podróży z planu AI
- **Rampa**: zwykłe przejście pieszo.
- **Zjeżdżalnia**: nos → język (tylko w jedną stronę), gardło → płuca.
- **Rura**: przejazd w świetlistej kapsule między organami.
- **Winda**: kręgosłup, z kolan do mózgu.
- **Klawisz RUN**: duży przycisk na dłoni, który otwiera trasę do nóg.
