-- VIve la Fête – fireworks for VI:MP – server
--   /fireworks                 a menu: length (up to Config.MaxSeconds), pace, which kinds of rockets
--   /fireworks <minutes>       a show above you at once (also 90s for seconds), e.g. /fireworks 10
--   /fireworksstop             stops a running show for everyone
--   /fireworkstest [kind]      one rocket above you (only you see it); no kind: a random one
--   /fireworkstest t [s]       only the explosion of type t (scale s) above you, to try things out
-- Every player within Config.ViewDistance draws the rockets; the bang comes from the admin's game and VI:MP passes
-- it on. A player who joins during a show gets it and comes in where it is.

local current = nil   -- the running show: the data sent to everyone + when it started (ms)

local function allowed(src)
	return src ~= 0 and IsPlayerAceAllowed(src, Config.Permission)
end

local function reply(src, text)
	TriggerClientEvent('chat:addMessage', src, { args = { 'VIVE', text } })
end

local Paces = { calm = true, normal = true, wild = true }

local function startShow(src, seconds, pace, kinds)
	local c = GetEntityCoords(GetPlayerPed(src))
	if not c or (c.x == 0 and c.y == 0) then reply(src, 'Position not known yet, try again in a moment.') return end
	seconds = math.floor(math.max(10, math.min(Config.MaxSeconds, seconds)))
	if not Paces[pace] then pace = 'normal' end
	local list = nil
	if type(kinds) == 'table' then
		list = {}
		for _, k in ipairs(kinds) do
			if type(k) == 'string' and Config.Kinds[k] ~= nil and #list < 20 then list[#list + 1] = k end
		end
		if #list == 0 then list = nil end
	end
	local d = { seconds = seconds, seed = os.time(), x = c.x, y = c.y, z = c.z, starter = src, pace = pace, kinds = list }
	current = { d = d, started = GetGameTimer() }
	print(('[vive] %s | show of %d s (%s%s) started by %s'):format(os.date('%Y-%m-%d %H:%M:%S'), seconds, pace,
		list and (', ' .. table.concat(list, ' ')) or '', GetPlayerName(src) or src))
	TriggerClientEvent('vive:show', -1, d, 0)
	local m = seconds >= 120 and (math.floor(seconds / 60 + 0.5) .. ' min') or (seconds .. ' s')
	reply(src, ('Fireworks for %s. VIVE ! 🎆'):format(m))
end

-- "10" = 10 minutes, "90s" = 90 seconds, "5m" = 5 minutes
local function parseLength(arg)
	if not arg then return nil end
	local n, unit = tostring(arg):lower():match('^(%d+%.?%d*)([sm]?)$')
	n = tonumber(n)
	if not n then return nil end
	if unit == 's' then return n end
	return n * 60
end

RegisterCommand('fireworks', function(src, args)
	if src == 0 then print('[vive] /fireworks works in game only (the show is above a player)') return end
	if not allowed(src) then reply(src, 'Not allowed.') return end
	local seconds = parseLength(args[1])
	if not seconds then
		TriggerClientEvent('vive:menu', src)
		return
	end
	startShow(src, seconds, args[2] or 'normal', nil)
end, false)

RegisterNetEvent('vive:start', function(o)
	local src = source
	if not allowed(src) or type(o) ~= 'table' then return end
	local minutes = tonumber(o.minutes) or (Config.DefaultSeconds / 60)
	startShow(src, minutes * 60, tostring(o.pace or 'normal'), o.kinds)
end)

local function stopAll(src)
	if src == 0 or not allowed(src) then return end
	current = nil
	TriggerClientEvent('vive:stop', -1)
	reply(src, 'Fireworks stopped.')
end
RegisterCommand('fireworksstop', function(src) stopAll(src) end, false)
RegisterNetEvent('vive:stopAll', function() stopAll(source) end)

-- someone joined: give them the running show, at the point where it is
RegisterNetEvent('vive:hello', function()
	local src = source
	if not current then return end
	local past = GetGameTimer() - current.started
	if past >= current.d.seconds * 1000 then current = nil return end
	TriggerClientEvent('vive:show', src, current.d, past)
end)

-- /fireworkstest [kind] | /fireworkstest <type> [scale]
local kindNames = 'peony chrysanthemum ring willow palm crossette strobe heart cat'
RegisterCommand('fireworkstest', function(src, args)
	if src == 0 or not allowed(src) then return end
	if not args[1] or not tonumber(args[1]) then
		local kind = args[1] and tostring(args[1]):lower():sub(1, 20) or nil
		TriggerClientEvent('vive:test', src, kind)
		reply(src, 'Test rocket above you' .. (kind and (': ' .. kind) or '') .. '. Kinds: ' .. kindNames)
		return
	end
	local t = math.floor(tonumber(args[1]) or Config.ExplosionType)
	local k = tonumber(args[2]) or Config.BurstScale or 1.0
	if t < 0 or t > 80 then reply(src, 'Type 0 to 80.') return end
	k = math.max(0.0, math.min(5.0, k))
	TriggerClientEvent('vive:test', src, t, k)
	reply(src, ('Test burst: type %d, scale %.1f'):format(t, k))
end, false)

RegisterNetEvent('vive:testKind', function(kind)
	local src = source
	if not allowed(src) then return end
	TriggerClientEvent('vive:test', src, tostring(kind or ''):lower():sub(1, 20))
end)

RegisterNetEvent('vive:log', function(text)
	print(('[vive] %s reports: %s'):format(GetPlayerName(source) or source, tostring(text):sub(1, 300)))
end)

print('[vive] ready. Meow! =^.^=')
