-- VIve la Fête – fireworks for VI:MP – client
-- Every player near the show draws the rockets in their own game (particle effects are not synced), all from the same
-- random seed, so everyone sees the same rockets at the same places. Only the player who started it adds the bang
-- (an explosion of the game's firework type), which VI:MP passes on to the players nearby.
--
-- A rocket: a flare rises (a looped effect moved every frame leaves a trail of its particles), then at the top a
-- coloured flash of light, an air burst and sparks flying apart. The effects are the game's own, from its `core`
-- asset (names found by Kerosene's research, MIT).

local running = false
local stopNow = false

-- ---------------------------------------------------------------- natives (named if VI:MP has the name, else by id)
local function nat(name, id)
	local ok, f = pcall(function() return _G[name] end)
	if ok and type(f) == 'function' then return f end
	ok, f = pcall(function() return _G['N_' .. id] end)
	if ok and type(f) == 'function' then return f end
	return function(...) return Citizen.InvokeNative(tonumber(id), ...) end
end

local RequestPtfx    = nat('RequestNamedPtfxAsset', '0x43F2B1700D4DCAC4')
local PtfxLoaded     = nat('HasNamedPtfxAssetLoaded', '0x6EC70A299A448D0D')
local UseAsset       = nat('UseParticleFxAsset', '0x3DCB22ED5EF24F80')
local StartLoopedAt  = nat('N_0x98DF1D7AC33CD18C', '0x98DF1D7AC33CD18C')
local StartOnceAt    = nat('N_0xAEF262DAD70A4BA1', '0xAEF262DAD70A4BA1')
local MoveLooped     = nat('SetParticleFxLoopedOffsets', '0x36B017C42C5B56A0')
local ColourLooped   = nat('SetParticleFxLoopedColour', '0x9E39EF33DC678603')
local StopLooped     = nat('StopParticleFxLooped', '0xF774ECC4DD68F0C5')
local RemoveFx       = nat('RemoveParticleFx', '0x863676D6BA6A670A')
local Light          = nat('DrawLightWithRange', '0xF206D80B2D261FB3')

local function h32(s)
	local v = GetHashKey(s)
	if v >= 0x80000000 then v = v - 0x100000000 end   -- the game takes it as a signed int
	return v
end

local fxReady = false
local fxBroken = false
local warned = {}
local function report(key, text)
	if warned[key] then return end
	warned[key] = true
	TriggerServerEvent('vive:log', text)
end

local function ready()
	if fxReady then return true end
	local asset = h32(Config.Effects.asset)
	local ok, loaded = pcall(PtfxLoaded, asset)
	if ok and loaded then fxReady = true return true end
	pcall(RequestPtfx, asset)
	local untilMs = GetGameTimer() + 2000
	while GetGameTimer() < untilMs do
		ok, loaded = pcall(PtfxLoaded, asset)
		if ok and loaded then fxReady = true return true end
		Wait(50)
	end
	fxReady = true   -- `core` is always loaded in GTA VI; go on even if the check says no
	return true
end

local function loopAt(name, p, scale)
	if fxBroken then return 0 end
	pcall(UseAsset, h32(Config.Effects.asset))
	local ok, h = pcall(StartLoopedAt, h32(name), vector3(p.x, p.y, p.z), vector3(0.0, 0.0, 0.0), scale + 0.0, false, false, false, false, 0)
	if not ok then fxBroken = true report('loop', 'particle start failed: ' .. tostring(h)) return 0 end
	return tonumber(h) or 0
end

local function onceAt(name, p, scale)
	if fxBroken then return end
	pcall(UseAsset, h32(Config.Effects.asset))
	local ok, err = pcall(StartOnceAt, h32(name), vector3(p.x, p.y, p.z), vector3(0.0, 0.0, 0.0), scale + 0.0, false, false, false, false, 0)
	if not ok then report('once', 'one-shot particle failed: ' .. tostring(err)) end
end

local function move(h, p) if h > 0 then pcall(MoveLooped, h, vector3(p.x, p.y, p.z), vector3(0.0, 0.0, 0.0)) end end
local function colour(h, c) if h > 0 then pcall(ColourLooped, h, c[1] / 255.0, c[2] / 255.0, c[3] / 255.0, false) end end
local function release(h) if h > 0 then pcall(StopLooped, h, false) end end
local function kill(h) if h > 0 then pcall(StopLooped, h, false) pcall(RemoveFx, h, false) end end

-- ---------------------------------------------------------------- the bang (only in the starter's game)
local way = nil
local function burst(x, y, z, typ, scale)
	local t, k = typ or Config.ExplosionType, (scale or Config.BurstScale or 1.0) + 0.0
	if way == nil or way == 1 then
		if AddExplosion and pcall(AddExplosion, x, y, z, t, k, true, false, 0.0) then way = 1 return true end
	end
	if way == nil or way == 2 then
		if AddOwnedExplosion and pcall(AddOwnedExplosion, PlayerPedId(), vector3(x, y, z), t, k, true, false, 0.0) then way = 2 return true end
	end
	return false
end

-- ---------------------------------------------------------------- rocket kinds
-- Each kind gives the stars' directions (unit vectors, or shape points for the shapes) and how they fly.
-- Shapes (heart, cat) are drawn in a vertical plane that faces the camera of whoever watches.
local function camRight()
	local ok, rot = pcall(GetGameplayCamRot, 2)
	local h
	if ok and rot then h = math.rad(rot.z) else h = math.rad(GetEntityHeading(PlayerPedId())) end
	return vector3(math.cos(h), math.sin(h), 0.0)
end

local function sphere(n, flat)
	local out = {}
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + math.random() * 0.4
		local up = (math.random() * 1.4 - 0.5) * (flat or 1.0)
		local len = math.sqrt(1 + up * up)
		out[i] = vector3(math.cos(a) / len, math.sin(a) / len, up / len)
	end
	return out
end

local function ring(n)
	local tilt = math.random() * 0.6 - 0.3
	local out = {}
	for i = 1, n do
		local a = (i / n) * math.pi * 2
		out[i] = vector3(math.cos(a), math.sin(a), math.sin(a) * tilt)
	end
	return out
end

-- points of a shape in its own plane (x sideways, y up), size about 1
local function heartPoints(n)
	local out = {}
	for i = 1, n do
		local t = (i / n) * math.pi * 2
		local x = 16 * math.sin(t) ^ 3
		local y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
		out[i] = { x / 16, y / 16 }
	end
	return out
end

local function catPoints(n)
	local out = {}
	local head = n - 6
	for i = 1, head do                                   -- the face: a circle
		local a = (i / head) * math.pi * 2
		out[#out + 1] = { math.cos(a) * 0.8, math.sin(a) * 0.7 }
	end
	for _, p in ipairs({ { -0.75, 0.45 }, { -0.55, 1.15 }, { -0.25, 0.68 }, { 0.25, 0.68 }, { 0.55, 1.15 }, { 0.75, 0.45 } }) do
		out[#out + 1] = p                                -- the ears
	end
	return out
end

-- kind -> how it looks
local Kinds = {
	peony    = { stars = 10, speed = 14.0, life = 1.3, gravity = 0.35, effect = 'star' },
	chrysanthemum = { stars = 16, speed = 18.0, life = 1.1, gravity = 0.30, effect = 'star', flat = 0.7 },
	ring     = { stars = 14, speed = 16.0, life = 1.2, gravity = 0.15, effect = 'star', make = 'ring' },
	willow   = { stars = 12, speed = 9.0,  life = 2.8, gravity = 1.00, effect = 'willow' },
	palm     = { stars = 7,  speed = 13.0, life = 2.0, gravity = 0.80, effect = 'palm', flat = 0.5 },
	crossette = { stars = 6, speed = 12.0, life = 0.9, gravity = 0.30, effect = 'star', split = true },
	strobe   = { stars = 12, speed = 7.0,  life = 2.0, gravity = 0.25, effect = 'strobe', blink = true },
	heart    = { stars = 16, speed = 0.0,  life = 1.6, gravity = 0.10, effect = 'star', shape = 'heart', size = 14.0 },
	cat      = { stars = 20, speed = 0.0,  life = 1.8, gravity = 0.10, effect = 'star', shape = 'cat', size = 13.0 },
}

-- picks a kind by Config.Kinds weights (same random numbers in every game); only = the kinds chosen for this show
local function kindsFor(only)
	local list, total = {}, 0
	local allow = nil
	if type(only) == 'table' and #only > 0 then
		allow = {}
		for _, n in ipairs(only) do allow[n] = true end
	end
	for name, w in pairs(Config.Kinds or {}) do
		if Kinds[name] and w > 0 and (not allow or allow[name]) then list[#list + 1] = { name = name, w = w } total = total + w end
	end
	if allow and total == 0 then   -- chosen kinds that are set to 0 in the config: still let them come
		for name in pairs(allow) do if Kinds[name] then list[#list + 1] = { name = name, w = 1 } total = total + 1 end end
	end
	table.sort(list, function(a, b) return a.name < b.name end)   -- pairs() order differs: sort it
	return list, total
end
local kindList, kindTotal = kindsFor(nil)
local function pickKind()
	if kindTotal <= 0 then return 'peony' end
	local r = math.random() * kindTotal
	for _, k in ipairs(kindList) do
		r = r - k.w
		if r <= 0 then return k.name end
	end
	return kindList[#kindList].name
end

local function effectFor(name)
	local E = Config.Effects
	if name == 'willow' then return E.willow or E.star, E.willowScale or E.starScale end
	if name == 'palm' then return E.palm or E.trail, E.palmScale or E.trailScale end
	if name == 'strobe' then return E.strobe or E.star, E.strobeScale or E.starScale end
	return E.star, E.starScale
end

-- ---------------------------------------------------------------- one rocket
-- from: where it starts, top: where it bursts, c / c2: colours, loud: add the bang, kind: a name from Kinds,
-- plan: the stars' directions or shape points (made with the shared random numbers)
local function rocket(from, top, c, c2, loud, kindName, plan)
	CreateThread(function()
		local E = Config.Effects
		local K = Kinds[kindName] or Kinds.peony
		-- rise
		local trail = loopAt(E.trail, from, E.trailScale)
		colour(trail, c)
		local rise = Config.RiseSeconds * 1000
		local t0 = GetGameTimer()
		while not stopNow do
			local s = (GetGameTimer() - t0) / rise
			if s >= 1.0 then break end
			local e = 1.0 - (1.0 - s) * (1.0 - s)
			move(trail, vector3(from.x + (top.x - from.x) * e, from.y + (top.y - from.y) * e, from.z + (top.z - from.z) * e))
			Wait(0)
		end
		release(trail)
		if stopNow then kill(trail) return end

		-- burst
		if loud then burst(top.x, top.y, top.z) end
		onceAt(E.burst, top, E.burstScale)
		local fxName, fxScale = effectFor(K.effect)
		local targets = {}
		if K.shape then
			local right = camRight()
			for i, p in ipairs(plan) do
				targets[i] = vector3(top.x + right.x * p[1] * K.size, top.y + right.y * p[1] * K.size, top.z + p[2] * K.size)
			end
		end
		local stars = {}
		for i = 1, #plan do
			stars[i] = loopAt(fxName, top, fxScale)
			colour(stars[i], (i % 2 == 0 and c2) or c)
		end
		local life = K.life * 1000
		local flash = Config.FlashSeconds * 1000
		local split = {}
		t0 = GetGameTimer()
		while not stopNow do
			local ms = GetGameTimer() - t0
			if ms >= life then break end
			local secs = ms / 1000.0
			local fall = 4.9 * secs * secs * K.gravity
			for i = 1, #plan do
				local pos
				if K.shape then
					local e = math.min(1.0, secs / 0.45)   -- out to the shape fast, then hang there
					e = 1.0 - (1.0 - e) * (1.0 - e)
					local t = targets[i]
					pos = vector3(top.x + (t.x - top.x) * e, top.y + (t.y - top.y) * e, top.z + (t.z - top.z) * e - fall)
				else
					local d = plan[i]
					-- willows and palms slow down in the air
					local drag = (K.effect == 'willow' or K.effect == 'palm') and (1.0 - math.exp(-secs * 1.5)) / 1.5 or secs
					pos = vector3(top.x + d.x * K.speed * drag, top.y + d.y * K.speed * drag, top.z + d.z * K.speed * drag - fall)
				end
				move(stars[i], pos)
				if K.blink then   -- strobe: each star blinks with its own light
					if math.floor(ms / 90 + i * 1.7) % 3 == 0 then
						pcall(Light, pos, 255, 255, 255, 8.0, 180.0)
					end
				end
				if K.split and ms >= life - 40 and not split[i] then
					split[i] = pos
				end
			end
			if ms < flash then
				local fade = 1.0 - ms / flash
				pcall(Light, vector3(top.x, top.y, top.z), c[1], c[2], c[3], Config.FlashRange + 0.0, Config.FlashIntensity * fade)
			end
			Wait(0)
		end
		for _, h in ipairs(stars) do release(h) end

		-- crossette: each star bursts again
		if K.split and not stopNow then
			local small = {}
			for i = 1, #plan do
				local p = split[i]
				if p then
					onceAt(E.burst, p, E.burstScale * 0.5)
					for j = 1, 3 do
						local a = (j / 3) * math.pi * 2 + i
						local h = loopAt(fxName, p, fxScale * 0.7)
						colour(h, c2)
						small[#small + 1] = { h = h, p = p, d = vector3(math.cos(a), math.sin(a), 0.3) }
					end
				end
			end
			t0 = GetGameTimer()
			while not stopNow and GetGameTimer() - t0 < 700 do
				local secs = (GetGameTimer() - t0) / 1000.0
				for _, s in ipairs(small) do
					move(s.h, vector3(s.p.x + s.d.x * 8.0 * secs, s.p.y + s.d.y * 8.0 * secs, s.p.z + s.d.z * 8.0 * secs - 2.0 * secs * secs))
				end
				if secs < 0.3 then pcall(Light, small[1] and small[1].p or top, c2[1], c2[2], c2[3], 40.0, 150.0) end
				Wait(0)
			end
			for _, s in ipairs(small) do release(s.h) end
			Wait(1500)
			for _, s in ipairs(small) do kill(s.h) end
		end
		Wait(1500)
		for _, h in ipairs(stars) do kill(h) end
		kill(trail)
	end)
end

-- The plan of a rocket: made from the shared random numbers, so every game builds the same one
local function makePlan(kindName)
	local K = Kinds[kindName] or Kinds.peony
	if K.shape == 'heart' then return heartPoints(K.stars) end
	if K.shape == 'cat' then return catPoints(K.stars) end
	if K.make == 'ring' then return ring(K.stars) end
	return sphere(K.stars, K.flat)
end

local function pickColours()
	local n = #Config.Colours
	local a = math.random(n)
	local b = math.random(n)
	return Config.Colours[a], Config.Colours[b]
end

-- ---------------------------------------------------------------- the show
-- The show is a timeline made from the shared seed: rocket after rocket, each at a fixed time after the start. A game
-- that joins late (or comes near later) runs through the timeline from the start without drawing what is already
-- past, so it ends up with the same random numbers and sees the same rockets as everyone else.
local Paces = { calm = 1.8, normal = 1.0, wild = 0.5 }

local function show(d, loud, skipMs)
	running, stopNow = true, false
	ready()
	math.randomseed(d.seed or 1)
	kindList, kindTotal = kindsFor(d.kinds)
	local c = vector3(d.x + 0.0, d.y + 0.0, d.z + 0.0)
	local length = (d.seconds or 60) * 1000
	local finale = length - math.min(8000, length * 0.15)
	local pace = Paces[d.pace or 'normal'] or 1.0
	local gap = math.floor(1000 / math.max(1, Config.MaxPerSecond))
	local startMs = GetGameTimer() - (skipMs or 0)
	local at = 0           -- time of the next rocket on the timeline (ms after the start)
	local fired = 0
	local far2 = Config.ViewDistance * Config.ViewDistance

	local function oneRocket(kindName)
		local a = math.random() * math.pi * 2
		local r = math.random() * Config.Spread
		local top = vector3(c.x + math.cos(a) * r, c.y + math.sin(a) * r,
			c.z + Config.MinHeight + math.random() * (Config.MaxHeight - Config.MinHeight))
		local from = vector3(c.x + math.cos(a) * r * 0.3, c.y + math.sin(a) * r * 0.3, c.z + 1.0)
		local col, col2 = pickColours()
		kindName = kindName or pickKind()
		local plan = makePlan(kindName)
		-- wait for its time; draw it only if it is not past and this player is near enough
		local wait = startMs + at - GetGameTimer()
		if wait >= -500 then
			if wait > 0 then Wait(wait) end
			if stopNow then return end
			local me = GetEntityCoords(PlayerPedId())
			local dx, dy = me.x - c.x, me.y - c.y
			if dx * dx + dy * dy <= far2 then
				rocket(from, top, col, col2, loud, kindName, plan)
				fired = fired + 1
			end
		end
	end

	while at < length and not stopNow do
		local salvo
		if at >= finale then salvo = Config.MaxPerSecond
		elseif math.random() < 0.25 / pace then salvo = math.random(3, 5)
		else salvo = 1 end
		local same = (salvo > 1 and math.random() < 0.5) and pickKind() or nil   -- some salvos: all of one kind
		for _ = 1, salvo do
			if stopNow then break end
			oneRocket(same)
			at = at + gap
		end
		local pause = math.floor(math.random(300, 1400) * pace)
		if at < finale then at = at + pause end
	end
	if loud then
		TriggerServerEvent('vive:log', ('show over: %d rockets drawn (bang way %s, particles %s)'):format(fired, tostring(way), fxBroken and 'FAILED' or 'ok'))
	end
	running = false
	kindList, kindTotal = kindsFor(nil)
end

local function startShow(d, skipMs)
	if type(d) ~= 'table' or not d.x then return end
	if running then stopNow = true while running do Wait(50) end end   -- a new show replaces the old one
	local loud = d.starter == GetPlayerServerId(PlayerId()) and (skipMs or 0) == 0
	CreateThread(function()
		local ok, err = pcall(show, d, loud, skipMs)
		if not ok then TriggerServerEvent('vive:log', 'show aborted: ' .. tostring(err)) running = false end
	end)
end

RegisterNetEvent('vive:show', function(d, skipMs) CreateThread(function() startShow(d, skipMs) end) end)

-- joined while a show runs: ask for it
CreateThread(function()
	Wait(3000)
	TriggerServerEvent('vive:hello')
end)

RegisterNetEvent('vive:stop', function() stopNow = true end)

-- ---------------------------------------------------------------- the menu (/fireworks without a number)
local lang = Config.Language or 'auto'
if lang == 'auto' then
	local ok, l = pcall(function() return GetPlayerLanguage and GetPlayerLanguage() end)
	lang = (ok and type(l) == 'string' and l:sub(1, 2) == 'de') and 'de' or 'en'
end

local menuOpen = false
local function closeMenu()
	menuOpen = false
	SetNuiFocus(false, false)
	SendNUIMessage({ type = 'menu', on = false })
end

RegisterNetEvent('vive:menu', function()
	local kinds = {}
	for name in pairs(Kinds) do kinds[#kinds + 1] = name end
	table.sort(kinds, function(a, b) return (Config.KindOrder[a] or 99) < (Config.KindOrder[b] or 99) end)
	menuOpen = true
	SetNuiFocus(true, true)
	SendNUIMessage({ type = 'menu', on = true, lang = lang, kinds = kinds, running = running,
		maxMinutes = math.floor(Config.MaxSeconds / 60), presets = Config.MenuMinutes })
end)

RegisterNUICallback('start', function(data, cb)
	closeMenu()
	TriggerServerEvent('vive:start', { minutes = tonumber(data.minutes), pace = tostring(data.pace or 'normal'), kinds = data.kinds })
	cb({ ok = true })
end)
RegisterNUICallback('stop', function(_, cb) closeMenu() TriggerServerEvent('vive:stopAll') cb({ ok = true }) end)
RegisterNUICallback('close', function(_, cb) closeMenu() cb({ ok = true }) end)
RegisterNUICallback('test', function(data, cb) TriggerServerEvent('vive:testKind', tostring(data.kind or '')) cb({ ok = true }) end)

-- /fireworkstest: a number = only that explosion 40 m above you; a kind name (or nothing: a random one) = one rocket
RegisterNetEvent('vive:test', function(t, k)
	local p = GetEntityCoords(PlayerPedId())
	if type(t) == 'number' then
		local ok = burst(p.x + 0.0, p.y + 0.0, p.z + 40.0, t, k)
		TriggerServerEvent('vive:log', ('test burst type %s scale %s: %s'):format(tostring(t), tostring(k), ok and 'fired' or 'failed'))
		return
	end
	ready()
	stopNow = false
	local kindName = (type(t) == 'string' and Kinds[t]) and t or pickKind()
	local col, col2 = pickColours()
	rocket(vector3(p.x + 3.0, p.y + 3.0, p.z + 1.0), vector3(p.x + 8.0, p.y + 8.0, p.z + 45.0),
		col, col2, true, kindName, makePlan(kindName))
	CreateThread(function()
		Wait(500)
		TriggerServerEvent('vive:log', ('test rocket %s: particles %s, bang way %s'):format(kindName, fxBroken and 'FAILED' or 'started', tostring(way)))
	end)
end)
