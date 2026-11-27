-- PLATINUM JOINER PRO (COBALT EDITION) | Anti-Die + Real Server Hopper + 20M–5B Radar + Carpet TP + Invis Underground
-- Premium Gradient UI + Tween Animations + TeleportInitFailed Retry + Queue-On-Teleport + Standalone Side Dock

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
	task.wait(0.05)
	LocalPlayer = Players.LocalPlayer
end

local SCRIPT_RAW_URL = "https://raw.githubusercontent.com/diaoautan-web/platinum-joiner-pro/main/Continents/bttnb-crazyoo-hub.lua"

local function resolveUiParent()
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:FindFirstChild("PlayerGui")
	if pg then return pg end
	if typeof(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and hui then return hui end
	end
	local okCore, core = pcall(function() return CoreGui end)
	if okCore and core then return core end
	return LocalPlayer
end

local UiParent = resolveUiParent()

pcall(function()
	for _, container in ipairs({ UiParent, LocalPlayer:FindFirstChildOfClass("PlayerGui"), CoreGui }) do
		if container then
			for _, name in ipairs({
				"PlatinumJoinerPro",
				"PlatinumJoinerHub",
				"BttnbCrazyooStealthHub",
				"BttnbCrazyooFullRed",
				"BttnbCrazyooV2Hub",
			}) do
				local old = container:FindFirstChild(name)
				if old then old:Destroy() end
			end
		end
	end
end)

--// COBALT PLATINUM DESIGN TOKENS
local UI = {
	Bg = Color3.fromRGB(8, 12, 22),
	Panel = Color3.fromRGB(14, 21, 36),
	Card = Color3.fromRGB(19, 29, 50),
	CardHover = Color3.fromRGB(26, 40, 68),
	HeaderA = Color3.fromRGB(18, 46, 94),
	HeaderB = Color3.fromRGB(11, 22, 44),
	Accent = Color3.fromRGB(56, 162, 255),
	AccentBright = Color3.fromRGB(122, 204, 255),
	AccentDark = Color3.fromRGB(27, 68, 132),
	Mint = Color3.fromRGB(64, 232, 184),
	Danger = Color3.fromRGB(255, 86, 108),
	Text = Color3.fromRGB(244, 249, 255),
	Muted = Color3.fromRGB(144, 170, 208),
}

local DefaultState = {
	-- Joiner & Hopper
	AutoJoin20M5B = false,
	AutoTpAfterJoin = true,
	EquipCarpetOnTp = true,
	MinFilterM = 20, -- 20M
	MaxFilterB = 5, -- 5B
	PreferLowPing = true,

	-- Survival & Anti-Die
	AntiDie = true,
	AntiVoidRescue = true,
	VoidFloorY = -22,
	AntiTouchKill = false,
	AntiRagdoll = true,
	AntiDropBrainrot = true,

	-- Stealth, Packet & Movement
	InvisUnderground = false,
	UndergroundDepth = 9,
	ServerPacketSpam = false,
	PacketRate = 18,
	AutoStealHold = false, -- GUI only
	NormalSpeed = 32,
	CarrySpeed = 28,
	AutoCarrySpeed = true,
	InfJumpBypass = false,
	NoWalkAnim = false,
	DropDownBoost = 44,
	StealthAntiKick = true,
	NoSitTrap = true,

	-- Visuals & World
	EspPeople = false,
	EspBrainrots = false,
	Fullbright = false,
	NoFog = false,
	HideOtherPlayers = false,

	-- UI
	LockUi = false,
	Tab = "JOINER",
}

local State = {}
for k, v in pairs(DefaultState) do
	State[k] = v
end
State.AntiDropBrainrot = true

local CONFIG_FILE = "platinum_pro_config.json"
local VISITED_FILE = "platinum_pro_visited.json"
local memoryConfig = nil
local visitedJobIds = {}
local scannedServersList = {}
local realMatchedBrainrots = {}
local scanStatusText = "READY • SCAN OR AUTO JOIN"
local isScanningNow = false
local isTeleporting = false
local hopCursor = nil
local activeTpTarget = nil
local lastMoveToTick = 0
local lastSafeGroundCFrame = nil

--// QUEUE ON TELEPORT (KEEPS SCRIPT RUNNING ACROSS SERVER HOPS)
local queuedAlready = false
local function armQueueOnTeleport()
	if queuedAlready then return end
	local qfn = (typeof(queue_on_teleport) == "function" and queue_on_teleport)
		or (syn and typeof(syn.queue_on_teleport) == "function" and syn.queue_on_teleport)
		or (fluxus and typeof(fluxus.queue_on_teleport) == "function" and fluxus.queue_on_teleport)
	if qfn then
		queuedAlready = true
		pcall(function()
			qfn(string.format('loadstring(game:HttpGet("%s"))()', SCRIPT_RAW_URL))
		end)
	end
end

--// CONFIG & VISITED PERSISTENCE
local function loadVisited()
	if typeof(isfile) == "function" and typeof(readfile) == "function" then
		local okE, ex = pcall(isfile, VISITED_FILE)
		if okE and ex then
			local okR, raw = pcall(readfile, VISITED_FILE)
			if okR and type(raw) == "string" then
				local okD, dec = pcall(function() return HttpService:JSONDecode(raw) end)
				if okD and type(dec) == "table" then
					visitedJobIds = dec
				end
			end
		end
	end
end

local function saveVisited()
	if game.JobId and game.JobId ~= "" then
		visitedJobIds[game.JobId] = os.time()
	end
	if typeof(writefile) == "function" then
		pcall(function()
			writefile(VISITED_FILE, HttpService:JSONEncode(visitedJobIds))
		end)
	end
end

local function buildSavable()
	local out = {}
	for k in pairs(DefaultState) do
		if k ~= "Tab" and k ~= "AntiDropBrainrot" then
			out[k] = State[k]
		end
	end
	return out
end

local function saveSettings()
	local payload = buildSavable()
	memoryConfig = {}
	for k, v in pairs(payload) do memoryConfig[k] = v end
	if typeof(writefile) == "function" then
		local okE, enc = pcall(function() return HttpService:JSONEncode(payload) end)
		if okE and enc then
			local okW = pcall(writefile, CONFIG_FILE, enc)
			if okW then return true, "SAVED" end
		end
	end
	return true, "SAVED MEM"
end

local function applyConfig(tbl)
	if type(tbl) ~= "table" then return false end
	for k, defVal in pairs(DefaultState) do
		if k ~= "Tab" and k ~= "AntiDropBrainrot" and tbl[k] ~= nil then
			if type(tbl[k]) == type(defVal) then
				State[k] = tbl[k]
			end
		end
	end
	State.AntiDropBrainrot = true
	return true
end

local function loadSettings()
	loadVisited()
	if typeof(isfile) == "function" and typeof(readfile) == "function" then
		local okE, ex = pcall(isfile, CONFIG_FILE)
		if okE and ex then
			local okR, raw = pcall(readfile, CONFIG_FILE)
			if okR and type(raw) == "string" and raw ~= "" then
				local okD, dec = pcall(function() return HttpService:JSONDecode(raw) end)
				if okD and applyConfig(dec) then return true, "LOADED" end
			end
		end
	end
	if type(memoryConfig) == "table" and applyConfig(memoryConfig) then
		return true, "LOADED MEM"
	end
	return false, "NO SAVE"
end

local function resetSettings()
	for k, v in pairs(DefaultState) do State[k] = v end
	State.AntiDropBrainrot = true
	visitedJobIds = {}
	saveVisited()
	return true, "RESET"
end

--// CHARACTER HELPERS
local function getChar() return LocalPlayer.Character end
local function getRoot()
	local c = getChar()
	return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChildWhichIsA("BasePart")) or nil
end
local function getHum()
	local c = getChar()
	return c and c:FindFirstChildOfClass("Humanoid") or nil
end

local function isNonBrainrotTool(tool)
	if not tool or not tool:IsA("Tool") then return false end
	local n = tool.Name:lower()
	return n:find("carpet") ~= nil or n:find("coil") ~= nil or n:find("medusa") ~= nil
		or n:find("slap") ~= nil or n:find("bat") ~= nil or n:find("club") ~= nil
		or n:find("hammer") ~= nil or n:find("axe") ~= nil or n:find("grap") ~= nil
end

--// ANTI-DIE + VOID RESCUE + ANTI-TOUCH KILL (FIXES DYING)
local function runAntiDieSystem()
	local char = getChar()
	local hum = getHum()
	local root = getRoot()
	if not char or not hum or not root then return end

	if hum.Health > 0 and hum.FloorMaterial ~= Enum.Material.Air and root.Position.Y > (State.VoidFloorY + 6) then
		lastSafeGroundCFrame = root.CFrame + Vector3.new(0, 3, 0)
	end

	if State.AntiVoidRescue and root.Position.Y <= State.VoidFloorY then
		pcall(function()
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			if lastSafeGroundCFrame then
				root.CFrame = lastSafeGroundCFrame
			else
				root.CFrame = CFrame.new(root.Position.X, 28, root.Position.Z)
			end
			hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		end)
	end

	if State.AntiDie then
		pcall(function()
			hum.BreakJointsOnDeath = false
			if hum:FindFirstChild("RequiresNeck") then
				hum.RequiresNeck = false
			end
			if hum.Health > 0 and hum.Health < hum.MaxHealth then
				hum.Health = hum.MaxHealth
			end
			local st = hum:GetState()
			if st == Enum.HumanoidStateType.Dead
				or st == Enum.HumanoidStateType.Ragdoll
				or st == Enum.HumanoidStateType.FallingDown
				or st == Enum.HumanoidStateType.Physics
			then
				hum:ChangeState(Enum.HumanoidStateType.GettingUp)
			end
		end)
	end

	if State.AntiTouchKill then
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") and part ~= root then
				pcall(function()
					part.CanTouch = false
				end)
			end
		end
	end

	if State.AntiRagdoll then
		pcall(function()
			if hum.PlatformStand then hum.PlatformStand = false end
			if State.NoSitTrap and hum.Sit then hum.Sit = false end
		end)
		for _, desc in ipairs(char:GetDescendants()) do
			if desc:IsA("BallSocketConstraint") or desc:IsA("HingeConstraint") then
				pcall(function() desc.Enabled = false end)
			end
		end
		if root.AssemblyAngularVelocity.Magnitude > 14 then
			pcall(function() root.AssemblyAngularVelocity = Vector3.zero end)
		end
	end
end

--// REAL BRAINROT & REAL VALUE PARSER (20M - 5B)
local JUNK_NAMES = {
	"baseplate", "spawn", "pad", "button", "btn", "prompt", "wall", "floor", "ceiling",
	"door", "gate", "bridge", "zone", "area", "shop", "store", "crate", "chest", "box",
	"cash", "money", "coin", "gem", "gems", "speed", "jump", "timer", "countdown",
	"leaderboard", "stat", "stats", "hud", "gui", "frame", "label", "text", "logo",
	"part", "hitbox", "sensor", "trigger", "collider", "anchor", "effect", "fx", "collect"
}

local function isJunkLabel(name)
	if type(name) ~= "string" then return true end
	local trimmed = name:match("^%s*(.-)%s*$") or ""
	if #trimmed < 3 or #trimmed > 34 then return true end
	if trimmed:match("^%$?%d+%.?%d*[KMBTkmbts/]*$") then return true end
	local low = trimmed:lower()
	for _, bad in ipairs(JUNK_NAMES) do
		if low == bad or low:find("^" .. bad .. "[_%s%d]") or low:find("[_%s]" .. bad .. "$") then
			return true
		end
	end
	return false
end

local function formatShortValue(num)
	if num >= 1e9 then return string.format("%.2fB", num / 1e9) end
	if num >= 1e6 then return string.format("%.1fM", num / 1e6) end
	if num >= 1e3 then return string.format("%.1fK", num / 1e3) end
	return tostring(math.floor(num))
end

local function parseRealCurrency(txt)
	if type(txt) ~= "string" then return nil end
	local hasMoney = txt:find("%$") ~= nil or txt:lower():find("/s") ~= nil or txt:match("[%d,]+%.?%d*%s*[MBmb]") ~= nil
	if not hasMoney then return nil end
	local clean = txt:gsub(",", ""):gsub("%$", ""):gsub("/s", ""):gsub("/sec", ""):upper()
	local numStr, suffix = clean:match("(%d+%.?%d*)%s*([MB]?)")
	local n = tonumber(numStr)
	if not n then return nil end
	if suffix == "M" then n = n * 1e6
	elseif suffix == "B" then n = n * 1e9
	elseif n < 1e6 then return nil
	end
	return n
end

local function getFilterBounds()
	local minV = math.max(1e6, (State.MinFilterM or 20) * 1e6)
	local maxV = math.max(minV, (State.MaxFilterB or 5) * 1e9)
	return minV, maxV
end

local function extractRealBrainrot(inst)
	if not inst or not inst.Parent then return nil end
	if inst == Workspace or inst == Workspace.CurrentCamera then return nil end
	if inst:IsDescendantOf(Players) then return nil end

	local realVal = nil
	local realName = nil

	for attrName, val in pairs(inst:GetAttributes()) do
		local aLow = tostring(attrName):lower()
		if type(val) == "string" and (aLow:find("brainrot") or aLow:find("character") or aLow:find("unit") or aLow:find("name")) then
			if not isJunkLabel(val) then
				realName = val:match("^%s*(.-)%s*$")
			end
		end
		if type(val) == "number" and (aLow:find("value") or aLow:find("worth") or aLow:find("income") or aLow:find("gen") or aLow:find("price") or aLow:find("bps")) then
			if val >= 1e6 and (not realVal or val > realVal) then realVal = val end
		elseif type(val) == "string" then
			local pv = parseRealCurrency(val)
			if pv and (not realVal or pv > realVal) then realVal = pv end
		end
	end

	for _, desc in ipairs(inst:GetDescendants()) do
		if desc:IsA("StringValue") then
			local dLow = desc.Name:lower()
			if (dLow:find("brainrot") or dLow:find("name") or dLow:find("unit") or dLow:find("rarity")) and not isJunkLabel(desc.Value) then
				realName = desc.Value:match("^%s*(.-)%s*$")
			else
				local pv = parseRealCurrency(desc.Value)
				if pv and (not realVal or pv > realVal) then realVal = pv end
			end
		elseif desc:IsA("NumberValue") or desc:IsA("IntValue") then
			local dLow = desc.Name:lower()
			if (dLow:find("value") or dLow:find("worth") or dLow:find("income") or dLow:find("gen") or dLow:find("price")) and desc.Value >= 1e6 then
				if not realVal or desc.Value > realVal then realVal = desc.Value end
			end
		elseif desc:IsA("TextLabel") and desc.Text ~= "" then
			local pv = parseRealCurrency(desc.Text)
			if pv and (not realVal or pv > realVal) then
				realVal = pv
			elseif not isJunkLabel(desc.Text) and not realName then
				realName = desc.Text:match("^%s*(.-)%s*$")
			end
		end
	end

	if not realName and not isJunkLabel(inst.Name) then
		realName = inst.Name:match("^%s*(.-)%s*$")
	end

	if not realName or not realVal then return nil end

	local pos = nil
	if inst:IsA("BasePart") then
		pos = inst.Position
	elseif inst:IsA("Model") then
		local prim = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart")
		pos = prim and prim.Position or nil
	end
	if not pos then return nil end

	return {
		instance = inst,
		name = realName,
		value = realVal,
		pos = pos,
	}
end

local function scanRealBrainrotsInServer()
	local minV, maxV = getFilterBounds()
	local matches = {}
	local checked = {}

	for _, obj in ipairs(Workspace:GetDescendants()) do
		if (obj:IsA("Model") or obj:IsA("BasePart")) and not checked[obj] then
			local m = obj:FindFirstAncestorOfClass("Model")
			local target = (m and m ~= Workspace) and m or obj
			if not checked[target] then
				checked[target] = true
				local info = extractRealBrainrot(target)
				if info and info.value >= minV and info.value <= maxV then
					table.insert(matches, info)
				end
			end
		end
	end

	table.sort(matches, function(a, b) return a.value > b.value end)
	realMatchedBrainrots = matches
	return matches
end

--// RELIABLE SERVER SCANNER + TELEPORT RETRY ENGINE
local function getHttpRequestFn()
	if typeof(request) == "function" then return request end
	if typeof(http_request) == "function" then return http_request end
	if syn and typeof(syn.request) == "function" then return syn.request end
	if http and typeof(http.request) == "function" then return http.request end
	return nil
end

local function fetchPublicServersPage(cursor)
	local apiUrl = string.format(
		"https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Desc&limit=100&excludeFullGames=true%s",
		game.PlaceId,
		cursor and ("&cursor=" .. HttpService:UrlEncode(cursor)) or ""
	)

	local rawBody = nil
	local reqFn = getHttpRequestFn()
	if reqFn then
		local ok, res = pcall(function() return reqFn({ Url = apiUrl, Method = "GET" }) end)
		if ok and res and (res.Body or res.body) then
			rawBody = res.Body or res.body
		end
	end
	if not rawBody then
		local okG, body = pcall(function() return game:HttpGet(apiUrl) end)
		if okG and type(body) == "string" then rawBody = body end
	end

	if not rawBody then return {}, nil end

	local okD, parsed = pcall(function() return HttpService:JSONDecode(rawBody) end)
	if not okD or type(parsed) ~= "table" or type(parsed.data) ~= "table" then
		return {}, nil
	end

	local list = {}
	for _, item in ipairs(parsed.data) do
		local jid = item.id and tostring(item.id) or nil
		local playing = tonumber(item.playing) or 0
		local maxP = tonumber(item.maxPlayers) or 0
		if jid and jid ~= game.JobId and playing > 0 and playing < (maxP - 1) then
			table.insert(list, {
				jobId = jid,
				playing = playing,
				maxPlayers = maxP,
				ping = tonumber(item.ping) or 999,
				visited = visitedJobIds[jid] ~= nil,
			})
		end
	end

	return list, parsed.nextPageCursor
end

local function scanServersAndBrainrots()
	isScanningNow = true
	scanStatusText = "SCANNING SERVERS..."
	local localHits = scanRealBrainrotsInServer()

	local srvList, nextCur = fetchPublicServersPage(hopCursor)
	hopCursor = nextCur
	if #srvList == 0 and hopCursor == nil then
		srvList, hopCursor = fetchPublicServersPage(nil)
	end

	if State.PreferLowPing then
		table.sort(srvList, function(a, b)
			if a.visited ~= b.visited then return not a.visited end
			return a.ping < b.ping
		end)
	end

	scannedServersList = srvList
	isScanningNow = false

	if #localHits > 0 then
		scanStatusText = string.format("HIT: %s (%s)", localHits[1].name, formatShortValue(localHits[1].value))
	elseif #srvList > 0 then
		scanStatusText = string.format("%d OPEN SERVERS READY", #srvList)
	else
		scanStatusText = "API RATE-LIMITED • USE QUICK HOP"
	end

	return localHits, srvList
end

local function joinSpecificServer(jobId)
	if not jobId or jobId == "" or jobId == game.JobId then return false end
	isTeleporting = true
	visitedJobIds[jobId] = os.time()
	saveVisited()
	saveSettings()
	armQueueOnTeleport()
	scanStatusText = "JOINING " .. jobId:sub(1, 8) .. "..."
	local ok = pcall(function()
		TeleportService:TeleportToPlaceInstance(game.PlaceId, jobId, LocalPlayer)
	end)
	if not ok then
		isTeleporting = false
	end
	return ok
end

local function hopNextServer()
	if isTeleporting then return false end
	if #scannedServersList == 0 then
		scanServersAndBrainrots()
	end

	local chosen = nil
	for i, srv in ipairs(scannedServersList) do
		if not visitedJobIds[srv.jobId] and srv.jobId ~= game.JobId then
			chosen = srv
			table.remove(scannedServersList, i)
			break
		end
	end
	if not chosen and #scannedServersList > 0 then
		chosen = table.remove(scannedServersList, 1)
	end

	if chosen then
		return joinSpecificServer(chosen.jobId)
	end

	isTeleporting = true
	saveVisited()
	saveSettings()
	armQueueOnTeleport()
	scanStatusText = "QUICK HOPPING..."
	pcall(function()
		TeleportService:Teleport(game.PlaceId, LocalPlayer)
	end)
	task.delay(6, function() isTeleporting = false end)
	return true
end

TeleportService.TeleportInitFailed:Connect(function(plr)
	if plr == LocalPlayer then
		isTeleporting = false
		scanStatusText = "SERVER FULL • RETRYING..."
		if State.AutoJoin20M5B then
			task.delay(0.6, function()
				hopNextServer()
			end)
		end
	end
end)

--// EQUIP CARPET & AUTO TP TO BRAINROT AFTER JOIN
local function equipCarpet()
	local char = getChar()
	local hum = getHum()
	if not char or not hum then return nil end
	for _, c in ipairs(char:GetChildren()) do
		if c:IsA("Tool") and c.Name:lower():find("carpet") then return c end
	end
	local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
	if not bp then return nil end
	for _, item in ipairs(bp:GetChildren()) do
		if item:IsA("Tool") and item.Name:lower():find("carpet") then
			pcall(function() hum:EquipTool(item) end)
			return item
		end
	end
	return nil
end

local function startCarpetTp(targetInfo)
	if not targetInfo or not targetInfo.pos then return false end
	if State.EquipCarpetOnTp then equipCarpet() end
	activeTpTarget = targetInfo
	return true
end

local function stepCarpetTp()
	if not activeTpTarget then return end
	local hum = getHum()
	local root = getRoot()
	if not hum or not root or hum.Health <= 0 then
		activeTpTarget = nil
		return
	end
	if activeTpTarget.instance and activeTpTarget.instance.Parent then
		local fresh = extractRealBrainrot(activeTpTarget.instance)
		if fresh then activeTpTarget.pos = fresh.pos end
	end
	if (activeTpTarget.pos - root.Position).Magnitude <= 5.5 then
		activeTpTarget = nil
		return
	end
	if State.EquipCarpetOnTp then equipCarpet() end
	if os.clock() - lastMoveToTick >= 0.05 then
		lastMoveToTick = os.clock()
		pcall(function() hum:MoveTo(activeTpTarget.pos) end)
	end
end

--// INVISIBLE UNDERGROUND HELD BRAINROT (SIDE BUTTON)
local hiddenHoldParts = {}
local undergroundWelds = {}

local function restoreHeldBrainrot()
	for part, orig in pairs(hiddenHoldParts) do
		if part and part.Parent then
			pcall(function()
				part.LocalTransparencyModifier = orig.trans
				part.CanCollide = orig.collide
			end)
		end
		hiddenHoldParts[part] = nil
	end
	for weld, origCf in pairs(undergroundWelds) do
		if weld and weld.Parent then
			pcall(function() weld.C0 = origCf end)
		end
		undergroundWelds[weld] = nil
	end
end

local function runInvisUnderground()
	local char = getChar()
	if not char then return end
	if not State.InvisUnderground then
		restoreHeldBrainrot()
		return
	end
	local depth = math.clamp(State.UndergroundDepth or 9, 4, 18)
	for _, tool in ipairs(char:GetChildren()) do
		if tool:IsA("Tool") and not isNonBrainrotTool(tool) then
			pcall(function() tool.CanBeDropped = false end)
			for _, desc in ipairs(tool:GetDescendants()) do
				if desc:IsA("BasePart") then
					if not hiddenHoldParts[desc] then
						hiddenHoldParts[desc] = { trans = desc.LocalTransparencyModifier, collide = desc.CanCollide }
					end
					pcall(function()
						desc.CanCollide = false
						desc.Massless = true
						desc.LocalTransparencyModifier = 1
					end)
				elseif desc:IsA("Weld") or desc:IsA("Motor6D") then
					if desc.Part0 and desc.Part0:IsDescendantOf(char) and desc.Part1 and desc.Part1:IsDescendantOf(tool) then
						if not undergroundWelds[desc] then
							undergroundWelds[desc] = desc.C0
						end
						pcall(function()
							desc.C0 = undergroundWelds[desc] * CFrame.new(0, -depth, 0)
						end)
					end
				end
			end
		end
	end
end

--// SERVER PACKET STRESSER (SIDE BUTTON)
local packetTargets = {}
local lastPacketCacheTick = 0
local lastPacketBurstTick = 0

local function refreshPacketTargets()
	if os.clock() - lastPacketCacheTick < 3 then return end
	lastPacketCacheTick = os.clock()
	local list = {}
	for _, desc in ipairs(ReplicatedStorage:GetDescendants()) do
		if desc:IsA("RemoteEvent") or desc:IsA("UnreliableRemoteEvent") then
			table.insert(list, desc)
			if #list >= 14 then break end
		end
	end
	packetTargets = list
end

local function runServerPacketBurst()
	if not State.ServerPacketSpam then return end
	local interval = math.clamp(1 / math.max(State.PacketRate or 18, 4), 0.03, 0.2)
	if os.clock() - lastPacketBurstTick < interval then return end
	lastPacketBurstTick = os.clock()

	refreshPacketTargets()
	local root = getRoot()
	for _, rem in ipairs(packetTargets) do
		if rem and rem.Parent then
			pcall(function()
				if rem:IsA("UnreliableRemoteEvent") then
					rem:FireServer(root and root.CFrame or CFrame.identity)
				elseif rem:IsA("RemoteEvent") then
					rem:FireServer("sync", os.clock())
				end
			end)
		end
	end
end

--// ANTI-DROP BRAINROT + GUI-ONLY AUTO STEAL
local function enforceAntiDrop()
	State.AntiDropBrainrot = true
	local char = getChar()
	local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
	for _, container in ipairs({ char, bp }) do
		if container then
			for _, item in ipairs(container:GetChildren()) do
				if item:IsA("Tool") and not isNonBrainrotTool(item) then
					pcall(function() item.CanBeDropped = false end)
				end
			end
		end
	end
end

local function isCarryingBrainrot()
	local char = getChar()
	if not char then return false end
	for _, obj in ipairs(char:GetChildren()) do
		if obj:IsA("Tool") and not isNonBrainrotTool(obj) then return true end
	end
	return false
end

local heldPrompts = {}
local lastStealTick = 0

local function getPromptPos(p)
	if not p or not p.Parent then return nil end
	local par = p.Parent
	if par:IsA("BasePart") then return par.Position end
	if par:IsA("Attachment") then return par.WorldPosition end
	if par:IsA("Model") then
		local prim = par.PrimaryPart or par:FindFirstChildWhichIsA("BasePart")
		return prim and prim.Position or nil
	end
	return nil
end

local function releasePrompts()
	for p in pairs(heldPrompts) do
		pcall(function() p:InputHoldEnd() end)
		heldPrompts[p] = nil
	end
end

ProximityPromptService.PromptShown:Connect(function(prompt)
	if State.AutoStealHold and prompt and prompt.Enabled then
		local root = getRoot()
		local pos = getPromptPos(prompt)
		if root and pos and (pos - root.Position).Magnitude <= (prompt.MaxActivationDistance + 2.5) then
			pcall(function() prompt:InputHoldBegin() end)
			heldPrompts[prompt] = os.clock()
		end
	end
end)

local function runGuiAutoSteal()
	if not State.AutoStealHold then
		releasePrompts()
		return
	end
	if os.clock() - lastStealTick < 0.015 then return end
	lastStealTick = os.clock()

	local root = getRoot()
	if not root then return end
	local now = os.clock()
	local active = {}
	for _, desc in ipairs(Workspace:GetDescendants()) do
		if desc:IsA("ProximityPrompt") and desc.Enabled then
			local pos = getPromptPos(desc)
			if pos and (pos - root.Position).Magnitude <= (desc.MaxActivationDistance + 2.5) then
				active[desc] = true
				if not heldPrompts[desc] or (now - heldPrompts[desc]) >= 0.22 then
					pcall(function() desc:InputHoldBegin() end)
					heldPrompts[desc] = now
				end
			end
		end
	end
	for p in pairs(heldPrompts) do
		if not active[p] or not p.Parent or not p.Enabled then
			pcall(function() p:InputHoldEnd() end)
			heldPrompts[p] = nil
		end
	end
end

--// ESP PEOPLE & ESP REAL BRAINROTS
local peopleEsp = {}
local brainrotEsp = {}

local function wipeEspMap(map)
	for k, v in pairs(map) do
		if v.hl and v.hl.Parent then pcall(function() v.hl:Destroy() end) end
		if v.bb and v.bb.Parent then pcall(function() v.bb:Destroy() end) end
		map[k] = nil
	end
end

local function refreshEsp()
	local myRoot = getRoot()

	if not State.EspPeople then
		wipeEspMap(peopleEsp)
	else
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer and plr.Character then
				local head = plr.Character:FindFirstChild("Head") or plr.Character:FindFirstChild("HumanoidRootPart")
				if head then
					local e = peopleEsp[plr]
					if not e or e.char ~= plr.Character then
						if e then
							if e.hl then pcall(function() e.hl:Destroy() end) end
							if e.bb then pcall(function() e.bb:Destroy() end) end
						end
						local hl = Instance.new("Highlight")
						hl.Adornee = plr.Character
						hl.FillColor = UI.Accent
						hl.FillTransparency = 0.7
						hl.OutlineColor = UI.AccentBright
						hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
						hl.Parent = plr.Character

						local bb = Instance.new("BillboardGui")
						bb.Adornee = head
						bb.Size = UDim2.new(0, 118, 0, 20)
						bb.StudsOffset = Vector3.new(0, 2.5, 0)
						bb.AlwaysOnTop = true
						bb.Parent = head

						local lbl = Instance.new("TextLabel")
						lbl.Size = UDim2.new(1, 0, 1, 0)
						lbl.BackgroundColor3 = UI.Bg
						lbl.BackgroundTransparency = 0.2
						lbl.Font = Enum.Font.GothamBold
						lbl.TextSize = 9
						lbl.TextColor3 = UI.AccentBright
						lbl.Parent = bb
						Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 5)
						e = { char = plr.Character, hl = hl, bb = bb, lbl = lbl }
						peopleEsp[plr] = e
					end
					if myRoot and e.lbl then
						e.lbl.Text = string.format("%s • %dm", plr.DisplayName, math.floor((head.Position - myRoot.Position).Magnitude))
					end
				end
			end
		end
	end

	if not State.EspBrainrots then
		wipeEspMap(brainrotEsp)
	else
		local keep = {}
		for _, info in ipairs(realMatchedBrainrots) do
			if info.instance and info.instance.Parent then
				keep[info.instance] = info
				local adornee = info.instance:IsA("Model") and (info.instance.PrimaryPart or info.instance:FindFirstChildWhichIsA("BasePart")) or info.instance
				if adornee then
					local e = brainrotEsp[info.instance]
					if not e then
						local hl = Instance.new("Highlight")
						hl.Adornee = info.instance
						hl.FillColor = UI.Mint
						hl.FillTransparency = 0.55
						hl.OutlineColor = UI.AccentBright
						hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
						hl.Parent = adornee

						local bb = Instance.new("BillboardGui")
						bb.Adornee = adornee
						bb.Size = UDim2.new(0, 158, 0, 24)
						bb.StudsOffset = Vector3.new(0, 3, 0)
						bb.AlwaysOnTop = true
						bb.Parent = adornee

						local lbl = Instance.new("TextLabel")
						lbl.Size = UDim2.new(1, 0, 1, 0)
						lbl.BackgroundColor3 = UI.Bg
						lbl.BackgroundTransparency = 0.18
						lbl.Font = Enum.Font.GothamBlack
						lbl.TextSize = 9
						lbl.TextColor3 = UI.Mint
						lbl.Parent = bb
						Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 6)
						e = { hl = hl, bb = bb, lbl = lbl }
						brainrotEsp[info.instance] = e
					end
					if e.lbl then
						local dStr = myRoot and string.format(" (%dm)", math.floor((info.pos - myRoot.Position).Magnitude)) or ""
						e.lbl.Text = string.format("%s • %s%s", info.name, formatShortValue(info.value), dStr)
					end
				end
			end
		end
		for inst, e in pairs(brainrotEsp) do
			if not keep[inst] or not inst.Parent then
				if e.hl then pcall(function() e.hl:Destroy() end) end
				if e.bb then pcall(function() e.bb:Destroy() end) end
				brainrotEsp[inst] = nil
			end
		end
	end
end

--// NO WALK ANIM, INF JUMP & LIGHTING
local lastJumpTick = 0
local origLight = {
	Brightness = Lighting.Brightness,
	ClockTime = Lighting.ClockTime,
	FogEnd = Lighting.FogEnd,
	GlobalShadows = Lighting.GlobalShadows,
}

UserInputService.JumpRequest:Connect(function()
	if not State.InfJumpBypass then return end
	if os.clock() - lastJumpTick < 0.28 then return end

	local hum = getHum()
	local root = getRoot()
	if not hum or not root or hum.Health <= 0 then return end

	local st = hum:GetState()
	local airborne = (st == Enum.HumanoidStateType.Freefall)
		or (st == Enum.HumanoidStateType.Jumping)
		or (hum.FloorMaterial == Enum.Material.Air)

	if airborne then
		lastJumpTick = os.clock()
		pcall(function()
			root.AssemblyLinearVelocity = Vector3.new(
				root.AssemblyLinearVelocity.X,
				34,
				root.AssemblyLinearVelocity.Z
			)
		end)
	end
end)

--// PREMIUM $500 COBALT PLATINUM GUI
local TapSfx = Instance.new("Sound")
TapSfx.SoundId = "rbxassetid://6895079853"
TapSfx.Volume = 0.45
TapSfx.PlaybackSpeed = 1.18
pcall(function() TapSfx.Parent = SoundService end)

local function tapSound()
	pcall(function()
		TapSfx.TimePosition = 0
		TapSfx:Play()
	end)
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "PlatinumJoinerPro"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = UiParent

local function styleCard(obj, bg, strokeCol, radius, thickness)
	obj.BackgroundColor3 = bg
	local st = Instance.new("UIStroke")
	st.Color = strokeCol
	st.Thickness = thickness or 1.2
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = obj
	if radius then
		Instance.new("UICorner", obj).CornerRadius = UDim.new(0, radius)
	end
	return st
end

local function addGradient(obj, c1, c2, rot)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(c1, c2)
	g.Rotation = rot or 90
	g.Parent = obj
	return g
end

local function clampToScreen(frame)
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	local sz = frame.AbsoluteSize
	local pos = frame.AbsolutePosition
	local cx = math.clamp(pos.X, 4, math.max(4, vp.X - sz.X - 4))
	local cy = math.clamp(pos.Y, 4, math.max(4, vp.Y - sz.Y - 4))
	if math.abs(cx - pos.X) > 1 or math.abs(cy - pos.Y) > 1 then
		frame.Position = UDim2.new(0, cx, 0, cy)
	end
end

local function makeDraggable(handle, target)
	local activeInp = nil
	local startPos = nil
	local startFrame = nil

	handle.InputBegan:Connect(function(inp)
		if State.LockUi then return end
		if not activeInp and (inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType.MouseButton1) then
			activeInp = inp
			startPos = inp.Position
			startFrame = target.Position
		end
	end)

	UserInputService.InputChanged:Connect(function(inp)
		if activeInp and inp == activeInp then
			if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType.MouseMovement then
				local d = inp.Position - startPos
				target.Position = UDim2.new(startFrame.X.Scale, startFrame.X.Offset + d.X, startFrame.Y.Scale, startFrame.Y.Offset + d.Y)
				clampToScreen(target)
			end
		end
	end)

	UserInputService.InputEnded:Connect(function(inp)
		if activeInp and inp == activeInp then
			activeInp = nil
			clampToScreen(target)
		end
	end)
end

-- Standalone Cobalt Side Dock
local SideDock = Instance.new("Frame")
SideDock.Name = "CobaltSideDock"
SideDock.Size = UDim2.new(0, 86, 0, 332)
SideDock.Position = UDim2.new(1, -96, 0.5, -166)
SideDock.Active = true
SideDock.Parent = ScreenGui
styleCard(SideDock, UI.Bg, UI.Accent, 13, 1.5)
addGradient(SideDock, UI.Panel, UI.Bg, 90)

local SideDrag = Instance.new("TextButton")
SideDrag.LayoutOrder = 0
SideDrag.Size = UDim2.new(0, 74, 0, 20)
SideDrag.Font = Enum.Font.GothamBlack
SideDrag.TextSize = 8
SideDrag.TextColor3 = UI.AccentBright
SideDrag.Text = "≡ DOCK"
SideDrag.AutoButtonColor = false
SideDrag.Parent = SideDock
styleCard(SideDrag, UI.HeaderA, UI.AccentDark, 7, 1)
makeDraggable(SideDrag, SideDock)

local sideLayout = Instance.new("UIListLayout")
sideLayout.SortOrder = Enum.SortOrder.LayoutOrder
sideLayout.Padding = UDim.new(0, 4)
sideLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
sideLayout.VerticalAlignment = Enum.VerticalAlignment.Center
sideLayout.Parent = SideDock

local sideRefreshers = {}
local function syncSideDock()
	for _, fn in ipairs(sideRefreshers) do fn() end
end

local function addSideButton(order, label, isAction, getter, onPress)
	local b = Instance.new("TextButton")
	b.LayoutOrder = order
	b.Size = UDim2.new(0, 74, 0, 44)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 8
	b.TextWrapped = true
	b.AutoButtonColor = false
	b.Parent = SideDock
	local st = styleCard(b, UI.Card, UI.AccentDark, 9, 1.2)

	local function refresh()
		local on = getter and getter() or false
		TweenService:Create(b, TweenInfo.new(0.16, Enum.EasingStyle.Quad), {
			BackgroundColor3 = on and UI.AccentDark or UI.Card,
		}):Play()
		b.TextColor3 = on and UI.Text or UI.Muted
		st.Color = on and UI.AccentBright or UI.AccentDark
		b.Text = isAction and (label .. "\n[RUN]") or (label .. (on and "\n[ACTIVE]" or "\n[OFF]"))
	end
	table.insert(sideRefreshers, refresh)
	refresh()

	b.MouseButton1Click:Connect(function()
		tapSound()
		onPress()
		syncSideDock()
	end)
end

-- Main Studio Hub Window
local HubWin = Instance.new("Frame")
HubWin.Name = "PlatinumProWin"
HubWin.Size = UDim2.new(0, 262, 0, 342)
HubWin.Position = UDim2.new(0, 12, 0, 14)
HubWin.Active = true
HubWin.Parent = ScreenGui
styleCard(HubWin, UI.Bg, UI.Accent, 14, 1.6)

local ReopenBtn = Instance.new("TextButton")
ReopenBtn.Size = UDim2.new(0, 152, 0, 32)
ReopenBtn.Position = UDim2.new(0, 12, 0, 14)
ReopenBtn.Visible = false
ReopenBtn.Font = Enum.Font.GothamBlack
ReopenBtn.TextSize = 9
ReopenBtn.TextColor3 = UI.AccentBright
ReopenBtn.Text = "◆ PLATINUM PRO"
ReopenBtn.Parent = ScreenGui
styleCard(ReopenBtn, UI.Panel, UI.Accent, 10, 1.4)
makeDraggable(ReopenBtn, ReopenBtn)

local HeaderBar = Instance.new("Frame")
HeaderBar.Size = UDim2.new(1, 0, 0, 44)
HeaderBar.BorderSizePixel = 0
HeaderBar.Parent = HubWin
Instance.new("UICorner", HeaderBar).CornerRadius = UDim.new(0, 14)
addGradient(HeaderBar, UI.HeaderA, UI.HeaderB, 0)
makeDraggable(HeaderBar, HubWin)

local BrandBadge = Instance.new("TextLabel")
BrandBadge.Size = UDim2.new(0, 36, 0, 16)
BrandBadge.Position = UDim2.new(0, 10, 0, 6)
BrandBadge.BackgroundColor3 = UI.Accent
BrandBadge.Font = Enum.Font.GothamBlack
BrandBadge.TextSize = 8
BrandBadge.TextColor3 = UI.Bg
BrandBadge.Text = "PRO"
BrandBadge.Parent = HeaderBar
Instance.new("UICorner", BrandBadge).CornerRadius = UDim.new(0, 5)

local TitleLbl = Instance.new("TextLabel")
TitleLbl.Size = UDim2.new(1, -84, 0, 16)
TitleLbl.Position = UDim2.new(0, 52, 0, 6)
TitleLbl.BackgroundTransparency = 1
TitleLbl.Font = Enum.Font.GothamBlack
TitleLbl.TextSize = 10
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
TitleLbl.TextColor3 = UI.Text
TitleLbl.Text = "PLATINUM JOINER • 20M–5B"
TitleLbl.Parent = HeaderBar

local SubHudLbl = Instance.new("TextLabel")
SubHudLbl.Size = UDim2.new(1, -44, 0, 14)
SubHudLbl.Position = UDim2.new(0, 10, 0, 25)
SubHudLbl.BackgroundTransparency = 1
SubHudLbl.Font = Enum.Font.GothamBold
SubHudLbl.TextSize = 8
SubHudLbl.TextXAlignment = Enum.TextXAlignment.Left
SubHudLbl.TextColor3 = UI.AccentBright
SubHudLbl.Text = "READY • SPD 0 • 250 FPS"
SubHudLbl.Parent = HeaderBar

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 24, 0, 24)
MinBtn.Position = UDim2.new(1, -32, 0, 10)
MinBtn.Font = Enum.Font.GothamBlack
MinBtn.TextSize = 11
MinBtn.TextColor3 = UI.Bg
MinBtn.Text = "—"
MinBtn.Parent = HeaderBar
styleCard(MinBtn, UI.AccentBright, UI.Text, 7, 1)

local ListScroll = Instance.new("ScrollingFrame")
ListScroll.Size = UDim2.new(1, -14, 1, -88)
ListScroll.Position = UDim2.new(0, 7, 0, 50)
ListScroll.BackgroundTransparency = 1
ListScroll.ScrollBarThickness = 3
ListScroll.ScrollBarImageColor3 = UI.Accent
ListScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
ListScroll.Parent = HubWin

local listLayout = Instance.new("UIListLayout")
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Padding = UDim.new(0, 5)
listLayout.Parent = ListScroll

listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	ListScroll.CanvasSize = UDim2.new(0, 0, 0, listLayout.AbsoluteContentSize.Y + 10)
end)

local NavBar = Instance.new("Frame")
NavBar.Size = UDim2.new(1, -14, 0, 28)
NavBar.Position = UDim2.new(0, 7, 1, -33)
NavBar.Parent = HubWin
styleCard(NavBar, UI.Panel, UI.AccentDark, 9, 1.1)

local navLayout = Instance.new("UIListLayout")
navLayout.SortOrder = Enum.SortOrder.LayoutOrder
navLayout.Padding = UDim.new(0, 3)
navLayout.FillDirection = Enum.FillDirection.Horizontal
navLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
navLayout.VerticalAlignment = Enum.VerticalAlignment.Center
navLayout.Parent = NavBar

local navBtns = {}
local renderTab
local orderCounter = 0
local function nextRow()
	orderCounter += 1
	return orderCounter
end

local function selectTab(name)
	State.Tab = name
	for k, b in pairs(navBtns) do
		local active = (k == name)
		TweenService:Create(b, TweenInfo.new(0.15), {
			BackgroundColor3 = active and UI.Accent or UI.Card,
		}):Play()
		b.TextColor3 = active and UI.Bg or UI.Muted
	end
	if renderTab then renderTab() end
end

for idx, tabName in ipairs({ "JOINER", "SURVIVE", "VISUAL", "CONFIG" }) do
	local b = Instance.new("TextButton")
	b.LayoutOrder = idx
	b.Size = UDim2.new(0, 58, 0, 20)
	b.Font = Enum.Font.GothamBlack
	b.TextSize = 7
	b.Text = tabName
	b.AutoButtonColor = false
	b.Parent = NavBar
	styleCard(b, UI.Card, UI.AccentDark, 6, 1)
	navBtns[tabName] = b
	b.MouseButton1Click:Connect(function()
		tapSound()
		selectTab(tabName)
	end)
end

local function clearRows()
	orderCounter = 0
	for _, c in ipairs(ListScroll:GetChildren()) do
		if not c:IsA("UIListLayout") then c:Destroy() end
	end
end

local function addRadarBanner(text, col)
	local card = Instance.new("Frame")
	card.LayoutOrder = nextRow()
	card.Size = UDim2.new(1, 0, 0, 28)
	card.Parent = ListScroll
	styleCard(card, UI.HeaderB, UI.Accent, 8, 1.2)
	addGradient(card, UI.HeaderA, UI.HeaderB, 0)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -12, 1, 0)
	lbl.Position = UDim2.new(0, 6, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextSize = 8
	lbl.TextColor3 = col or UI.Mint
	lbl.Text = text
	lbl.Parent = card
	return lbl
end

local function addActionRow(label, subBadge, onPress)
	local btn = Instance.new("TextButton")
	btn.LayoutOrder = nextRow()
	btn.Size = UDim2.new(1, 0, 0, 30)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 9
	btn.TextXAlignment = Enum.TextXAlignment.Left
	btn.TextColor3 = UI.Text
	btn.Text = "   " .. label
	btn.AutoButtonColor = false
	btn.Parent = ListScroll
	local st = styleCard(btn, UI.Card, UI.Accent, 8, 1.2)

	local badge = Instance.new("TextLabel")
	badge.Size = UDim2.new(0, 64, 0, 18)
	badge.Position = UDim2.new(1, -70, 0.5, -9)
	badge.BackgroundColor3 = UI.AccentDark
	badge.Font = Enum.Font.GothamBlack
	badge.TextSize = 7
	badge.TextColor3 = UI.AccentBright
	badge.Text = subBadge or "EXECUTE"
	badge.Parent = btn
	Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 5)

	btn.MouseButton1Click:Connect(function()
		tapSound()
		local res = onPress()
		if type(res) == "string" and res ~= "" then
			badge.Text = res
			badge.BackgroundColor3 = UI.Mint
			badge.TextColor3 = UI.Bg
			st.Color = UI.Mint
			task.delay(1.4, function()
				if btn and btn.Parent then
					badge.Text = subBadge or "EXECUTE"
					badge.BackgroundColor3 = UI.AccentDark
					badge.TextColor3 = UI.AccentBright
					st.Color = UI.Accent
				end
			end)
		end
	end)
	return btn
end

local function addToggleRow(label, getter, setter, alwaysOn)
	local btn = Instance.new("TextButton")
	btn.LayoutOrder = nextRow()
	btn.Size = UDim2.new(1, 0, 0, 30)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 9
	btn.TextXAlignment = Enum.TextXAlignment.Left
	btn.Text = "   " .. label
	btn.AutoButtonColor = false
	btn.Parent = ListScroll
	local st = styleCard(btn, UI.Card, UI.AccentDark, 8, 1.15)

	local pill = Instance.new("TextLabel")
	pill.Size = UDim2.new(0, 56, 0, 18)
	pill.Position = UDim2.new(1, -62, 0.5, -9)
	pill.Font = Enum.Font.GothamBlack
	pill.TextSize = 7
	pill.Parent = btn
	Instance.new("UICorner", pill).CornerRadius = UDim.new(0, 5)

	local function refresh()
		local on = alwaysOn and true or getter()
		btn.BackgroundColor3 = on and UI.CardHover or UI.Card
		btn.TextColor3 = on and UI.Text or UI.Muted
		st.Color = on and UI.Accent or UI.AccentDark
		pill.BackgroundColor3 = on and UI.Accent or UI.Bg
		pill.TextColor3 = on and UI.Bg or UI.Muted
		pill.Text = alwaysOn and "LOCKED" or (on and "ACTIVE" or "OFF")
	end
	refresh()

	btn.MouseButton1Click:Connect(function()
		tapSound()
		if alwaysOn then
			setter(true)
		else
			setter(not getter())
		end
		refresh()
		syncSideDock()
	end)
end

local function addStepperRow(label, step, minV, maxV, getter, setter)
	local row = Instance.new("Frame")
	row.LayoutOrder = nextRow()
	row.Size = UDim2.new(1, 0, 0, 30)
	row.Parent = ListScroll
	styleCard(row, UI.Card, UI.AccentDark, 8, 1.15)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.56, -6, 1, 0)
	lbl.Position = UDim2.new(0, 10, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 9
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextColor3 = UI.Text
	lbl.Text = label
	lbl.Parent = row

	local minus = Instance.new("TextButton")
	minus.Size = UDim2.new(0, 22, 0, 20)
	minus.Position = UDim2.new(1, -78, 0.5, -10)
	minus.Font = Enum.Font.GothamBlack
	minus.TextSize = 10
	minus.TextColor3 = UI.AccentBright
	minus.Text = "-"
	minus.Parent = row
	styleCard(minus, UI.Bg, UI.AccentDark, 5, 1)

	local valLbl = Instance.new("TextLabel")
	valLbl.Size = UDim2.new(0, 32, 0, 20)
	valLbl.Position = UDim2.new(1, -54, 0.5, -10)
	valLbl.BackgroundTransparency = 1
	valLbl.Font = Enum.Font.GothamBlack
	valLbl.TextSize = 8
	valLbl.TextColor3 = UI.AccentBright
	valLbl.Text = tostring(getter())
	valLbl.Parent = row

	local plus = Instance.new("TextButton")
	plus.Size = UDim2.new(0, 22, 0, 20)
	plus.Position = UDim2.new(1, -22, 0.5, -10)
	plus.Font = Enum.Font.GothamBlack
	plus.TextSize = 10
	plus.TextColor3 = UI.AccentBright
	plus.Text = "+"
	plus.Parent = row
	styleCard(plus, UI.Bg, UI.AccentDark, 5, 1)

	local function bump(d)
		tapSound()
		local nv = math.clamp(getter() + d, minV, maxV)
		setter(nv)
		valLbl.Text = tostring(nv)
	end
	minus.MouseButton1Click:Connect(function() bump(-step) end)
	plus.MouseButton1Click:Connect(function() bump(step) end)
end

--// STANDALONE COBALT SIDE DOCK BUTTONS
addSideButton(1, "INVIS HOLD", false, function() return State.InvisUnderground end, function()
	State.InvisUnderground = not State.InvisUnderground
	if not State.InvisUnderground then restoreHeldBrainrot() end
end)

addSideButton(2, "SERVER PKT", false, function() return State.ServerPacketSpam end, function()
	State.ServerPacketSpam = not State.ServerPacketSpam
end)

addSideButton(3, "AUTO JOIN", false, function() return State.AutoJoin20M5B end, function()
	State.AutoJoin20M5B = not State.AutoJoin20M5B
	if State.AutoJoin20M5B then
		armQueueOnTeleport()
		task.spawn(scanServersAndBrainrots)
	end
end)

addSideButton(4, "TP TARGET", true, function() return activeTpTarget ~= nil end, function()
	local hits = scanRealBrainrotsInServer()
	if #hits > 0 then
		startCarpetTp(hits[1])
		TitleLbl.Text = string.format("%s (%s)", hits[1].name, formatShortValue(hits[1].value))
	else
		TitleLbl.Text = "NO REAL 20M–5B HERE"
	end
end)

addSideButton(5, "ANTI-DIE", false, function() return State.AntiDie end, function()
	State.AntiDie = not State.AntiDie
end)

addSideButton(6, "DROP DOWN", true, function() return false end, function()
	local hum = getHum()
	local root = getRoot()
	if hum and root then
		pcall(function()
			hum:ChangeState(Enum.HumanoidStateType.Freefall)
			root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X * 0.4, -(State.DropDownBoost or 44), root.AssemblyLinearVelocity.Z * 0.4)
		end)
	end
end)

--// TABS (JOINER, SURVIVE, VISUAL, CONFIG)
renderTab = function()
	clearRows()
	local t = State.Tab

	if t == "JOINER" then
		addRadarBanner(scanStatusText, UI.Mint)
		addActionRow("Scan Servers & Brainrots", "SCAN", function()
			local hits, srvs = scanServersAndBrainrots()
			if State.Tab == "JOINER" then renderTab() end
			return string.format("%d/%d", #hits, #srvs)
		end)
		addActionRow("Hop Next Server Now", "HOP", function()
			task.spawn(hopNextServer)
			return "HOPPING"
		end)
		addToggleRow("Auto Join (20M - 5B)", function() return State.AutoJoin20M5B end, function(v)
			State.AutoJoin20M5B = v
			if v then
				armQueueOnTeleport()
				task.spawn(scanServersAndBrainrots)
			end
		end)
		addToggleRow("Auto TP After Join", function() return State.AutoTpAfterJoin end, function(v) State.AutoTpAfterJoin = v end)
		addToggleRow("Equip Carpet On TP", function() return State.EquipCarpetOnTp end, function(v) State.EquipCarpetOnTp = v end)
		addStepperRow("Min Value (M)", 5, 1, 500, function() return State.MinFilterM end, function(v) State.MinFilterM = v; scanRealBrainrotsInServer() end)
		addStepperRow("Max Value (B)", 1, 1, 50, function() return State.MaxFilterB end, function(v) State.MaxFilterB = v; scanRealBrainrotsInServer() end)

		if #realMatchedBrainrots > 0 then
			addRadarBanner("REAL BRAINROTS FOUND (TAP TO TP):", UI.AccentBright)
			for idx, info in ipairs(realMatchedBrainrots) do
				if idx <= 10 then
					local valStr = formatShortValue(info.value)
					addActionRow(info.name, valStr, function()
						startCarpetTp(info)
						return "TP " .. valStr
					end)
				end
			end
		end

		if #scannedServersList > 0 then
			addRadarBanner("LIVE PUBLIC SERVERS (TAP TO JOIN):", UI.AccentBright)
			for idx, srv in ipairs(scannedServersList) do
				if idx <= 10 then
					addActionRow(string.format("%d/%d Players • %dms", srv.playing, srv.maxPlayers, srv.ping), "JOIN", function()
						task.spawn(function() joinSpecificServer(srv.jobId) end)
						return "JOINING"
					end)
				end
			end
		end

	elseif t == "SURVIVE" then
		addToggleRow("Anti-Die Guard", function() return State.AntiDie end, function(v) State.AntiDie = v end)
		addToggleRow("Void Rescue Teleport", function() return State.AntiVoidRescue end, function(v) State.AntiVoidRescue = v end)
		addStepperRow("Void Floor Height", 4, -80, 10, function() return State.VoidFloorY end, function(v) State.VoidFloorY = v end)
		addToggleRow("Anti-Touch Killbricks", function() return State.AntiTouchKill end, function(v) State.AntiTouchKill = v end)
		addToggleRow("Anti-Drop Brainrot", function() return true end, function() State.AntiDropBrainrot = true end, true)
		addToggleRow("Anti Ragdoll", function() return State.AntiRagdoll end, function(v) State.AntiRagdoll = v end)
		addToggleRow("Auto Steal Hold (GUI)", function() return State.AutoStealHold end, function(v)
			State.AutoStealHold = v
			if not v then releasePrompts() end
		end)
		addToggleRow("Invis Underground Hold", function() return State.InvisUnderground end, function(v)
			State.InvisUnderground = v
			if not v then restoreHeldBrainrot() end
		end)
		addStepperRow("Underground Depth", 1, 4, 18, function() return State.UndergroundDepth end, function(v) State.UndergroundDepth = v end)
		addToggleRow("Server Packet Spam", function() return State.ServerPacketSpam end, function(v) State.ServerPacketSpam = v end)
		addToggleRow("Infinite Jump Bypass", function() return State.InfJumpBypass end, function(v) State.InfJumpBypass = v end)
		addToggleRow("No Walking Animation", function() return State.NoWalkAnim end, function(v) State.NoWalkAnim = v end)
		addStepperRow("Walk Speed", 2, 16, 48, function() return State.NormalSpeed end, function(v) State.NormalSpeed = v end)
		addStepperRow("Carry Speed", 2, 12, 42, function() return State.CarrySpeed end, function(v) State.CarrySpeed = v end)
		addToggleRow("Auto Carry Speed", function() return State.AutoCarrySpeed end, function(v) State.AutoCarrySpeed = v end)

	elseif t == "VISUAL" then
		addToggleRow("ESP People", function() return State.EspPeople end, function(v) State.EspPeople = v; refreshEsp() end)
		addToggleRow("ESP Real Brainrots", function() return State.EspBrainrots end, function(v)
			State.EspBrainrots = v
			scanRealBrainrotsInServer()
			refreshEsp()
		end)
		addToggleRow("Fullbright", function() return State.Fullbright end, function(v)
			State.Fullbright = v
			if not v then
				pcall(function()
					Lighting.Brightness = origLight.Brightness
					Lighting.ClockTime = origLight.ClockTime
					Lighting.GlobalShadows = origLight.GlobalShadows
				end)
			end
		end)
		addToggleRow("No Fog", function() return State.NoFog end, function(v)
			State.NoFog = v
			if not v then pcall(function() Lighting.FogEnd = origLight.FogEnd end) end
		end)
		addToggleRow("Hide Other Players", function() return State.HideOtherPlayers end, function(v) State.HideOtherPlayers = v end)

	elseif t == "CONFIG" then
		addToggleRow("Lock UI Position", function() return State.LockUi end, function(v) State.LockUi = v end)
		addActionRow("Save Script Config", "SAVE", function()
			local _, msg = saveSettings()
			return msg
		end)
		addActionRow("Load Script Config", "LOAD", function()
			local _, msg = loadSettings()
			syncSideDock()
			refreshEsp()
			renderTab()
			return msg
		end)
		addActionRow("Clear Visited Servers", "WIPE", function()
			visitedJobIds = {}
			saveVisited()
			return "WIPED"
		end)
		addActionRow("Reset All Defaults", "RESET", function()
			local _, msg = resetSettings()
			syncSideDock()
			restoreHeldBrainrot()
			refreshEsp()
			renderTab()
			return msg
		end)
	end
end

--// MINIMIZE / REOPEN
MinBtn.MouseButton1Click:Connect(function()
	tapSound()
	HubWin.Visible = false
	ReopenBtn.Visible = true
end)

ReopenBtn.MouseButton1Click:Connect(function()
	tapSound()
	HubWin.Visible = true
	ReopenBtn.Visible = false
end)

--// MAIN HEARTBEAT LOOP
local lastHudTick = 0
local lastScanTick = 0
local lastHopTick = 0
local lastAnimTick = 0

RunService.Heartbeat:Connect(function(dt)
	State.AntiDropBrainrot = true
	runAntiDieSystem()
	enforceAntiDrop()
	runInvisUnderground()
	runServerPacketBurst()
	runGuiAutoSteal()
	stepCarpetTp()

	if os.clock() - lastAnimTick >= 0.08 then
		lastAnimTick = os.clock()
		local hum = getHum()
		if hum and State.NoWalkAnim then
			local animator = hum:FindFirstChildOfClass("Animator")
			if animator then
				for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do
					local n = (tr.Animation and tr.Animation.Name or ""):lower()
					if n:find("walk") or n:find("run") or n:find("move") then
						pcall(function() tr:Stop(0.05) end)
					end
				end
			end
		end
		if State.Fullbright then
			pcall(function()
				Lighting.Brightness = 2.2
				Lighting.ClockTime = 14
				Lighting.GlobalShadows = false
			end)
		end
		if State.NoFog then
			pcall(function() Lighting.FogEnd = 100000 end)
		end
	end

	if os.clock() - lastScanTick >= 1.2 then
		lastScanTick = os.clock()
		local hits = scanRealBrainrotsInServer()
		refreshEsp()

		if State.AutoJoin20M5B then
			if #hits > 0 then
				State.AutoJoin20M5B = false
				syncSideDock()
				scanStatusText = string.format("FOUND: %s (%s)", hits[1].name, formatShortValue(hits[1].value))
				TitleLbl.Text = string.format("%s • %s", hits[1].name, formatShortValue(hits[1].value))
				if State.AutoTpAfterJoin then
					startCarpetTp(hits[1])
				end
				if State.Tab == "JOINER" then renderTab() end
			elseif not isScanningNow and not isTeleporting and (os.clock() - lastHopTick >= 2.2) then
				lastHopTick = os.clock()
				task.spawn(hopNextServer)
			end
		end
	end

	local hum = getHum()
	local root = getRoot()

	if os.clock() - lastHudTick >= 0.25 then
		lastHudTick = os.clock()
		local fps = math.clamp(math.floor(1 / math.max(dt, 1 / 250)), 1, 250)
		local spd = root and math.floor(Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude) or 0
		SubHudLbl.Text = string.format("%s • SPD %d • %d FPS", scanStatusText, spd, fps)
	end

	if not hum or not root or hum.Health <= 0 then return end

	local carrying = isCarryingBrainrot()
	local targetSpd = (State.AutoCarrySpeed and carrying) and State.CarrySpeed or State.NormalSpeed
	if activeTpTarget then
		targetSpd = math.max(targetSpd, 44)
	end

	local cap = State.StealthAntiKick and (activeTpTarget and 52 or 38) or 64
	pcall(function()
		hum.WalkSpeed = math.clamp(targetSpd, 4, cap)
	end)
end)

--// STARTUP
loadSettings()
saveVisited()
selectTab("JOINER")

task.spawn(function()
	task.wait(0.8)
	local hits = scanServersAndBrainrots()
	if State.Tab == "JOINER" then renderTab() end
	if #hits > 0 then
		TitleLbl.Text = string.format("%s • %s", hits[1].name, formatShortValue(hits[1].value))
		if State.AutoTpAfterJoin then
			startCarpetTp(hits[1])
		end
	elseif State.AutoJoin20M5B then
		hopNextServer()
	end
end)
