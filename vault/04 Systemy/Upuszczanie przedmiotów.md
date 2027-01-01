---
tags: [system, aktualne]
---
# Upuszczanie przedmiotów

Każdy przedmiot trzymany w ręce (hak dentystyczny, miecz, wykałaczka, wszystkie potki) można upuścić i podnieść jeszcze raz. Nowe narzędzia działają od razu, bez dopisywania.

## Jak działa
- Gdy gracz trzyma przedmiot, obok ATTACK widać przycisk **DROP**. Klawisze: `G` albo `Backspace`, na padzie strzałka w dół, na telefonie przycisk.
- Przycisk albo klawisz trzeba **przytrzymać przez 2 sekundy**. Obwódka przycisku wypełnia się wtedy na zielono. Puszczenie wcześniej niczego nie upuszcza. Zmiana przedmiotu też przerywa odliczanie.
- Przedmiot ląduje na podłodze przed graczem, nie za ścianą i nie w głębokiej dziurze. Świeci i ma obrys.
- Podnosi się go promptem „Pick up” (`E`). Może to zrobić każdy gracz, także inny niż ten, który upuścił.
- Potka wraca do ekwipunku, reszta od razu do ręki. Hak dentystyczny, miecz i wykałaczkę można mieć po jednym (napis „You already have this”).
- Potka upuszczona w trakcie picia zostaje pełna.
- Przedmiot jedzie z ruchomą podłogą (język), a gdy podłoga zniknie, spada niżej.
- Upuszczone rzeczy zostają po śmierci gracza. Po wygranej w [[Walka w nosie|nosie]] znikają też potki, które gracz upuścił.
- Leży najwyżej 40 przedmiotów jednego gracza i 150 razem, potem znika najstarszy.

Skrypty: `UpuszczanieSerwer`, `UpuszczanieKlient`, kopie w `skrypty/upuszczanie/`. Zobacz też [[Narzędzia]] i [[Potki]].

## Ekwipunek po śmierci
Od 1.01.2027 wszystkie przedmioty, z plecaka i z ręki, po śmierci wypadają na ziemię tam, gdzie gracz zginął, i leżą wokół ciała ([[Bandaż]]). Trzeba tam wrócić i je podnieść. Może to zrobić każdy gracz. Wcześniej Roblox kasował je przy odrodzeniu.
- Kto wypadnie poza mapę, tego rzeczy leżą w ostatnim miejscu, gdzie miał podłogę pod sobą.
- Ulepszony skrobak (poziom 2 i 3) nie wypada, bo gracz i tak dostaje go po odrodzeniu: [[Kamień nazębny]].
- Wyjście z gry kasuje ekwipunek.

## Do potwierdzenia (wybrał Claude)
- Rozrzut wokół miejsca śmierci, miejsce po wypadnięciu poza mapę i to, że ulepszony skrobak nie wypada. Niedopita potka jest znowu pełna.
- Klawisz `G`, miejsce przycisku, limity 40 i 150 (do 1.01.2027: 15 i 60), podnoszenie cudzych przedmiotów.
- Zielona obwódka w czasie trzymania i napis „Hold to drop” po zbyt krótkim kliknięciu.

## Do sprawdzenia w grze
- [ ] Zginąć z potkami i hakiem (raz z potką w ręce, raz z hakiem w ręce): czy wszystko leży na ziemi, daje się podnieść i działa
- [ ] Stać kilka minut w ustach bez haka, aż bakterie zabiją: czy potki leżą obok
- [ ] Przytrzymanie 2 s: klawisz, kliknięcie myszką, pad i telefon; krótkie kliknięcie ma niczego nie upuścić
- [ ] Upuścić i podnieść: hak dentystyczny, miecz, wykałaczkę i potkę, a potem użyć każdej z nich
- [ ] Podnieść cudzą potkę i ją wypić (dwóch graczy)
- [ ] Podnieść potkę po śmierci i ją wypić
- [ ] Czy pisanie „g” na czacie niczego nie upuszcza
- [ ] Przycisk DROP na telefonie: czy nie zasłania innych
