---
tags: [system, aktualne]
---
# Kamień nazębny

Przeszkoda w [[01 Usta|ustach]] przed wejściem do [[04 Krwiobieg|krwiobiegu]]. Zastąpiła deski (22.12.2026). Kamień zarósł rankę w opuchniętym dziąśle. Bakterie i wirusy naprawdę dostają się tak do krwi.

![[kamien-nazebny.jpg]]

## Jak to działa
1. Na starcie napis: THE MOUTH / FIND THE DENTAL SCRAPER / WHILE THE TINY GOOD BACTERIA TRY TO HUNT YOU.
2. **Dental Scraper** (hak dentystyczny) leży losowo w 1 z 11 miejsc i lekko świeci. Zostaje na miejscu, więc każdy gracz bierze swój, także po śmierci. Szukanie utrudniają [[Bakterie w ustach]].
3. Po podniesieniu napis: SCRAPE OFF THE TARTAR.
4. Kliknięcie ze skrobakiem w ręce przy kamieniu odrywa kawałki. **9 skrobnięć** zdejmuje całość, wspólnie dla wszystkich graczy.
5. Nad kamieniem widać podpowiedź i licznik.

## Gdzie to jest
- `Workspace.KamienNazebny`: `Kawalki` (odpadają), `Blokada` (niewidzialna, zatrzymuje gracza), `Dziaslo` (sam wygląd, zostaje po otwarciu).
- `Workspace.PozycjeSkrobaka`: 11 miejsc, niewidzialne.
- `ReplicatedStorage."Dental Scraper"` ze skryptem `SkrobakKlient`.
- `ServerScriptService.KamienSerwer` (liczba skrobnięć: `UDERZENIA`), `StarterPlayerScripts.KamienKlient`. Kopie: `skrypty/usta/`.
- Stary młotek, deski i ich skrypty: `ServerStorage."Stary mlotek i deski (kopia)"`.

## Do sprawdzenia w grze
- [ ] Czy każde skrobnięcie odrywa kawałki i czy po 9 da się przejść
- [ ] Czy hak dobrze wygląda w ręce i przy ruchu
- [x] Syczący dźwięk haka pasuje (był za cichy, podgłośniony)
- [ ] Czy trafienie w kamień brzmi jak kopanie i czy głośność obu dźwięków jest dobra
- [ ] Czy napisy mieszczą się na telefonie
- [ ] Czy po śmierci można wziąć hak jeszcze raz
- [ ] We dwóch: czy kamień znika u obu

## Do potwierdzenia (wybrał Claude)
Narzędzie, kamień zamiast desek, 9 skrobnięć, teksty drugiego napisu i podpowiedzi.
