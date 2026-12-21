---
tags: [system, aktualne]
---
# Walka w nosie

Level z 5 fazami w [[02 Nos|nosie]]. Rusza, gdy gracz wejdzie na podest przy wylocie rury. Wrogowie wychodzą z 14 komór („iglo”).

| Faza | Wróg | HP | Obrażenia | Ile |
| --- | --- | --- | --- | --- |
| 1 | malutkie turkusowe wiruski | 10 | 2 | 10 |
| 2 | żółte | 20 | 4 | 10 |
| 3 | pomarańczowe z zębami | 30 | 6 | 10 |
| 4 | fioletowe z rogami i pancerzem | 40 | 8 | 10 |
| 5 | ogromny czerwony boss | 600 | 15 z bliska, 8 kula | 1 + pomocnicy |

## Atak gracza
- Zielony przycisk **ATTACK** na ekranie. Na komputerze też klawisz F albo lewy przycisk myszy, gdy nic nie jest w ręce. Na padzie R2.
- Wirus pluje zieloną kulką: 10 obrażeń, co 0,4 s. Sama celuje w wirusa blisko kursora, a na telefonie w najbliższego przed kamerą.
- Działa tylko w nosie, w trakcie walki.

## Boss
- Wychodzi mały z komory 5 i rośnie do 22 studów.
- Z bliska pokazuje czerwone koło i po 1,4 s uderza. Trzeba odbiec.
- Z daleka pluje 3 wolnymi czerwonymi kulami, a poniżej połowy HP pięcioma. Co 12 s przychodzi mały pomocnik.

## Żeby dało się przejść
- Kto zginie, wraca na podest w nosie, a faza trwa dalej od tego samego miejsca.
- Co ok. 25 s od zabrania poprzedniej pojawia się na podłodze jedna z naszych [[Potki|potek]]. Lecząca wypada 2× częściej.
- Każdy następny gracz to +50% wrogów i HP bossa.
- W symulacji w edytorze (bot, bez Play) całość trwa ok. 3–4 minuty i 1–3 śmierci. Prawdziwy test gry jeszcze przed nami.

## Nagrody
- **Light armor:** podchodzi się i zakłada. Daje +25 HP (100 → 125), zostaje po śmierci, ale nie zapisuje się po wyjściu z gry.
- **Toothpick:** podnosi i zamyka język, droga do płuc: [[Narzędzia]], [[Język]].
- Obie rzeczy zostają na miejscu, każdy gracz bierze swoją. Po wygranej walka nie zaczyna się drugi raz na tym samym serwerze.

## Gdzie to jest
- Wszystkie liczby: `ReplicatedStorage.NosWalkaDane`. Trudność zmienia się tylko tam.
- Skrypty: `NosWalkaSerwer`, `NosWalkaKlient`, `ZbrojaSerwer`, zmieniony `WykalaczkaSerwer`. Kopie: `skrypty/nos/`, `skrypty/wykalaczka/`.
- Modele: `ReplicatedStorage.NosWzory` (1–4 i Boss), `ServerStorage."Lekka zbroja"`.

## Do sprawdzenia w grze
- [ ] Cała walka od fazy 1 do bossa, sam i we dwóch
- [ ] Przycisk ATTACK na komputerze i telefonie
- [ ] Powrót na podest po śmierci
- [ ] Zbroja na wirusie i wykałaczka przy języku

## Do potwierdzenia (wybrał Claude)
Wygląd i liczby wrogów, napisy faz, ataki bossa, +25 HP zbroi, brak powtórki walki.
