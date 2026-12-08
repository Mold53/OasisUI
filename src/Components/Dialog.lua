local import = ...
local Services = import("Core/Services")
local Util = import("Core/Util")
local Theme = import("Core/Theme")
local Maid = import("Core/Maid")
local TextArea = import("Components/TextArea")
local Widgets = import("Components/Widgets")

-- modal over a window; a button callback returning false keeps the dialog open
local Dialog = {}

local STYLES = {
    Primary   = { Bg = "Accent", Text = "OnAccent" },
    Secondary = { Bg = "ElevatedHover", Text = "Text" },
    Danger    = { Bg = "Danger", Text = "OnAccent" },
}

-- options: Title, Content, Icon, Width, OnClose,
--          Input = { Placeholder, Default, Multiline, Height, Monospace, ReadOnly },
--          Inputs = { { Title, Placeholder, Default, MaxLength, ReadOnly, Changed(text, dialog) }, ... } (one-line fields;
--                   an entry that is a list of fields puts them side by side, numbered left to right),
--          Options = { Title, Values, Default, MaxVisible, Empty, Callback(value, dialog) } (a pick list, one or none),
--          Toggles = { { Title, Default, Callback(on, dialog) }, ... } (switch rows),
--          Buttons = { { Title, Style, Callback(text, dialog) } }: text is the first field's;
--          dialog:GetValue(i) / SetValue(i, text), GetOption() / SetOption(value), GetToggle(i) / SetToggle(i, on),
--          SetError(text), Close()
function Dialog.Open(root, options)
    local maid = Maid.new()
    local handle = {}
    local closed = false

    local shade = maid:Give(Util.New("TextButton", {
        Name = "Shade",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 1,
        ZIndex = 80,
        Parent = root,
    }))
    Util.Corner("Radius", shade)

    -- never wider or taller than the window it covers
    local inner = root.AbsoluteSize / math.max(Util.ScaleOf(root), 0.01)
    local card = Util.New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(math.min(options.Width or 340, inner.X - 24), 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        ZIndex = 81,
        Theme = { BackgroundColor3 = "Elevated" },
        Parent = shade,
    })
    Util.Corner("Radius", card)
    Util.Stroke(card)
    Util.Padding(card, 16)
    Util.List(card, 10)
    local scale = Util.New("UIScale", { Scale = 0.94, Parent = card })

    local head = Util.New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = 1, ZIndex = 82, Parent = card })
    local titleX = 0
    if options.Icon then
        Util.Icon(options.Icon, { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(0, 1), Color = "Accent", ZIndex = 83, Parent = head })
        titleX = 26
    end
    Util.Label({
        Text = options.Title or "Dialog",
        TextSize = 15,
        Weight = Enum.FontWeight.SemiBold,
        Size = UDim2.new(1, -titleX, 1, 0),
        Position = UDim2.fromOffset(titleX, 0),
        ZIndex = 83,
        Parent = head,
    })

    if options.Content then
        Util.Label({
            Text = options.Content,
            TextSize = 12,
            Color = "TextDim",
            RichText = true,
            TextWrapped = true,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 2,
            ZIndex = 82,
            Parent = card,
        })
    end

    -- text fields: Input (one, may be multiline) or Inputs (several single-line ones, each with an optional Title,
    -- a list of them in one row)
    local entries = options.Inputs or (options.Input and { options.Input }) or {}
    local specs, boxes, written = {}, {}, {}     -- every field in reading order; written: box -> text SetValue put there
    local fields = #entries > 0 and Util.New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = 3,
        ZIndex = 82,
        Parent = card,
    }) or nil
    if fields then Util.List(fields, 8) end
    local function addField(input, parent, order)
        local index = #specs + 1
        specs[index] = input
        local multiline = input.Multiline == true and options.Inputs == nil
        local height = multiline and math.min(input.Height or 160, inner.Y - 170) or 30
        local holder = parent
        if input.Title then
            holder = Util.New("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                LayoutOrder = order,
                ZIndex = 82,
                Parent = parent,
            })
            Util.List(holder, 4)
            Util.Label({
                Text = input.Title,
                TextSize = 11,
                Color = "TextDim",
                Weight = Enum.FontWeight.Medium,
                Size = UDim2.new(1, 0, 0, 14),
                LayoutOrder = 1,
                ZIndex = 82,
                Parent = holder,
            })
        end
        local field = Util.New("Frame", {
            Size = UDim2.new(1, 0, 0, height),
            LayoutOrder = input.Title and 2 or order,
            ZIndex = 82,
            Theme = { BackgroundColor3 = "Surface" },
            Parent = holder,
        })
        Util.Corner("ElementRadius", field)
        local stroke = Util.Stroke(field)
        local font = input.Monospace and function() return Font.new("rbxasset://fonts/families/RobotoMono.json") end
            or Theme.Font(Enum.FontWeight.Medium)
        local box
        if multiline then
            -- long text scrolls inside the field and follows the caret
            local _
            _, box = TextArea.new({
                Size = UDim2.new(1, -4, 1, -4),
                Position = UDim2.fromOffset(2, 2),
                ZIndex = 83,
                Parent = field,
                Box = {
                    Text = input.Default or "",
                    PlaceholderText = input.Placeholder or "",
                    TextSize = 12,
                    TextEditable = input.ReadOnly ~= true,
                    ClearTextOnFocus = false,
                    Theme = { TextColor3 = input.ReadOnly and "TextDim" or "Text", PlaceholderColor3 = "TextMuted", FontFace = font },
                },
            })
        else
            box = Util.New("TextBox", {
                Size = UDim2.new(1, -20, 1, 0),
                Position = UDim2.fromOffset(10, 0),
                Text = input.Default or "",
                PlaceholderText = input.Placeholder or "",
                TextSize = 12,
                TextEditable = input.ReadOnly ~= true,
                TextYAlignment = Enum.TextYAlignment.Center,
                ClipsDescendants = true,
                ZIndex = 84,
                Theme = { TextColor3 = input.ReadOnly and "TextDim" or "Text", PlaceholderColor3 = "TextMuted", FontFace = font },
                Parent = field,
            })
            -- MaxLength cuts, a typed tab never stays in a one-line field
            box:GetPropertyChangedSignal("Text"):Connect(function()
                local text = box.Text:gsub("\t", "")
                if input.MaxLength and #text > input.MaxLength then text = text:sub(1, input.MaxLength) end
                if text ~= box.Text then box.Text = text; return end
                if written[box] == text then written[box] = nil; return end
                if input.Changed then Util.Safe(input.Changed, text, handle) end
            end)
        end
        box.Focused:Connect(function() Theme.Bind(stroke, { Color = "Accent" }) end)
        box.FocusLost:Connect(function() Theme.Bind(stroke, { Color = "Stroke" }) end)
        boxes[index] = box
    end
    -- a row splits its width evenly, 8 px apart
    for order, entry in entries do
        if type(entry[1]) == "table" then
            local line = Util.New("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                LayoutOrder = order,
                ZIndex = 82,
                Parent = fields,
            })
            Util.List(line, 8, Enum.FillDirection.Horizontal)
            for i, input in entry do
                local cell = Util.New("Frame", {
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1 / #entry, -8 * (#entry - 1) / #entry, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    LayoutOrder = i,
                    ZIndex = 82,
                    Parent = line,
                })
                addField(input, cell, 1)
            end
        else
            addField(entry, fields, order)
        end
    end
    local box = boxes[1]
    handle.Input = box

    -- Options: a pick list, one row selected or none; a second click on the selected row clears it
    local pick = options.Options
    local chosen, rows = nil, {}
    if pick then
        chosen = pick.Default
        local block = Util.New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 4,
            ZIndex = 82,
            Parent = card,
        })
        Util.List(block, 4)
        if pick.Title then
            Util.Label({
                Text = pick.Title,
                TextSize = 11,
                Color = "TextDim",
                Weight = Enum.FontWeight.Medium,
                Size = UDim2.new(1, 0, 0, 14),
                LayoutOrder = 1,
                ZIndex = 82,
                Parent = block,
            })
        end
        local values = pick.Values or {}
        local ROW = 26
        local list = Util.New("ScrollingFrame", {
            Size = UDim2.new(1, 0, 0, math.max(1, math.min(#values, pick.MaxVisible or 5)) * (ROW + 2) + 6),
            ScrollBarThickness = 3,
            AutomaticCanvasSize = Enum.AutomaticSize.None,
            LayoutOrder = 2,
            ZIndex = 82,
            BackgroundTransparency = 0,
            Theme = { BackgroundColor3 = "Surface", ScrollBarImageColor3 = "TextMuted" },
            Parent = block,
        })
        Util.Corner("ElementRadius", list)
        Util.Stroke(list)
        Util.Padding(list, 3, 3, 3, 3)
        Util.AutoCanvas(list, Util.List(list, 2))
        if #values == 0 then
            Util.Label({
                Text = pick.Empty or "Nothing to pick.",
                TextSize = 12,
                Color = "TextMuted",
                Size = UDim2.new(1, 0, 0, ROW),
                TextXAlignment = Enum.TextXAlignment.Center,
                ZIndex = 83,
                Parent = list,
            })
        end
        for index, raw in values do
            local option = type(raw) == "table" and raw or { Title = tostring(raw), Value = raw }
            local value = option.Value
            if value == nil then value = option.Title end
            local entry = { Value = value, Hover = false }
            local button = Util.New("TextButton", {
                Size = UDim2.new(1, -4, 0, ROW),
                LayoutOrder = index,
                ZIndex = 83,
                Theme = {
                    BackgroundColor3 = "ElevatedHover",
                    BackgroundTransparency = function() return entry.Hover and 0 or (chosen == value and 0.55 or 1) end,
                },
                Parent = list,
            })
            Util.Corner(5, button)
            local mark = Util.Icon("check", {
                Size = UDim2.fromOffset(12, 12),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(13, ROW / 2),
                ZIndex = 84,
                Theme = { ImageColor3 = "Accent", ImageTransparency = function() return chosen == value and 0 or 1 end },
                Parent = button,
            })
            local x = 26
            if option.Icon then
                Util.Icon(option.Icon, { Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(x, 6), Color = "TextDim", ZIndex = 84, Parent = button })
                x += 20
            end
            local label = Util.Label({
                Text = option.Title,
                TextSize = 12,
                Weight = Enum.FontWeight.Medium,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Size = UDim2.new(1, -x - 6, 1, 0),
                Position = UDim2.fromOffset(x, 0),
                ZIndex = 84,
                Theme = { TextColor3 = function(t) return chosen == value and t.Text or t.TextDim end },
                Parent = button,
            })
            entry.Paint = function()
                Theme.Refresh(button, 0.1)
                Theme.Refresh(mark, 0.1)
                Theme.Refresh(label, 0.1)
            end
            Util.Hover(button, function(on) entry.Hover = on; Theme.Refresh(button, 0.1) end)
            button.MouseButton1Click:Connect(function()
                handle:SetOption(chosen ~= value and value or nil)
                if pick.Callback then Util.Safe(pick.Callback, chosen, handle) end
            end)
            rows[#rows + 1] = entry
        end
    end

    -- Toggles: one switch row each, a click anywhere on the row flips it
    local switches = {}                          -- { On, Paint } per toggle, in order
    if options.Toggles and #options.Toggles > 0 then
        local block = Util.New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 5,
            ZIndex = 82,
            Parent = card,
        })
        Util.List(block, 6)
        for index, spec in options.Toggles do
            local entry = { On = spec.Default == true, Hover = false }
            local button = Util.New("TextButton", {
                Size = UDim2.new(1, 0, 0, 30),
                LayoutOrder = index,
                ZIndex = 82,
                Theme = { BackgroundColor3 = function(t) return entry.Hover and t.ElevatedHover or t.Surface end },
                Parent = block,
            })
            Util.Corner("ElementRadius", button)
            Util.Stroke(button)
            Util.Label({
                Text = spec.Title or "",
                TextSize = 12,
                Weight = Enum.FontWeight.Medium,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Size = UDim2.new(1, -60, 1, 0),
                Position = UDim2.fromOffset(10, 0),
                ZIndex = 83,
                Parent = button,
            })
            local track, paint = Widgets.Switch(button, { Position = UDim2.new(1, -10, 0.5, 0) })
            track.ZIndex = 83
            for _, child in track:GetChildren() do
                if child:IsA("GuiObject") then child.ZIndex = 84 end
            end
            paint(entry.On, false)
            entry.Paint = paint
            Util.Hover(button, function(on) entry.Hover = on; Theme.Refresh(button, 0.1) end)
            button.MouseButton1Click:Connect(function()
                handle:SetToggle(index, not entry.On)
                if spec.Callback then Util.Safe(spec.Callback, entry.On, handle) end
            end)
            switches[index] = entry
        end
    end

    -- the text of input i (1 = the first), set without its Changed callback
    function handle:GetValue(index)
        local b = boxes[index or 1]
        return b and b.Text or nil
    end

    function handle:SetValue(index, text)
        local b = boxes[index or 1]
        if not b or b.Text == (text or "") then return end
        written[b] = text or ""
        b.Text = text or ""
    end

    -- the picked option's value, nil when none; SetOption runs no callback
    function handle:GetOption() return chosen end

    function handle:SetOption(value)
        chosen = value
        for _, entry in rows do entry.Paint() end
    end

    -- toggle i's state (1 = the first); SetToggle runs no callback
    function handle:GetToggle(index)
        local entry = switches[index or 1]
        return entry ~= nil and entry.On
    end

    function handle:SetToggle(index, on)
        local entry = switches[index or 1]
        if not entry or entry.On == (on == true) then return end
        entry.On = on == true
        entry.Paint(entry.On, true)
    end

    local errorLabel = Util.Label({
        Text = "",
        TextSize = 11,
        Color = "Danger",
        Visible = false,
        Size = UDim2.new(1, 0, 0, 14),
        LayoutOrder = 6,
        ZIndex = 82,
        Parent = card,
    })

    local row = Util.New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 7, ZIndex = 82, Parent = card })
    Util.List(row, 8, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right)

    function handle:Close()
        if closed then return end
        closed = true
        Util.Tween(shade, 0.15, { BackgroundTransparency = 1 })
        Util.Tween(scale, 0.15, { Scale = 0.94 })
        task.delay(0.16 / math.max(Theme.Current.AnimSpeed or 1, 0.05), function() maid:Clean() end)
        Util.Safe(options.OnClose)
    end

    function handle:SetError(text)
        errorLabel.Text = text or ""
        errorLabel.Visible = text ~= nil and text ~= ""
    end

    local buttons = options.Buttons or { { Title = "OK", Style = "Primary" } }
    local submit, primary = nil, false
    for index, spec in buttons do
        local style = STYLES[spec.Style or (index == #buttons and "Primary" or "Secondary")] or STYLES.Secondary
        local state = { Hover = false }
        local button = Util.New("TextButton", {
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(72, 30),
            Text = spec.Title or "OK",
            TextSize = 12,
            LayoutOrder = index,
            ZIndex = 83,
            Theme = {
                BackgroundColor3 = function(t) return state.Hover and t[style.Bg]:Lerp(t.Text, 0.1) or t[style.Bg] end,
                TextColor3 = style.Text,
                FontFace = Theme.Font(Enum.FontWeight.SemiBold),
            },
            Parent = row,
        })
        Util.Corner("ElementRadius", button)
        Util.Padding(button, 0, 14, 0, 14)
        Util.Feedback(button, state)
        local function press()
            if closed then return end
            local keep = false
            if spec.Callback then
                keep = Util.Safe(spec.Callback, box and box.Text or nil, handle) == false
            end
            if not keep then handle:Close() end
        end
        button.MouseButton1Click:Connect(press)
        -- Enter presses the primary button, else the last danger one
        if style == STYLES.Primary then
            submit, primary = press, true
        elseif style == STYLES.Danger and not primary then
            submit = press
        end
    end
    -- Enter in a text field presses it
    for _, b in boxes do
        b.FocusLost:Connect(function(enter)
            if enter and submit then submit() end
        end)
    end

    maid:Give(Services.UserInputService.InputBegan:Connect(function(input)
        if input.KeyCode == Enum.KeyCode.Escape then
            handle:Close()
        elseif input.KeyCode == Enum.KeyCode.Tab and #boxes > 1 then
            -- Tab moves to the next field, Shift+Tab back
            for index, b in boxes do
                if b:IsFocused() then
                    local back = Services.UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
                        or Services.UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
                    local nextBox = boxes[(index + (back and -2 or 0)) % #boxes + 1]
                    task.defer(function() nextBox:CaptureFocus() end)
                    break
                end
            end
        end
    end))

    Util.Tween(shade, 0.18, { BackgroundTransparency = 0.45 })
    Util.Tween(scale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
    -- touch: no keyboard popping up by itself, a tap on the field focuses it
    local first = nil
    for index, b in boxes do
        if not first and specs[index].ReadOnly ~= true then first = b end
    end
    if first and not Util.Touch() then task.defer(function() first:CaptureFocus() end) end
    return handle
end

return Dialog
