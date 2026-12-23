-- ReplicatedStorage.JelitaDane (ModuleScript)
-- Pokoje jelit (Workspace.Jelita): nazwa na ekranie, zakres, podloga, sufit, miejsce odrodzenia.
-- Uklad z gory jak na zdjeciu: x rosnie w dol zdjecia, z w prawo. W srodku jelito cienkie, dookola grube.
-- Tych samych zakresow uzywa skrypty/jelita/BudowaJelit.lua.
local p = Vector3.new
local Dane = {}

Dane.POKOJE = {
	-- jelito cienkie
	{ id = "01 dwunastnica", nazwa = "The duodenum", x0 = 392, x1 = 452, z0 = 58, z1 = 118, dol = -358, sufit = -314, odrodzenie = p(410, -354, 88) },
	{ id = "02 sala zolci", nazwa = "The bile pool", x0 = 452, x1 = 532, z0 = 43, z1 = 133, dol = -376, sufit = -324, odrodzenie = p(516, -372, 88) },
	{ id = "03 jelito czcze", nazwa = "The first loop", x0 = 532, x1 = 602, z0 = 43, z1 = 133, dol = -402, sufit = -346, odrodzenie = p(594, -398, 88) },
	{ id = "04 niski tunel", nazwa = "The low tunnel", x0 = 602, x1 = 672, z0 = 58, z1 = 118, dol = -402, sufit = -366, odrodzenie = p(637, -398, 88) },
	{ id = "05 las kosmkow", nazwa = "The villi forest", x0 = 672, x1 = 782, z0 = 38, z1 = 138, dol = -402, sufit = -350, odrodzenie = p(690, -398, 88) },
	{ id = "06 krety zwoj", nazwa = "The twisted loop", x0 = 672, x1 = 782, z0 = 138, z1 = 236, dol = -402, sufit = -370, odrodzenie = p(727, -398, 153) },
	{ id = "07 waski zwoj", nazwa = "The narrow loop", x0 = 672, x1 = 782, z0 = -60, z1 = 38, dol = -402, sufit = -370, odrodzenie = p(727, -398, 23) },
	{ id = "08 kopuly odpornosci", nazwa = "The defense domes", x0 = 782, x1 = 892, z0 = 138, z1 = 236, dol = -402, sufit = -352, odrodzenie = p(837, -398, 160) },
	{ id = "09 papka", nazwa = "The food mush", x0 = 782, x1 = 892, z0 = 38, z1 = 138, dol = -402, sufit = -352, odrodzenie = p(837, -398, 60) },
	{ id = "10 ostatni zwoj", nazwa = "The last loop", x0 = 782, x1 = 892, z0 = -60, z1 = 38, dol = -402, sufit = -370, odrodzenie = p(806, -398, -11) },
	-- jelito grube
	{ id = "11 katnica", nazwa = "The cecum", x0 = 782, x1 = 892, z0 = -140, z1 = -60, dol = -402, sufit = -346, odrodzenie = p(850, -398, -84) },
	{ id = "12 wyrostek", nazwa = "The appendix", x0 = 892, x1 = 972, z0 = -130, z1 = -70, dol = -402, sufit = -378, odrodzenie = p(908, -398, -100) },
	{ id = "13 okreznica wstepujaca", nazwa = "The climbing colon", x0 = 672, x1 = 782, z0 = -140, z1 = -60, dol = -377, sufit = -324, odrodzenie = p(760, -373, -100) },
	{ id = "14 prawe zgiecie", nazwa = "The right bend", x0 = 602, x1 = 672, z0 = -140, z1 = -60, dol = -352, sufit = -306, odrodzenie = p(637, -348, -92) },
	{ id = "15 okreznica prawa", nazwa = "The bacteria garden", x0 = 602, x1 = 672, z0 = -60, z1 = 38, dol = -352, sufit = -306, odrodzenie = p(637, -348, -11) },
	{ id = "16 okreznica srodek", nazwa = "The big hallway", x0 = 602, x1 = 672, z0 = 38, z1 = 138, dol = -352, sufit = -306, odrodzenie = p(637, -348, 88) },
	{ id = "17 okreznica lewa", nazwa = "The gas tunnel", x0 = 602, x1 = 672, z0 = 138, z1 = 236, dol = -352, sufit = -306, odrodzenie = p(637, -348, 187) },
	{ id = "18 lewe zgiecie", nazwa = "The left bend", x0 = 602, x1 = 672, z0 = 236, z1 = 316, dol = -352, sufit = -306, odrodzenie = p(637, -348, 268) },
	{ id = "19 okreznica zstepujaca", nazwa = "The falling colon", x0 = 672, x1 = 782, z0 = 236, z1 = 316, dol = -377, sufit = -324, odrodzenie = p(760, -373, 276) },
	{ id = "20 sucha okreznica", nazwa = "The dry colon", x0 = 782, x1 = 892, z0 = 236, z1 = 316, dol = -402, sufit = -346, odrodzenie = p(862, -398, 276) },
	{ id = "21 esica", nazwa = "The S bend", x0 = 892, x1 = 972, z0 = 216, z1 = 316, dol = -402, sufit = -356, odrodzenie = p(932, -398, 266) },
	{ id = "22 jaskinia polipow", nazwa = "The polyp cave", x0 = 892, x1 = 972, z0 = 126, z1 = 216, dol = -402, sufit = -356, odrodzenie = p(932, -398, 171) },
	{ id = "23 odbytnica", nazwa = "The last room", x0 = 892, x1 = 992, z0 = 36, z1 = 126, dol = -414, sufit = -364, odrodzenie = p(936, -410, 78) },
	{ id = "24 wyjscie", nazwa = "The way out", x0 = 992, x1 = 1330, z0 = 36, z1 = 126, dol = -414, sufit = -364, odrodzenie = p(1290, -410, 78) },
}

-- numer pokoju w jelitach albo nil. Okreznica biegnie nad niskim tunelem, dlatego liczy sie tez wysokosc.
function Dane.pokoj(q)
	if q.X < 392 or q.X > 1330 or q.Y > -300 or q.Y < -430 then return nil end
	for i, b in Dane.POKOJE do
		if q.X >= b.x0 and q.X < b.x1 and q.Z >= b.z0 and q.Z < b.z1 and q.Y > b.dol - 6 and q.Y < b.sufit + 2 then return i end
	end
	return nil
end

return Dane
