local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

for _, o in ipairs(RS:GetChildren()) do
	if o.Name == "StalkerPanel" then o:Destroy() end
end

local ev = Instance.new("RemoteEvent")
ev.Name = "StalkerPanel"
ev.Parent = RS

-- Tùy chọn: nếu muốn cố định người đóng vai Stalker thì điền UserId hoặc tên, để nil thì tự lấy người bấm toggle
local STALKER_USER_ID = nil -- ví dụ: 12345678
local STALKER_NAME = nil    -- ví dụ: "TenNguoiChoi"

local on = false
local dist = 3
local stalkerPlr = nil
local target = nil
local retargetAt = 0

local function getChar(plr)
	local c = plr and plr.Parent == Players and plr.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if h and r and h.Health > 0 then return c, h, r end
	return nil
end

local function setupStalkerChar(plr)
	local c, h, r = getChar(plr)
	if not c then return end
	r.Anchored = false
	h.WalkSpeed = 120
	h.AutoRotate = false
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.Massless = true
		end
	end
end

local function resolveStalker(triggerPlr)
	if STALKER_USER_ID then
		return Players:GetPlayerByUserId(STALKER_USER_ID)
	end
	if STALKER_NAME then
		return Players:FindFirstChild(STALKER_NAME)
	end
	return stalkerPlr or triggerPlr
end

local function pickTarget(excludePlr)
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= excludePlr and getChar(p) then
			table.insert(list, p)
		end
	end
	if #list == 0 then return nil end
	return list[math.random(1, #list)]
end

ev.OnServerEvent:Connect(function(plr, action, value)
	if action == "toggle" then
		on = not on
		if on then
			stalkerPlr = resolveStalker(plr)
			setupStalkerChar(stalkerPlr)
			target = pickTarget(stalkerPlr)
			retargetAt = os.clock() + 4
		else
			local _, h = getChar(stalkerPlr)
			if h then
				h:Move(Vector3.zero, false)
				h.AutoRotate = true
			end
		end
	elseif action == "dist" and typeof(value) == "number" then
		dist = math.clamp(dist + value, 1, 6)
	end
	ev:FireAllClients(on, dist)
end)

RunService.Heartbeat:Connect(function()
	if not on then return end

	local sChar, sHum, sRoot = getChar(stalkerPlr)
	if not sChar then
		return
	end

	local tChar, _, tRoot = getChar(target)
	if not tChar or target == stalkerPlr or os.clock() >= retargetAt then
		target = pickTarget(stalkerPlr)
		retargetAt = os.clock() + 4
		tChar, _, tRoot = getChar(target)
	end

	if not tChar then
		sHum:Move(Vector3.zero, false)
		return
	end

	local behind = tRoot.CFrame * CFrame.new(0, 0, dist)
	local gap = (behind.Position - sRoot.Position).Magnitude

	if gap > 6 then
		-- Xa hơn 6 stud thì dịch chuyển thẳng tới sau lưng mục tiêu
		sRoot.CFrame = behind
	else
		local flat = behind.Position - sRoot.Position
		flat = Vector3.new(flat.X, 0, flat.Z)
		if flat.Magnitude > 0.4 then
			sHum:Move(flat.Unit, false)
		else
			sHum:Move(Vector3.zero, false)
		end
		if flat.Magnitude > 0.1 then
			sRoot.CFrame = CFrame.new(sRoot.Position, sRoot.Position + flat)
		end
	end
end)
