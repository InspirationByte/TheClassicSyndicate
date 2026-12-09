--------------------------------------------------------------------------------
-- Driver 1 PC main menu. Replaces the main menu of the game while addon is enabled
--------------------------------------------------------------------------------

local SCREEN_NAME = include("scripts/lua/ui/McdFrontendScreen.lua")

local STORY_NAME = "tcs_story"
local CARS_LAYOUT_NAME = "resources/ui_partial/mcd_frontend_cars.res"
local SOUNDS_FILENAME = "scripts/sounds/mcd_frontend.txt"

local McdFrontend = {
	-- element of the StoryGameExtraElems which starts the story of this addon
	storyElem = nil
}

--------------------------------------------------------------------------------
-- The menus of the game (and of the addons that replace them) are taken from MainMenuItems

local function FindElementByLabel(elems, label)
	for _,elem in ipairs(elems) do
		if elem.label == label then
			return elem
		end
	end
	return nil
end

local function GetGameMenuItems(label, equiScheme, stack)
	local elem = FindElementByLabel(MainMenuItems, label)
	if elem == nil then
		return {}
	end

	if type(elem.menuItems) == "function" then
		return elem.menuItems(equiScheme, stack)
	end
	return elem.menuItems
end

--------------------------------------------------------------------------------
-- Undercover

local function UndercoverElementsFunc()
	local elems = {
		MenuStack.MakeFunction("#MCD_FE_NEWGAME", function()
			missionladder:Run(STORY_NAME, missions[STORY_NAME])
			return {}
		end, true)
	}

	if missionladder:HasNextMission() then
		table.insert(elems, MenuStack.MakeFunction("#MENU_SYNDICATE_CONTINUE", function()
			missionladder:RunContinue()
			return {}
		end, true))
	end

	-- stories of the game and other addons
	table.insert(elems, MenuStack.MakeFunction("#MENU_MAIN_SYNDYCATE", function()
		missionladder:Run("story_demo", missions["story_demo"])
		return {}
	end, true))

	for _,elem in ipairs(StoryGameExtraElems) do
		if elem ~= McdFrontend.storyElem then
			table.insert(elems, elem)
		end
	end

	return elems
end

--------------------------------------------------------------------------------
-- Take A Ride: city, car, time of day

local function MakeTimeOfDayMenu(cityName)
	local elems = {}
	for _,timeOfDay in ipairs(MenuTimeOfDayList) do
		table.insert(elems, MenuStack.MakeFunction(timeOfDay[2], function()
			if not LoadFreeride(cityName, timeOfDay[1]) then
				return { menuCommand = "Pop" }
			end
			EqStateMgr.ScheduleNextStateType(APP_STATE_GAME)
			return {}
		end, true))
	end
	return { nextMenu = elems, titleToken = "#MCD_FE_TITLE_TAKEARIDE" }
end

-- text list, used when an addon has replaced the Take A Ride menu of the game
local function MakeCarElements(cityName)
	local elems = {}
	for _,car in ipairs(MenuCarsList) do
		table.insert(elems, MenuStack.MakeFunction(car[2], function()
			console.FindCvar("g_car"):SetString(car[1])
			return MakeTimeOfDayMenu(cityName)
		end))
	end
	return elems
end

-- car selection of the game with the pictures
local function CarSelectionElementsFunc(cityName, equiScheme, stack)
	if FindElementByLabel(MainMenuItems, "#MENU_GAME_TAKEARIDE") == nil then
		return MakeCarElements(cityName)
	end

	local kvs = KeyValues.new()
	if not kvs:LoadFile(CARS_LAYOUT_NAME, SP_MOD) then
		error("failed to load " .. CARS_LAYOUT_NAME)
	end

	local carsControl = equiScheme:FindChildRecursive("cars")
	local carsScheme = carsControl:CreateChild("container", "carSelection", kvs:GetRoot())
	carsScheme:SetSize(carsControl:GetSize())

	local gameElems = GetGameMenuItems("#MENU_GAME_TAKEARIDE", carsScheme, stack)
	local elems = FindElementByLabel(gameElems, "#MENU_TAKEARIDE_CAR").menuItems(carsScheme, stack)

	-- it returns to the Take A Ride menu in the game, here is the next menu
	local selectCar = stack.enterFunc
	stack.enterFunc = function(action)
		selectCar(action)
		return MakeTimeOfDayMenu(cityName)
	end

	return elems
end

local function TakeARideElementsFunc()
	local elems = {}
	for _,city in ipairs(MenuCityList) do
		table.insert(elems, MenuStack.MakeSubMenu(city[2], function(equiScheme, stack)
			return CarSelectionElementsFunc(city[1], equiScheme, stack)
		end, "#MCD_FE_TITLE_CHOOSECAR"))
	end

	for _,elem in ipairs(TakeARideExtraElements) do
		table.insert(elems, elem)
	end
	return elems
end

--------------------------------------------------------------------------------
-- High Scores: same as MenuStack.MakeScoreTable, but the results are in columns

local function HighScoresElementsFunc()
	local choices = HighScores:GetMissionChoices()
	local curMission = choices[1][1]

	local elems = {
		MenuStack.MakeChoiceParam("#MENU_GAME_MODE", {
			get = function() return curMission end,
			set = function(value) curMission = value end
		}, choices)
	}

	for i = 1, HighScores.maxEntries do
		table.insert(elems, MenuStack.MakeItem(nil, false, {
			disabled = true,
			columns = function()
				local entry = HighScores:GetTable(curMission)[i]
				if entry == nil then
					return { i .. ".", "---", "" }
				end
				local mark = iif(entry == HighScores.lastEntry, " *", "")
				return { i .. ".", HighScores:GetResultType(curMission).Format(entry), entry.name .. mark }
			end
		}))
	end
	return elems
end

--------------------------------------------------------------------------------
-- Other menus

local INTERVIEW_LABEL = "#MENU_GAME_INTERVIEW"
local SCORETABLE_LABEL = "#MENU_GAME_TITLE_SCORETABLE"

-- interview and score table are in the main menu
local function DrivingGamesElementsFunc(equiScheme, stack)
	local elems = {}
	for _,elem in ipairs(GetGameMenuItems("#MENU_MAIN_MINIGAMES", equiScheme, stack)) do
		if elem.label ~= INTERVIEW_LABEL and elem.label ~= SCORETABLE_LABEL then
			table.insert(elems, elem)
		end
	end
	return elems
end

local function TrainingElementsFunc(equiScheme, stack)
	local elems = GetGameMenuItems("#MENU_MAIN_MINIGAMES", equiScheme, stack)
	return { FindElementByLabel(elems, INTERVIEW_LABEL) }
end

local function ReplaysElementsFunc(equiScheme, stack)
	return GetGameMenuItems("#MENU_MAIN_REPLAYS", equiScheme, stack)
end

local function OptionsElementsFunc(equiScheme, stack)
	local elems = {}
	for _,elem in ipairs(GetGameMenuItems("#MENU_MAIN_OPTIONS", equiScheme, stack)) do
		table.insert(elems, elem)
	end
	table.insert(elems, FindElementByLabel(MainMenuItems, "#MENU_MAIN_ADDONS"))
	return elems
end

--------------------------------------------------------------------------------
-- Main menu. The order is the same as in Driver 1: counterclockwise from Tanner

local function MakeMainMenuItem(control, label, title, elementsFunc, options)
	return MenuStack.MakeSubMenu(label, elementsFunc, title, nil, table.combine({ control = control }, options or {}))
end

local MainElements = {
	MakeMainMenuItem("undercover", "#MCD_FE_UNDERCOVER", "#MCD_FE_TITLE_UNDERCOVER", UndercoverElementsFunc),
	MakeMainMenuItem("highscores", "#MCD_FE_HIGHSCORES", "#MCD_FE_TITLE_HIGHSCORES", HighScoresElementsFunc),
	MakeMainMenuItem("options", "#MCD_FE_OPTIONS", "#MCD_FE_TITLE_OPTIONS", OptionsElementsFunc, { hidesControl = "takearide" }),
	MakeMainMenuItem("takearide", "#MCD_FE_TAKEARIDE", "#MCD_FE_TITLE_TAKEARIDE", TakeARideElementsFunc),
	MakeMainMenuItem("drivinggames", "#MCD_FE_DRIVINGGAMES", "#MCD_FE_TITLE_DRIVINGGAMES", DrivingGamesElementsFunc),
	MakeMainMenuItem("cheats", "#MCD_FE_CHEATS", nil, {}, { disabled = true }),
	MakeMainMenuItem("training", "#MCD_FE_TRAINING", "#MCD_FE_TITLE_TRAINING", TrainingElementsFunc),
	MakeMainMenuItem("carchases", "#MCD_FE_CARCHASES", "#MCD_FE_TITLE_CARCHASES", ReplaysElementsFunc),
}

local FrontendMenuStack = MenuStack(function()
	game.StartTitleMusic()
	return MainElements
end)

--------------------------------------------------------------------------------

local originalScheduleMainMenu = nil

local function ScheduleFrontend()
	assert(not game.waitsForMainMenu, "already waits for main menu screen")

	SequenceScreens.Schedule(SCREEN_NAME, {
		FrontendMenuStack,
		isActiveCb = function()
			return originalScheduleMainMenu ~= nil
		end
	})
	game.waitsForMainMenu = true
end

function McdFrontend.Enable(storyElem)
	McdFrontend.storyElem = storyElem

	localize.AddTokensFile("mcd_frontend")
	EmitterSoundsMenu.McdFrontend = SOUNDS_FILENAME

	originalScheduleMainMenu = game.ScheduleMainMenu
	game.ScheduleMainMenu = ScheduleFrontend
end

function McdFrontend.Disable()
	game.ScheduleMainMenu = originalScheduleMainMenu
	originalScheduleMainMenu = nil

	EmitterSoundsMenu.McdFrontend = nil
	localize.RemoveTokensFile("mcd_frontend")
end

return McdFrontend
