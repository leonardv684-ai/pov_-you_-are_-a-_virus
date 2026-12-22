---
tags: [system]
---
# Level w brzuchu: „The Gum”

Zbudowany 22.12.2026, **czeka na test**. Miejsce: [[06 Żołądek]].

**Cel (decyzja zespołu):** chcemy zarazić jelita, ale połknięta guma do żucia zatkała wejście. Trzeba zrobić super kwas i ją rozpuścić.

## Przebieg
1. Gracz zbiera 6 składników i wlewa je do jeziora (`05 jezioro kwasu`). **Niesie tylko jeden naraz**, więc musi wracać. Każde doniesienie daje pełne HP, a jezioro zmienia kolor.
2. Po 3. składniku: napis, że człowiek poszedł do McDonald's i zjadł 1000 Big Maców. 40 sekund **deszczu burgerów** z licznikiem.
3. Po 6. składniku jezioro to super kwas. Gracz nabiera 12 strzałów i pluje w gumę w `10 odzwiernik`. Zwykłe plucie nic jej nie robi. Guma rzuca klejącymi balonami.
4. Guma pęka, zwieracz się otwiera, za nim krótki tunel z napisem „THE INTESTINES, COMING SOON” ([[15 Jelita]]).

| Składnik | Pokój |
| --- | --- |
| zielony kwas | 6, labirynt |
| pomarańczowy kwas | 3, gruczoły |
| fioletowy kwas | 7, dolna sala |
| cytryna | 2, kopuła |
| papryczka | 9, wrzód |
| cola | 8, dołki |

Kto zginie z rzeczą w rękach, traci ją, a ona wraca na swoje miejsce po 4 s.

## Przeszkody
- **Wirusy:** głównie poziom 2, co ósmy to poziom 3. Najwyżej 3 naraz, +1 za każdego następnego gracza. W czasie deszczu nowe nie wychodzą.
- **Wirus żołądkowy** (nowy, 50 HP, wzór `NosWzory.zoladkowy`): trzyma się z daleka i pluje kwasem. Zostaje po nim parząca kałuża.
- **Spadające jedzenie:** co 6 s, najpierw widać cień.

## Skrypty (`skrypty/brzuch`)
- `BrzuchDane`: wszystkie liczby, miejsca i teksty. **Trudność i nazwy marek zmienia się tylko tutaj.**
- `BrzuchSerwer`, `BrzuchKlient`: działanie i wygląd.
- `LevelBudowa`: kolory basenów, guma, tunel, modele. Uruchamia się w Studio po `WykonczenieBrzucha`, można powtarzać.
- `NosWalkaSerwer`: model z atrybutem `TylkoSuper` rani tylko super kwas.
- Panel twórcy, SKIP ROOM / PHASE: najpierw gotowy super kwas (bez deszczu burgerów), potem koniec gumy.
- Ukończony level zaczyna się od nowa 25 s po wyjściu wszystkich z brzucha.

## Do sprawdzenia w grze
- [ ] Branie, niesienie i wlewanie, próba wzięcia drugiej rzeczy
- [ ] Śmierć z rzeczą w rękach: czy wraca na miejsce
- [ ] Cienie, jedzenie i deszcz burgerów, też na telefonie
- [ ] Wirusy 2 i 3 oraz wirus żołądkowy: czy nie jest za trudno
- [ ] Guma: zwykły strzał, super kwas, klejące balony, pęknięcie i tunel
- [ ] Gra we dwóch lub więcej

## Do potwierdzenia (wybrał Claude)
Lista i miejsca składników, wszystkie liczby, wygląd wirusa żołądkowego i kolory basenów. Prawdziwe nazwy „McDonald's” i „Big Mac” to cudze marki, może trzeba będzie je zmienić.
