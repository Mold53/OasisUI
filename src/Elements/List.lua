local import = ...
local Base = import("Elements/Base")
local Util = import("Core/Util")
local Theme = import("Core/Theme")
local Services = import("Core/Services")
local Drag = import("Core/Drag")
local Layer = import("Components/Layer")
local Tooltip = import("Components/Tooltip")

-- rows with an optional picture, a title, a subtitle and a value on the right; a click selects a row, row buttons
-- act on it. def: Title, Items = { { Id, Title, Subtitle, Image, Icon, Value } }, Height (fixed scroll height;
-- default: grows up to MaxHeight, 240), Empty (text while there are no rows), Selected (an Id),
-- Actions = { { Icon, Title, Tooltip, Callback(item), Active(item) -> bool (accent while true), Visible(item) -> bool } },
-- Callback(item) when a row is clicked. Expand = true: a click opens the row (one at a time) and its actions show
-- below it as labelled buttons (Title, else Tooltip); a second click closes it. Reorder(items): the rows are numbered
-- and dragged into another order (mouse: anywhere on the row, touch: its grip), called after a drop that changed it.
-- SetItems(items), Select(id, silent?), Refresh() repaints the row buttons
local List = Base.Class("List")

local ROW, ROW_PICTURE, PICTURE, ACTION = 30, 42, 32, 24
local GRIP = 44                 -- width of the grip and the number in front of a row that can be dragged
local EDGE, SCROLL = 28, 900    -- a dragged row scrolls the list this close to its ends (px), at up to this speed (px/s)

function List.new(container, def)
    local self = setmetatable({}, List)
    Base.Init(self, container, def)
    self.Items = def.Items or {}
    self.Value = def.Selected
    self.NoSave = true
    return self
end

function List:SetItems(items)
    self.Items = items or {}
    self.StateChanged:Fire("Items")
end

function List:Find(id)
    for _, item in self.Items do
        if item.Id == id then return item end
    end
    return nil
end

function List:Select(id, silent)
    self.Value = id
    self.StateChanged:Fire("Selected")
    if not silent then
        local item = self:Find(id)
        if item then Util.Safe(self.Def.Callback, item) end
    end
end

function List:Set(id, silent) self:Select(id, silent) end

function List:Refresh()
    self.StateChanged:Fire("Actions")
end

function List:Matches(query)
    if Base.Matches(self, query) then return true end
    for _, item in self.Items do
        if (tostring(item.Title or "") .. " " .. tostring(item.Subtitle or "")):lower():find(query, 1, true) then return true end
    end
    return false
end

function List:Render(parent, maid)
    local frame = maid:Give(Util.New("Frame", {
        Name = "List",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Visible = self:Shown(),
        Parent = parent,
    }))
    Util.List(frame, 6)
    if self.Def.Title then
        Util.Label({ Text = self.Def.Title, TextSize = 12, Weight = Enum.FontWeight.Medium, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 1, Parent = frame })
    end
    local box = Util.New("ScrollingFrame", {
        Size = UDim2.new(1, 0, 0, self.Def.Height or 40),
        ScrollBarThickness = 3,
        AutomaticCanvasSize = Enum.AutomaticSize.None,
        LayoutOrder = 2,
        Theme = {
            BackgroundColor3 = "Background",
            BackgroundTransparency = function() return 0.25 end,
            ScrollBarImageColor3 = "TextMuted",
        },
        BackgroundTransparency = 0,
        Parent = frame,
    })
    Util.Corner("ElementRadius", box)
    Util.Stroke(box)
    Util.Padding(box, 4, 4, 4, 4)
    local layout = Util.List(box, 2)
    -- the canvas follows the rows; without a fixed Height the box grows with them up to MaxHeight
    local function fit()
        local content = layout.AbsoluteContentSize.Y / math.max(Util.ScaleOf(box), 0.01) + 8
        box.CanvasSize = UDim2.fromOffset(0, content)
        if not self.Def.Height then
            box.Size = UDim2.new(1, 0, 0, math.clamp(content, 40, self.Def.MaxHeight or 240))
        end
    end
    maid:Give(layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit))

    local empty = Util.Label({
        Text = self.Def.Empty or "Nothing here yet.",
        TextSize = 11,
        Color = "TextMuted",
        TextXAlignment = Enum.TextXAlignment.Center,
        Size = UDim2.new(1, 0, 0, 30),
        Parent = box,
    })

    local rows = {}
    local lifted                -- ends the running drag; true keeps the new order
    local function clearRows()
        if lifted then lifted(false) end
        for _, row in rows do row.Frame:Destroy() end
        table.clear(rows)
    end

    local expand = self.Def.Expand == true
    local reorder = self.Def.Reorder ~= nil

    -- the rows in the order of Items
    local function arrange()
        local at = {}
        for i, item in self.Items do at[item] = i end
        table.sort(rows, function(a, b) return (at[a.Item] or 0) < (at[b.Item] or 0) end)
        for i, row in rows do
            row.Frame.LayoutOrder = i
            if row.Number then row.Number.Text = tostring(i) end
        end
    end

    -- drags a row: it follows the pointer above the list, a gap marks where it lands
    local function lift(row, input)
        if lifted or self.Locked then return end
        local frame, start = row.Frame, Util.Pointer(input)
        local last = start
        local stop, step, gap, index, size, left, grab

        local function follow()
            local layer, scale = Layer.Root.AbsolutePosition, math.max(Util.ScaleOf(Layer.Root), 0.01)
            local top = box.AbsolutePosition.Y
            local y = math.clamp(last.Y - grab, top, math.max(top, top + box.AbsoluteSize.Y - frame.AbsoluteSize.Y))
            frame.Position = UDim2.fromOffset((left - layer.X) / scale, (y - layer.Y) / scale)
            return y
        end

        local function drop(keep)
            lifted = nil
            stop()
            step:Disconnect()
            gap:Destroy()
            row.Lifted = false
            frame.Parent, frame.Position, frame.Size, frame.ZIndex = box, UDim2.new(), size, 1
            Theme.Refresh(frame)
            if not keep or table.find(rows, row) == index then return arrange() end
            local items = {}
            for _, other in rows do
                if other ~= row then table.insert(items, other.Item) end
            end
            table.insert(items, index, row.Item)
            self.Items = items
            self.StateChanged:Fire("Order")
            Util.Safe(self.Def.Reorder, items)
        end

        -- once a frame, so the positions read here are laid out
        local function place(dt)
            if not Util.Shown(box) then return drop(false) end
            local top, bottom = box.AbsolutePosition.Y + EDGE, box.AbsolutePosition.Y + box.AbsoluteSize.Y - EDGE
            local over = math.min(last.Y - top, 0) + math.max(last.Y - bottom, 0)
            if over ~= 0 then box.CanvasPosition += Vector2.new(0, math.clamp(over / EDGE, -1, 1) * SCROLL * dt) end
            -- a neighbour gives way when the row covers half of it
            local y, slot, to = follow(), 0, 1
            for _, other in rows do
                if other ~= row then
                    slot += 1
                    local middle = other.Frame.AbsolutePosition.Y + other.Frame.AbsoluteSize.Y / 2
                    if middle < (slot < index and y or y + frame.AbsoluteSize.Y) then to = slot + 1 end
                end
            end
            if to == index then return end
            index, slot = to, 0
            for _, other in rows do
                if other ~= row then
                    slot += 1
                    other.Frame.LayoutOrder = slot * 2
                    other.Number.Text = tostring(slot < index and slot or slot + 1)
                end
            end
            gap.LayoutOrder = index * 2 - 1
            row.Number.Text = tostring(index)
        end

        local function begin()
            lifted, row.Lifted, row.Dragged = drop, true, true
            index, size = table.find(rows, row), frame.Size
            left, grab = frame.AbsolutePosition.X, start.Y - frame.AbsolutePosition.Y
            local pixels = frame.AbsoluteSize
            gap = Util.New("Frame", {
                Name = "Gap",
                Size = UDim2.new(1, 0, 0, pixels.Y / math.max(Util.ScaleOf(box), 0.01)),
                LayoutOrder = frame.LayoutOrder,
                Theme = { BackgroundColor3 = "Accent", BackgroundTransparency = function() return 0.88 end },
                Parent = box,
            })
            Util.Corner(6, gap)
            pixels /= math.max(Util.ScaleOf(Layer.Root), 0.01)
            frame.Size, frame.ZIndex, frame.Parent = UDim2.fromOffset(pixels.X, pixels.Y), 50, Layer.Root
            Theme.Refresh(frame)
            step = Services.RunService.Heartbeat:Connect(place)
        end

        row.Dragged = false
        stop = Drag.Follow(input, function(point, _, moved)
            last = point
            if not lifted and moved then begin() end
            if lifted then follow() end
        end, function()
            if lifted then lifted(true) end
        end, frame)
    end

    local function paintRow(row)
        local selected = self.Value ~= nil and row.Item.Id == self.Value
        row.Selected = selected
        Theme.Refresh(row.Frame, 0.12)
        if row.Drawer then
            row.Drawer.Visible = selected
            if row.Chevron then row.Chevron.Image = Util.IconId(selected and "chevron-up" or "chevron-down") or "" end
        end
        for _, b in row.Buttons do
            local action, item = b.Action, row.Item
            b.Button.Visible = not action.Visible or action.Visible(item) ~= false
            b.On = action.Active ~= nil and action.Active(item) == true
            Theme.Refresh(b.Button, 0.12)
            if b.Label then Theme.Refresh(b.Label, 0.12) end
            if b.Icon then Theme.Refresh(b.Icon, 0.12) end
        end
    end

    local function press(row, action, item)
        if self.Locked then return end
        Util.Safe(action.Callback, item)
        task.defer(function() if row.Frame.Parent then paintRow(row) end end)
    end

    -- an open row's actions: labelled buttons that wrap onto more lines
    local function drawer(row, item, holder)
        local box = Util.New("Frame", {
            Name = "Actions",
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Visible = false,
            LayoutOrder = 2,
            Parent = holder,
        })
        Util.Padding(box, 2, 6, 6, 6)
        local layout = Util.List(box, 4, Enum.FillDirection.Horizontal)
        layout.Wraps = true
        row.Drawer = box
        for i, action in self.Def.Actions or {} do
            local entry = { Action = action, On = false, Hover = false }
            local button = Util.New("TextButton", {
                Name = "Action",
                Size = UDim2.fromOffset(0, ACTION),
                AutomaticSize = Enum.AutomaticSize.X,
                LayoutOrder = i,
                Theme = {
                    BackgroundColor3 = function(t) return entry.On and t.Accent or (entry.Hover and t.ElevatedHover or t.Elevated) end,
                    BackgroundTransparency = function(t) return entry.On and 0.8 or t.ElevatedTransparency end,
                },
                Parent = box,
            })
            Util.Corner(6, button)
            Util.Padding(button, 0, 9, 0, 8)
            Util.List(button, 5, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center)
            if action.Icon then
                entry.Icon = Util.Icon(action.Icon, {
                    Size = UDim2.fromOffset(13, 13),
                    LayoutOrder = 1,
                    Theme = { ImageColor3 = function(t) return entry.On and t.Accent or t.TextDim end },
                    Parent = button,
                })
            end
            entry.Label = Util.Label({
                Text = tostring(action.Title or action.Tooltip or ""),
                TextSize = 11,
                Weight = Enum.FontWeight.Medium,
                AutomaticSize = Enum.AutomaticSize.X,
                Size = UDim2.fromScale(0, 1),
                LayoutOrder = 2,
                Theme = { TextColor3 = function(t) return entry.On and t.Accent or t.Text end },
                Parent = button,
            })
            entry.Button = button
            Util.Hover(button, function(on) entry.Hover = on; Theme.Refresh(button, 0.12) end)
            if action.Title and action.Tooltip and action.Tooltip ~= action.Title then maid:Give(Tooltip.Attach(button, action.Tooltip)) end
            button.MouseButton1Click:Connect(function() press(row, action, item) end)
            table.insert(row.Buttons, entry)
        end
    end

    local function addRow(item, index)
        local picture = item.Image ~= nil and item.Image ~= ""
        local height = picture and ROW_PICTURE or ROW
        local row = { Item = item, Buttons = {}, Hover = false, Selected = false, Lifted = false }
        local function color(t)
            if row.Lifted then return t.Elevated end
            return row.Selected and t.Accent or (row.Hover and t.SurfaceHover or t.Surface)
        end
        -- an expandable row: the row on top, its actions below it, one rounded block
        local holder = expand and Util.New("Frame", {
            Name = "Row",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = index,
            Theme = {
                BackgroundColor3 = color,
                BackgroundTransparency = function(t)
                    if row.Lifted then return 0 end
                    if row.Selected then return 0.88 end
                    return row.Hover and t.SurfaceTransparency * 0.6 or 1
                end,
            },
            Parent = box,
        }) or nil
        if holder then
            Util.Corner(6, holder)
            Util.List(holder, 0)
        end
        local button = Util.New("TextButton", {
            Name = holder and "Head" or "Row",
            Size = UDim2.new(1, 0, 0, height),
            LayoutOrder = holder and 1 or index,
            Theme = holder and { BackgroundTransparency = function() return 1 end } or {
                BackgroundColor3 = color,
                BackgroundTransparency = function(t)
                    if row.Lifted then return 0 end
                    if row.Selected then return 0.82 end
                    return row.Hover and t.SurfaceTransparency * 0.6 or 1
                end,
            },
            Parent = holder or box,
        })
        row.Frame = holder or button
        Util.Corner(6, button)
        Util.Hover(button, function(on) row.Hover = on; Theme.Refresh(row.Frame, 0.12) end)
        local x = 8
        if reorder then
            Util.Icon("grip-vertical", { Size = UDim2.fromOffset(14, 14), Position = UDim2.new(0, 5, 0.5, -7), Color = "TextMuted", Parent = button })
            row.Number = Util.Label({
                Text = tostring(index),
                TextSize = 11,
                Color = "TextMuted",
                TextXAlignment = Enum.TextXAlignment.Center,
                Position = UDim2.fromOffset(20, 0),
                Size = UDim2.new(0, GRIP - 22, 1, 0),
                Parent = button,
            })
            x = GRIP
            button.InputBegan:Connect(function(input)
                if not Util.IsPress(input) then return end
                local point = Util.Pointer(input)
                -- a touch on the rest of the row scrolls the list
                local touch = input.UserInputType == Enum.UserInputType.Touch
                if touch and point.X > button.AbsolutePosition.X + GRIP * Util.ScaleOf(button) then return end
                for _, b in row.Buttons do
                    if Util.Shown(b.Button) and Util.Contains(b.Button, point) then return end
                end
                lift(row, input)
            end)
        end
        if picture then
            local image = Util.New("ImageLabel", {
                Size = UDim2.fromOffset(PICTURE, PICTURE),
                Position = UDim2.new(0, x - 3, 0.5, -PICTURE / 2),
                Image = item.Image,
                ScaleType = Enum.ScaleType.Crop,
                BackgroundTransparency = 0,
                Theme = { BackgroundColor3 = "Elevated" },
                Parent = button,
            })
            Util.Corner(5, image)
            x += PICTURE + 5
        elseif item.Icon then
            Util.Icon(item.Icon, { Size = UDim2.fromOffset(14, 14), Position = UDim2.new(0, x + 1, 0.5, -7), Color = "TextDim", Parent = button })
            x += 22
        end
        -- row buttons and the value sit on the right, the text takes what is left
        local right = Util.New("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -6, 0.5, 0),
            Size = UDim2.fromOffset(0, 20),
            AutomaticSize = Enum.AutomaticSize.X,
            Parent = button,
        })
        Util.List(right, 4, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)
        if item.Value ~= nil then
            Util.Label({
                Text = tostring(item.Value),
                TextSize = 11,
                Color = "TextMuted",
                Size = UDim2.fromOffset(0, 20),
                AutomaticSize = Enum.AutomaticSize.X,
                LayoutOrder = 0,
                Parent = right,
            })
        end
        if expand then
            row.Chevron = Util.Icon("chevron-down", {
                Size = UDim2.fromOffset(14, 14),
                LayoutOrder = 1,
                Color = "TextMuted",
                Parent = right,
            })
        end
        for i, action in not expand and self.Def.Actions or {} do
            local entry = { Action = action, On = false }
            local icon = Util.New("ImageButton", {
                Size = UDim2.fromOffset(20, 20),
                Image = Util.IconId(action.Icon) or "",
                LayoutOrder = i,
                Theme = { ImageColor3 = function(t) return entry.On and t.Accent or t.TextMuted end },
                Parent = right,
            })
            Util.New("UIPadding", {
                PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3),
                Parent = icon,
            })
            entry.Button = icon
            if action.Tooltip then maid:Give(Tooltip.Attach(icon, action.Tooltip)) end
            icon.MouseButton1Click:Connect(function() press(row, action, item) end)
            table.insert(row.Buttons, entry)
        end
        if holder then drawer(row, item, holder) end
        local text = Util.New("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(x, 0),
            Size = UDim2.new(1, -x - 8, 1, 0),
            Parent = button,
        })
        Util.List(text, 0, nil, nil, Enum.VerticalAlignment.Center)
        local titleLabel = Util.Label({
            Text = tostring(item.Title or ""),
            TextSize = 12,
            Weight = Enum.FontWeight.Medium,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Size = UDim2.new(1, 0, 0, 15),
            Parent = text,
        })
        if item.Subtitle and item.Subtitle ~= "" then
            Util.Label({
                Text = tostring(item.Subtitle),
                TextSize = 10,
                Color = "TextMuted",
                TextTruncate = Enum.TextTruncate.AtEnd,
                Size = UDim2.new(1, 0, 0, 13),
                LayoutOrder = 1,
                Parent = text,
            })
        end
        -- the text stops where the right side starts
        local function room()
            local width = right.AbsoluteSize.X / math.max(Util.ScaleOf(right), 0.01)
            text.Size = UDim2.new(1, -x - 12 - width, 1, 0)
        end
        maid:Give(right:GetPropertyChangedSignal("AbsoluteSize"):Connect(room))
        task.defer(room)
        titleLabel.Name = "Title"
        button.MouseButton1Click:Connect(function()
            if self.Locked or row.Dragged then return end
            -- rows that are only there to be sorted do not select
            if reorder and not expand and not self.Def.Callback then return end
            if expand and self.Value == item.Id then
                self:Select(nil, true)
            else
                self:Select(item.Id)
            end
        end)
        rows[#rows + 1] = row
        paintRow(row)
    end

    local function build()
        clearRows()
        empty.Visible = #self.Items == 0
        for i, item in self.Items do addRow(item, i) end
        task.defer(fit)
    end
    build()

    maid:Give(self.StateChanged:Connect(function(what)
        if what == "Items" then
            build()
        elseif what == "Order" then
            arrange()
        elseif what == "Selected" or what == "Actions" then
            for _, row in rows do paintRow(row) end
        elseif what == "Visible" then
            frame.Visible = self:Shown()
        end
    end))
    maid:Give(clearRows)
    return frame
end

return List
