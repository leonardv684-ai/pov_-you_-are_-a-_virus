---
tags: [system, aktualne]
---
# Bandaż

Przedmiot do ekwipunku (`Bandage`), którym odradza się innego gracza za darmo. Zobacz też [[Ekran śmierci]].

## Skąd się bierze
- **Mapa:** raz, na starcie gry, jest 10% szansy, że gdzieś w ciele leży jeden. Potem już się nie losuje. Może leżeć w ustach, krwiobiegu, nosie, płucach, brzuchu, jelitach, oczach i rękach, każda część ma równe szanse.
- **Tabletka w brzuchu:** gdy gracze ją rozwalą, jest 50% szansy, że wypadnie jeden: [[Level w brzuchu]].
- Tooth Rush zmienia tylko szanse na ząbki, a na bandaż nie: [[Zęby i sklep]].
- **Panel admina:** admin może dać bandaż sobie albo innym w zakładce Give: [[Panel admina]].

## Jak działa
- W miejscu śmierci leży ciało wirusa. Nikt go nie ruszy i nikogo nie blokuje. Rzeczy zmarłego leżą dookoła i każdy może je zabrać: [[Upuszczanie przedmiotów]].
- Przy ciele trzeba przytrzymać `E`. Nie ma limitu czasu, 20 sekund dotyczy tylko odrodzenia siebie.
- **Z bandażem** („Use bandage”): za darmo, bandaż znika. Nie liczy się do limitu.
- **Bez bandaża** („Heal” i cena): 30 Robuxów, każdy może raz na grę.
- Uratowany wstaje tam, gdzie zginął, i przez 2 sekundy jest nieśmiertelny. Ekran YOU DIED znika.
- Zakup, którego nie dało się użyć (ktoś inny był szybszy), czeka na gracza i następnym razem nic nie kosztuje.

## Wygląd
- Rolka z materiału z niebieskim szwem, zwojami i czerwonym krzyżem na bokach. Z przodu i z tyłu ma etykietę z napisem BANDAGE, a luźny koniec zwisa.
- Podniesiony trafia od razu do łapki: widać go obok wirusa, napisem do kamery. Widzą go też inni gracze.

## Skrypty
- `BandazSerwer` (losowanie, `SZANSA`), `BandazKlient` (napis na przycisku), `SmiercSerwer` (ciało, leczenie, zakupy, `TARCZA`). Szansa z tabletki: `BrzuchDane`, `tabletka.Bandaz`.
- Kopie: `skrypty/bandaz/` i `skrypty/smierc/`. Model stawia `BudowaBandaza`, leży w `ReplicatedStorage.Bandage`.
- Produkt „Bandage”, ID 3758357464.
- Atrybut gracza `WstajeTutaj` mówi skryptom leveli, żeby nie przenosiły go na start pokoju.

## Do potwierdzenia (wybrał Claude)
- Szczegóły wyglądu, napisy na przycisku i 1 sekunda trzymania `E`.
- W plecaku mieści się jeden bandaż, tak jak hak i wykałaczka.
- Bandaż może leżeć też w rękach, a gdzie dokładnie w każdej części, wybrał Claude.

## Do sprawdzenia
- [ ] Dwóch graczy: uratowanie bandażem i za Robuxy, a potem druga próba za Robuxy (przycisku ma nie być)
- [ ] Ciało leży na podłodze i w całości, także brązowy i rogaty wirus
- [ ] Odrodzenie siebie: wstaje się przy ciele, w każdym levelu
- [ ] Przycisk `E` przy ciele nie myli się z podnoszeniem rzeczy obok
- [ ] W jelitach w czasie jazdy gra i tak zaraz sadza uratowanego na kupie
- [ ] Bandaż z tabletki w brzuchu
- [ ] Wygląd bandaża na ziemi i w łapce, także u brązowego i rogatego wirusa
