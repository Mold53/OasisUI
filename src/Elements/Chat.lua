local import = ...
local Base = import("Elements/Base")
local Util = import("Core/Util")
local Theme = import("Core/Theme")
local Row = import("Components/Row")
local Tooltip = import("Components/Tooltip")

-- a conversation: bubbles (Role "user" right in the accent colour, "assistant" left, "note" centred and small),
-- a status line while busy, a message box with a send button (a stop button while busy).
-- def: Title, Height (default 260), Placeholder, Empty (text before the first message), MaxMessages (default 100),
-- Callback(text) on send, OnStop(). Add(role, text) -> message (message:Set(text), message:Remove()), Clear(),
-- SetBusy(busy, status?), Messages() -> { { Role, Text } }
local Chat = Base.Class("Chat")

function Chat.new(container, def)
    local self = setmetatable({}, Chat)
    Base.Init(self, container, def)
    self.Value = {}
    self.Busy = false
    self.Status = nil
    self.NoSave = true
    self._seq = 0
    return self
end

function Chat:Add(role, text)
    self._seq += 1
    local msg = { Id = self._seq, Role = role or "assistant", Text = tostring(text or "") }
    table.insert(self.Value, msg)
    while #self.Value > (self.Def.MaxMessages or 100) do
        local old = table.remove(self.Value, 1)
        self.Changed:Fire("Remove", old)
    end
    self.Changed:Fire("Add", msg)
    local chat = self
    return {
        Id = msg.Id,
        Set = function(_, value)
            msg.Text = tostring(value or "")
            chat.Changed:Fire("Set", msg)
        end,
        Remove = function()
            local index = table.find(chat.Value, msg)
            if index then table.remove(chat.Value, index) end
            chat.Changed:Fire("Remove", msg)
        end,
    }
end

function Chat:Clear()
    table.clear(self.Value)
    self.Changed:Fire("Clear")
end

function Chat:Messages()
    local out = {}
    for _, msg in self.Value do out[#out + 1] = { Role = msg.Role, Text = msg.Text } end
    return out
end

function Chat:SetBusy(busy, status)
    self.Busy = busy and true or false
    self.Status = busy and status or nil
    self.StateChanged:Fire("Busy")
end

-- the Set of the shared model is a whole conversation: { { Role, Text } }
function Chat:Set(list)
    self:Clear()
    for _, msg in type(list) == "table" and list or {} do self:Add(msg.Role, msg.Text) end
end

function Chat:Get() return self:Messages() end

function Chat:_send(text)
    text = tostring(text or ""):match("^%s*(.-)%s*$")
    if text == "" or self.Locked or self.Busy then return false end
    Util.Safe(self.Def.Callback, text)
    return true
end

function Chat:Render(parent, maid)
    local frame = maid:Give(Util.New("Frame", {
        Name = "Chat",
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
        Size = UDim2.new(1, 0, 0, self.Def.Height or 260),
        ScrollBarThickness = 3,
        BackgroundTransparency = 0,
        LayoutOrder = 2,
        Theme = {
            BackgroundColor3 = "Background",
            BackgroundTransparency = function() return 0.25 end,
            ScrollBarImageColor3 = "TextMuted",
        },
        Parent = frame,
    })
    Util.Corner("ElementRadius", box)
    Util.Stroke(box)
    Util.Padding(box, 8, 8, 8, 8)
    Util.AutoCanvas(box, Util.List(box, 6))

    local empty = Util.Label({
        Text = self.Def.Empty or "No messages yet.",
        TextSize = 11,
        Color = "TextMuted",
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Center,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Parent = box,
    })

    -- bubbles are as wide as their text, at most 82 % of the box
    local bubbles = {}
    local limits = {}
    local function maxWidth()
        return math.max(80, math.floor(box.AbsoluteSize.X / math.max(Util.ScaleOf(box), 0.01) * 0.82) - 20)
    end
    local function follow()
        task.defer(function()
            if box.Parent then box.CanvasPosition = Vector2.new(0, math.huge) end
        end)
    end

    local function addBubble(msg)
        local note = msg.Role == "note"
        local mine = msg.Role == "user"
        local line = Util.New("Frame", {
            Name = "Message",
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = msg.Id,
            Parent = box,
        })
        Util.List(line, 0, Enum.FillDirection.Horizontal,
            note and Enum.HorizontalAlignment.Center or (mine and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left))
        local bubble = Util.New("Frame", {
            Size = UDim2.fromOffset(0, 0),
            AutomaticSize = Enum.AutomaticSize.XY,
            BackgroundTransparency = note and 1 or 0,
            Theme = {
                BackgroundColor3 = mine and "Accent" or "Elevated",
                BackgroundTransparency = function(t) return note and 1 or (mine and 0.15 or t.ElevatedTransparency) end,
            },
            Parent = line,
        })
        Util.Corner(10, bubble)
        if not note then Util.Padding(bubble, 6, 10, 6, 10) end
        local label = Util.Label({
            Text = msg.Text,
            TextSize = note and 10 or 12,
            Color = mine and "OnAccent" or (note and "TextMuted" or "Text"),
            TextWrapped = true,
            RichText = false,
            Size = UDim2.fromOffset(0, 0),
            AutomaticSize = Enum.AutomaticSize.XY,
            TextXAlignment = note and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left,
            Parent = bubble,
        })
        local limit = Util.New("UISizeConstraint", { MaxSize = Vector2.new(maxWidth(), math.huge), Parent = label })
        limits[msg] = limit
        bubbles[msg] = { Line = line, Label = label }
        empty.Visible = false
        follow()
    end

    local function removeBubble(msg)
        local b = bubbles[msg]
        if b then b.Line:Destroy() end
        bubbles[msg], limits[msg] = nil, nil
        empty.Visible = next(bubbles) == nil
    end

    for _, msg in self.Value do addBubble(msg) end
    empty.Visible = #self.Value == 0
    maid:Give(box:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        local width = maxWidth()
        for _, limit in limits do limit.MaxSize = Vector2.new(width, math.huge) end
    end))

    -- status line (animated dots) while busy
    local status = Util.Label({
        Text = "",
        TextSize = 10,
        Color = "TextMuted",
        TextTruncate = Enum.TextTruncate.AtEnd,
        Size = UDim2.new(1, 0, 0, 12),
        Visible = false,
        LayoutOrder = 3,
        Parent = frame,
    })

    -- message box + send / stop
    local inputRow = Util.New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 30),
        LayoutOrder = 4,
        Parent = frame,
    })
    local field, api = Row.Field(inputRow, { Size = UDim2.new(1, -36, 1, 0) })
    local textBox = Util.New("TextBox", {
        Size = UDim2.new(1, -16, 1, 0),
        Position = UDim2.fromOffset(8, 0),
        Text = "",
        PlaceholderText = self.Def.Placeholder or "Message",
        TextSize = 12,
        ClearTextOnFocus = false,
        ClipsDescendants = true,
        Theme = { TextColor3 = "Text", PlaceholderColor3 = "TextMuted", FontFace = Theme.Font(Enum.FontWeight.Medium) },
        Parent = field,
    })
    local hover = false
    local send = Util.New("ImageButton", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 0, 0, 0),
        Size = UDim2.fromOffset(30, 30),
        BackgroundTransparency = 0,
        Theme = {
            BackgroundColor3 = function(t) return hover and t.AccentAlt or t.Accent end,
            ImageColor3 = "OnAccent",
        },
        Parent = inputRow,
    })
    Util.Corner(6, send)
    local glyph = Util.New("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(14, 14),
        Image = Util.IconId("send") or "",
        Theme = { ImageColor3 = "OnAccent" },
        Parent = send,
    })
    Util.Hover(send, function(on) hover = on; Theme.Refresh(send, 0.12) end)
    maid:Give(Tooltip.Attach(send, function() return self.Busy and "Stop" or "Send" end))

    local dots = 0
    local function paintBusy()
        glyph.Image = Util.IconId(self.Busy and "square" or "send") or ""
        status.Visible = self.Busy
        status.Text = self.Busy and ((self.Status or "Thinking") .. string.rep(".", dots % 4)) or ""
    end
    paintBusy()
    local ticker = task.spawn(function()
        while true do
            task.wait(0.4)
            if self.Busy then
                dots += 1
                paintBusy()
            end
        end
    end)
    maid:Give(function() task.cancel(ticker) end)

    local function submit()
        if self:_send(textBox.Text) then textBox.Text = "" end
    end
    textBox.Focused:Connect(function() api.SetFocused(true) end)
    textBox.FocusLost:Connect(function(enter)
        api.SetFocused(false)
        if enter then submit() end
    end)
    send.MouseButton1Click:Connect(function()
        if self.Busy then
            Util.Safe(self.Def.OnStop)
        else
            submit()
        end
    end)

    maid:Give(self.Changed:Connect(function(what, msg)
        if what == "Add" then
            addBubble(msg)
        elseif what == "Set" then
            local b = bubbles[msg]
            if b then b.Label.Text = msg.Text; follow() end
        elseif what == "Remove" then
            removeBubble(msg)
        elseif what == "Clear" then
            for m in table.clone(bubbles) do removeBubble(m) end
        end
    end))
    maid:Give(self.StateChanged:Connect(function(what)
        if what == "Busy" then
            paintBusy()
        elseif what == "Visible" then
            frame.Visible = self:Shown()
        end
    end))
    return frame
end

return Chat
