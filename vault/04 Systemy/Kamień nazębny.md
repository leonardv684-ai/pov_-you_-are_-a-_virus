---
tags: [system, aktualne]
---
# Kamień nazębny

Przeszkoda w [[01 Usta|ustach]] przed wejściem do [[04 Krwiobieg|krwiobiegu]]. Zastąpiła deski (22.12.2026). Kamień zarósł rankę w opuchniętym dziąśle. Bakterie i wirusy naprawdę dostają się tak do krwi.

![[kamien-nazebny.jpg]]

## Jak to działa
1. Na starcie napis: THE MOUTH / FIND THE DENTAL SCRAPER / WHILE THE TINY GOOD BACTERIA TRY TO HUNT YOU.
2. **Dental Scraper** (hak dentystyczny) jest wbity losowo w 1 z 8 małych grud kamienia nazębnego. Nie świeci, a prompt pokazuje się dopiero z 7 studów. Pozostałe grudy są puste, więc trzeba je obejść. Zostaje na miejscu, więc każdy gracz bierze swój, także po śmierci. Szukanie utrudniają [[Bakterie w ustach]].
3. Po podniesieniu napis: SCRAPE OFF THE TARTAR.
4. Kliknięcie ze skrobakiem w ręce przy kamieniu odrywa kawałki. **9 skrobnięć** zdejmuje całość, wspólnie dla wszystkich graczy.
5. Nad kamieniem widać podpowiedź i licznik.

## Drugi kamień: wejście do oczu
Na samej górze [[02 Nos|nosa]] stoi taki sam kamień (`Workspace.KamienOczy`), ale mocno pomarańczowy, żeby było widać, że jest mocniejszy. Wymaga skrobaka **poziomu 2**.
- Przy kamieniu widać „You need Dental Scraper LEVEL 2”. Uderzenie skrobakiem poziomu 1 nic nie odrywa: słychać wyższy brzęk, a napis robi się czerwony i drży.
- **Skrobak poziomu 2** dostaje każdy, kto jest w brzuchu, gdy guma się rozpuści (atrybut gracza `PoziomSkrobaka` = 2). Jest złoty z fioletowym uchwytem. Kto nie ma skrobaka, dostaje nowy, także po śmierci. Trwa do wyjścia z gry. 9 skrobnięć otwiera wejście dla wszystkich.

## Trzeci kamień: droga do uszu
W [[11 Oczy|oczach]], na szczycie tunelu z The dark room, stoi fioletowy kamień (`Workspace.KamienUszy`). Wymaga skrobaka **poziomu 3**, nagrody za [[Level w jelitach|jelita]]. Skrobak poziomu 3 jest błękitny z czerwonym uchwytem (kolory wybrał Claude). Reszta działa jak przy drugim kamieniu.

## Gdzie to jest
- `Workspace.KamienNazebny`: `Kawalki` (odpadają), `Blokada` (niewidzialna, zatrzymuje gracza), `Dziaslo` (sam wygląd, zostaje po otwarciu).
- `Workspace.GrudySkrobaka`: 8 grud. `Workspace.PozycjeSkrobaka`: punkty nad nimi, niewidzialne, ich obrót to obrót haka. Nowe miejsce: dodać grudę i punkt. Stare 11 miejsc (część w kulkach, ścianach i pod sufitem) jest w kopii.
- Miejsca wybrane tak, żeby było pusto dookoła i żeby dało się dojść od startu (sprawdzone wyszukiwaniem ścieżki).
- Miejsca są w zakamarkach: hak widać z 4–34% buzi. Poprzednie 7 było za łatwe (5 z nich widać było z 60–72%).
- Przy nowym miejscu sprawdzić `GetPartsInPart`, czy nie leży w środku dużej kulki. Promienie tego nie wykryją.
- **Uwaga na język:** `JezykMesh` ma wyłączone `CanCollide` i `CanQuery`, więc nie widzi go ani promień, ani `GetPartsInPart`. Haka, grud i ząbków nie stawiać w obszarze x od -178 do -82, z od 69 do 116. Dwa miejsca haka były przez to w języku i tuż przy nim, przeniesione.
- `ReplicatedStorage."Dental Scraper"` ze skryptem `SkrobakKlient`.
- `ServerScriptService.KamienSerwer` (liczba skrobnięć: `UDERZENIA`), `StarterPlayerScripts.KamienKlient`. Kopie: `skrypty/usta/`.
- Stary młotek, deski i ich skrypty: `ServerStorage."Stary mlotek i deski (kopia)"`.

## Do sprawdzenia w grze
- [ ] Czy grudy z hakiem dobrze wyglądają i czy do każdej da się dojść
- [ ] Czy każde skrobnięcie odrywa kawałki i czy po 9 da się przejść
- [ ] Czy hak dobrze wygląda w ręce i przy ruchu
- [x] Syczący dźwięk haka pasuje (był za cichy, podgłośniony)
- [ ] Czy trafienie w kamień brzmi jak kopanie i czy głośność obu dźwięków jest dobra
- [ ] Czy napisy mieszczą się na telefonie
- [ ] Czy po śmierci można wziąć hak jeszcze raz
- [ ] We dwóch: czy kamień znika u obu

## Do potwierdzenia (wybrał Claude)
Narzędzie, kamień zamiast desek, 8 miejsc na hak i grudy, 9 skrobnięć, teksty drugiego napisu i podpowiedzi.
