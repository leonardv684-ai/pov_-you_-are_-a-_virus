---
tags: [system, aktualne]
---
# Ekran śmierci

Od 1.01.2027 w „ludzkim ciele” nie ma odradzania. Kto zginie, widzi ekran śmierci i zostaje na nim do wyjścia z gry.

## Jak działa
- `SmiercSerwer` daje postać tylko raz, po wejściu do gry (`Players.CharacterAutoLoads` = false). Po śmierci gracz dostaje atrybut `Zginal`.
- `SmiercKlient` sekundę po śmierci ściemnia cały ekran i pokazuje „YOU DIED” oraz „You can't respawn.”. Panel admina i wiadomości są nad ekranem.
- Każda śmierć się liczy, także wypadnięcie poza mapę (`WypadanieSerwer`) i Reset Character w menu Robloxa.
- Inni gracze grają dalej. Martwy nie liczy się do liczby graczy w [[Walka w nosie|nosie]] i w [[Level w płucach|płucach]].
- Przedmioty dalej wypadają tam, gdzie gracz zginął: [[Upuszczanie przedmiotów]].
- Lobby jest bez zmian, tam gracz dalej się odradza.
- Stary kod powrotu do pokoju po śmierci został w skryptach leveli, ale teraz nic go nie uruchamia. Opisy odradzania w notatkach leveli są na razie nieaktualne.

Kopie skryptów: `skrypty/smierc/`.

## Do potwierdzenia (wybrał Claude)
- Teksty, kolory i to, że ekran pojawia się po sekundzie.

## Do sprawdzenia
- [ ] Wejście do gry: postać pojawia się normalnie, także z lobby przez windę
- [ ] Śmierć od wroga, Reset Character i wypadnięcie poza mapę: ekran jest, odrodzenia nie ma
- [ ] Dwie osoby: jedna ginie, druga gra dalej, także w nosie i w płucach
- [ ] Ekran na telefonie i iPadzie
