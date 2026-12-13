-- Moveset_Visuals.lua  (shared module, hosted in ONE place; the Yuji and Gojo scripts both load it)
-- Everything one moveset needs to SEE the OTHER movesets' code-built effects:
--   * "ult on" marker above players in their ult, Yuji aura / Open beam / black body, Yuji domain view (black world only for who is inside)
--   * Gojo Blue MAX / Red MAX / Hollow Purple / Awaken replay
-- New moveset with code-built effects? Add a block HERE and upload this file. The scripts do not need to be edited again.
-- E = table of helpers the host script passes in (see the loader at the top of each script).
return function(E)
	local CONFIG, state, PVP, lp, Players = E.CONFIG, E.state, E.PVP, E.lp, E.Players
	local RunService, Debris, SoundService = E.RunService, E.Debris, E.SoundService
	local plrChar, bodyPart, post, peerNear, spawnFx = E.plrChar, E.bodyPart, E.post, E.peerNear, E.spawnFx
	local ANIMS, kickCamera, groundBurst = E.ANIMS, E.kickCamera, E.groundBurst

	-- =====================================================================
	-- MOVESET PACKAGES (v3): ADD A NEW MOVESET HERE, NO OTHER SCRIPT NEEDS EDITING
	--   1. Write your moveset script (it loads this module like the others).
	--   2. Make a package file Moveset_<Name>.lua (same shape as Moveset_Gojo.lua): it fills a local ANIMS table,
	--      calls E.addAnims(ANIMS) and E.reg.add({ prefix = "<Name>", zones = {...}, events = {...} }).
	--   3. Add ONE line to PACKAGES below (probe = the name of one of its animations) and upload both files.
	-- Every script downloads the packages it does not already have (probe anim missing), so all movesets see each other.
	-- =====================================================================
	local BASE = "https://raw.githubusercontent.com/GGSOZI/sync-combat-by-DuaKNo/main/"
	local PACKAGES = {
		{ name = "Gojo", probe = "GojoBlueMax", url = BASE .. "Moveset_Gojo.lua" },
		{ name = "Yuji", probe = "YujiBlackFlash", url = BASE .. "Moveset_Yuji.lua" },
		{ name = "Cyber", probe = "CyberViewer", url = BASE .. "Moveset_Cyber.lua" }, -- Cyberskeleton ghost viewer (its own animation format, so it is always loaded)
		-- { name = "Hakari", probe = "HakariRush", url = BASE .. "Moveset_Hakari.lua" },
	}
	E.reg = state.reg
	E.addAnims = function(t) -- adds only the animations the script does not have yet, and prepares them like the scripts do
		for name, a in pairs(t) do
			if ANIMS[name] == nil and type(a) == "table" and a.frames then
				local times, joints, tt = {}, {}, 0
				for i, frame in ipairs(a.frames) do
					tt += frame.dt
					times[i] = tt
					for jn in pairs(frame.j) do joints[jn] = true end
				end
				a.times, a.joints, a.total = times, joints, tt
				ANIMS[name] = a
			end
		end
	end
	if state.reg then
		for _, pk in ipairs(PACKAGES) do
			if pk.name ~= (E.isGojo and "Gojo" or "Yuji") and ANIMS[pk.probe] == nil then
				local okP, fnP = pcall(function() return loadstring(game:HttpGet(pk.url))() end)
				if okP and type(fnP) == "function" then
					local okR, errR = pcall(fnP, E)
					if okR then print("[Moveset_Visuals] package loaded: " .. pk.name)
					else warn("[Moveset_Visuals] package " .. pk.name .. " failed: " .. tostring(errR)) end
				else
					warn("[Moveset_Visuals] package " .. pk.name .. " not loaded: " .. tostring(fnP))
				end
			end
		end
	end

	-- =====================================================================
	-- ULT VISIBILITY (v2)
	--   * Yuji's ult is replayed here: aura, Open(fuga) beam + black body, Malevolent Shrine domain.
	--   * The domain dome is seen by everybody, but the WORLD only turns black for the one who is really INSIDE of it.
	--   * An "ult on" marker (outline + name tag) shows above anyone in their ult (Gojo and Yuji players).
	-- =====================================================================
	do
		local TweenService = game:GetService("TweenService")
		local function guiParent()
			local okH, hui = pcall(function() return gethui and gethui() end)
			return (okH and hui) or lp:FindFirstChildOfClass("PlayerGui") or lp:WaitForChild("PlayerGui")
		end
		local function isCharPart(p)
			local m = p:FindFirstAncestorOfClass("Model")
			while m do
				if m:FindFirstChildOfClass("Humanoid") or Players:GetPlayerFromCharacter(m) or m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("Torso") or m:FindFirstChild("UpperTorso") then return true end
				m = m.Parent and m.Parent:FindFirstAncestorOfClass("Model")
			end
			return false
		end

		-- ---------- body turns black (Open / fuga) ----------
		local burned = setmetatable({}, { __mode = "k" })
		local function blacken(model, secs)
			if not model or burned[model] then return end
			burned[model] = true
			local saved, removed = {}, {}
			local BLACK = Color3.fromRGB(8, 8, 8)
			for _, d in ipairs(model:GetDescendants()) do
				if d:IsA("BasePart") then
					local r = { Color = d.Color, Material = d.Material, Reflectance = d.Reflectance }
					if d:IsA("MeshPart") then
						r.TextureID = d.TextureID
						pcall(function() d.TextureID = "" end)
					end
					saved[d] = r
					d.Color = BLACK
					d.Material = Enum.Material.Slate
					d.Reflectance = 0
				elseif d:IsA("SpecialMesh") then
					saved[d] = { TextureId = d.TextureId }
					pcall(function() d.TextureId = "" end)
				elseif d:IsA("Decal") or d:IsA("Texture") then
					saved[d] = { Transparency = d.Transparency }
					d.Transparency = 1
				elseif d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") or d:IsA("SurfaceAppearance") then
					removed[d] = d.Parent
					d.Parent = nil
				end
			end
			task.delay(secs or 7, function()
				burned[model] = nil
				for d, r in pairs(saved) do
					if d.Parent then
						for k, v in pairs(r) do pcall(function() d[k] = v end) end
					end
				end
				for d, parent in pairs(removed) do
					if parent and parent.Parent then pcall(function() d.Parent = parent end) end
				end
			end)
		end

		-- ---------- Open(fuga) light column ----------
		local function beamColumn(base, height, life)
			local layers = {}
			for i, def in ipairs({ { 5, Color3.fromRGB(255, 120, 20), 0.2 }, { 2.2, Color3.fromRGB(255, 240, 200), 0.05 } }) do
				local p = Instance.new("Part")
				p.Anchored = true
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
				p.CastShadow = false
				p.Material = Enum.Material.Neon
				p.Shape = Enum.PartType.Cylinder
				p.Color = def[2]
				p.Transparency = def[3]
				p.Size = Vector3.new(0.1, def[1], def[1])
				p.Parent = workspace
				layers[i] = { part = p, w = def[1] }
				Debris:AddItem(p, life + 1.5)
			end
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < life do
					local h = height * math.clamp((os.clock() - t0) / 0.25, 0.02, 1)
					for _, l in ipairs(layers) do
						if l.part.Parent then
							l.part.Size = Vector3.new(h, l.w, l.w)
							l.part.CFrame = CFrame.new(base + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
						end
					end
					RunService.Heartbeat:Wait()
				end
				for _, l in ipairs(layers) do
					if l.part.Parent then pcall(function() TweenService:Create(l.part, TweenInfo.new(0.6), { Transparency = 1 }):Play() end) end
				end
			end)
		end
		state.blacken = state.blacken or blacken
		state.beamColumn = state.beamColumn or beamColumn

		-- ---------- Yuji's ult aura (dark red smoke on every body part) ----------
		local AURA_PROPS = {
			{ "Texture", "rbxassetid://14607282852" }, { "Rate", 30 }, { "Lifetime", NumberRange.new(1, 2) }, { "Speed", NumberRange.new(0, 0) },
			{ "Size", NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 2.2) }) },
			{ "Color", ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(0.333333, 0, 0)), ColorSequenceKeypoint.new(0.5, Color3.new(0.333333, 0, 0)), ColorSequenceKeypoint.new(0.510381, Color3.new(0.137255, 0, 0)), ColorSequenceKeypoint.new(1, Color3.new(0.137255, 0, 0)) }) },
			{ "Transparency", NumberSequence.new({ NumberSequenceKeypoint.new(0, 1, 0), NumberSequenceKeypoint.new(0.5, 0, 0), NumberSequenceKeypoint.new(1, 1, 0) }) },
			{ "Rotation", NumberRange.new(-360, 360) }, { "LockedToPart", true }, { "ZOffset", -1 },
			{ "FlipbookLayout", Enum.ParticleFlipbookLayout.Grid4x4 }, { "FlipbookMode", Enum.ParticleFlipbookMode.Loop },
			{ "FlipbookFramerate", NumberRange.new(2, 10) }, { "FlipbookStartRandom", true }, { "Brightness", 5 },
		}
		state.ultAura = state.ultAura or function(char, root, dur)
			local parts = {}
			for _, d in ipairs(char:GetChildren()) do
				if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then parts[#parts + 1] = d end
			end
			if #parts == 0 then parts[1] = root end
			local rate = math.max(4, math.floor(math.clamp(math.floor(480 / #parts), 30, 100) * (CONFIG.UltAuraDensity or 0.3)))
			for _, p in ipairs(parts) do
				local props = {}
				for _, kv in ipairs(AURA_PROPS) do
					props[#props + 1] = (kv[1] == "Rate") and { "Rate", rate } or kv
				end
				pcall(spawnFx, { t = 0, kind = "vfx", class = "ParticleEmitter", name = "UltAura", enabled = true, emit = 40,
					dur = dur or 60, mount = { part = p.Name, cf = CFrame.new() }, props = props }, char, root)
			end
		end

		-- ---------- Malevolent Shrine (Yuji's domain): dome for everybody, black world ONLY for who is inside ----------
		local domStop
		PVP.domainStop = function()
			if domStop then pcall(domStop) end
		end
		PVP.onDomain = PVP.onDomain or function(ev)
			if type(ev.p) ~= "table" or type(ev.l) ~= "table" or CONFIG.Effects == false then return end
			if domStop then pcall(domStop) end
			local RAD = CONFIG.DomainRadius or 40
			local dur = math.clamp(tonumber(ev.dur) or CONFIG.DomainDuration or 19, 6, 40)
			local shatter = math.min(CONFIG.DomainShatterAt or 17, dur)
			local center = Vector3.new(ev.p[1], ev.p[2], ev.p[3])
			local atkPlr, srcChar = plrChar(ev.from)
			local myRoot0 = bodyPart(lp.Character)
			local near = myRoot0 ~= nil and (myRoot0.Position - center).Magnitude <= (CONFIG.DomainViewRange or 120)
			local live, t0 = true, os.clock()
			local folder = Instance.new("Folder")
			folder.Name = "YujiDomainView"
			folder.Parent = workspace
			local anchor = Instance.new("Part")
			anchor.Anchored = true
			anchor.CanCollide = false
			anchor.CanQuery = false
			anchor.CanTouch = false
			anchor.Transparency = 1
			anchor.Size = Vector3.new(0.2, 0.2, 0.2)
			anchor.CFrame = CFrame.new(center)
			anchor.Parent = folder
			local dome, slashEm
			local saved, terrainSaved, blackOn = {}, nil, false
			local sounds = {}
			local exclude = { folder }
			if lp.Character then exclude[#exclude + 1] = lp.Character end
			if srcChar then exclude[#exclude + 1] = srcChar end

			local function at(t, fn)
				task.delay(t, function()
					if not live then return end
					local ok, e = pcall(fn)
					if not ok then warn("[Domain view] " .. tostring(e)) end
				end)
			end
			local function snd(id, vol, life)
				if not CONFIG.Sounds or not near then return end
				local s = Instance.new("Sound")
				s.SoundId = "rbxassetid://" .. id
				s.Volume = vol
				s.RollOffMode = Enum.RollOffMode.Linear
				s.RollOffMinDistance = 20
				s.RollOffMaxDistance = 260
				s.Parent = anchor
				s:Play()
				sounds[#sounds + 1] = s
				Debris:AddItem(s, life)
			end
			local function paint(p)
				if saved[p] or p:IsA("Terrain") or p:GetAttribute("_Replay") or isCharPart(p) then return end
				saved[p] = { p.Color, p:IsA("MeshPart") and p.TextureID or false }
				p.Color = Color3.new(0, 0, 0)
				if p:IsA("MeshPart") then p.TextureID = "" end
				for _, c in ipairs(p:GetChildren()) do
					if (c:IsA("Decal") or c:IsA("Texture")) and not saved[c] then
						saved[c] = c.Transparency
						c.Transparency = 1
					end
				end
			end
			local function blackIn() -- only called while I am inside the dome
				local op = OverlapParams.new()
				op.FilterType = Enum.RaycastFilterType.Exclude
				op.FilterDescendantsInstances = exclude
				local ok, parts = pcall(function() return workspace:GetPartBoundsInRadius(center, RAD, op) end)
				if ok then
					for _, p in ipairs(parts) do
						pcall(function()
							if p.Size.Magnitude < RAD * 3 then paint(p) end
						end)
					end
				end
				local rpf = RaycastParams.new()
				rpf.FilterType = Enum.RaycastFilterType.Exclude
				rpf.FilterDescendantsInstances = exclude
				rpf.RespectCanCollide = true
				for i = 0, 12 do
					local ang = i * math.pi / 6
					local rr = (i == 0) and 0 or RAD * ((i % 2 == 0) and 0.85 or 0.45)
					local pos = center + Vector3.new(math.cos(ang) * rr, 0, math.sin(ang) * rr)
					local r = workspace:Raycast(pos + Vector3.new(0, 8, 0), Vector3.new(0, -150, 0), rpf)
					local p = r and r.Instance
					if p and p:IsA("BasePart") then pcall(paint, p) end
				end
				pcall(function()
					local T = workspace.Terrain
					terrainSaved = {}
					for _, m in ipairs(Enum.Material:GetEnumItems()) do
						if m ~= Enum.Material.Air then
							local okc, col = pcall(function() return T:GetMaterialColor(m) end)
							if okc then
								terrainSaved[m] = col
								pcall(function() T:SetMaterialColor(m, Color3.new(0, 0, 0)) end)
							end
						end
					end
				end)
			end
			local function blackOut()
				if terrainSaved then
					for m, col in pairs(terrainSaved) do
						pcall(function() workspace.Terrain:SetMaterialColor(m, col) end)
					end
					terrainSaved = nil
				end
				for o, v in pairs(saved) do
					pcall(function()
						if typeof(v) == "table" then
							o.Color = v[1]
							if v[2] then o.TextureID = v[2] end
						else
							o.Transparency = v
						end
					end)
				end
				saved = {}
			end
			local function stop()
				if not live then return end
				live = false
				blackOut()
				for _, s in ipairs(sounds) do pcall(function() s:Destroy() end) end
				pcall(function() folder:Destroy() end)
				if domStop == stop then domStop = nil end
			end
			domStop = stop

			at(0.075, function() snd(7817341182, 3, dur + 1) end)
			at(0.103, function() snd(3059775781, 0.6, 3) end)
			at(2.981, function() snd(9120548819, 3, 4) end)
			at(0.147, function() -- banner
				if not near then return end
				local g = Instance.new("ScreenGui")
				g.Name = "YujiDomainBannerView"
				g.ResetOnSpawn = false
				g.DisplayOrder = 50
				g.IgnoreGuiInset = true
				local t = Instance.new("TextLabel")
				t.AnchorPoint = Vector2.new(0.5, 0.5)
				t.Position = UDim2.fromScale(0.5, 0.3)
				t.Size = UDim2.fromScale(0.6, 0.1)
				t.BackgroundTransparency = 1
				t.Text = (atkPlr and atkPlr.DisplayName or "?") .. ": DOMAIN EXPANSION"
				t.TextColor3 = Color3.new(1, 1, 1)
				t.TextStrokeTransparency = 0
				t.TextScaled = true
				t.Font = Enum.Font.GothamBlack
				t.TextTransparency = 1
				t.TextStrokeTransparency = 1
				t.Parent = g
				g.Parent = guiParent()
				TweenService:Create(t, TweenInfo.new(0.35), { TextTransparency = 0, TextStrokeTransparency = 0 }):Play()
				task.delay(2.1, function()
					pcall(function() TweenService:Create(t, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play() end)
				end)
				Debris:AddItem(g, 3)
			end)
			at(3.2, function() -- the dome (everybody sees it)
				local d
				local okm, mp = pcall(Instance.new, "MeshPart")
				if okm and mp then
					pcall(function() mp.MeshId = "rbxassetid://4729380505" end)
					if mp.MeshId ~= "" then d = mp else mp:Destroy() end
				end
				if not d then
					d = Instance.new("Part")
					d.Shape = Enum.PartType.Ball
				end
				d.Name = "Domain"
				d.Anchored = true
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
				d.CastShadow = false
				d.Material = Enum.Material.Neon
				d.Color = Color3.new(0, 0, 0)
				d.Size = Vector3.new(RAD * 2, RAD * 2, RAD * 2)
				d.CFrame = CFrame.new(center)
				d.Parent = folder
				dome = d
				local full = d.Size
				d.Size = full * 0.05
				TweenService:Create(d, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = full }):Play()
				local lr = bodyPart(lp.Character)
				if near and lr and (lr.Position - center).Magnitude <= RAD + 15 then
					state.shake(2, 0.6)
					kickCamera(1.0)
				end
				do
					task.spawn(function()
						while live and os.clock() - t0 < shatter do
							local r2 = lp.Character and bodyPart(lp.Character)
							local inside = r2 ~= nil and Vector3.new(r2.Position.X - center.X, 0, r2.Position.Z - center.Z).Magnitude <= RAD + 1
							if CONFIG.DomainBlack ~= false then
								if inside and not blackOn then
									blackOn = true
									blackIn()
								elseif not inside and blackOn then
									blackOn = false
									blackOut()
								end
							end
							if slashEm then pcall(function() slashEm.Enabled = inside and live end) end
							task.wait(0.15)
						end
					end)
				end
			end)
			at(4.5, function() -- red slashes (only the ones inside see them; from outside the dome hides them)
				local hp = Instance.new("Part")
				hp.Anchored = true
				hp.CanCollide = false
				hp.CanQuery = false
				hp.CanTouch = false
				hp.Transparency = 1
				hp.Size = Vector3.one * RAD * 1.6
				hp.CFrame = CFrame.new(center)
				hp.Parent = folder
				local ha = Instance.new("Attachment")
				ha.Parent = hp
				local e = Instance.new("ParticleEmitter")
				local function sp(k, v) pcall(function() e[k] = v end) end
				sp("Texture", "rbxassetid://16144047329")
				sp("Rate", 120)
				sp("Lifetime", NumberRange.new(0.4, 0.8))
				sp("Speed", NumberRange.new(-200, 200))
				sp("Size", NumberSequence.new({ NumberSequenceKeypoint.new(0, 30), NumberSequenceKeypoint.new(1, 30) }))
				sp("Color", ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(0.333333, 0, 0)), ColorSequenceKeypoint.new(0.5, Color3.new(0.663206, 0.240613, 0.240613)), ColorSequenceKeypoint.new(1, Color3.new(1, 0.486275, 0.486275)) }))
				sp("Transparency", NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }))
				sp("SpreadAngle", Vector2.new(360, 360))
				sp("Acceleration", Vector3.new(0, -15, 0))
				sp("Drag", 5)
				sp("ZOffset", 30)
				sp("LightEmission", 1)
				sp("Shape", Enum.ParticleEmitterShape.Sphere)
				sp("ShapeInOut", Enum.ParticleEmitterShapeInOut.Inward)
				sp("ShapeStyle", Enum.ParticleEmitterShapeStyle.Surface)
				sp("ShapePartial", 0.45)
				local r2 = lp.Character and bodyPart(lp.Character)
				e.Enabled = r2 ~= nil and Vector3.new(r2.Position.X - center.X, 0, r2.Position.Z - center.Z).Magnitude <= RAD + 1
				e.Parent = ha
				slashEm = e
				task.delay(math.max(shatter - 4.5, 0), function() pcall(function() e.Enabled = false end) end)
			end)
			at(shatter, function() -- the dome breaks: the world is back for everybody
				if blackOn then
					blackOn = false
					blackOut()
				end
				if slashEm then pcall(function() slashEm.Enabled = false end) end
				if dome then pcall(function() TweenService:Create(dome, TweenInfo.new(0.25), { Transparency = 1 }):Play() end) end
				if near then
					snd(6737581507, 2, 3)
					local lr = bodyPart(lp.Character)
					if lr and (lr.Position - center).Magnitude <= RAD + 15 then state.shake(2.5, 0.6) end
				end
			end)
			task.delay(dur, stop)
		end
	end

	-- =====================================================================
	-- SEE GOJO'S ULT (v2). Lapse: Blue MAX / Reversal: Red MAX / Hollow Purple are built in CODE by the Gojo script (they are not
	-- recorded animations), so the recorded anim alone showed nothing. They are replayed here (visual only; the knockback
	-- still comes from PG.onG). Also: an "ult on" marker (outline + name tag) above anyone who is in their ult.
	-- =====================================================================
	do
		local TweenService = game:GetService("TweenService")
		local NSK = NumberSequenceKeypoint.new
		local K = NumberSequenceKeypoint.new
		local function NS(...) return NumberSequence.new({ ... }) end
		local function setp(o, p, v) pcall(function() o[p] = v end) end
		local function emitter(parent, name, props)
			local e = Instance.new("ParticleEmitter")
			e.Name = name
			for k, v in pairs(props) do setp(e, k, v) end
			e.Parent = parent
			return e
		end
		local function fcf(cf) -- same position, looking flat (never up / down)
			local p, l = cf.Position, cf.LookVector
			local f = Vector3.new(l.X, 0, l.Z)
			if f.Magnitude < 0.01 then f = Vector3.new(0, 0, -1) end
			return CFrame.lookAt(p, p + f.Unit)
		end
		local function neonBall(size, color, transp)
			local p = Instance.new("Part")
			p.Shape = Enum.PartType.Ball
			p.Material = Enum.Material.Neon
			p.Color = color
			p.Transparency = transp or 0
			p.Size = Vector3.one * size
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Parent = workspace
			return p
		end
		local function alive(char, root)
			return char ~= nil and char.Parent ~= nil and root ~= nil and root.Parent ~= nil
		end
		local function aimOf(ev, root)
			if ev.dx and ev.dz then
				local v = Vector3.new(ev.dx, 0, ev.dz)
				if v.Magnitude > 0.05 then return v.Unit end
			end
			local l = root.CFrame.LookVector
			local f = Vector3.new(l.X, 0, l.Z)
			return f.Magnitude > 0.05 and f.Unit or Vector3.new(0, 0, -1)
		end
		local function shakeNear(pos, strength)
			local mr = lp.Character and bodyPart(lp.Character)
			if not mr then return end
			local d = (mr.Position - pos).Magnitude
			if d < 90 then pcall(state.shake, math.clamp(strength - d / 40, 0.3, strength), 0.4) end
		end
		local function playSfx(chain, volume, speed, tpos) -- each id is tried in order; a blocked / private one falls through
			if not CONFIG.Sounds then return end
			task.spawn(function()
				for _, id in ipairs(chain) do
					local s = Instance.new("Sound")
					s.SoundId = id
					s.Volume = volume or 1
					s.PlaybackSpeed = speed or 1
					if tpos then s.TimePosition = tpos end
					s.Parent = SoundService
					s:Play()
					local t0 = os.clock()
					while not s.IsLoaded and os.clock() - t0 < 1.2 do task.wait(0.05) end
					if s.IsLoaded and s.TimeLength > 0 then
						Debris:AddItem(s, math.max(s.TimeLength / math.max(speed or 1, 0.1), 1) + 0.5)
						return
					end
					s:Destroy()
				end
			end)
		end
		local SFX_CHARGE = { "rbxassetid://4299623070", "rbxasset://sounds/electronicpingshort.wav" }
		local SFX_MERGE = { "rbxassetid://9056932358", "rbxasset://sounds/Rocket whoosh 01.wav" }
		local SFX_FIRE = { "rbxasset://sounds/Rocket shot.wav", "rbxasset://sounds/Launching rocket.wav" }
		local SFX_BOOM = { "rbxasset://sounds/impact_explosion_03.mp3", "rbxasset://sounds/Rocket shot.wav" }

		-- the recorded Blue MAX effects (the ball) are rebuilt in code below, so the recorded copy must not play twice
		if not E.isGojo then
			local a = ANIMS.GojoBlueMax
			if a then a.fx, a.fxLate = {}, {} end
		end

		-- ---------- Lapse: Blue MAX ----------
		local function buildBlueBall()
			local ball = Instance.new("Part")
			ball.Name = "LapseBlueMax"
			ball.Anchored = true
			ball.CanCollide = false
			ball.CanQuery = false
			ball.CanTouch = false
			ball.CastShadow = false
			ball.Massless = true
			ball.Color = Color3.fromRGB(0, 0, 255)
			ball.Material = Enum.Material.Neon
			ball.Shape = Enum.PartType.Ball
			ball.TopSurface = Enum.SurfaceType.Smooth
			ball.BottomSurface = Enum.SurfaceType.Smooth
			ball.Size = Vector3.one * 2
			local center = Instance.new("Attachment")
			center.Name = "Center"
			center.Parent = ball
			emitter(center, "Trail", { Texture = "rbxassetid://15269497616", Rate = 100, Lifetime = NumberRange.new(0.3, 0.6), Speed = NumberRange.new(0.01, 40),
				SpreadAngle = Vector2.new(360, 360),
				Size = NumberSequence.new({ NSK(0, 0), NSK(0.102783993, 4.21397257, 2.96397257), NSK(0.25078401, 6.82151365, 2.09894109), NSK(0.506784022, 8.14938068, 1.42448235), NSK(1, 8.97727203, 1.00110948) }),
				Color = ColorSequence.new(Color3.fromRGB(0, 0, 255)), Rotation = NumberRange.new(-360, 360), RotSpeed = NumberRange.new(-400, 400) })
			emitter(center, "Wind", { Texture = "rbxassetid://6700006778", Rate = 40, Lifetime = NumberRange.new(0.2, 0.3), Speed = NumberRange.new(0.1, 0.1),
				SpreadAngle = Vector2.new(360, 360),
				Size = NumberSequence.new({ NSK(0, 25.0215263, 4), NSK(0.386528015, 22.5449619, 3.41717792), NSK(0.594528019, 14.9789343, 4.16965914), NSK(0.798528016, 5.61147213, 2.47373962), NSK(1, 0) }),
				Transparency = NumberSequence.new({ NSK(0, 1), NSK(0.5, 0.6), NSK(1, 1) }), Rotation = NumberRange.new(-360, 360),
				RotSpeed = NumberRange.new(-1500, -500), ZOffset = -5, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, LockedToPart = true })
			emitter(center, "Dust", { Texture = "rbxassetid://1084976679", Rate = 400, Lifetime = NumberRange.new(0.4, 0.4), Speed = NumberRange.new(0, 0),
				Size = NumberSequence.new({ NSK(0, 3, 1), NSK(1, 2, 0.5) }), Color = ColorSequence.new(Color3.fromRGB(0, 170, 255)),
				Transparency = NumberSequence.new({ NSK(0, 0), NSK(0.5, 0), NSK(1, 1) }), Rotation = NumberRange.new(-360, 360), RotSpeed = NumberRange.new(-400, -200),
				LightEmission = 1, ZOffset = 7, LockedToPart = true })
			emitter(center, "Center", { Texture = "rbxassetid://2122546039", Rate = 40, Lifetime = NumberRange.new(0.2, 0.2), Speed = NumberRange.new(0, 0),
				Size = NumberSequence.new({ NSK(0, 1), NSK(0.5, 2.75), NSK(1, 3) }), Color = ColorSequence.new(Color3.fromRGB(44, 188, 255)),
				Transparency = NumberSequence.new({ NSK(0, 0), NSK(0.5, 0), NSK(0.85, 0.25), NSK(1, 1) }), Rotation = NumberRange.new(-360, 360),
				RotSpeed = NumberRange.new(500, 500), LightEmission = 1, ZOffset = 6, LockedToPart = true })
			emitter(center, "Aura", { Texture = "rbxassetid://15269497616", Rate = 200, Lifetime = NumberRange.new(0.5, 0.75), Speed = NumberRange.new(0.1, 5),
				SpreadAngle = Vector2.new(360, 360),
				Size = NumberSequence.new({ NSK(0, 0), NSK(0.102783993, 4.21397257, 7.00885201), NSK(0.25078401, 6.82151365, 6.83815575), NSK(0.506784022, 8.14938068, 6.80294085), NSK(0.778783977, 6.60323668, 6.23947334), NSK(1, 1.00110948, 1.99221897) }),
				Color = ColorSequence.new(Color3.fromRGB(0, 0, 255)), Rotation = NumberRange.new(-360, 360), RotSpeed = NumberRange.new(-400, 400),
				Orientation = Enum.ParticleOrientation.VelocityPerpendicular, LockedToPart = true })
			local light = Instance.new("PointLight")
			light.Brightness = 15
			light.Color = Color3.fromRGB(85, 170, 255)
			light.Range = 25
			light.Parent = ball
			local sw = Instance.new("Sound")
			sw.Name = "Wind"
			sw.SoundId = "rbxassetid://9056932358"
			sw.Volume = 3
			sw.PlaybackSpeed = 2
			sw.TimePosition = 2.992
			sw.RollOffMode = Enum.RollOffMode.Linear
			sw.RollOffMaxDistance = 250
			sw.Parent = ball
			local sa = Instance.new("Sound")
			sa.Name = "Absorb"
			sa.SoundId = "rbxassetid://4299623070"
			sa.Volume = 2
			sa.PlaybackSpeed = 1.5
			sa.TimePosition = 1.807
			sa.RollOffMode = Enum.RollOffMode.Linear
			sa.RollOffMaxDistance = 250
			sa.Parent = ball
			return ball
		end
		local function blueMax(char, root)
			task.delay(0.55, function()
				if not alive(char, root) then return end
				local fwd = fcf(root.CFrame).LookVector
				local pos = root.Position + fwd * 13 + Vector3.new(0, 1.5, 0)
				local core = buildBlueBall()
				core.CFrame = CFrame.new(pos)
				core.Parent = workspace
				for _, d in ipairs(core:GetDescendants()) do
					if d:IsA("Sound") then
						if CONFIG.Sounds then pcall(function() d:Play() end) end
					elseif d:IsA("ParticleEmitter") and not d.Enabled then
						pcall(function() d:Emit(15) end)
					end
				end
				local rp = RaycastParams.new()
				rp.FilterType = Enum.RaycastFilterType.Exclude
				rp.FilterDescendantsInstances = { char, core }
				task.spawn(function()
					local born, last = os.clock(), os.clock()
					while core.Parent do
						local now = os.clock()
						local dt = math.min(now - last, 0.05)
						last = now
						local age = now - born
						if age > 1.7 then break end
						local r = math.min(5.12, 2 + age * 16)
						local step = fwd * 34 * dt
						local hit = workspace:Raycast(pos, fwd * (step.Magnitude + r * 0.6), rp)
						if not hit then pos = pos + step end
						core.Size = Vector3.one * r * 2
						core.CFrame = CFrame.new(pos)
						RunService.Heartbeat:Wait()
					end
					for _, d in ipairs(core:GetDescendants()) do
						if d:IsA("ParticleEmitter") then setp(d, "Enabled", false) end
					end
					pcall(function() TweenService:Create(core, TweenInfo.new(0.3), { Transparency = 1, Size = core.Size * 0.2 }):Play() end)
					Debris:AddItem(core, 1.2)
				end)
			end)
		end

		-- ---------- Reversal: Red MAX ----------
		local function redBoom(pos)
			local R = 24
			local b = neonBall(4, Color3.fromRGB(255, 40, 40), 0.15)
			b.CFrame = CFrame.new(pos)
			TweenService:Create(b, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.one * R * 2, Transparency = 1 }):Play()
			Debris:AddItem(b, 0.6)
			local fl = neonBall(3, Color3.new(1, 1, 1), 0)
			fl.CFrame = CFrame.new(pos)
			TweenService:Create(fl, TweenInfo.new(0.3), { Size = Vector3.one * R * 0.7, Transparency = 1 }):Play()
			Debris:AddItem(fl, 0.5)
			playSfx(SFX_BOOM, 2, 1)
			shakeNear(pos, 2.2)
		end
		local function shootRed(char, from, dir)
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = { char }
			local res = workspace:Raycast(from, dir * 160, rp)
			local to = res and (res.Position - dir) or (from + dir * 160)
			local len = math.max((to - from).Magnitude, 1)
			local parts = {}
			for i, def in ipairs({ { 0.9, Color3.fromRGB(255, 0, 0) }, { 0.3, Color3.fromRGB(255, 190, 190) } }) do
				local p = Instance.new("Part")
				p.Anchored = true
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
				p.CastShadow = false
				p.Massless = true
				p.Material = Enum.Material.Neon
				p.Color = def[2]
				p.Size = Vector3.new(def[1], def[1], 0.1)
				p.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -0.05)
				p.Parent = workspace
				parts[i] = p
			end
			local t0, GROW = os.clock(), 0.12
			while os.clock() - t0 < GROW do
				local cur = math.max(len * math.clamp((os.clock() - t0) / GROW, 0, 1), 0.1)
				for _, p in ipairs(parts) do
					p.Size = Vector3.new(p.Size.X, p.Size.Y, cur)
					p.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -cur / 2)
				end
				RunService.Heartbeat:Wait()
			end
			for _, p in ipairs(parts) do
				p.Size = Vector3.new(p.Size.X, p.Size.Y, len)
				p.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -len / 2)
				pcall(function() TweenService:Create(p, TweenInfo.new(0.3), { Transparency = 1 }):Play() end)
				Debris:AddItem(p, 0.5)
			end
			redBoom(to)
		end
		local function redMax(char, root, ev)
			local dir = aimOf(ev, root)
			task.delay(0.1, function()
				if not alive(char, root) then return end
				local ball = Instance.new("Part")
				ball.Name = "ReversalRedMax"
				ball.Anchored = true
				ball.CanCollide = false
				ball.CanQuery = false
				ball.CanTouch = false
				ball.CastShadow = false
				ball.Massless = true
				ball.Color = Color3.fromRGB(255, 0, 0)
				ball.Material = Enum.Material.Neon
				ball.Shape = Enum.PartType.Ball
				ball.Size = Vector3.one
				local light = Instance.new("PointLight")
				light.Color = Color3.fromRGB(255, 0, 0)
				light.Brightness = 4
				light.Range = 14
				light.Parent = ball
				ball.Parent = workspace
				playSfx({ "rbxassetid://16828657609", "rbxasset://sounds/electronicpingshort.wav" }, 1.5, 1, 0.939)
				task.spawn(function()
					local born = os.clock()
					while ball.Parent do
						local el = os.clock() - born
						if not alive(char, root) then break end
						local arm = char:FindFirstChild("Right Arm")
						local p = arm and (arm.CFrame * CFrame.new(0, -1.1, 0)).Position or (root.Position + root.CFrame.LookVector * 2)
						ball.Size = Vector3.one * math.min(1.8, 1 + el * 0.9)
						ball.CFrame = CFrame.new(p)
						if el >= 0.72 then -- shot (0.82s into the move)
							pcall(function() ball:Destroy() end)
							shakeNear(p, 2.4)
							task.spawn(shootRed, char, p, dir)
							return
						end
						RunService.Heartbeat:Wait()
					end
					pcall(function() ball:Destroy() end)
				end)
			end)
		end

		-- ---------- Hollow Purple ----------
		local PURPLE_COL = Color3.new(0.34902, 0.133333, 0.34902)
		local RED_COL, BLUE2_COL = Color3.fromRGB(255, 0, 0), Color3.fromRGB(78, 186, 202)
		local WHITE = Color3.new(1, 1, 1)
		local PFX = {
			smoke = { Texture = "rbxassetid://14607280547", Rate = 100, Lifetime = NumberRange.new(0.5, 0.75), Speed = NumberRange.new(0, 5),
				Size = NumberSequence.new(2.5), Transparency = NS(K(0, 1), K(0.25058, 0.8625), K(0.49768, 0.825), K(0.834107, 0.89375), K(1, 1)),
				Rotation = NumberRange.new(-360, 360), SpreadAngle = Vector2.new(360, 360), Drag = 1, EmissionDirection = Enum.NormalId.Left,
				LightEmission = 1, LockedToPart = true, ZOffset = -1, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
				FlipbookFramerate = NumberRange.new(1, 10), FlipbookStartRandom = true, Brightness = 3 },
			charge = { Texture = "rbxassetid://1084969997", Rate = 50, Lifetime = NumberRange.new(0.25, 0.25), Speed = NumberRange.new(0.1, 0.1),
				Size = NS(K(0, 10), K(0.273006, 8.98219), K(0.748466, 5.6743), K(1, 0)), Transparency = NS(K(0, 1), K(1, 0)),
				Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(500, 500), SpreadAngle = Vector2.new(360, 360),
				LightEmission = 1, LockedToPart = true, Brightness = 3 },
			sparks = { Texture = "rbxassetid://8221815526", Rate = 400, Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(-40, 0),
				Size = NS(K(0, 0.6), K(0.439759, 0.625), K(0.775904, 0.375), K(1, 0)), Transparency = NS(K(0, 0), K(1, 0)),
				Rotation = NumberRange.new(-360, 360), RotSpeed = NumberRange.new(-100, 100), SpreadAngle = Vector2.new(20, 20), Drag = 5,
				EmissionDirection = Enum.NormalId.Right, LightEmission = 1, LockedToPart = true, ZOffset = 3,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, Brightness = 5 },
			lightning2 = { Texture = "rbxassetid://9968322623", Rate = 400, Lifetime = NumberRange.new(0.2, 0.4), Speed = NumberRange.new(0.01, 0.01),
				Size = NS(K(0, 15, 10), K(1, 15, 1)), Transparency = NS(K(0, 0), K(1, 0)), Rotation = NumberRange.new(-360, 360),
				SpreadAngle = Vector2.new(360, 360), LightEmission = 1, LockedToPart = false, ZOffset = -7,
				Orientation = Enum.ParticleOrientation.VelocityPerpendicular, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
				FlipbookFramerate = NumberRange.new(20, 60), FlipbookStartRandom = true, Brightness = 5, Color = ColorSequence.new(Color3.new(0.333333, 0, 1)) },
			lightning = { Texture = "rbxassetid://14329059802", Rate = 100, Lifetime = NumberRange.new(0.2, 0.4), Speed = NumberRange.new(0.01, 0.01),
				Size = NS(K(0, 20, 10), K(1, 20, 10)), Transparency = NS(K(0, 0), K(1, 0)), Rotation = NumberRange.new(-360, 360),
				SpreadAngle = Vector2.new(360, 360), LockedToPart = true, ZOffset = -7, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
				FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookFramerate = NumberRange.new(20, 60), FlipbookStartRandom = true,
				Brightness = 0.5, Color = ColorSequence.new(Color3.new(0.666667, 0, 0.498039)) },
			core = { Texture = "rbxassetid://14607280547", Rate = 400, Lifetime = NumberRange.new(0.2, 0.2), Speed = NumberRange.new(0, 0),
				Size = NS(K(0, 0), K(0.27454, 3.7659), K(0.559816, 5.77608), K(1, 6.20865)), Transparency = NS(K(0, 0.9), K(1, 0.9)),
				Rotation = NumberRange.new(-360, 360), RotSpeed = NumberRange.new(-200, 200), LockedToPart = true, ZOffset = 8,
				FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookFramerate = NumberRange.new(5, 15), Brightness = 55,
				Color = ColorSequence.new(WHITE, Color3.new(1, 0, 0.74902)) },
			center = { Texture = "rbxassetid://2122546039", Rate = 40, Lifetime = NumberRange.new(0.2, 0.2), Speed = NumberRange.new(0, 0),
				Size = NS(K(0, 2), K(1, 2)), Transparency = NS(K(0, 1), K(0.25, 0.2), K(0.5, 0), K(0.85, 0.25), K(1, 1)),
				Rotation = NumberRange.new(-360, 360), LightEmission = 1, LockedToPart = true, ZOffset = 8.5, Brightness = 5 },
			dust = { Texture = "rbxassetid://1084976679", Rate = 400, Lifetime = NumberRange.new(0.2, 0.2), Speed = NumberRange.new(0, 0),
				Size = NS(K(0, 2.92621, 1), K(1, 4.98728, 0.5)), Transparency = NS(K(0, 1), K(0.5, 0), K(1, 1)), Rotation = NumberRange.new(-360, 360),
				RotSpeed = NumberRange.new(-300, -200), LightEmission = 1, LockedToPart = true, ZOffset = 9, Brightness = 50 },
		}
		local function pe(name, parent, color)
			local e = Instance.new("ParticleEmitter")
			for k, v in pairs(PFX[name]) do setp(e, k, v) end
			if color then setp(e, "Color", ColorSequence.new(color)) end
			e.Parent = parent
			return e
		end
		local function ballWithFx(size, color, names, lightColor, lightRange, granite)
			local b = neonBall(size, color, granite and 0 or 0.1)
			if granite then b.Material = Enum.Material.Granite end
			local att = Instance.new("Attachment")
			att.Parent = b
			for _, n in ipairs(names) do
				pe(n, att, (n == "smoke" or n == "charge" or n == "sparks") and color or nil)
			end
			local light = Instance.new("PointLight")
			light.Color = lightColor or color
			light.Brightness = 4
			light.Range = lightRange or 14
			light.Parent = b
			return b
		end
		local function fadeBall(b)
			if not (b and b.Parent) then return end
			for _, d in ipairs(b:GetDescendants()) do
				if d:IsA("ParticleEmitter") then pcall(function() d.Enabled = false end) end
			end
			pcall(function() TweenService:Create(b, TweenInfo.new(0.3), { Transparency = 1 }):Play() end)
			Debris:AddItem(b, 1.2)
		end
		local PURPLE_MERGE, PURPLE_LAUNCH, PURPLE_SPEED, PURPLE_RANGE = 1.3, 2.69, 190, 380
		local function purple(char, root, ev)
			local dir = aimOf(ev, root)
			playSfx(SFX_CHARGE, 2, 0.8, 1.8)
			task.delay(1.3, function() playSfx(SFX_MERGE, 2.5, 0.7) end)
			task.delay(2.67, function()
				playSfx(SFX_FIRE, 3, 0.6)
				playSfx(SFX_BOOM, 2.5, 0.5)
			end)
			task.spawn(function()
				local born, last = os.clock(), os.clock()
				local red = ballWithFx(4, RED_COL, { "smoke", "charge", "sparks" }, nil, nil, true)
				local blue = ballWithFx(4, BLUE2_COL, { "smoke", "charge", "sparks" }, nil, nil, true)
				local ball
				local fired, travelled, pos = false, 0, nil
				local function smooth(x) x = math.clamp(x, 0, 1) return x * x * (3 - 2 * x) end
				while true do
					local now = os.clock()
					local dt = math.min(now - last, 0.05)
					last = now
					local age = now - born
					if not alive(char, root) and not fired then break end
					if not fired and root and root.Parent then
						local base = fcf(root.CFrame)
						if age < PURPLE_MERGE then
							local al = (age / PURPLE_MERGE) ^ 1.6
							red.CFrame = base * CFrame.new(7 * (1 - al), 1.5 * al, -9)
							blue.CFrame = base * CFrame.new(-7 * (1 - al), 1.5 * al, -9)
						else
							if not ball then
								fadeBall(red)
								fadeBall(blue)
								ball = ballWithFx(5, PURPLE_COL, { "lightning2", "lightning", "core", "center", "dust" }, Color3.new(1, 0, 1), 30)
								ball.Transparency = 0
							end
							local g = smooth((age - PURPLE_MERGE) / (PURPLE_LAUNCH - PURPLE_MERGE))
							ball.Size = Vector3.one * (5 + 10 * g)
							local k = math.min(1, (age - PURPLE_MERGE) * 6)
							ball.CFrame = base * CFrame.new(0, 3 * k, -9 - 4 * k)
							if age >= PURPLE_LAUNCH then
								fired = true
								pos = (base * CFrame.new(0, 3, -25.3)).Position
								shakeNear(pos, 3)
								local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
								a0.Position, a1.Position = Vector3.new(-7, 0, 0), Vector3.new(7, 0, 0)
								a0.Parent, a1.Parent = ball, ball
								local tr = Instance.new("Trail")
								tr.Attachment0, tr.Attachment1 = a0, a1
								tr.Texture = "rbxassetid://2443461141"
								tr.TextureLength = 0.9
								tr.Lifetime = 0.25
								tr.MinLength = 0.1
								tr.FaceCamera = true
								tr.Color = ColorSequence.new(PURPLE_COL)
								tr.WidthScale = NS(K(0, 1), K(1, 0))
								tr.Parent = ball
							end
						end
					end
					if fired then
						pos = pos + dir * PURPLE_SPEED * dt
						travelled = travelled + PURPLE_SPEED * dt
						ball.CFrame = CFrame.new(pos)
						if travelled >= PURPLE_RANGE then break end
					end
					RunService.Heartbeat:Wait()
				end
				fadeBall(red)
				fadeBall(blue)
				fadeBall(ball)
			end)
		end

		-- ---------- Awakening (G): the fist slam ----------
		local function awaken(char, root)
			task.delay(1.84, function()
				if not alive(char, root) then return end
				local rp = RaycastParams.new()
				rp.FilterType = Enum.RaycastFilterType.Exclude
				rp.FilterDescendantsInstances = { char }
				local r = workspace:Raycast(root.Position, Vector3.new(0, -10, 0), rp)
				if r then pcall(groundBurst, r, 1.5) end
				shakeNear(root.Position, 2.5)
			end)
		end

		state.gojoVis = function(ev)
			if CONFIG.Effects == false then return end
			local k = ev.k
			if k ~= "BlueMax" and k ~= "RedMax" and k ~= "HollowPurple" and k ~= "Awaken" then return end
			local _, char, root = plrChar(ev.from)
			if not char or not root then return end
			if k == "BlueMax" then blueMax(char, root)
			elseif k == "RedMax" then redMax(char, root, ev)
			elseif k == "HollowPurple" then purple(char, root, ev)
			else awaken(char, root) end
		end

	end

end
