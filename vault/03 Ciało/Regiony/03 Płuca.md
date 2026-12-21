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
**Wnętrze** płuc wygląda jak model anatomiczny ze zdjęcia (20.12.2026). Z zewnątrz są gołe bryły, bo gracz ich nie widzi.

![[pluca-wnetrze.jpg]]

Wszystko leży w `Workspace.Pluca`:

| Element | Co to jest |
| --- | --- |
| `puco 1`, `puco 2` | puste bryły z [[Tekstura ciała\|teksturą ciała]], muszą mieć włączone `CanCollide` |
| `puco 1 wnetrze`, `puco 2 wnetrze` | `siatka` na ścianach, `gabka` i `obwodka` na płaskiej ścianie przy wejściu (bez kolizji) |
| `oskrzela`, `zyly`, `tetnice` | rury na ścianach, można po nich skakać |
| `Kulka` | 7 [[Kulki\|kulek]] w każdym płucu |
| `swiatlo` | 2 światła w każdym płucu |
| `pierscienie w rurach` | pierścienie wewnątrz zjeżdżalni z gardła, bez kolizji |

- Strefa `low 67 puca` z niską grawitacją: grawitacja 20 zamiast 196,2 i skok na 35 studów.
- Strefa kończy się od góry na wysokości -25, żeby nie obejmowała początku naczynia ([[Postać wirusa]]).
- Strefa łapie gracza dopiero, gdy jego środek jest w niej przez ok. 0,4 s. Wcześniej łapała go tuż po odrodzeniu i pierwszy skok miał do 35 studów.
- Stare płuca: `ServerStorage.Stare pluca (kopia)`. Można usunąć, gdy nowe się przyjmą.
- Unie mają około 74 tys. trójkątów.

### Do sprawdzenia w grze
- [ ] Czy gracz stoi w obu płucach i nie wypada (kolizja włączona po ostatnim nieudanym teście)
- [ ] Wejście z obu zjeżdżalni
- [ ] Skakanie po naczyniach
- [ ] Płynność na telefonie

## Nasze pomysły
- _(dopisujemy tutaj)_

Powiązane: [[Mapa ciała]] · [[Ściana w nosie]] · [[Kulki]] · [[Tekstura ciała]]
