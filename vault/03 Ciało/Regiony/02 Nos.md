---
tags: [region]
numer: 02
id: Nose
typ: główna
status: zbudowany, czeka na test
---
# 02 Nos

**Skąd:** [[01 Usta]]
**Dokąd:** [[01 Usta]] (zjazd na język, tylko w jedną stronę), odnogi: [[11 Oczy]], [[12 Ucho wewnętrzne]]
**Wysokość podłogi w planie AI:** Y = 893 (stopy = 0, czubek głowy ≈ 1000)

## Co było w planie AI
- Dwa kanały nosowe i półka prowadząca w stronę oczu.
- **Wnęka z mieczem** wbitym w boczną ścianę.
- Jednokierunkowa zjeżdżalnia z powrotem na język.

## Stan w naszej grze
Od 21.12.2026 **wnętrze** nosa ma budowę z obrazka anatomicznego od użytkownika. Z zewnątrz jest goła bryła, bo gracz jej nie widzi.

![[nos-wnetrze.jpg]]

Komora ma ok. 150 studów wysokości: szeroka na dole, zwęża się ku nasadzie. Czubek nosa jest po stronie zachodniej (X = -238), tył po wschodniej (X = -127). Obie ściany boczne są swoim lustrem. Wszystko leży w `Workspace.Nos`:

| Element | Co to jest na obrazku |
| --- | --- |
| `kosc nosowa` | nasal bone, jasnofioletowa, na górze |
| `chrzastka gorna` | upper lateral cartilage, jasnoniebieska |
| `chrzastka skrzydlowa` | lateral crus, duża niebieska wypukłość |
| `trzeszczki` | sesamoid cartilage, 7 żółtych kulek na ścianę |
| `chrzastki dodatkowe` | accessory cartilage, 3 czerwone na ścianę |
| `tkanka`, `Kulki tkanki` | fibro-areolar tissue, kremowa z [[Kulki\|kulkami]] |
| `slupek nosa` | columella, medial crus i kolec nosowy na środku podłogi |
| `podloga` | podłoga (Y = 31) z dwoma nozdrzami w kształcie płytkich mis |
| `sciany` | 218 płatów [[Ściana w nosie]], wypukłą stroną do środka |
| `skorupa` | bloki za ścianami, zamykają szczeliny |
| `naczynie wylot` | dach nad końcem rury i kołnierz wokół wylotu |
| `swiatlo` | 6 świateł |

- Kształt (profile i obrysy w pikselach obrazka) jest w `ServerStorage.NosKsztalt`. Służy tylko do budowania.
- Stary nos: `ServerStorage."Stary nos (kopia)"` (45 części, atrybut `StaryRodzic` mówi, skąd są). Można usunąć, gdy nowy się przyjmie.
- Wirus lvl 2 stoi tam, gdzie stał.
- Sprawdzone promieniami w Studio: nos szczelny, wylot rury wolny, podłoga wszędzie.

### Do sprawdzenia w grze
- [ ] Wyjście z rury i zeskok na podłogę (ok. 19 studów)
- [ ] Czy da się wyjść z nozdrzy
- [ ] Walka z wirusem lvl 2 nad nozdrzem
- [ ] Światło po wyjściu z naczynia
- [ ] Płynność na telefonie (ok. 148 tys. trójkątów)

## Nasze pomysły
- _(dopisujemy tutaj)_

Powiązane: [[Mapa ciała]] · [[Ściana w nosie]] · [[Kulki]] · [[Tekstura ciała]]
