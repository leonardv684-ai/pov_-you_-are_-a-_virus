---
tags: [system, aktualne]
---
# Grafika

Od 21.12.2026 wnętrze ciała ma mokre, wypukłe ściany, nowe światło i klimat osobny dla każdego obszaru. Czeka na test.

![[grafika-usta.jpg]]
![[grafika-nos.jpg]]

## Materiały (`MaterialService`)
| Materiał | Do czego |
| --- | --- |
| `Sciana naczynia` | [[Tekstura ciała]] z wypukłościami i połyskiem: ściany, [[Kulki]], naczynie, nos |
| `Mokra tkanka` | te same wypukłości bez obrazka, więc zostaje kolor części: język, chrząstki, rury w płucach |

- Mapy wypukłości (11244410537) i połysku (11240772986) są z darmowego „PBR Flesh Material” (the_gentlenoob, Creator Store).
- 359 części w ustach miało po 6 tekstur. Teraz mają jeden materiał. Stary wygląd zapisany jest w atrybucie `PrzedGrafika`, a tarcie zostało bez zmian.
- **Nowe części:** SmoothPlastic + jeden z tych materiałów, bez dokładania tekstur.

## Światło (`Lighting`)
- Styl Realistic, ciepłe światło otoczenia, czerwonawa mgła zamiast zielonej, mocniejszy Bloom, korekcja koloru `GrafikaKolor`.
- Odbicia otoczenia są słabe (0,3), bo odbijało się niebieskie niebo.
- `Workspace."Grafika usta"`: 9 świateł (4 z cieniami) i 22 nitki śliny, część kapie.

## Skrypt `GrafikaKlient`
StarterPlayerScripts, kod: `skrypty/grafika/GrafikaKlient.lua`. Zmienia kolory, poświatę i drobinki w powietrzu zależnie od obszaru (tabela `KLIMAT`). Wirus lekko oświetla ściany: na zielono, a po nosie na pomarańczowo. Nie rusza Ambient ani gęstości mgły, bo w naczyniu steruje nimi `KrwiobiegKlient`.

## Powrót do starego światła
`ServerStorage."Grafika przed (kopia)"`: stare efekty, a wartości `Lighting` w atrybutach.

## Do sprawdzenia w grze
- [ ] Płynność, zwłaszcza na telefonie (światła z cieniami w ustach)
- [ ] Czy w naczyniu nie jest za ciemno
- [ ] Podnoszenie języka z nowym materiałem
- [ ] Chodzenie po kulkach: czy nic się nie ślizga
- [ ] Zmiana klimatu przy przejściu między obszarami
