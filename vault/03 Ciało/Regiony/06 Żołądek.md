---
tags: [region]
numer: 06
id: Stomach
typ: główna
status: zaczęty
---
# 06 Żołądek

**Skąd:** [[05 Serce]]
**Dokąd:** [[07 Nerki]], odnogi: [[08 Ręce i dłonie]], [[13 Wątroba]], [[14 Trzustka]], [[15 Jelita]], [[16 Śledziona]]
**Wysokość podłogi w planie AI:** Y = 540 (stopy = 0, czubek głowy ≈ 1000)

## Co było w planie AI
- Największe skrzyżowanie: cztery odnogi poboczne.
- Przełyk u góry, platformy z jedzenia.

## Stan w naszej grze
**Wnętrze zbudowane** (22.12.2026, czeka na test): 10 połączonych pomieszczeń w `Workspace.Brzuch`, a w nich level „The Gum”: [[Level w brzuchu]]. Wejście: [[Przejście do brzucha]].

| Pokój | Co w nim jest | Dokąd dalej |
| --- | --- | --- |
| `01 wpust` | mała sala za napisem STOMACH | 2, 3, 4 |
| `02 dno zoladka` | wysoka kopuła z bąblami gazu | 1, 5 |
| `03 gruczoly` | gruczoły zwisają z sufitu | 1, 6 |
| `04 trzon` | największa sala, rampa w dół | 1, 5, 6, 7 |
| `05 jezioro kwasu` | jezioro z wyspami, tu miesza się super kwas | 2, 4, 8 |
| `06 labirynt fald` | ściany z płatów | 3, 4, 9 |
| `07 przedodzwiernik` | dolna sala | 4, 8, 9, 10 |
| `08 dolki` | 5 wnęk w ścianach | 5, 7 |
| `09 wrzod` | krater w podłodze | 6, 7 |
| `10 odzwiernik` | guma i zwieracz, za nimi droga do [[15 Jelita\|jelit]] | 7 |

- **Dwa przejścia do [[08 Ręce i dłonie|rąk]]** (29.12.2026, czeka na test): patrząc od wejścia, z Great Hall w prawo i na koniec `05 jezioro kwasu` jest **prawa ręka**, a w lewo i na koniec `06 labirynt fald` **lewa ręka** (miejsca podał zespół). To tunele zakończone zamkniętą komorą, otwarte od razu. Poprzednie, w salach 02 i 03, są usunięte. Model: `Workspace.Brzuch."przejscia do rak"`, skrypt `PrzejsciaDoRak`. Jedzenie i wydarzenia omijają tunele, ale wirusy mogą tam wejść. Kopia ścian sprzed zmiany: `ServerStorage."Sciany brzucha przed rekami (kopia)"`.
- Podłogi na wysokościach -320, -333, -346 i -358. Wszędzie prowadzą rampy, więc da się też wrócić.
- Każdy pokój to osobny model: `sciana`, `podloga`, `faldy` (bez kolizji), `kulki`, `swiatlo`. Rampy i wieńce są w `przejscia`.
- Fałdy to teraz gładkie, wijące się wałki (`falda`, bez kolizji), a nie kanciaste płaty. Z płatów [[Ściana w nosie]] zostały ściany labiryntu, reszta to [[Kulki]].
- Kolory według zdjęcia anatomicznego: każdy pokój ma własny odcień różu, brzoskwini albo bordo, światło jest prawie białe, na ścianach leży [[Tekstura ciała]].
- **Kwasy żołądkowe** (ozdoba, nie parzą; kwasy do zbierania są w małych kałużach): `Brzuch.kwasy`, każdy w innym kolorze, 10 jeziorek w pokojach 2, 3, 4, 6, 7, 8 i 10, do tego bąble i strużki przy głównym jeziorze i kwas w kraterze. Płyn nie ma kolizji, wchodzi się do niecki.
- **Muzyka:** własna, inna niż w płucach, `BrzuchMuzyka` („Out After Dark”, wersje Strings Only i Underscore na zmianę: ciche, skradające się smyczki. „Drifting Sky (a)” i „Reasoning Mystery” odrzucone po teście, brzmiały jak wesołe miasteczko).
- Kto zginie, wraca do tego samego pokoju. Nazwy pokoi, zakresy i miejsca odrodzenia: `PlucaDane.BRZUCH`.
- Budowa, w tej kolejności: `BudowaBrzucha`, `WygladBrzucha`, `KwasyBrzucha`, `FaldyBrzucha`, `WykonczenieBrzucha`, `PrzejsciaDoRak`, `LevelBudowa`, `LevelBudowa2`, `WypelnienieScian` (w `skrypty/brzuch`). **Ponowne uruchomienie kasuje cały `Workspace.Brzuch`**, razem z dołożonymi zadaniami.
- **Wypełnienie ścian** (29.12.2026, czeka na test): `Brzuch.wypelnienie`, ok. 3500 niewidzialnych litych klocków za ścianami i pod podłogami, żeby wirus nie utykał w środku. Po każdej zmianie ścian, podłóg albo przejść trzeba dopisać nowe otwory w `WypelnienieScian` i uruchomić go jeszcze raz, inaczej w nowym przejściu stanie niewidzialna ściana.
- Stara pusta sala: `ServerStorage."Stary zoladek (kopia)"`.

### Do sprawdzenia w grze
- [ ] Wejście z przełyku do sali 1 i powrót do smugi WAY OUT
- [ ] Rampy w górę i w dół, wszystkie 10 pokoi
- [ ] Odrodzenie w brzuchu
- [ ] Jasność i płynność na telefonie (ok. 5200 części)
- [ ] Muzyka: czy pasuje i czy cichnie ta z płuc
- [ ] Wchodzenie do jeziorek kwasu i wychodzenie z nich

### Do potwierdzenia (wybrał Claude)
Podział na te 10 pokoi, angielskie nazwy na ekranie, kolory i rozmieszczenie kwasów, wybór muzyki (po opisie i pomiarze brzmienia, bez słuchania).

## Nasze pomysły
- _(dopisujemy tutaj)_

Powiązane: [[Mapa ciała]] · [[Ściana w nosie]] · [[Kulki]] · [[Tekstura ciała]]
