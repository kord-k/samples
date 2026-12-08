----------------------------------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------------

-- Kord_K, 15/03/2022
-- TODO: 

-- Controls levelling, xp, coins/tix, item drops
-- Project: Dummies

----------------------------------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------------

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RemotesClient = ReplicatedStorage:WaitForChild("RemotesClient")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local SharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local Effects = SharedModules:WaitForChild("Effects")
local RewardsInfo = require(SharedModules:WaitForChild("RewardInfo"))
local ShopShared = require(SharedModules:WaitForChild("ShopShared"))
local Icons = require(SharedModules:WaitForChild("Icons"))
local CurrentEvent = require(SharedModules:WaitForChild("CurrentEvent"))
local MatchmakingInfo = require(SharedModules:WaitForChild("MatchmakingInfo"))

local MainGameManager = ServerScriptService:WaitForChild("MainGameManager")
local SharedFuncsModule = MainGameManager:WaitForChild("GamemodeSharedFuncs")
local GamemodeSharedFuncs = require(SharedFuncsModule)
local CombatCommons = require(ServerScriptService.ServerModules:WaitForChild("CombatCommons"))

local MatchValues = ReplicatedStorage:WaitForChild("MatchValues")

local TweenService = game:GetService("TweenService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerModules = ServerScriptService:WaitForChild("ServerModules")
local ProjectileCommons = require(ServerModules:WaitForChild("ProjectileCommons"))

local BadgeService = game:GetService("BadgeService")

local RewardServerEvents = script:WaitForChild("Events")

local ItemDropTravelSpeed = 20

local defaultValues = {
	["Ticket"] = 2,
	["Coins"] = 5,
	["Event"] = 10,
}

local function fadeOutElement(element, thingToFadeAndValue, timeTake)
	local tweenInfo = TweenInfo.new(timeTake or 0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0)
	local tweenOut = TweenService:Create(element, tweenInfo, thingToFadeAndValue)

	tweenOut:Play()
end

local SpecialRewardModules = {}
for _, v in pairs(script.SpecialRewards:GetChildren()) do
	SpecialRewardModules[v.Name] = require(v)
end

----------------------------------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------------

local TrackedDroppedItems = {}
local TrackedPlayerDailyQuests = {}

----------------------------------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------------

RewardServerEvents.SpawnItemDrop.Event:Connect(function(player, dropType, dropValue, restingLocation, shouldFly, flyFromLocation, notMagnetised)
	-- This function sets up tracking for a new item drop, then sends a request to the client (player) to spawn the drop and visualise it

	-- Create new entry for this player for dropped items if it doesnt exist already
	if not TrackedDroppedItems[player.UserId] then
		--print("DEBUG: Making new player entry")
		TrackedDroppedItems[player.UserId] = {}
	end

	local ID = ProjectileCommons.GenerateID(player.UserId, TrackedDroppedItems[player.UserId])

	TrackedDroppedItems[player.UserId][ID] = 
		{
			["dropType"] = dropType,
			["dropValue"] = dropValue,
			["generatedID"] = ID,
		}
	
	--print(TrackedDroppedItems[player.UserId])

	local waypoints = nil
	local timeGenerated = nil

	if shouldFly then
		-- needs to be animated
		waypoints = ProjectileCommons.GenerateWaypointsOnly(1, 0, 20, nil, nil, flyFromLocation, restingLocation)

		local StartEndDistance = (flyFromLocation.Position - restingLocation.Position).Magnitude
		timeGenerated = (StartEndDistance / ItemDropTravelSpeed)
	end

	RemotesClient.SpawnItemDrop:FireClient(player, TrackedDroppedItems[player.UserId][ID], restingLocation, shouldFly, flyFromLocation, waypoints, timeGenerated, notMagnetised)
end)

RewardServerEvents.SpawnItemDropOnGroundNearPosition.Event:Connect(function(player, dropType, dropValue, positionDetermine, minRange, maxRange, notMagnetised)
	minRange = minRange or -10
	maxRange = maxRange or 10
	
	local params = RaycastParams.new()
	params.CollisionGroup = "Players"
	params.RespectCanCollide = true
	local result = workspace:Raycast(positionDetermine + Vector3.new(math.random(minRange,maxRange), 10, math.random(minRange,maxRange)), Vector3.new(0, -100, 0), params)
	local tries = 0
	
	while (not result.Position) and tries < 5 do
		result = workspace:Raycast(positionDetermine + Vector3.new(math.random(minRange,maxRange), 10, math.random(minRange,maxRange)), Vector3.new(0, -100, 0), params)
		tries += 1
	end
	
	local finalPosition
	local shouldFly
	
	if not result.Position then
		shouldFly = false
		finalPosition = CFrame.new(positionDetermine)
	else
		shouldFly = true
		finalPosition = CFrame.new(result.Position + Vector3.new(0, 2, 0))
	end
	positionDetermine = CFrame.new(positionDetermine)
	
	-- Create new entry for this player for dropped items if it doesnt exist already
	if not TrackedDroppedItems[player.UserId] then
		--print("DEBUG: Making new player entry")
		TrackedDroppedItems[player.UserId] = {}
	end

	local ID = ProjectileCommons.GenerateID(player.UserId, TrackedDroppedItems[player.UserId])

	TrackedDroppedItems[player.UserId][ID] = 
		{
			["dropType"] = dropType,
			["dropValue"] = dropValue,
			["generatedID"] = ID,
		}

	--print(TrackedDroppedItems[player.UserId])

	local waypoints = nil
	local timeGenerated = nil

	if shouldFly then
		-- needs to be animated
		waypoints = ProjectileCommons.GenerateWaypointsOnly(1, 0, 20, nil, nil, positionDetermine, finalPosition)

		local StartEndDistance = (positionDetermine.Position - finalPosition.Position).Magnitude
		timeGenerated = (StartEndDistance / ItemDropTravelSpeed)
	end

	RemotesClient.SpawnItemDrop:FireClient(player, TrackedDroppedItems[player.UserId][ID], finalPosition, shouldFly, positionDetermine, waypoints, timeGenerated, notMagnetised)
end)
