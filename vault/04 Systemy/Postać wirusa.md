---
tags: [system, aktualne]
---
# Postać wirusa

Model gracza: `StarterPlayer.StarterCharacter`. Wygląda jak wcześniej, ale od 21.12.2026 ma osobno wygląd i kolizję.

| Część | Do czego |
| --- | --- |
| `Cialo` | to, co widać. „Oddycha” (wysokość 3–4), nie ma kolizji ani masy |
| `UpperTorso` | niewidzialna bryła kolizji, **stały rozmiar** 3,4 × 3 × 3,4 |
| `HumanoidRootPart` | środek postaci, `HipHeight` = 1, więc bryła nie szoruje po podłodze |

**Animacje:** wirus nie ma stawów, więc domyślne animacje Robloxa są wyłączone pustym skryptem `StarterCharacterScripts.Animate` (`skrypty/wirus/Animate.lua`).

## Dlaczego gracz się ślizgał
1. Skrypt oddychania co klatkę zmieniał rozmiar tułowia, który dotykał podłogi. To spychało postać po zboczu, nawet gdy gracz stał.
2. Strefa `low 67 puca` sięgała do początku naczynia. Teraz kończy się na wysokości -25 (płuca kończą się na -60).
3. Ściany w starym nosie były z materiału Ice. Nowy nos jest z SmoothPlastic o dużej przyczepności.
4. Dno naczynia niosło gracza z prądem. Zobacz [[04 Krwiobieg]].

**Hamulec:** `StarterCharacterScripts.BezSlizgania` trzyma wirusa w miejscu, gdy gracz nic nie wciska, w całym ciele. Liczy odległość od podłogi, a nie stan postaci, bo Humanoid przy ziemi potrafi co chwilę zgłaszać „spada”. Nie działa w skoku, na ruchomej podłodze (tratwy, osocze) i 0,5 s po odrzucie. Kod: `skrypty/wirus/BezSlizgania.lua`.

**Zasada:** nie zmieniać w pętli rozmiaru części, która ma kolizję.

## Po przejściu nosa
Po fazie 5 w [[Walka w nosie|nosie]] wirus zmienia się w brązowego: okrągłe ciało, wypustki z koronami i żarzącymi się końcówkami, świecące pęcherzyki i zadziorna buzia z kłami. Dostaje też **+10% HP** (100 → 110). Wygląd zostaje po śmierci, ale nie zapisuje się po wyjściu z gry.

Gdy guma w brzuchu się rozpuści, wirus od razu dostaje drugie ulepszenie: **+15% HP**, razem +25% (100 → 125), i **+15% obrażeń** plucia (20 → 23). Zmienia się wtedy w mocniejszą wersję brązowego: ciemniejsze ciało, żarzące się rogi zamiast wypustek, dwa duże rogi na głowie, świecące oczy i więcej kłów. Wygląd i premia zostają po śmierci, ale nie zapisują się po wyjściu z gry. Liczby: `WIECEJ_HP` w `WirusPoNosie` i `PLUCIE.PoBrzuchu` w `NosWalkaDane`.
- Skrypt: `ServerScriptService.WirusPoNosie` (kod: `skrypty/wirus/WirusPoNosie.lua`), rusza od atrybutu gracza `PrzeszedlNos`.
- Model: `ReplicatedStorage."Wirus po nosie"` (`Cialo`, `Korony`, `Blask`, `Buzia`), przód to -Z. Kod, który buduje model: `ServerStorage.BudowaWirusow` (`skrypty/wirus/BudowaWirusow.lua`). Zwykłe `Cialo` jest wtedy niewidoczne.

- Model: `ReplicatedStorage."Wirus po brzuchu"` (`zbuduj("rogaty")` w `BudowaWirusow`), ok. 47 tys. trójkątów, czyli mniej niż brązowy. `WirusPoNosie` zdejmuje stary wygląd i zakłada nowy.
- **Król wirusów** (fiolet, złota korona, zielony kwas) czeka na koniec gry: `ServerStorage."Krol wirusow (na koniec gry)"`, `zbuduj("krol")`. Gra go jeszcze nie używa.

Kopia starego modelu: `ServerStorage."Stary wirus (kopia)"`. Kod: `skrypty/wirus/Oddychanie.lua`.

## Lag po przemianie (22.12.2026)
Brązowy wirus to 4 ciężkie unie, razem ok. 69 tys. trójkątów. Dlatego po przemianie w nosie i po ulepszeniu w brzuchu:
- oddychanie nie zmienia już rozmiaru unii co klatkę, tylko lekko je unosi (Motor6D `Oddech`),
- buzia nie wyskakuje, tylko pojawia się od razu,
- błysk to światło i iskry zamiast `Highlight`,
- model leży w `ReplicatedStorage`, więc gracz ma go od startu, a cień rzuca tylko `Cialo`.

**Zasada:** nie zmieniać w grze rozmiaru unii i nie dawać `Highlight` na gracza. Jeśli dalej laguje, następny krok to model z mniejszą liczbą trójkątów.
