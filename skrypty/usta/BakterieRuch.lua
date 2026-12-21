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

return Ruch
