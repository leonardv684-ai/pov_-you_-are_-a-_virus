---
tags: [system, aktualne]
---
# Walka w nosie

Level z 5 fazami w [[02 Nos|nosie]]. Rusza, gdy gracz wejdzie na podest przy wylocie rury. Wrogowie wychodzą z 14 komór („iglo”).

| Faza | Wróg | HP | Obrażenia | Ile |
| --- | --- | --- | --- | --- |
| 1 | malutkie turkusowe wiruski | 20 | 4 | 20 |
| 2 | żółte | 40 | 7 | 22 |
| 3 | pomarańczowe z zębami | 60 | 8 | 24 |
| 4 | fioletowe z rogami i pancerzem | 80 | 10 | 24 |
| 5 | ogromny czerwony boss | 2200 | 22 skok, 10 kula | 1 + pomocnicy |

## Atak gracza
- Zielony przycisk **ATTACK** na ekranie. Na komputerze też klawisz F albo lewy przycisk myszy, gdy nic nie jest w ręce. Na padzie R2.
- Wirus pluje zieloną kulką: 10 obrażeń, co 0,4 s. Sama celuje w wirusa blisko kursora, a na telefonie w najbliższego przed kamerą.
- Działa tylko w nosie, w trakcie walki.

## Boss
- Pojawia się dopiero w fazie 5: na podłodze widać czerwone koło, a po ok. 3 s boss spada z góry.
- Chodzi po nosie i co 5 s skacze na gracza. Czerwone koło pokazuje, gdzie spadnie. Patrzy na gracza tylko wtedy, gdy atakuje.
- Co 3,5 s pluje 3 wolnymi czerwonymi kulami. Poniżej połowy HP pluje pięcioma i atakuje częściej. Co 10 s przychodzi żółty pomocnik, najwyżej 4 naraz.

## Żeby dało się przejść
- Kto zginie, wraca na podest w nosie, a faza trwa dalej od tego samego miejsca.
- Co 15 s pojawia się na podłodze jedna z naszych [[Potki|potek]], najwyżej 2 naraz, z napisem POTION. Lecząca wypada 2× częściej.
- Każdy następny gracz to +50% wrogów i HP bossa.
- W symulacji w edytorze (prosty bot, bez Play) całość trwa ok. 11 minut, słabym botem ok. 16. Bot średni ginął 14 razy, ale nie omijał skoków bossa. Prawdziwy test gry jeszcze przed nami.
- Przez wirusy nie da się przejść: odpychają gracza.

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
