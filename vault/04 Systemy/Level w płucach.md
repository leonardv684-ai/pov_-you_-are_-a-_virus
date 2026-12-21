---
tags: [system, aktualne]
---
# Level w płucach: Make them cough

Level w [[03 Płuca|płucach]], cel to **około 15 minut** solo: dwa płuca po 5 pokoi. Po przyspieszeniu zakażania (21.12.2026) level będzie krótszy. Trzeba zmierzyć czas w grze i ewentualnie dodać komórek.

W każdym pokoju gracz zakaża komórki (trzyma przycisk **Infect** przez 0,4 s, zasięg 14 studów, przy pęcherzykach 24). Gdy zakazi wszystkie, otwiera się błona do następnego pokoju, a HP wraca do pełna.

| Pokój | Do zakażenia | Co przeszkadza |
| --- | --- | --- |
| 1. Hol | 5 komórek nisko przy ścianach | **Oddech:** wdech ciągnie w dół, na wydechu skacze się wyżej |
| 2. Tętnice | 6 komórek | **Śluz:** niskie skoki i fale, które spychają od drzwi |
| 3. Żyły | 5 komórek | **Makrofag:** nie do zabicia, słyszy ruch. Stanąć albo schować się za naczyniem |
| 4. Oskrzeliki | 4 komórki | **Skurcz:** tunel z 3 zwieraczami, otwarty na wydechu |
| 5. Pęcherzyki | 10 pęcherzyków | **Obrońcy:** białe krwinki po 2., 4., 6. i 8. pęcherzyku, bije się je przyciskiem ATTACK |

**Koniec płuca:** kaszel, trzy podmuchy w bok w stronę wyjścia, pęka błona i otwiera się czerwone naczynie.

- Z pierwszego płuca naczynie prowadzi do drugiego, a po obu z powrotem do ust.
- **Płuco 2 to płuco palacza:** ciemniej, dym, smoła, mocniejszy oddech i trudniejsi wrogowie.
- **Nagroda za oba płuca:** podwójny skok, działa w całej grze do wyjścia z serwera.
- **Drużyna** może się podzielić na dwa płuca. Wtedy level trwa krócej.
- Kto zginie, wraca do pokoju, w którym zginął. Postęp zostaje.
- Płuco zdrowieje 20 s po tym, jak wyjdzie z niego ostatni gracz (tylko ukończone).
- Oddech nigdy nie jest silniejszy niż grawitacja, a wszystkie podmuchy pchają w bok, więc nic nie wyrzuca gracza w górę.
- Śluz i błony blokują powrót na górę, dopóki płuco nie jest ukończone.

## Gdzie to jest
- Wszystkie liczby: `ReplicatedStorage.PlucaDane`. Długość levelu zmienia głównie `ZAKAZANIE` (sekundy trzymania przycisku) i liczba komórek.
- Skrypty: `PlucaSerwer`, `PlucaKlient`. Kopie: `skrypty/pluca/`.
- Elementy: `Workspace.Pluca.level` (komórki, błony, tunele, rzęski, wyjścia).
- Wygląd wrogów i kulek: `ReplicatedStorage.PlucaWzory`.

## Do sprawdzenia w grze
- [ ] Ile naprawdę trwa całość, solo i we dwóch
- [ ] Czy zakażanie działa w każdym pokoju (naprawione: komórki były za wysoko, a trzymanie trwało 3 s)
- [ ] Śluz: czy fale da się przeskoczyć i czy skok nie jest za niski
- [ ] Makrofag: czy da się przed nim schować i czy nie blokuje się na naczyniach
- [ ] Tunel: czy zwieracze nie wyrzucają gracza i czy widać, kiedy biec
- [ ] Obrońcy: czy ATTACK ich trafia i czy nie jest za trudno
- [ ] Kaszel, wejście do czerwonego naczynia, drugie płuco i powrót do ust
- [ ] Podwójny skok, też czy nie psuje innych części gry
- [ ] Śmierć w każdym pokoju i powrót
- [ ] Dźwięki i płynność na telefonie

## Do potwierdzenia (wybrał Claude)
Liczby, wygląd wrogów, napisy, powrót do ust po drugim płucu, pełne HP po każdym pokoju, podwójny skok jako nagroda.
