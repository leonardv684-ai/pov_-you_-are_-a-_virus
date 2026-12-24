-- ServerScriptService.BakterieRuch (ModuleScript)
-- Gdzie bakteria moze wyjsc z podlogi (usta, pluca) i jak leci do gracza, omijajac kulki, zeby i sciany.
local Ruch = {}

local PLASKO = Vector3.new(1, 0, 1)
local USTA_MIN, USTA_MAX = Vector3.new(-212, 5, -10), Vector3.new(-62, 70, 182)

function Ruch.wUstach(p)
	return p:Max(USTA_MIN) == p and p:Min(USTA_MAX) == p
end

-- Punkt na podlodze, z ktorego widac gracza, albo nil. od, dalej: najblizsza i najdalsza odleglosc.
-- wolno(punkt): czy tam moze wyjsc, bez tego tylko w ustach.
function Ruch.miejsce(gracz, srednica, od, dalej, params, los, wolno)
	wolno = wolno or Ruch.wUstach
	local oczy = gracz + Vector3.new(0, 3, 0)
	for _ = 1, 16 do
		local kat = los:NextNumber(0, 2 * math.pi)
		local bok = Vector3.new(math.cos(kat), 0, math.sin(kat)) * los:NextNumber(od, dalej)
		local sciana = workspace:Raycast(oczy, bok, params)
		if not sciana then
			local ziemia = workspace:Raycast(oczy + bok, Vector3.new(0, -20, 0), params)
			if ziemia and ziemia.Normal.Y > 0.5 and wolno(ziemia.Position) then
				local sufit = workspace:Raycast(ziemia.Position + Vector3.new(0, 0.2, 0), Vector3.new(0, srednica + 1.5, 0), params)
				if not sufit then return ziemia.Position end
			end
		end
	end
	return nil
end

-- w: { poz, r, cfg, omija, omijaDo }. Przesuwa w.poz o jeden krok w strone punktu cel.
function Ruch.krok(w, cel, dt, teraz, params)
	local droga = cel - w.poz
	if droga.Magnitude < 0.05 then return end
	local zapas = w.r + 0.8
	local function zderzenie(kierunek) return workspace:Raycast(w.poz, kierunek * zapas, params) end

	local kierunek = droga.Unit
	if w.omija and teraz < w.omijaDo and not zderzenie(w.omija) then
		kierunek = w.omija
	else
		w.omija = nil
		local sciana = zderzenie(kierunek)
		if sciana then
			local wzdluz = kierunek - sciana.Normal * kierunek:Dot(sciana.Normal)
			local przod = if (kierunek * PLASKO).Magnitude > 0.05 then (kierunek * PLASKO).Unit else Vector3.xAxis
			local bok = Vector3.new(-przod.Z, 0, przod.X) * (w.strona or 1)
			local proby = { (przod + Vector3.yAxis).Unit, (przod + bok).Unit, bok, (przod - bok).Unit, -bok, Vector3.yAxis, (bok - przod).Unit }
			if wzdluz.Magnitude > 0.4 then table.insert(proby, 1, wzdluz.Unit) end
			kierunek = nil
			for _, proba in proby do
				if not zderzenie(proba) then
					kierunek, w.omija, w.omijaDo = proba, proba, teraz + 0.4
					break
				end
			end
			if not kierunek then return end
		end
	end

	local nowa = w.poz + kierunek * math.min(w.cfg.Predkosc * dt, droga.Magnitude)
	local ziemia = workspace:Raycast(nowa, Vector3.new(0, -w.r - 0.2, 0), params)
	if ziemia then nowa = Vector3.new(nowa.X, ziemia.Position.Y + w.r + 0.2, nowa.Z) end
	w.poz = nowa
end

-- Obok jest tylko niewidzialny (Invisibility z panelu admina): najpierw odlatuje od niego (od), potem krazy po okolicy.
-- w jak w krok, wolno(punkt podlogi): czy tam moze leciec, bez tego tylko w ustach. inni: wrogowie, w ktorych nie wchodzi.
function Ruch.krazy(w, od, dt, teraz, params, los, wolno, inni)
	wolno = wolno or Ruch.wUstach
	if not w.krazyl then
		w.dokad, w.szukaOd, w.dom = nil, 0, w.poz
		w.odlatuje = (w.poz - od).Magnitude < 40 and not (w.start and teraz - w.start < 2) -- swiezo wypuszczony tylko krazy
		w.krazyl = true
		if w.model then w.model:SetAttribute("Krazy", true) end -- klient: patrzy tam, gdzie leci
	end
	if w.dokad and ((w.dokad - w.poz).Magnitude < 1.5 or teraz > w.dokadDo) then
		if w.odlatuje then w.odlatuje, w.dom = false, w.poz end
		w.dokad = nil
	end
	local szybkosc = w.cfg.Predkosc * (if w.odlatuje then 1.2 else 0.6)
	if not w.dokad and teraz >= w.szukaOd then
		w.szukaOd = teraz + 0.5
		local najlepsza = -math.huge
		local nadNim = workspace:Raycast(w.poz, Vector3.new(0, w.r + 5, 0), params)
		local wyzej = w.poz + Vector3.new(0, math.max((if nadNim then nadNim.Distance else w.r + 5) - w.r, 0), 0)
		for proba = 1, 16 do
			local skad = if proba % 2 == 0 then wyzej else w.poz -- na stoku z dolu nic nie widac
			local kat = los:NextNumber(0, 2 * math.pi)
			local kier = Vector3.new(math.cos(kat), 0, math.sin(kat))
			if proba > 10 and w.dokad then break end
			local ile = if proba > 10 then los:NextNumber(3, 9) elseif w.odlatuje then los:NextNumber(10, 32) else los:NextNumber(8, 22) -- ciasno: blizej
			if workspace:Raycast(skad, kier * (ile + w.r + 1), params) then continue end
			local ziemia = workspace:Raycast(skad + kier * ile, Vector3.new(0, -30, 0), params)
			if not ziemia or ziemia.Normal.Y < 0.5 or not wolno(ziemia.Position) then continue end
			local sufit = workspace:Raycast(ziemia.Position + Vector3.new(0, 0.2, 0), Vector3.new(0, 2 * w.r + 7, 0), params)
			local wolne = (if sufit then sufit.Distance else 2 * w.r + 7) - 2 * w.r - 1
			if wolne < 0 then continue end
			local punkt = ziemia.Position + Vector3.new(0, w.r + 0.5 + los:NextNumber(0, math.min(wolne, 5)), 0)
			local ocena = if w.odlatuje then (punkt - od).Magnitude + 10 * kier:Dot((w.poz - od).Unit) else los:NextNumber(0, 10) - math.max((punkt - w.dom).Magnitude - 30, 0)
			if ocena > najlepsza then w.dokad, najlepsza = punkt, ocena end
		end
		if w.dokad then w.dokadDo = teraz + (w.dokad - w.poz).Magnitude / szybkosc * 1.5 + 1 end
	end
	if not w.dokad then return end
	local zwykla = w.cfg.Predkosc
	w.cfg.Predkosc = szybkosc
	Ruch.krok(w, w.dokad, dt, teraz, params)
	w.cfg.Predkosc = zwykla
	for _, inny in inni or {} do
		local bok = (w.poz - inny.poz) * PLASKO
		local brak = w.r + inny.r + 0.5 - bok.Magnitude
		if inny ~= w and brak > 0 and bok.Magnitude > 0.01 and not workspace:Raycast(w.poz, bok.Unit * (w.r + 0.5), params) then
			w.poz += bok.Unit * math.min(brak, 6 * dt)
		end
	end
end

-- Znowu kogos widzi: koniec krazenia.
function Ruch.dosc(w)
	if not w.krazyl then return end
	w.krazyl, w.dokad = nil, nil
	if w.model then w.model:SetAttribute("Krazy", nil) end
end

return Ruch
