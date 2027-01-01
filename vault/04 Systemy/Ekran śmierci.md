---
tags: [system, aktualne]
---
# Ekran śmierci

Od 1.01.2027 w „ludzkim ciele” nikt nie odradza się sam za darmo. Kto zginie, widzi ekran śmierci. Raz na grę może się odrodzić za 29 Robuxów, a inny gracz może go uratować przy jego ciele: [[Bandaż]].

## Jak działa
- `SmiercSerwer` daje postać tylko raz, po wejściu do gry (`Players.CharacterAutoLoads` = false). Po śmierci gracz dostaje atrybut `Zginal`.
- `SmiercKlient` sekundę po śmierci ściemnia cały ekran i pokazuje „YOU DIED”. Panel admina i wiadomości są nad ekranem.
- Każda śmierć się liczy, także wypadnięcie poza mapę (`WypadanieSerwer`) i Reset Character w menu Robloxa.
- Inni gracze grają dalej. Martwy nie liczy się do liczby graczy w [[Walka w nosie|nosie]] i w [[Level w płucach|płucach]].
- Przedmioty dalej wypadają tam, gdzie gracz zginął: [[Upuszczanie przedmiotów]].
- Lobby jest bez zmian, tam gracz dalej się odradza.
- **Wyjątek:** admin z włączonym No Death Screen odradza się po 3 sekundach, bez ekranu: [[Panel admina]].
- Martwy, który ma jeszcze czas na odrodzenie, liczy się w płucach jak żywy, a w brzuchu i jelitach gra pamięta jego miejsce (w brzuchu także kwas w buzi).

## Odrodzenie za Robuxy
- Przy pierwszej śmierci pod „YOU DIED” jest timer 20 sekund i zielony przycisk RESPAWN z ceną. Kliknięcie otwiera okno zakupu Robloxa.
- Po zakupie gracz od razu wstaje tam, gdzie zginął, i przez 2 sekundy jest nieśmiertelny (`TARCZA` w `SmiercSerwer`).
- Gdy czas minie, timer i przycisk znikają i zostaje samo „YOU DIED”. Kto ma wtedy otwarte okno zakupu, może jeszcze dokończyć.
- Tylko raz na grę. Przy następnej śmierci jest samo „YOU DIED”. Nowa gra daje nową szansę.
- Zakup, którego nie da się od razu użyć (np. ktoś właśnie uratował gracza bandażem), czeka i przy następnej śmierci nic nie kosztuje. Kto wyjdzie, dostaje go w następnej grze.
- Produkt „Respawn”, ID 3758351231. Cenę zmienia się w Creator Hub, przycisk sam ją pokaże. Czas: `NA_DECYZJE` w `SmiercSerwer`.

Kopie skryptów: `skrypty/smierc/`.

## Do potwierdzenia (wybrał Claude)
- Napis RESPAWN na przycisku, teksty, kolory i to, że ekran pojawia się po sekundzie.

## Do sprawdzenia
- [ ] Wejście do gry: postać pojawia się normalnie, także z lobby przez windę
- [ ] Śmierć od wroga, Reset Character i wypadnięcie poza mapę: ekran jest
- [ ] Dwie osoby: jedna ginie, druga gra dalej, także w nosie i w płucach
- [ ] Zakup: odrodzenie działa, a druga śmierć pokazuje samo YOU DIED (w Studio zakup jest próbny, bez Robuxów)
- [ ] Brak kliknięcia przez 20 sekund i zamknięcie okna zakupu bez kupowania
- [ ] Ekran na telefonie i iPadzie
