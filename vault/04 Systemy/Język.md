---
tags: [system]
---
# Język

Duży ruchomy język w [[01 Usta|ustach]], model `Workspace.język`.

- Siatka z 8 kośćmi: Nasada, Seg1-Seg6, Czubek. Podnosi się falą od nasady do czubka.
- Pełny ruch trwa **2,4 s**.
- Podniesiony dotyka podniebienia, a nad dziurą do gardła zostaje około 7 studów.
- Gracz steruje promptem „Raise tongue” / „Close tongue” (klawisz E albo kliknięcie w prompt), widocznym **tylko z wykałaczką w ręce** ([[Narzędzia]]).
- Leżący język zasłania dziurę do [[03 Płuca|płuc]], podniesiony ją odsłania.
- **Nie da się go zamknąć, gdy pod nim jest gracz** (wciskało go pod mapę). Prompt pokazuje wtedy przez 2 s „Someone is under the tongue!”. Gdy ktoś wejdzie pod język w trakcie opadania, język wraca do góry. Stanie na języku nie przeszkadza. Tak samo działa automatyczne opadanie po wylocie z płuc: próbuje ponownie, aż będzie pusto. Pilnuje tego `JezykSerwer`. Dodane 23.12.2026. Test na 2 graczy w Studio: zamykanie nad drugim graczem jest blokowane, a gracz wchodzący pieszo podczas opadania zostaje na podłodze. Przy okazji naprawione: zawracający język przeskakiwał czubkiem w dół (`JezykRuch.najwyzszaPozycja`). Do sprawdzenia: stanie na języku, wejście od czubka, opadanie po wylocie z płuc.
- Kolizje jadą razem z kośćmi, więc po języku można chodzić.
- Kolizje mają kształt siatki: 8 wypukłych brył, po jednej na kość. Wcześniej były to węższe bloki i wirus wchodził w boki języka. Bryły buduje `skrypty/usta/KolizjeJezyka.lua` (uruchamiany ręcznie w Studio, trzeba powtórzyć po zmianie siatki języka). Naprawione 22.12.2026, przetestowane przez użytkownika.

Z dowolnego skryptu serwera:

```lua
ServerStorage.PodnoszenieJezyka:Fire(true)   -- podnieś
ServerStorage.PodnoszenieJezyka:Fire(false)  -- opuść (nie zadziała, gdy ktoś jest pod językiem)
ServerStorage.PodnoszenieJezyka:Fire()       -- przełącz
```
