--------------------------------------------------------------------------------
-- Driver 1 PC front-end screen
--
-- Shows MenuStack menus the way Driver 1 does: the first menu of the stack is the
-- main menu with pictures, all others are text lists. All graphics, positions and
-- mouse areas are in resources/ui_mcd_frontend.res
--
-- Extra fields of the main menu elements:
--	control			- name of the item container in "main" of the layout
--	hidesControl	- name of the item container which "normal" picture is hidden
--					  while this element is selected
--
-- Extra fields of the text list elements:
--	columns			- function, returns texts of the table row. Used with disabled = true
--------------------------------------------------------------------------------

local SCREEN_NAME = "mcd_frontend_screen"
local LAYOUT_NAME = "resources/ui_mcd_frontend.res"

local StandardMenuScreen = SequenceScreens.factory["standard_menu_screen"]

-- same values as in StandardMenuScreen.lua
local MENUMODE_NORMAL = 0
local MENUMODE_ENTER = 1
local MENUMODE_BACK = 2
local MENUMODE_INPUT_WAITER = 3
local MENUMODE_TEXT_INPUT = 4

local TEXT_CURSOR_BLINK_TIME = 0.4

-- Driver 1 front-end runs at 50 frames per second
local SHUTTER_TIME = 6 / 50
local SHUTTER_HEIGHT = 192
local FLASH_TIME = 20 / 50
local MAX_FRAME_TIME = 1 / 30

local QUIT_DIM = 0.25
local DISABLED_ALPHA = 0.5

-- text lists
local LIST_BOTTOM = 372
local LIST_MARGIN = 45
local LIST_COLUMNS = { 160, 195, 350 }		-- table: place, result, name
local LIST_MAX_BIG_ITEMS = 7
local LIST_SMALL = { font = "Small", top = 142, step = 24 }

local QUIT_CANCEL = 0
local QUIT_YES = 1

local FONT_STYLES = {}
for _,name in ipairs({ "Big", "BigSelected", "Small", "SmallSelected" }) do
	FONT_STYLES[name] = tosection({ font = name })
end

local ROW_SCHEME = tosection("label") {
	position = ivec2(0, 0),
	size	 = ivec2(640, 24),
}

-- sliders of the settings: black bar with the gold filling, selected one has the gold frame
local SLIDER_X = 325
local SLIDER_OFFSET_Y = -1
local SLIDER_VALUE_X = 480
local SLIDER_FILL_SIZE = ivec2(136, 8)

local SLIDER_SCHEME = tosection("container") {
	size	 = ivec2(140, 12),
}

-- created one by one, the children order of a Lua table is undefined
local SLIDER_PARTS = {
	{
		"selected", tosection("panel") {
			size	 = ivec2(140, 12),
			color	 = vec4(0.82, 0.6, 0.04, 1),
		}
	},
	{
		"bar", tosection("panel") {
			position = ivec2(1, 1),
			size	 = ivec2(138, 10),
			color	 = vec4(0, 0, 0, 1),
		}
	},
	{
		"fill", tosection("panel") {
			position = ivec2(2, 2),
			size	 = SLIDER_FILL_SIZE,
			color	 = vec4(0.82, 0.6, 0.04, 1),
		}
	},
}

--------------------------------------------------------------------------------

local function EmitMenuSound(name, emitterId)
	local es = EmitParams.new(name)
	es.effectSlot = SOUND_EFFECT_SLOT_MENU
	audioMixer.menuSounding:Emit(emitterId, es)
end

-- font style from the layout also resets the alignment
local function SetFontStyle(label, name, textAlignment)
	label:InitFromKeyValues(FONT_STYLES[name], true)
	label:SetTextAlignment(textAlignment)
end

local function IsElementDisabled(elem)
	if type(elem.disabled) == "function" then
		return elem.disabled(elem) == true
	end
	return elem.disabled == true
end

local function FormatKeys(keyIds)
	local names = {}
	for i,key in ipairs(keyIds) do
		names[i] = input.KeyCodeToHumanReadableString(key)
	end
	return equi.FormatString(string.rep("%ls", #names, "+"), table.unpack(names))
end

local function SetBindingLabel(label, actionName)
	local keys = {}
	for i,binding in ipairs(input.GetCommandBindings(actionName)) do
		keys[i] = FormatKeys(binding.keyIds)
	end

	if #keys == 0 then
		label:SetLabel("-")
	else
		label:SetLabel(string.rep("%ls", #keys, ", "), table.unpack(keys))
	end
end

local function GetListStyle(elems)
	local isSmall = #elems > LIST_MAX_BIG_ITEMS
	for _,elem in ipairs(elems) do
		if elem.onChange ~= nil or elem.inputActionName ~= nil then
			isSmall = true
		end
	end

	if isSmall then
		return LIST_SMALL
	elseif #elems <= 4 then
		return { font = "Big", top = 152, step = 40 }
	elseif #elems == 5 then
		return { font = "Big", top = 152, step = 35 }
	end
	return { font = "Big", top = 142, step = 30 }
end

--------------------------------------------------------------------------------

local McdFrontendScreen = class(StandardMenuScreen)
SequenceScreens.Register(SCREEN_NAME, McdFrontendScreen)

function McdFrontendScreen:__init(args)
	StandardMenuScreen.__init(self, args)

	-- returns false when this screen is no longer the main menu of the game
	self.isActiveCb = args.isActiveCb

	self.onPopBackCb = function()
		EmitMenuSound("menu.click", MENU_SOUND_ID_CONFIRM)
	end
	self.onItemSwitchCb = function()
		EmitMenuSound("menu.roll", MENU_SOUND_ID_CLICK)
	end

	self.shutter = 1.0
	self.flashTime = 0.0
	self.quitSelection = nil
	self.mouseOverItem = false
	self.rows = {}
end

function McdFrontendScreen:InitUIScheme(equiControl)
	StandardMenuScreen.InitUIScheme(self, equiControl)
	sounds:Precache("mcd.menu_error")
end

-- there is one layout for all menus, schemeName of the menus is for the standard screen
function McdFrontendScreen:LoadUIScheme()
	if self.screen ~= nil then
		return
	end

	self.uiLayout:ClearAll(true)

	local kvs = KeyValues.new()
	if not kvs:LoadFile(LAYOUT_NAME, SP_MOD) then
		error("failed to load " .. LAYOUT_NAME)
	end
	self.uiLayout:InitFromKeyValues(kvs:GetRoot(), false)

	self.screen = self.uiLayout:FindChild("screen")
	self.background = self.screen:FindChild("background"):Cast("image")
	self.mainControl = self.screen:FindChild("main")
	self.itemName = self.mainControl:FindChild("itemName")
	self.listControl = self.screen:FindChild("list")
	self.listTitle = self.listControl:FindChild("title")
	self.menuDummy = self.listControl:FindChild("Menu")
	self.carsControl = self.screen:FindChild("cars")
	self.quitControl = self.screen:FindChild("quit")
	self.shutterTop = self.screen:FindChild("shutterTop")
	self.shutterBottom = self.screen:FindChild("shutterBottom")

	self.menuStack:UpdateUIScheme(self.uiLayout:Cast("panel"))
end

function McdFrontendScreen:IsMainMenu()
	return not self:IsCanPopMenu()
end

function McdFrontendScreen:UpdateMenuInternal()
	-- the menu itself creates the car selection
	self.carsControl:ClearAll(true)

	StandardMenuScreen.UpdateMenuInternal(self)

	local isMainMenu = self:IsMainMenu()
	self.mainControl:SetVisible(isMainMenu)
	self.listControl:SetVisible(not isMainMenu)
	self.mouseOverItem = false
	self.rows = {}

	if isMainMenu then
		self:UpdateMainMenu()
	else
		self.listTitle:SetLabel(self.menuTitleStr or "")
		self:CreateRows()
	end
end

-- the menu has no elements and handles the selection by itself (car selection)
function McdFrontendScreen:HasCustomSelection()
	return self.menuStack.stack.enterFunc ~= nil
end

--------------------------------------------------------------------------------
-- Main menu

function McdFrontendScreen:UpdateMainMenu()
	local selectedElem = self:GetCurrentMenuElement()

	local brightness = iif(self.quitSelection ~= nil, QUIT_DIM, 1.0)
	local color = vec4(brightness, brightness, brightness, 1.0)

	self.background:SetColor(color)

	for _,elem in ipairs(self.menuElems) do
		local control = self.mainControl:FindChild(elem.control)
		local isSelected = elem == selectedElem

		local normal = control:FindChild("normal")
		if normal ~= nil then
			normal:SetVisible(not isSelected and selectedElem.hidesControl ~= elem.control)
			normal:Cast("image"):SetColor(color)
		end

		local selected = control:FindChild("selected")
		selected:SetVisible(isSelected)
		selected:Cast("image"):SetColor(color)
	end

	self.itemName:SetLabel(selectedElem.label)
	self.itemName:SetVisible(self.quitSelection == nil)

	local textColor = self.itemName:GetTextColor()
	self.itemName:SetTextColor(vec4(textColor.x, textColor.y, textColor.z, iif(IsElementDisabled(selectedElem), DISABLED_ALPHA, 1.0)))
end

function McdFrontendScreen:SelectMainMenuItem(index)
	index = index % #self.menuElems
	if index == self.selection then
		return
	end

	self.selection = index
	self:UpdateMainMenu()
	EmitMenuSound("menu.roll", MENU_SOUND_ID_CLICK)
end

--------------------------------------------------------------------------------
-- Quit question

function McdFrontendScreen:ShowQuitQuestion(show)
	self.quitSelection = iif(show, QUIT_CANCEL, nil)
	self.mouseOverItem = false
	self.quitControl:SetVisible(show)
	self:UpdateMainMenu()
	self:UpdateQuitQuestion(true)
	EmitMenuSound("menu.roll", MENU_SOUND_ID_CLICK)
end

function McdFrontendScreen:UpdateQuitQuestion(flash)
	local cancelFont = iif(flash and self.quitSelection == QUIT_CANCEL, "BigSelected", "Big")
	local quitFont = iif(flash and self.quitSelection == QUIT_YES, "BigSelected", "Big")
	SetFontStyle(self.quitControl:FindChild("cancel"), cancelFont, TEXT_ALIGN_RIGHT)
	SetFontStyle(self.quitControl:FindChild("quit"), quitFont, TEXT_ALIGN_LEFT)
end

function McdFrontendScreen:SelectQuitAnswer(answer)
	if self.quitSelection == answer then
		return
	end
	self.quitSelection = answer
	self.flashTime = 0.0
	EmitMenuSound("menu.roll", MENU_SOUND_ID_CLICK)
end

function McdFrontendScreen:AcceptQuitAnswer()
	if self.quitSelection == QUIT_YES then
		EmitMenuSound("menu.click", MENU_SOUND_ID_CONFIRM)

		-- no next state is scheduled, this quits the game
		self.goesFromMenu = true
	else
		self:ShowQuitQuestion(false)
	end
end

--------------------------------------------------------------------------------
-- Text lists

-- returns position of the rows, nil when they are centered
local function GetListLeft(elems)
	local left = nil
	for _,elem in ipairs(elems) do
		if elem.columns ~= nil then
			return LIST_COLUMNS[1]
		elseif elem.onChange ~= nil or elem.inputActionName ~= nil or elem.textInput ~= nil then
			left = LIST_MARGIN
		end
	end
	return left
end

-- adds text to the row
function McdFrontendScreen:AddRowLabel(row, x, width, textAlignment)
	local label = self.menuDummy:CreateChild(ROW_SCHEME, "label")
	label:SetSize(ivec2(width, self.listStyle.step))

	table.insert(row.labels, { control = label, x = x, textAlignment = textAlignment })
	return label
end

function McdFrontendScreen:CreateRows()
	self.listStyle = GetListStyle(self.menuElems)
	self.listScroll = 0

	local left = GetListLeft(self.menuElems)
	local rowX = left or 0
	local textAlignment = iif(left ~= nil, TEXT_ALIGN_LEFT, TEXT_ALIGN_HCENTER)
	local offset = 0

	for i,elem in ipairs(self.menuElems) do
		if elem._spacer then
			offset = offset + math.floor(self.listStyle.step / 2)
		else
			local row = { labels = {}, offset = offset }
			row.label = self:AddRowLabel(row, rowX, 640 - rowX, textAlignment)
			row.label:SetLabel(elem.label)

			if elem.columns ~= nil then
				for c = 2, #LIST_COLUMNS do
					self:AddRowLabel(row, LIST_COLUMNS[c], 640 - LIST_COLUMNS[c], TEXT_ALIGN_LEFT)
				end
			elseif elem.inputActionName ~= nil then
				row.value = self:AddRowLabel(row, rowX, 640 - rowX - LIST_MARGIN, TEXT_ALIGN_RIGHT)
			elseif elem.progressValue ~= nil then
				row.slider = {}
				row.slider.control = self.menuDummy:CreateChild(SLIDER_SCHEME, "slider")
				for _,part in ipairs(SLIDER_PARTS) do
					row.slider[part[1]] = row.slider.control:CreateChild(part[2], part[1])
				end
				if elem.valueFormat ~= nil then
					row.value = self:AddRowLabel(row, SLIDER_VALUE_X, 640 - SLIDER_VALUE_X, TEXT_ALIGN_LEFT)
				end
			end

			self.rows[i] = row
			offset = offset + self.listStyle.step
		end
	end

	self:UpdateRows()
end

function McdFrontendScreen:UpdateRows()
	local style = self.listStyle
	local viewHeight = LIST_BOTTOM - style.top

	-- keep the selected row in the view
	local selectedRow = self.rows[self.selection + 1]
	if selectedRow ~= nil then
		self.listScroll = clamp(self.listScroll, selectedRow.offset + style.step - viewHeight, selectedRow.offset)
	end

	for i,row in pairs(self.rows) do
		local elem = self.menuElems[i]
		local isSelected = row == selectedRow
		local y = row.offset - self.listScroll
		local isVisible = y >= 0 and y + style.step <= viewHeight

		for _,label in ipairs(row.labels) do
			label.control:SetVisible(isVisible)
			label.control:SetPosition(ivec2(label.x, style.top + y))
		end

		if row.slider ~= nil then
			row.slider.control:SetVisible(isVisible)
			row.slider.control:SetPosition(ivec2(SLIDER_X, style.top + y + SLIDER_OFFSET_Y))
		end

		-- table rows can't be selected, but they are not dimmed
		local isDisabled = elem.columns == nil and IsElementDisabled(elem)
		if row.isSelected ~= isSelected or row.isDisabled ~= isDisabled then
			row.isSelected = isSelected
			row.isDisabled = isDisabled

			local fontName = style.font .. iif(isSelected, "Selected", "")
			for _,label in ipairs(row.labels) do
				SetFontStyle(label.control, fontName, label.textAlignment)
			end

			if isDisabled then
				local textColor = row.label:GetTextColor()
				row.label:SetTextColor(vec4(textColor.x, textColor.y, textColor.z, DISABLED_ALPHA))
			end

			if row.slider ~= nil then
				row.slider.selected:SetVisible(isSelected)
			end
		end

		self:UpdateRowValue(row, elem, isSelected)
	end
end

function McdFrontendScreen:UpdateRowValue(row, elem, isSelected)
	if isSelected and self.menuMode == MENUMODE_TEXT_INPUT then
		local cursor = iif(self.inputCursorTime // TEXT_CURSOR_BLINK_TIME % 2 == 0, "_", "")
		row.label:SetLabel(elem.label, self.inputText .. cursor)
	elseif elem.columns ~= nil then
		for c,text in ipairs(elem.columns()) do
			row.labels[c].control:SetLabel("%s", text)
		end
	elseif elem.progressValue ~= nil then
		local fillWidth = math.floor(elem:progressValue() * SLIDER_FILL_SIZE.x + 0.5)
		local fill = row.slider.fill
		fill:SetVisible(fillWidth > 0)
		fill:SetSize(ivec2(fillWidth, SLIDER_FILL_SIZE.y))

		if row.value ~= nil then
			row.value:SetLabel(elem.valueFormat, elem:labelValue())
		end
	elseif elem.labelValue ~= nil then
		row.label:SetLabel(elem.label, elem:labelValue())
	elseif elem.inputActionName ~= nil then
		if isSelected and self.menuMode == MENUMODE_INPUT_WAITER then
			row.value:SetLabel("#MENU_SETTINGS_CONTROL_PRESSKEY", FormatKeys(self:GetTrappedKeys()))
		else
			SetBindingLabel(row.value, elem.inputActionName)
		end
	end
end

--------------------------------------------------------------------------------
-- Update

function McdFrontendScreen:UpdateInputTrap()
	if not self:CheckDoneInputTrap() then
		return
	end

	local keyIds = self:GetTrappedKeys()
	if #keyIds > 0 then
		input.BindAction(GetKeysString(keyIds), self:GetCurrentMenuElement().inputActionName, "")
	end
	EmitMenuSound("menu.click", MENU_SOUND_ID_CONFIRM)
	self.menuMode = MENUMODE_NORMAL
end

-- called when the shutters are closed. Returns false if screen has to be left
function McdFrontendScreen:ProcessMenuMode()
	local menuMode = self.menuMode
	self.menuMode = MENUMODE_NORMAL

	if menuMode == MENUMODE_ENTER then
		local prevStack = self.menuStack.stack
		self:EnterSelection()

		-- the game could not be started and element has changed the menu instead
		if self.menuStack.stack ~= prevStack then
			self.goesFromMenu = false
		end
	elseif menuMode == MENUMODE_BACK then
		self:PopMenu()
	end

	if self.goesFromMenu then
		return false
	end

	-- addon was disabled from the menu, return to the current main menu of the game
	if self:IsMainMenu() and not self.isActiveCb() then
		game.ScheduleMainMenu()
		return false
	end

	return true
end

function McdFrontendScreen:Update(delta)
	delta = math.min(delta, MAX_FRAME_TIME)

	self.inputCursorTime = self.inputCursorTime + delta

	self:SwitchButtonHints()
	self.menuStack:Update(delta)

	if self.menuMode == MENUMODE_INPUT_WAITER then
		self:UpdateInputTrap()
	end

	local isClosing = self.goesFromMenu or self.menuMode == MENUMODE_ENTER or self.menuMode == MENUMODE_BACK
	self.shutter = clamp(self.shutter + iif(isClosing, delta, -delta) / SHUTTER_TIME, 0.0, 1.0)

	if isClosing and self.shutter >= 1.0 and not self:ProcessMenuMode() then
		self:UpdateShutters()
		return false
	end

	self:UpdateShutters()

	if self.quitSelection ~= nil then
		self.flashTime = (self.flashTime + delta) % (FLASH_TIME * 2)
		self:UpdateQuitQuestion(self.flashTime < FLASH_TIME)
	elseif not self:IsMainMenu() then
		self:UpdateRows()
	end

	if game.terminateMenu then
		game.terminateMenu = nil
		return false
	end

	return true
end

function McdFrontendScreen:UpdateShutters()
	local size = ivec2(640, math.ceil(self.shutter * SHUTTER_HEIGHT))
	self.shutterTop:SetVisible(self.shutter > 0.0)
	self.shutterBottom:SetVisible(self.shutter > 0.0)
	self.shutterTop:SetSize(size)
	self.shutterBottom:SetSize(size)
end

--------------------------------------------------------------------------------
-- Input

function McdFrontendScreen:CanUseInput()
	return self.menuMode == MENUMODE_NORMAL and not self.goesFromMenu
end

function McdFrontendScreen:KeyPress(key, down)
	if self.menuMode == MENUMODE_TEXT_INPUT then
		self:TextInputKeyPress(key, down)
		return
	end

	if not self:CanUseInput() then
		return
	end

	if not self:IsMainMenu() then
		StandardMenuScreen.KeyPress(self, key, down)
		return
	end

	local isLeft = key == inputMap["LEFTARROW"] or key == inputMap["JOY_DPAD_LEFT"]
	local isRight = key == inputMap["RIGHTARROW"] or key == inputMap["JOY_DPAD_RIGHT"]
	local isEnter = key == inputMap["ENTER"] or key == inputMap["JOY_A"]
	local isBack = key == inputMap["ESCAPE"] or key == inputMap["JOY_START"] or key == inputMap["JOY_Y"]

	if down then
		if isBack then
			self:Event_BackToPrevious()
		elseif isLeft or isRight then
			if self.quitSelection ~= nil then
				self:SelectQuitAnswer(1 - self.quitSelection)
			else
				-- the items go counterclockwise
				self:SelectMainMenuItem(self.selection + iif(isLeft, 1, -1))
			end
		end
	elseif isEnter then
		self:Event_SelectionEnter()
	end
end

function McdFrontendScreen:MouseMove(x, y, deltaX, deltaY)
	if not self:CanUseInput() then
		return
	end

	local point = ivec2(x, y)
	self.mouseOverItem = false

	if self.quitSelection ~= nil then
		for answer,name in pairs({ [QUIT_CANCEL] = "cancel", [QUIT_YES] = "quit" }) do
			if self.quitControl:FindChild(name):HitTest(point) ~= nil then
				self.mouseOverItem = true
				self:SelectQuitAnswer(answer)
			end
		end
	elseif self:IsMainMenu() then
		for i,elem in ipairs(self.menuElems) do
			local hit = self.mainControl:FindChild(elem.control):FindChild("hit")
			if hit ~= nil and hit:HitTest(point) ~= nil then
				self.mouseOverItem = true
				self:SelectMainMenuItem(i - 1)
				break
			end
		end
	elseif self:HasCustomSelection() then
		self.mouseOverItem = true
		self.menuStack:MouseMove(x, y)
	else
		for i,row in pairs(self.rows) do
			if row.label:HitTest(point) ~= nil then
				self:Event_SelectMenuItem(i - 1)
				self.mouseOverItem = self.selection == i - 1	-- disabled can't be selected
				break
			end
		end
	end
end

function McdFrontendScreen:MouseClick(x, y, buttons, down)
	if down or not self:CanUseInput() then
		return
	end

	if buttons == inputMap["MOUSE1"] and self.mouseOverItem then
		self:Event_SelectionEnter()
	elseif buttons == inputMap["MOUSE2"] then
		self:Event_BackToPrevious()
	end
end

function McdFrontendScreen:Event_BackToPrevious()
	if self:IsMainMenu() then
		self:ShowQuitQuestion(self.quitSelection == nil)
		return
	end

	self.onPopBackCb()
	self.menuMode = MENUMODE_BACK
end

function McdFrontendScreen:Event_SelectionEnter(actionName)
	if self.quitSelection ~= nil then
		self:AcceptQuitAnswer()
		return
	end

	if self:HasCustomSelection() then
		if actionName == nil then
			StandardMenuScreen.Event_SelectionEnter(self)
		end
		return
	end

	local elem = self:GetCurrentMenuElement()
	if elem == nil or (actionName ~= nil and elem[actionName] == nil) then
		return
	end

	if IsElementDisabled(elem) then
		EmitMenuSound("mcd.menu_error", MENU_SOUND_ID_CONFIRM)
		return
	end

	-- values are changed without the screen transition
	if elem.onChange ~= nil and elem.onEnter ~= nil then
		local prevStack = self.menuStack.stack
		self:EnterSelection()
		if self.menuStack.stack ~= prevStack then
			self.shutter = 1.0
		end
		self.onItemSwitchCb()
		return
	end

	StandardMenuScreen.Event_SelectionEnter(self, actionName)
end

return SCREEN_NAME
