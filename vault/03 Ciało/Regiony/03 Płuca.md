---
tags: [region]
numer: 03
id: Lungs
typ: główna
status: zaczęty
---
# 03 Płuca

**Skąd:** [[01 Usta]] (gardło)
**Dokąd:** [[04 Krwiobieg]]
**Wysokość podłogi w planie AI:** Y = 665 (stopy = 0, czubek głowy ≈ 1000)

## Co było w planie AI
- Tchawica z pierścieniami, rozwidlenie i oskrzela.
- Dwie pętle po cztery puste komory (prawe 1-4, lewe 1-4).
- Lewa komora 1 = **test wiatru**: po 1 s podmuch unosi gracza, grawitacja mniejsza o 40%.

## Stan w naszej grze
Płuca wyglądają jak model anatomiczny ze zdjęcia (przebudowa 20.12.2026).

![[pluca-model.jpg]]

Wszystko leży w `Workspace.Pluca`:

| Element | Co to jest |
| --- | --- |
| `puco 1`, `puco 2` | puste bryły do chodzenia, kolidują, mają [[Tekstura ciała\|teksturę ciała]] |
| `puco 1 wyglad`, `puco 2 wyglad` | ozdoby bez kolizji: `siatka`, `obwodka`, `gabka` (przekrój), `oskrzela`, `zyly`, `tetnice` oraz 7 [[Kulki\|kulek]] w środku (te kolidują) |
| `tchawica i oskrzela` | biała osłona z pierścieniami na zjeżdżalniach z gardła, bez kolizji |

- Strefa `low 67 puca` z niską grawitacją: grawitacja 20 zamiast 196,2 i skok na 35 studów.
- Stare płuca: `ServerStorage.Stare pluca (kopia)`. Można usunąć, gdy nowe się przyjmą.
- Ozdoby mają około 145 tys. trójkątów, najwięcej `siatka` (70 tys.). Do sprawdzenia na telefonie.

## Nasze pomysły
- _(dopisujemy tutaj)_

Powiązane: [[Mapa ciała]] · [[Ściana w nosie]] · [[Kulki]] · [[Tekstura ciała]]
