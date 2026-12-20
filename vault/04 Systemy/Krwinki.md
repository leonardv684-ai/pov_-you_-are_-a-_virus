---
tags: [system]
---
# Krwinki

Czerwone krwinki spływają żyłą `Zjezdzalnia zyly` (22 segmenty) z [[02 Nos|nosa]] w dół.

- `Workspace.Spawner` tworzy około 8 kopii `krwinka` na sekundę (`task.wait(0.12)`).
- `KrwinkaGuard` prowadzi je z prędkością 30 studów/s i usuwa te, które wypadły.
- `krwinka 2.0` to druga wersja, popychana siłowo. Nie widać, żeby była używana.

Każda krwinka znika po 45 s.
