---
tags: [system]
---
# Narzędzia

| Narzędzie | Skąd | Do czego |
| --- | --- | --- |
| **Hak dentystyczny** (`Dental Scraper`) | losowo, wbity w 1 z 8 schowanych grud kamienia | zdrapuje [[Kamień nazębny]]: 9 skrobnięć. Zastąpił młotek (22.12.2026). Po rozpuszczeniu gumy w brzuchu ma poziom 2 (złoty) i otwiera wejście do oczu |
| **Miecz** (`Sword`) | `SwordToCollect` | 25 obrażeń, przerwa 0,6 s |
| **Wykałaczka** (`Toothpick`) | wypada po fazie 5 w [[Walka w nosie\|nosie]] i z zielonego wirusa lvl 2 | podnosi i zamyka [[Język\|język]] |
| **Cell Infector** | leży w holu obu płuc, każdy gracz bierze swój, po śmierci wraca sam | tylko z nim można zakażać komórki w [[Level w płucach\|płucach]]. Schowany sam trafia do ręki przy zakażaniu |

## Wykałaczka
- Zastąpiła igłę (21.12.2026). Skrypt: `WykalaczkaSerwer`, kopia w `skrypty/wykalaczka/`.
- Wypada z każdego wirusa z tagiem `Virus` i atrybutem `Drop = "Toothpick"`.
- Spada na podłogę od strony gracza, żeby nie utknąć za ścianą, i zostaje na miejscu. Każdy gracz bierze swoją, po śmierci można wziąć ją znowu.
- Trafia do ekwipunku i od razu do ręki.
- Kopia starej igły: `ServerStorage.Stara igla (kopia)`.

## Dźwięk machania
- Ma go tylko hak dentystyczny (wcześniej młotek), i tylko gdy gracz trzyma go w ręce.
- Hak nie robi już „wuf” jak młotek, tylko syczący zgrzyt metalu (`Handle.Machniecie`, dźwięk 9113450682, szybkość 1,25, głośność 0,8). Po teście: dźwięk dobry, podgłośniony z 0,5 (22.12.2026).
- Trafienie w [[Kamień nazębny]] brzmi jak kopanie w gruzie, a nie w drewnie (`Handle.Trafienie`, dźwięk 9118691819, głośność 0,8). Dźwięk wybrał Claude, do oceny.
- Wcześniej skrypt młotka reagował na każde kliknięcie, także gdy młotek był schowany w ekwipunku, więc dźwięk było słychać przy każdym przedmiocie.
- Z miecza ten dźwięk usunięty. Został mu dźwięk uderzenia (`hit`).

## Pozostałe
Narzędzia podnosi się promptem „pick up”. W grze są też modele `strzykawka` i `powerjuice` oraz dwa modele mikstur (`PotkaNaJumpa`, `potkanahp`). To szkice bez działania. Działające potki: [[Potki]].
