---
tags: [system]
---
# Level w brzuchu: „The Gum”

Zbudowany 22.12.2026, tego samego dnia przerobiony po teście. **Nowa wersja czeka na test.** Miejsce: [[06 Żołądek]].

**Cel (decyzja zespołu):** chcemy zarazić jelita, ale połknięta guma do żucia blokuje przejście. Napis na początku to mówi. Trzeba zrobić super kwas i rozpuścić gumę. Level ma trwać ok. 25 minut.

## Przebieg
1. **4 rundy po 3 kwasy.** Kwasy są w 35 małych kałużach schowanych za garbami przy ścianach (`BrzuchLevel.Kaluze`). Kolory losują się na początku. Przepis na ekranie pokazuje tylko kolory. Po 80 s bez postępu pojawia się strzałka do najbliższej potrzebnej kałuży.
2. **Kwas bierze się do buzi**, tylko jeden naraz, i wypluwa do dużego jeziora (`05 jezioro kwasu`): przyciskiem przy jeziorze albo zwykłym pluciem. Daje to pełne HP.
3. **Po każdej rundzie jezioro wrze 60 s** i trzeba przetrwać: więcej wirusów, a po 2. rundzie deszcz burgerów z McBurgers z licznikiem do 1000.
4. **Guma:** 12 strzałów super kwasem na jedno nabranie, HP 2400, przy 66% i 33% robi się zła. Zwykłe plucie nic jej nie robi.
5. Guma pęka, otwiera się tunel z napisem „THE INTESTINES, COMING SOON” ([[15 Jelita]]).

Żadnych innych przedmiotów do noszenia nie ma. Duże baseny są tylko ozdobą.

## Wydarzenia (co ok. 35 s, losowo, bez powtórek)
| Nazwa | Co się dzieje |
| --- | --- |
| `woda` | zalana podłoga, wolniejszy krok, wodospady z sufitu |
| `napoj` | bąble wybuchają pod nogami i wyrzucają w górę |
| `chili` | spadają papryczki i zostawiają ogień |
| `bekniecie` | wiatr rzuca graczem |
| `czkawka` | wszyscy podskakują |
| `tabletka` | wielka tabletka w dużej sali truje wirusy, trzeba ją rozwalić pluciem |
| `rojowisko` | dużo wirusów naraz |
| `obiad` | dużo jedzenia naraz |
| `lod` | kostki lodu spowalniają |

## Wrogowie i jedzenie
- Wirusy 2 i 3 są teraz szybsze od gracza (18 i 19, gracz 16), rzucają się przy ugryzieniu i mają więcej HP niż w nosie. Trójka jest co ósma.
- **Wirus żołądkowy** pluje 3 kulami kwasu, pierwsza leci tam, gdzie gracz zaraz będzie.
- Jedzenie jest duże, spada szybko i **bez cienia**, 60% leci prosto w gracza. Rozpada się na kawałki.

## Skrypty (`skrypty/brzuch`)
- `BrzuchDane`: wszystkie liczby, miejsca i teksty. **Trudność zmienia się tylko tutaj.**
- `BrzuchSerwer`, `BrzuchKlient`: działanie i wygląd.
- `LevelBudowa`, potem `LevelBudowa2` (jedzenie, tabletka, kałuże): uruchamia się w Studio. `LevelBudowa` kasuje kałuże, więc zawsze trzeba puścić też `LevelBudowa2`.
- `NosWalkaSerwer`: model z atrybutem `TylkoSuper` rani tylko super kwas.
- Panel twórcy, SKIP ROOM / PHASE: kończy rundę, potem wrzenie, na końcu gumę.
- Ukończony level zaczyna się od nowa 25 s po wyjściu wszystkich z brzucha.

## Do sprawdzenia w grze
- [ ] Ile naprawdę trwa level (25 minut to szacunek)
- [ ] Czy kałuże da się znaleźć, branie do buzi i wypluwanie
- [ ] Czy wirusy trafiają i czy nie jest za trudno
- [ ] Spadające jedzenie bez cienia
- [ ] Każde z 9 wydarzeń, wyrzucanie w górę i wiatr
- [ ] Guma i tunel
- [ ] Telefon i gra we dwóch

## Do potwierdzenia (wybrał Claude)
Lista wydarzeń, podział na rundy, 12 kolorów kwasów, wszystkie liczby, wygląd wirusa żołądkowego.
