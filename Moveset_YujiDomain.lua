-- Moveset_YujiDomain.lua - package for Moveset_Visuals: plays the EXACT Yuji domain cinematic for viewers that do not run the Yuji script (Gojo etc).
-- Never execute this file by itself.
return function(E)
	local CONFIG, state, PVP, lp, Players, RunService, Debris = E.CONFIG, E.state, E.PVP, E.lp, E.Players, E.RunService, E.Debris
	local ANIMS, plrChar = E.ANIMS, E.plrChar
	local TweenService = game:GetService("TweenService")
	local bodyOf, playSoundAt, sampleAnim, kickCamera = E.bodyOf, E.playSoundAt, E.sampleAnim, E.kickCamera
	local BLACK3, WHITE3 = E.BLACK3 or Color3.new(0, 0, 0), E.WHITE3 or Color3.new(1, 1, 1)
	local npcHums, playNpcAnim = E.npcHums or {}, E.playNpcAnim or function() end
	if not (bodyOf and playSoundAt and sampleAnim and kickCamera) then warn("[Moveset_YujiDomain] missing helpers from the host script") return end
	for k, v in pairs({ DomainDuration = 19, DomainRadius = 40, DomainPullRange = 40, DomainViewRange = 120, DomainShatterAt = 17, DomainShrineAt = 4.5,
		DomainShrineRise = 7, DomainBlack = true, DomainSlashScale = 0.6, DomainShrineMesh = "", DomainShrineTexture = "", DomainHitsPerSec = 6,
		DomainDamage = 20 / 6, DomainCooldown = 25 }) do
		if CONFIG[k] == nil then CONFIG[k] = v end
	end
	local function new(class, props, parent)
		local o = Instance.new(class)
		for k, v in pairs(props) do pcall(function() o[k] = v end) end
		o.Parent = parent
		return o
	end
	local overlay = { blocking = false }
	local speedState = {}
	local function noop() end
	local cancelAll, actionBusy, boostFor, getRig, play, refreshAir, stopDash, stopVault, triggerBlockHit =
		noop, function() return false end, noop, function() return nil end, function() return false end, noop, noop, noop, noop
	local _G = _G
	local gethui = gethui
	state.buildDomain = function()
		if _G.YujiDomainStop then pcall(_G.YujiDomainStop) _G.YujiDomainStop = nil end
		local DSFX = { id = "rbxassetid://935843979", vol = 1, speed = 2, dur = 0.35265 }
		local stopCur = nil
		local function NS(...)
			local a, k = { ... }, {}
			for i = 1, #a, 2 do k[#k + 1] = NumberSequenceKeypoint.new(a[i], a[i + 1]) end
			return NumberSequence.new(k)
		end
		local function CSq(...)
			local a, k = { ... }, {}
			for i = 1, #a, 2 do k[#k + 1] = ColorSequenceKeypoint.new(a[i], a[i + 1]) end
			return ColorSequence.new(k)
		end
		local function emitter(parent, p, count, on)
			local e = Instance.new("ParticleEmitter")
			for k, v in pairs(p) do pcall(function() e[k] = v end) end
			e.Enabled = on == true
			e.Parent = parent
			if count and count > 0 then e:Emit(count) end
			return e
		end
		local GR = Enum.ParticleFlipbookLayout.Grid4x4
		local FM = Enum.ParticleFlipbookMode
		local VP = Enum.ParticleOrientation.VelocityPerpendicular
		local VL = Enum.ParticleOrientation.VelocityParallel
		local SPH = Enum.ParticleEmitterShape.Sphere
		local SURF = Enum.ParticleEmitterShapeStyle.Surface
		local function pSpark()
			return { Texture = "rbxassetid://12156297119", Rate = 1, Lifetime = NumberRange.new(0.4), Speed = NumberRange.new(0), Size = NS(0, 15, 1, 15), Transparency = NS(0, 0, 1, 1), LightEmission = 1, LightInfluence = 1, ZOffset = -5, FlipbookLayout = GR, FlipbookMode = FM.OneShot, FlipbookFramerate = NumberRange.new(1) }
		end
		local function pShatter(c)
			return { Texture = "rbxassetid://13069495837", Rate = 400, Lifetime = NumberRange.new(0.5, 2), Speed = NumberRange.new(0, 25), Size = NS(0, 8.89, 1, 0), Color = ColorSequence.new(c), RotSpeed = NumberRange.new(-100, 100), SpreadAngle = Vector2.new(30, 30), Acceleration = Vector3.new(0, -20, 0), EmissionDirection = Enum.NormalId.Front, LockedToPart = true, Orientation = VL, Shape = SPH, ShapeStyle = SURF, Brightness = 5 }
		end
		local function pSurround(c)
			return { Texture = "rbxassetid://12360893247", Rate = 400, Lifetime = NumberRange.new(1), Speed = NumberRange.new(0.1), Size = NS(0, 0, 0.11, 7.8, 0.41, 12.4, 1, 14.15), Color = ColorSequence.new(c), Rotation = NumberRange.new(-360, 360), Orientation = VP, TimeScale = 0.5, Shape = Enum.ParticleEmitterShape.Disc, ShapePartial = 0, FlipbookLayout = GR, FlipbookMode = FM.Loop, FlipbookFramerate = NumberRange.new(24), LockedToPart = true, Brightness = 5 }
		end
		local function pRing(c)
			return { Texture = "rbxassetid://12360893247", Rate = 400, Lifetime = NumberRange.new(1.5), Speed = NumberRange.new(0.1), Size = NS(0, 0, 0.05, 11.89, 0.15, 18.09, 0.5, 20.5, 0.7, 20.04, 0.876, 19.09, 0.952, 15.46, 1, 0), Color = ColorSequence.new(c), Rotation = NumberRange.new(-360, 360), EmissionDirection = Enum.NormalId.Back, Orientation = VP, Shape = SPH, ShapeStyle = SURF, ShapePartial = 0.047, FlipbookLayout = GR, FlipbookMode = FM.Loop, FlipbookFramerate = NumberRange.new(24), LockedToPart = true, Brightness = 5 }
		end
		local function pSplash()
			return { Texture = "rbxassetid://16144040679", Rate = 400, Lifetime = NumberRange.new(0.5, 1.5), Speed = NumberRange.new(100, 300), Size = NS(0, 50, 1, 50), Transparency = NS(0, 0, 1, 1), Rotation = NumberRange.new(90), SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(0, -40, 0), LightEmission = 1, Orientation = VL, Squash = NS(0, 1, 1, -1), FlipbookLayout = GR, FlipbookMode = FM.OneShot, FlipbookFramerate = NumberRange.new(1) }
		end
		local function pRipple()
			return { Texture = "rbxassetid://9872919636", Rate = 2, Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(0.1), Size = NS(0, 0, 1, 300), Color = ColorSequence.new(Color3.new(1, 0, 0)), Transparency = NS(0, 0.9, 1, 1), Rotation = NumberRange.new(0, 360), Orientation = VP, Shape = SPH, ShapePartial = 0, FlipbookLayout = GR, FlipbookMode = FM.OneShot, FlipbookFramerate = NumberRange.new(1) }
		end
		local function snd(parent, id, vol, speed, dur, tp, loop)
			if not CONFIG.Sounds then return end
			local s = Instance.new("Sound")
			s.SoundId = "rbxassetid://" .. id
			s.Volume = vol
			s.PlaybackSpeed = speed or 1
			s.TimePosition = tp or 0
			s.RollOffMode = Enum.RollOffMode.Linear
			s.RollOffMinDistance = 10
			s.RollOffMaxDistance = 300
			s.Looped = loop == true
			s.Parent = parent
			s:Play()
			Debris:AddItem(s, dur + 0.5)
			return s
		end
		local function guiParent()
			local okH, hui = pcall(function() return gethui() end)
			return (okH and hui) or lp:WaitForChild("PlayerGui")
		end
		local function isChar(p)
			local m = p:FindFirstAncestorOfClass("Model")
			while m do
				if m:FindFirstChildOfClass("Humanoid") or Players:GetPlayerFromCharacter(m) or m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("Torso") or m:FindFirstChild("UpperTorso") then return true end
				m = m.Parent and m.Parent:FindFirstAncestorOfClass("Model")
			end
			return false
		end
		local function blackout(center, rad, excl)
			local out = {}
			local op = OverlapParams.new()
			op.FilterType = Enum.RaycastFilterType.Exclude
			op.FilterDescendantsInstances = excl
			local ok, parts = pcall(function() return workspace:GetPartBoundsInRadius(center, rad, op) end)
			if not ok then return out end
			for _, p in ipairs(parts) do
				pcall(function()
					if not out[p] and not p:IsA("Terrain") and p.Size.Magnitude < rad * 3 and not p:GetAttribute("_Replay") and not isChar(p) then
						out[p] = { p.Color, p:IsA("MeshPart") and p.TextureID or false }
						p.Color = Color3.new(0, 0, 0)
						if p:IsA("MeshPart") then p.TextureID = "" end
						for _, c in ipairs(p:GetChildren()) do
							if (c:IsA("Decal") or c:IsA("Texture")) and not out[c] then
								out[c] = c.Transparency
								c.Transparency = 1
							end
						end
					end
				end)
			end
			return out
		end
		local function victims(center, rad, selfChar)
			local out, seen = {}, {}
			local function add(m, h, part, plr, npc)
				if seen[m] or not part or not part.Parent then return end
				if plr and not (PVP.isPeer and PVP.isPeer(plr)) then return end
				if (part.Position - center).Magnitude > rad then return end
				seen[m] = true
				out[#out + 1] = { model = m, hum = h, part = part, plr = plr, npc = npc }
			end
			for h in pairs(npcHums) do
				local m = h.Parent
				if m and h.Health > 0 and m:IsA("Model") and m ~= lp.Character and m ~= selfChar then
					local plr = Players:GetPlayerFromCharacter(m)
					add(m, h, bodyOf(m), plr, plr == nil)
				end
			end
			for _, b in ipairs(state.scanBodies({ Position = center }, rad)) do
				if b.model ~= selfChar then add(b.model, b.hum, b.part, b.plr, b.plr == nil) end
			end
			return out
		end
		local function attachSlash(part)
			local a = Instance.new("Attachment")
			a.Parent = part
			local s = CONFIG.DomainSlashScale or 0.6
			local base = { Rate = 200, Speed = NumberRange.new(0.1), Size = NS(0, 75.3287 * s, 1, 0), SpreadAngle = Vector2.new(360, 360), Orientation = VL, Squash = NS(0, 10, 1, 10), Shape = SPH, Brightness = 1000 }
			local p1, p2 = {}, {}
			for k, v in pairs(base) do p1[k], p2[k] = v, v end
			p1.Texture, p1.Lifetime = "rbxassetid://15407518755", NumberRange.new(0.1)
			p2.Texture, p2.Lifetime = "rbxassetid://995724625", NumberRange.new(0.05)
			emitter(a, p1, 0, true)
			emitter(a, p2, 0, true)
			return a
		end
		local function buildShrine(parent)
			local red = Color3.fromRGB(196, 40, 28)
			local dark = Color3.fromRGB(27, 42, 53)
			local green = Color3.fromRGB(65, 109, 86)
			local orange = Color3.fromRGB(213, 115, 61)
			local BRICK = Enum.Material.Brick
			local H = 3 -- height of the stepped base
			local PLASTIC = Enum.Material.Plastic
			-- { name, size, offset from the ground pivot, color, material, turned 180 degrees }
			local spec = {
				{ "Shrine", Vector3.new(11, 15, 11), Vector3.new(0, 7.5, 0), dark, PLASTIC },
				{ "Roof1", Vector3.new(17, 2, 17), Vector3.new(0, 14, 0), red, PLASTIC },
				{ "Roof2", Vector3.new(13, 1, 13), Vector3.new(0, 12.5, 0), red, PLASTIC },
				{ "Pillar1", Vector3.new(2, 15, 2), Vector3.new(6.5, 7.5, 6.5), red, PLASTIC },
				{ "Pillar2", Vector3.new(2, 15, 2), Vector3.new(-6.5, 7.5, -6.5), red, PLASTIC },
				{ "Pillar3", Vector3.new(2, 15, 2), Vector3.new(-6.5, 7.5, 6.5), red, PLASTIC },
				{ "Pillar4", Vector3.new(2, 15, 2), Vector3.new(6.5, 7.5, -6.5), red, PLASTIC },
				{ "SidePillarL", Vector3.new(2, 15, 2), Vector3.new(-11, 7.5, 0), red, PLASTIC },
				{ "SidePillarR", Vector3.new(2, 15, 2), Vector3.new(11, 7.5, 0), red, PLASTIC },
				{ "CornerPillar1", Vector3.new(2, 15, 2), Vector3.new(11, 7.5, 11), red, PLASTIC },
				{ "CornerPillar2", Vector3.new(2, 15, 2), Vector3.new(-11, 7.5, 11), red, PLASTIC },
				{ "CornerPillar3", Vector3.new(2, 15, 2), Vector3.new(11, 7.5, -11), red, PLASTIC },
				{ "CornerPillar4", Vector3.new(2, 15, 2), Vector3.new(-11, 7.5, -11), red, PLASTIC },
				{ "Eave1", Vector3.new(25, 1, 25), Vector3.new(0, 15.5, 0), orange, BRICK },
				{ "Eave2", Vector3.new(26, 1, 26), Vector3.new(0, 16.5, 0), green, BRICK },
				{ "Post1", Vector3.new(2, 10, 2), Vector3.new(-11, 21, 0), dark, PLASTIC },
				{ "Post2", Vector3.new(2, 10, 2), Vector3.new(-6, 25, 0), dark, PLASTIC },
				{ "Post3", Vector3.new(2, 10, 2), Vector3.new(11, 21, 0), dark, PLASTIC, true },
				{ "Post4", Vector3.new(2, 10, 2), Vector3.new(6, 25, 0), dark, PLASTIC, true },
			}
			local model = Instance.new("Model")
			model.Name = "Shrine"
			local list = {}
			local function finish(p, rel)
				p.Anchored = true
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
				p.CastShadow = false
				p.Massless = true
				p.TopSurface = Enum.SurfaceType.Smooth
				p.BottomSurface = Enum.SurfaceType.Smooth
				p.Parent = model
				list[#list + 1] = { p = p, rel = rel }
			end
			for _, d in ipairs(spec) do
				local p = Instance.new("Part")
				p.Name = d[1]
				p.Size = d[2]
				p.Color = d[4]
				p.Material = d[5]
				local rel = CFrame.new(d[3] + Vector3.new(0, H, 0)) * (d[6] and CFrame.Angles(0, math.pi, 0) or CFrame.new())
				finish(p, rel)
				if d[1] == "Shrine" then
					for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Right, Enum.NormalId.Back, Enum.NormalId.Left }) do
						local dc = Instance.new("Decal")
						dc.Texture = "rbxassetid://12675596563"
						dc.Face = face
						dc.Parent = p
					end
				end
			end
			-- stepped stone base
			for i, bs in ipairs({ 32, 29, 26 }) do
				local tier = Instance.new("Part")
				tier.Name = "Base" .. i
				tier.Size = Vector3.new(bs, 1, bs)
				tier.Color = Color3.fromRGB(95, 97, 104)
				tier.Material = Enum.Material.Slate
				finish(tier, CFrame.new(0, i - 0.5, 0))
			end
			-- curved roof (mesh); falls back to a flat slab if the mesh can't be created
			local roof
			local okI, mesh = pcall(function()
				return game:GetService("InsertService"):CreateMeshPartAsync("rbxassetid://15440301553", Enum.CollisionFidelity.Default, Enum.RenderFidelity.Precise)
			end)
			if okI and mesh then
				roof = mesh
			else
				local ok2, mp = pcall(Instance.new, "MeshPart")
				if ok2 and mp then
					pcall(function() mp.MeshId = "rbxassetid://15440301553" end)
					if mp.MeshId ~= "" then roof = mp else mp:Destroy() end
				end
			end
			if roof then
				roof.Name = "Roof"
				roof.Size = Vector3.new(22.2857, 12, 22.2857)
				roof.Color = green
				roof.Material = BRICK
				pcall(function() roof.RenderFidelity = Enum.RenderFidelity.Precise end)
				finish(roof, CFrame.new(0, 23 + H, 0))
			else
				local slab = Instance.new("Part")
				slab.Name = "Roof"
				slab.Size = Vector3.new(22.3, 2, 22.3)
				slab.Color = green
				slab.Material = BRICK
				finish(slab, CFrame.new(0, 18 + H, 0))
			end
			model.Parent = parent
			return {
				model = model,
				setBase = function(cf)
					for _, e in ipairs(list) do e.p.CFrame = cf * e.rel end
				end,
				fade = function(t)
					for _, e in ipairs(list) do
						pcall(function() TweenService:Create(e.p, TweenInfo.new(t), { Transparency = 1 }):Play() end)
						for _, c in ipairs(e.p:GetChildren()) do
							if c:IsA("Decal") then
								pcall(function() TweenService:Create(c, TweenInfo.new(t), { Transparency = 1 }):Play() end)
							end
						end
					end
				end,
			}
		end
		local function tile(dur)
			local g = Instance.new("ScreenGui")
			g.Name = "YujiDomainTile"
			g.ResetOnSpawn = false
			g.DisplayOrder = 40
			g.Parent = guiParent()
			local cyan = Color3.new(0.333333, 1, 1)
			local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -160), Size = UDim2.fromOffset(60, 60), BackgroundColor3 = Color3.new(0.121569, 0.121569, 0.121569), BackgroundTransparency = 0.5, BorderSizePixel = 0 }, g)
			new("UIStroke", { Color = cyan, Thickness = 2, LineJoinMode = Enum.LineJoinMode.Miter }, f)
			local cd = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = cyan, BorderSizePixel = 0 }, f)
			new("TextLabel", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "Malevolent Shrine", TextColor3 = WHITE3, TextSize = 14, Font = Enum.Font.SourceSans, TextWrapped = true, ZIndex = 2 }, f)
			local key = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(0.5, 0, 0.5, 0), BackgroundTransparency = 1, Text = "4", TextColor3 = WHITE3, TextScaled = true, Font = Enum.Font.GothamBold, ZIndex = 3 }, f)
			new("UIStroke", { Color = BLACK3, Thickness = 1 }, key)
			TweenService:Create(cd, TweenInfo.new(dur, Enum.EasingStyle.Linear), { Size = UDim2.new(1, 0, 0, 0) }):Play()
			return g
		end
		local function banner(srcChar)
			local g = Instance.new("ScreenGui")
			g.Name = "YujiDomainWarn"
			g.ResetOnSpawn = false
			g.IgnoreGuiInset = true
			g.DisplayOrder = 50
			g.Parent = guiParent()
			local band = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.43, 0), Size = UDim2.new(1.5, 0, 0, 0), Rotation = -7, BackgroundTransparency = 1, BorderSizePixel = 0 }, g)
			new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.8, 0, 0.8, 0), Rotation = 7, BackgroundTransparency = 1, Image = "rbxassetid://14812133399", ZIndex = 1 }, band)
			local vp = new("ViewportFrame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.36, 0, 1.5, 0), Rotation = 7, BackgroundTransparency = 1, Ambient = Color3.fromRGB(170, 170, 170), LightColor = Color3.new(1, 0.607843, 0.607843), ZIndex = 2 }, band)
			local function tx(txt, pos)
				local l = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.new(0.3, 0, 0.3, 0), Rotation = 7, BackgroundTransparency = 1, Text = txt, TextColor3 = BLACK3, Font = Enum.Font.Highway, TextScaled = true, ZIndex = 3 }, band)
				new("UIStroke", { Color = WHITE3, Thickness = 5 }, l)
				return l
			end
			local t1, t2 = tx("DOMAIN", UDim2.new(0.4, 0, 0, 0)), tx("EXPANSION", UDim2.new(0.6, 0, 1, 0))
			local qo = Enum.EasingStyle.Quad
			TweenService:Create(band, TweenInfo.new(0.5, qo, Enum.EasingDirection.Out), { Size = UDim2.new(1.5, 0, 0.4, 0) }):Play()
			TweenService:Create(band, TweenInfo.new(1.2, qo, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0.3, 0) }):Play()
			task.delay(0.64, function()
				local ti = TweenInfo.new(0.64, Enum.EasingStyle.Linear)
				for _, l in ipairs({ t1, t2 }) do
					TweenService:Create(l, ti, { TextTransparency = 1 }):Play()
					TweenService:Create(l:FindFirstChildOfClass("UIStroke"), ti, { Transparency = 1 }):Play()
				end
			end)
			task.delay(1.15, function() TweenService:Create(band, TweenInfo.new(0.15), { Size = UDim2.new(1.5, 0, 0, 0) }):Play() end)
			task.delay(1.4, function() g:Destroy() end)
			task.spawn(function()
				if not srcChar then return end
				local was = srcChar.Archivable
				srcChar.Archivable = true
				local ok, c = pcall(function() return srcChar:Clone() end)
				srcChar.Archivable = was
				if not ok or not c then return end
				for _, d in ipairs(c:GetDescendants()) do
					if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("Tool") then pcall(function() d:Destroy() end) end
				end
				pcall(function()
					local ch = c:FindFirstChildOfClass("Humanoid")
					if ch then
						ch.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
						ch.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
						ch.BreakJointsOnDeath = false
						ch.RequiresNeck = false
						ch.EvaluateStateMachine = false
					end
				end)
				local root = bodyOf(c)
				if not root then c:Destroy() return end
				c.PrimaryPart = root
				for _, d in ipairs(c:GetDescendants()) do
					if d:IsA("BasePart") then
						d.Anchored = false
						d.Massless = true
					end
				end
				root.Anchored = true
				c:PivotTo(CFrame.new(0, 0, 0))
				local wm = Instance.new("WorldModel")
				wm.Parent = vp
				c.Parent = wm
				local cam = Instance.new("Camera")
				cam.FieldOfView = 45
				cam.CFrame = CFrame.lookAt(Vector3.new(0, 0.9, -4.6), Vector3.new(0, 0.9, 0))
				cam.Parent = vp
				vp.CurrentCamera = cam
				local motors = state.collectMotors(c, ANIMS.Domain.joints)
				local tA = os.clock()
				local conn
				conn = RunService.RenderStepped:Connect(function(dt)
					if not g.Parent then conn:Disconnect() return end
					sampleAnim(ANIMS.Domain, os.clock() - tA, motors)
					pcall(function() wm:StepPhysics(dt, { c }) end)
				end)
			end)
		end
		state.domainRun = function(cf0, srcChar, dur, owner)
			if stopCur then stopCur() end
			local RAD = CONFIG.DomainRadius
			local shatter = math.min(CONFIG.DomainShatterAt, dur)
			local center = cf0.Position
			local viewer = owner == true
			if not viewer then
				local vc = lp.Character
				local vr = vc and bodyOf(vc)
				viewer = vr ~= nil and Vector3.new(vr.Position.X - center.X, 0, vr.Position.Z - center.Z).Magnitude <= (CONFIG.DomainViewRange or 120)
			end
			local folder = Instance.new("Folder")
			folder.Name = "YujiDomain"
			folder.Parent = workspace
			local anchor = Instance.new("Part")
			anchor.Anchored = true
			anchor.CanCollide = false
			anchor.CanQuery = false
			anchor.CanTouch = false
			anchor.Transparency = 1
			anchor.Size = Vector3.new(0.2, 0.2, 0.2)
			anchor.CFrame = cf0
			anchor.Parent = folder
			local live, t0 = true, os.clock()
			local music = {}
			local saved, slashes, inside0 = {}, {}, {}
			local dome, shrine
			local barrierOn, slashOn, selfInside0 = false, false, false
			local exclude = { folder }
			if lp.Character then exclude[#exclude + 1] = lp.Character end
			if srcChar then exclude[#exclude + 1] = srcChar end
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = exclude
			local function gy(pos)
				local r = workspace:Raycast(pos + Vector3.new(0, 10, 0), Vector3.new(0, -80, 0), rp)
				return r and r.Position.Y or pos.Y - 3
			end
			local gyC = gy(center)
			local shPos = (cf0 * CFrame.new(0, 0, 22)).Position
			local shY = gy(shPos)
			local shBase = CFrame.lookAt(Vector3.new(shPos.X, shY, shPos.Z), Vector3.new(center.X, shY, center.Z))
			local function at(t, fn, always)
				if not viewer and not always then return end
				task.delay(t, function()
					if not live then return end
					local ok, e = pcall(fn)
					if not ok then warn("[Domain] " .. tostring(e)) end
				end)
			end
			local function em(cf, props, count, on, life)
				local h = Instance.new("Part")
				h.Anchored = true
				h.CanCollide = false
				h.CanQuery = false
				h.CanTouch = false
				h.Transparency = 1
				h.Size = Vector3.new(0.2, 0.2, 0.2)
				h.CFrame = cf
				h.Parent = folder
				local a = Instance.new("Attachment")
				a.Parent = h
				Debris:AddItem(h, (life or 3) + 2)
				return emitter(a, props, count, on)
			end
			local function blackFloor()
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
					if p and p:IsA("BasePart") and not p:IsA("Terrain") and not saved[p] and not p:GetAttribute("_Replay") and not isChar(p) then
						pcall(function()
							saved[p] = { p.Color, p:IsA("MeshPart") and p.TextureID or false }
							p.Color = Color3.new(0, 0, 0)
							if p:IsA("MeshPart") then p.TextureID = "" end
							for _, c in ipairs(p:GetChildren()) do
								if (c:IsA("Decal") or c:IsA("Texture")) and not saved[c] then
									saved[c] = c.Transparency
									c.Transparency = 1
								end
							end
						end)
					end
				end
			end
			local terrainSaved
			local function blackTerrain()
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
			local function restore()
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
			local function clearSlashes(keep)
				for m, a in pairs(slashes) do
					if not (keep and keep[m]) then
						pcall(function() a:Destroy() end)
						slashes[m] = nil
					end
				end
			end
			local function push(part)
				local dir = Vector3.new(part.Position.X - center.X, 0, part.Position.Z - center.Z)
				dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(1, 0, 0)
				local np = Vector3.new(center.X + dir.X * (RAD + 2.5), part.Position.Y, center.Z + dir.Z * (RAD + 2.5))
				pcall(function()
					part.CFrame = CFrame.new(np) * (part.CFrame - part.CFrame.Position)
					part.AssemblyLinearVelocity = dir * 25
				end)
			end
			local zoomSaved
			local function restoreZoom()
				if zoomSaved then
					pcall(function() lp.CameraMaxZoomDistance = zoomSaved[1] end)
					zoomSaved = nil
				end
			end
			local function stop()
				if not live then return end
				live = false
				restoreZoom()
				for _, m in ipairs(music) do pcall(function() m:Destroy() end) end
				restore()
				clearSlashes()
				pcall(function() folder:Destroy() end)
				if stopCur == stop then stopCur = nil end
				if _G.YujiDomainStop == stop then _G.YujiDomainStop = nil end
			end
			stopCur = stop
			_G.YujiDomainStop = stop
			if owner then boostFor(dur + 2) end
			at(0.075, function() local m = snd(anchor, 7817341182, 4, 1, 20) if m then music[#music + 1] = m end end)
			at(0.103, function() snd(anchor, 3059775781, 0.6, 1, 2.2, 0.1) end)
			for _, k in ipairs({ { 0.024, 1 }, { 0.067, 15 }, { 0.095, 1 }, { 0.186, 15 } }) do
				at(k[1], function() em(cf0, pSpark(), k[2], false, 1) end)
			end
			at(0.176, function()
				local b = Instance.new("Part")
				b.Shape = Enum.PartType.Ball
				b.Material = Enum.Material.ForceField
				b.Color = Color3.fromRGB(248, 248, 248)
				b.Anchored = true
				b.CanCollide = false
				b.CanQuery = false
				b.CastShadow = false
				b.Size = Vector3.new(1, 1, 1)
				b.CFrame = cf0
				b.Parent = folder
				TweenService:Create(b, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(30, 30, 30), Transparency = 1 }):Play()
				Debris:AddItem(b, 0.5)
			end)
			for _, t in ipairs({ 1.224, 1.249, 1.305 }) do
				at(t, function() em(cf0, pShatter(Color3.new(1, 1, 1)), 15, false, 2.5) end)
			end
			for _, k in ipairs({ { 1.286, 0.6, 28 }, { 1.55, 0.7, 36 } }) do
				at(k[1], function()
					local b = Instance.new("Part")
					b.Shape = Enum.PartType.Ball
					b.Anchored = true
					b.CanCollide = false
					b.CanQuery = false
					b.CanTouch = false
					b.CastShadow = false
					b.Material = Enum.Material.Neon
					b.Color = Color3.new(0, 0, 0)
					b.Size = Vector3.new(2, 2, 2)
					b.CFrame = cf0
					b.Parent = folder
					TweenService:Create(b, TweenInfo.new(k[2], Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(k[3], k[3], k[3]), Transparency = 1 }):Play()
					Debris:AddItem(b, k[2] + 0.3)
				end)
			end
			-- sound played right on the local player (distance 0 = always full volume), same as the logger does for positional sounds
			local function s2d(id, vol, life, tp, mode, maxd)
				if not CONFIG.Sounds then return end
				local so = Instance.new("Sound")
				so.SoundId = "rbxassetid://" .. id
				so.Volume = vol
				so.PlaybackSpeed = 1
				so.Looped = false
				so.RollOffMode = mode
				so.RollOffMinDistance = 10
				so.RollOffMaxDistance = maxd
				local lc = lp.Character
				local lroot = lc and bodyOf(lc)
				so.Parent = (lroot and lroot.Parent) and lroot or anchor
				so.TimePosition = tp
				so:Play()
				Debris:AddItem(so, life)
				music[#music + 1] = so
				task.delay(2, function()
					if so.Parent and (not so.IsLoaded or so.TimeLength == 0) then
						warn("[Domain] sound blocked or failed to load: " .. tostring(id))
					end
				end)
				return so
			end
			at(1.41, function()
				s2d(131653104888853, 3, 30, 0, Enum.RollOffMode.InverseTapered, 10000) -- Ring
				s2d(15583493700, 1, 20, 2, Enum.RollOffMode.Linear, 300) -- Music
			end)
			at(0, function()
				s2d(15583493700, 1, 30.9004, 0, Enum.RollOffMode.Linear, 300) -- Music2 (TimePosition 0)
			end)
			at(1.4346, function() snd(anchor, 8181034930, 3, 1, 8.8) end)
			at(2.968, function()
				local e = em(CFrame.new(center.X, gyC + 0.1, center.Z), pRipple(), 15, true, 16)
				task.delay(14, function() pcall(function() e.Enabled = false end) end)
			end)
			at(2.981, function() snd(anchor, 9120548819, 3, 1, 10, 0.15) end)
			at(3.2, function()
				local d
				local ok, mp = pcall(Instance.new, "MeshPart")
				if ok and mp then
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
				d.CFrame = cf0
				d.Parent = folder
				dome = d
				local full = d.Size
				d.Size = full * 0.05
				TweenService:Create(d, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = full }):Play()
				if not viewer then return end
				-- v2: the world only turns black for who is INSIDE the dome (checked every 0.15s: it comes back when you leave, goes black when you enter)
				if CONFIG.DomainBlack then
					task.spawn(function()
						local blackOn = false
						while live and os.clock() - t0 < shatter do
							local lc2 = lp.Character
							local lr2 = lc2 and bodyOf(lc2)
							local inside = lr2 ~= nil and Vector3.new(lr2.Position.X - center.X, 0, lr2.Position.Z - center.Z).Magnitude <= RAD + 1
							if inside and not blackOn then
								blackOn = true
								saved = blackout(center, RAD, exclude)
								blackFloor()
								blackTerrain()
							elseif not inside and blackOn then
								blackOn = false
								restore()
							end
							task.wait(0.15)
						end
					end)
				end
				do
					local lr0 = lp.Character and bodyOf(lp.Character)
					if lr0 and (lr0.Position - center).Magnitude <= RAD + 15 then
						state.shake(2, 0.6)
						kickCamera(1.5)
					end
				end
				for _, v in ipairs(victims(center, RAD, srcChar)) do inside0[v.model] = true end
				local lc = lp.Character
				local lr = lc and bodyOf(lc)
				selfInside0 = lr ~= nil and (lr.Position - center).Magnitude <= RAD
				barrierOn = true
				task.spawn(function()
					local lc0 = lp.Character
					local r0 = lc0 and bodyOf(lc0)
					if not r0 then return end
					local off0 = Vector3.new(r0.Position.X - center.X, 0, r0.Position.Z - center.Z)
					if off0.Magnitude > (CONFIG.DomainPullRange or 120) then return end
					zoomSaved = { lp.CameraMaxZoomDistance }
					local lim = math.max(RAD - 6, 4)
					if off0.Magnitude > lim then
						local dir = off0.Magnitude > 0.1 and off0.Unit or Vector3.new(1, 0, 0)
						local tp = Vector3.new(center.X + dir.X * RAD * 0.5, 0, center.Z + dir.Z * RAD * 0.5)
						tp = Vector3.new(tp.X, gy(tp) + 3, tp.Z)
						local from = r0.Position
						local ts = os.clock()
						while live and os.clock() - ts < 0.5 do
							local a = math.clamp((os.clock() - ts) / 0.5, 0, 1)
							a = 1 - (1 - a) ^ 2
							local lr = lp.Character and bodyOf(lp.Character)
							if not lr then restoreZoom() return end
							pcall(function()
								lr.CFrame = CFrame.new(from:Lerp(tp, a)) * (lr.CFrame - lr.CFrame.Position)
								lr.AssemblyLinearVelocity = Vector3.zero
							end)
							RunService.Heartbeat:Wait()
						end
					end
					while live and os.clock() - t0 < shatter do
						local lr = lp.Character and bodyOf(lp.Character)
						if lr then
							local off = Vector3.new(lr.Position.X - center.X, 0, lr.Position.Z - center.Z)
							if off.Magnitude > lim then
								local dir = off.Unit
								pcall(function()
									lr.CFrame = CFrame.new(center.X + dir.X * lim, lr.Position.Y, center.Z + dir.Z * lim) * (lr.CFrame - lr.CFrame.Position)
									local v = lr.AssemblyLinearVelocity
									local outv = v.X * dir.X + v.Z * dir.Z
									if outv > 0 then lr.AssemblyLinearVelocity = v - Vector3.new(dir.X, 0, dir.Z) * outv end
								end)
							end
							pcall(function()
								lp.CameraMaxZoomDistance = math.clamp(RAD - math.min(off.Magnitude, lim) - 0.5, 3, zoomSaved[1])
							end)
						end
						RunService.Heartbeat:Wait()
					end
					restoreZoom()
				end)
				task.spawn(function()
					while live and os.clock() - t0 < shatter do
						local vs = victims(center, RAD + 6, srcChar)
						local mine = (not owner) and lp.Character and bodyOf(lp.Character)
						if mine then vs[#vs + 1] = { model = lp.Character, part = mine, me = true } end
						local keep = {}
						for _, v in ipairs(vs) do
							local dd = (v.part.Position - center).Magnitude
							if dd <= RAD then
								keep[v.model] = true
								if slashOn and not slashes[v.model] then slashes[v.model] = attachSlash(v.part) end
							end
							local was = v.me and selfInside0 or inside0[v.model]
							if barrierOn and dd <= RAD and not was and (owner and v.npc) then push(v.part) end
						end
						clearSlashes(keep)
						task.wait(0.1)
					end
				end)
			end, true)
			at(4.52, function()
				slashOn = true
				do
					local hp = Instance.new("Part")
					hp.Anchored = true
					hp.CanCollide = false
					hp.CanQuery = false
					hp.CanTouch = false
					hp.Transparency = 1
					hp.Size = Vector3.new(RAD * 1.6, RAD * 1.6, RAD * 1.6)
					hp.CFrame = cf0
					hp.Parent = folder
					local ha = Instance.new("Attachment")
					ha.Parent = hp
					local redE = emitter(ha, { Texture = "rbxassetid://16144047329", Rate = 120, Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(-200, 200), Size = NS(0, 50 * 0.6, 1, 50 * 0.6), Color = CSq(0, Color3.new(0.333333, 0, 0), 0.5, Color3.new(0.663206, 0.240613, 0.240613), 1, Color3.new(1, 0.486275, 0.486275)), Transparency = NS(0, 1, 0.2, 0, 0.5, 0, 1, 1), SpreadAngle = Vector2.new(360, 360), Acceleration = Vector3.new(0, -15, 0), Drag = 5, Orientation = VL, ZOffset = 30, Shape = SPH, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = SURF, ShapePartial = 0.45, FlipbookLayout = GR, FlipbookMode = FM.Loop, FlipbookFramerate = NumberRange.new(1, 80), FlipbookStartRandom = true }, 0, true)
					task.delay(math.max(shatter - 4.52, 0), function() pcall(function() redE.Enabled = false end) end)
				end
				task.spawn(function()
					local n = 0
					local lastBlk = 0
					local iv = 1 / math.max(CONFIG.DomainHitsPerSec, 1)
					while live and os.clock() - t0 < shatter do
						n += 1
						if owner then
							boostFor(3)
							for i, v in ipairs(victims(center, RAD, srcChar)) do
								if v.npc then
									playNpcAnim(v.model, "NpcHit" .. ((n + i) % 3 + 1))
									playSoundAt(v.part, DSFX)
									state.hurtNpc(v.model, v.hum, v.part, CONFIG.DomainDamage)
								elseif v.plr then
									playNpcAnim(v.model, "NpcHit" .. ((n + i) % 3 + 1))
									playSoundAt(v.part, DSFX)
								end
							end
						else
							for i, v in ipairs(victims(center, RAD, srcChar)) do
								if v.plr then
									playNpcAnim(v.model, "NpcHit" .. ((n + i) % 3 + 1))
								end
							end
							local lc = lp.Character
							local lr = lc and bodyOf(lc)
							local hm = lc and lc:FindFirstChildOfClass("Humanoid")
							if lr and hm and hm.Health > 0 and (lr.Position - center).Magnitude <= RAD then
								if overlay.blocking then
									playSoundAt(lr, DSFX)
									if os.clock() - lastBlk >= 0.4 then
										lastBlk = os.clock()
										triggerBlockHit(lr)
									end
								else
									playSoundAt(lr, DSFX)
									kickCamera(0.4)
								end
							end
						end
						task.wait(iv)
					end
				end)
			end)
			at(CONFIG.DomainShrineAt, function()
				local sh = buildShrine(folder)
				if not sh then return end
				shrine = sh
				local rise = CONFIG.DomainShrineRise or 7
				local depth = 36
				sh.setBase(shBase * CFrame.new(0, -depth, 0))
				task.spawn(function()
					local ts = os.clock()
					local lastDust = -10
					while live do
						local el = os.clock() - ts
						local a = math.clamp(el / rise, 0, 1)
						local e = a * a * (3 - 2 * a)
						sh.setBase(shBase * CFrame.new(0, -depth * (1 - e), 0))
						if a < 1 and el - lastDust >= 0.9 then
							lastDust = el
							pcall(state.gfx.dust, shBase, Color3.fromRGB(120, 110, 100), 1.4)
						end
						if a >= 1 then break end
						RunService.Heartbeat:Wait()
					end
				end)
			end)
			at(math.min(18, math.max(dur - 0.5, 0)), function()
				for _, m in ipairs(music) do
					pcall(function()
						TweenService:Create(m, TweenInfo.new(0.3), { Volume = 0 }):Play()
						Debris:AddItem(m, 0.4)
					end)
				end
			end)
			at(shatter, function()
				barrierOn, slashOn = false, false
				restore()
				clearSlashes()
				if dome then
					TweenService:Create(dome, TweenInfo.new(0.25), { Transparency = 1 }):Play()
					emitter(dome, pShatter(Color3.new(0, 0, 0)), 100, false)
					task.delay(0.03, function() if live then emitter(dome, pShatter(Color3.new(0, 0, 0)), 15, false) end end)
				end
				if shrine then shrine.fade(0.25) end
				if viewer then
					snd(anchor, 6737581507, 2, 1, 2.8)
					state.shake(2.5, 0.6)
				end
			end, true)
			at(dur, stop, true)
		end
		local function cast(ult)
			local now = os.clock()
			if not ult.active or now < (ult.shrineLockedUntil or 0) or stopCur then return end
			if actionBusy() then return end
			local char, hum, root = getRig()
			if not hum or not root then return end
			ult.shrineLockedUntil = now + CONFIG.DomainCooldown
			overlay.blocking = false
			boostFor(CONFIG.DomainDuration + 4)
			stopVault()
			stopDash()
			state.combo = 1
			if not play("Domain", function() refreshAir() end, "action") then
				ult.shrineLockedUntil = 0
				return
			end
			speedState.frozenUntil = now + (ANIMS.Domain.total or 5)
			local cf0 = root.CFrame
			state.domainRun(cf0, char, CONFIG.DomainDuration, true)
			if PVP.domain then pcall(PVP.domain, cf0, CONFIG.DomainDuration) end
		end
		state.giveShrine = function(ult)
			local tool = Instance.new("Tool")
			tool.Name = "Malevolent Shrine"
			tool.RequiresHandle = false
			tool.CanBeDropped = false
			tool.ToolTip = "Malevolent Shrine"
			state.castOnEquip(tool, function() cast(ult) end)
			ult.shrineTool = tool
			task.spawn(function()
				local bp = lp:WaitForChild("Backpack", 10)
				if bp and ult.shrineTool == tool then tool.Parent = bp end
			end)
		end
	end
	state.buildDomain()
	PVP.onDomain = function(ev)
		if CONFIG.Effects == false then return end
		local _, c = plrChar(ev.from)
		if not c or type(ev.p) ~= "table" or type(ev.l) ~= "table" or not state.domainRun then return end
		local pos = Vector3.new(ev.p[1], ev.p[2], ev.p[3])
		state.domainRun(CFrame.lookAt(pos, pos + Vector3.new(ev.l[1], 0, ev.l[2])), c, ev.dur or CONFIG.DomainDuration or 19, false)
	end
	PVP.domainStop = function() pcall(function() if _G.YujiDomainStop then _G.YujiDomainStop() end end) end
end
