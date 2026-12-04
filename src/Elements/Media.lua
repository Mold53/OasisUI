local import = ...
local Base = import("Elements/Base")
local Util = import("Core/Util")
local Theme = import("Core/Theme")
local Services = import("Core/Services")
local Tooltip = import("Components/Tooltip")

-- now playing: cover, title, subtitle, level bars, the current and next lyric line, a seek bar with times, play
-- controls and toggles. def: Toggles (default { "Shuffle", "Repeat", "Like" }), Visualizer (default true), Lyrics
-- (default true), Controls (default true), Empty (subtitle while nothing plays), OnPlay(playing), OnPrevious(),
-- OnNext(), OnSeek(seconds), OnShuffle(on), OnRepeat("Off" | "All" | "One"), OnLike(on), Actions = { { Icon,
-- Tooltip, Side ("Left": before shuffle, else after the toggles), Callback(button), Active() -> bool (accent while
-- true), Visible() -> bool } }. Play stays in the middle whatever each side holds.
-- Set(state) merges any of Image, Title, Subtitle, Source, Duration, Position, Playing, Shuffle, Repeat, Liked, Lyric,
-- NextLyric, HasLyrics (the lyric block stays while true, dots between lines); SetPosition(seconds) and
-- SetLevel(0..1) are cheap enough for every frame; SetLyric(line, next) slides the new line in; Refresh() repaints
-- the action buttons
local Media = Base.Class("Media")

local BARS = 18
local REPEAT_NEXT = { Off = "All", All = "One", One = "Off" }
local LYRIC_H, NEXT_H = 32, 14                     -- the lyric block: two rows for the line, one for the next
local GAP = "• • •"                                -- a pause between lyric lines

function Media.new(container, def)
    local self = setmetatable({}, Media)
    Base.Init(self, container, def)
    self.Value = { Position = 0, Duration = 0, Playing = false, Shuffle = false, Repeat = "Off", Liked = false }
    self.Level = 0
    self.NoSave = true
    return self
end

function Media:Get() return table.clone(self.Value) end

function Media:Set(state)
    for key, value in type(state) == "table" and state or {} do self.Value[key] = value end
    self.Changed:Fire("State")
end

function Media:SetPosition(seconds)
    self.Value.Position = seconds or 0
    self.Changed:Fire("Position")
end

function Media:SetLevel(level)
    self.Level = math.clamp(level or 0, 0, 1)
    self.Changed:Fire("Level")
end

function Media:SetLyric(line, nextLine)
    self.Value.Lyric, self.Value.NextLyric = line, nextLine
    self.Changed:Fire("Lyric")
end

function Media:Refresh()
    self.Changed:Fire("State")
end

local function clock(seconds)
    seconds = math.max(0, math.floor(seconds or 0))
    return ("%d:%02d"):format(seconds // 60, seconds % 60)
end

function Media:Render(parent, maid)
    local def = self.Def
    local frame = maid:Give(Util.New("Frame", {
        Name = "Media",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Visible = self:Shown(),
        Parent = parent,
    }))
    Util.List(frame, 8)

    -- ── cover + text + bars ──
    local top = Util.New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 56), LayoutOrder = 1, Parent = frame })
    local cover = Util.New("ImageLabel", {
        Size = UDim2.fromOffset(56, 56),
        ScaleType = Enum.ScaleType.Crop,
        BackgroundTransparency = 0,
        Theme = { BackgroundColor3 = "Elevated" },
        Parent = top,
    })
    Util.Corner(8, cover)
    Util.Stroke(cover)
    local placeholder = Util.Icon("music", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(22, 22), Color = "TextMuted", Parent = cover })
    local info = Util.New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(66, 0), Size = UDim2.new(1, -66, 1, 0), Parent = top })
    Util.List(info, 1, nil, nil, Enum.VerticalAlignment.Center)
    local title = Util.Label({ TextSize = 13, Weight = Enum.FontWeight.SemiBold, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, 0, 0, 17), LayoutOrder = 1, Parent = info })
    local subtitle = Util.Label({ TextSize = 11, Color = "TextDim", TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, 0, 0, 14), LayoutOrder = 2, Parent = info })
    local barsFrame = Util.New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 3, Parent = info })
    Util.List(barsFrame, 2, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Bottom)
    local source = Util.Label({ TextSize = 9, Color = "TextMuted", Weight = Enum.FontWeight.Medium, Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = BARS + 1, Parent = barsFrame })
    Util.Padding(source, 0, 0, 0, 6)
    local bars, heights = {}, {}
    if def.Visualizer ~= false then
        for i = 1, BARS do
            local bar = Util.New("Frame", { Size = UDim2.fromOffset(3, 2), LayoutOrder = i, Theme = { BackgroundColor3 = "Accent" }, Parent = barsFrame })
            Util.Corner(UDim.new(1, 0), bar)
            bars[i], heights[i] = bar, 2
        end
    end

    -- ── lyrics: a block of fixed height so the seek bar never moves; a long line shrinks to fit two rows ──
    local lyricBox = Util.New("Frame", { BackgroundTransparency = 1, ClipsDescendants = true, Visible = false, Size = UDim2.new(1, 0, 0, LYRIC_H + NEXT_H + 2), LayoutOrder = 2, Parent = frame })
    local function lineLabel()
        local label = Util.Label({ TextSize = 13, Weight = Enum.FontWeight.SemiBold, TextScaled = true, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 1, Size = UDim2.new(1, 0, 0, LYRIC_H), Parent = lyricBox })
        Util.New("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 9, Parent = label })
        return label
    end
    local lineLabels, front = { lineLabel(), lineLabel() }, 1   -- the line on screen and the one sliding out
    local nextLyric = Util.Label({ TextSize = 11, Color = "TextMuted", TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, LYRIC_H + 2), Size = UDim2.new(1, 0, 0, NEXT_H), Parent = lyricBox })

    -- ── seek bar ──
    local seek = Util.New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 14), LayoutOrder = 4, Parent = frame })
    local leftTime = Util.Label({ TextSize = 10, Color = "TextMuted", Size = UDim2.new(0, 34, 1, 0), Parent = seek })
    local rightTime = Util.Label({ TextSize = 10, Color = "TextMuted", TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 34, 1, 0), Parent = seek })
    local track = Util.New("TextButton", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 38, 0.5, 0),
        Size = UDim2.new(1, -76, 0, 4),
        BackgroundTransparency = 0,
        Theme = { BackgroundColor3 = "Elevated" },
        Parent = seek,
    })
    Util.Corner(UDim.new(1, 0), track)
    local fill = Util.New("Frame", { Size = UDim2.fromScale(0, 1), Theme = { BackgroundColor3 = "Accent" }, Parent = track })
    Util.Corner(UDim.new(1, 0), fill)
    local knob = Util.New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(10, 10), Visible = false, Theme = { BackgroundColor3 = "Text" }, Parent = track })
    Util.Corner(UDim.new(1, 0), knob)

    -- ── controls: play in the middle, the other buttons in a group on each side of it ──
    local controls = Util.New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = 5, Visible = def.Controls ~= false, Parent = frame })
    local function side(right)
        local holder = Util.New("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(right and 0 or 1, 0.5),
            Position = UDim2.new(0.5, right and 26 or -26, 0.5, 0),
            Size = UDim2.fromOffset(0, 32),
            AutomaticSize = Enum.AutomaticSize.X,
            Parent = controls,
        })
        Util.List(holder, 10, Enum.FillDirection.Horizontal, right and Enum.HorizontalAlignment.Left or Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)
        return holder
    end
    local leftSide, rightSide = side(false), side(true)
    local toggles = {}
    for _, name in def.Toggles or { "Shuffle", "Repeat", "Like" } do toggles[name] = true end
    local leftActions = 0
    for _, action in def.Actions or {} do
        if action.Side == "Left" then leftActions += 1 end
    end

    local function iconButton(icon, order, size, tip, activeFn, parent)
        local hover = false
        local button = Util.New("ImageButton", {
            Size = UDim2.fromOffset(size, size),
            Image = Util.IconId(icon) or "",
            LayoutOrder = order,
            Theme = {
                ImageColor3 = function(t)
                    if activeFn and activeFn() then return t.Accent end
                    return hover and t.Text or t.TextDim
                end,
            },
            Parent = parent or rightSide,
        })
        Util.Hover(button, function(on) hover = on; Theme.Refresh(button, 0.1) end)
        if tip then maid:Give(Tooltip.Attach(button, tip)) end
        return button
    end
    local state = self.Value
    local shuffle = toggles.Shuffle and iconButton("shuffle", leftActions + 1, 16, "Shuffle", function() return state.Shuffle end, leftSide)
    local prev = iconButton("skip-back", leftActions + 2, 18, "Previous", nil, leftSide)
    local playHover = false
    local play = Util.New("ImageButton", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(32, 32),
        BackgroundTransparency = 0,
        Theme = { BackgroundColor3 = function(t) return playHover and t.AccentAlt or t.Accent end },
        Parent = controls,
    })
    Util.Corner(UDim.new(1, 0), play)
    local playGlyph = Util.New("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(15, 15), Theme = { ImageColor3 = "OnAccent" }, Parent = play })
    Util.Hover(play, function(on) playHover = on; Theme.Refresh(play, 0.1) end)
    local nextButton = iconButton("skip-forward", 1, 18, "Next")
    local repeatButton = toggles.Repeat and iconButton("repeat", 2, 16, function() return "Repeat: " .. tostring(state.Repeat) end, function() return state.Repeat ~= "Off" end)
    local like = toggles.Like and iconButton("heart", 3, 16, function() return state.Liked and "Liked" or "Like" end, function() return state.Liked end)
    local actions, leftAt = {}, 0
    for i, action in def.Actions or {} do
        local left = action.Side == "Left"
        if left then leftAt += 1 end
        local button = iconButton(action.Icon, left and leftAt or 3 + i, 16, action.Tooltip,
            function() return action.Active ~= nil and action.Active() == true end, left and leftSide or rightSide)
        button.MouseButton1Click:Connect(function()
            if not self.Locked then Util.Safe(action.Callback, button) end
        end)
        actions[#actions + 1] = { Action = action, Button = button }
    end

    -- ── paint ──
    local dragging, dragFraction = false, 0
    local function paintPosition()
        local duration = state.Duration or 0
        local fraction = dragging and dragFraction or (duration > 0 and math.clamp((state.Position or 0) / duration, 0, 1) or 0)
        fill.Size = UDim2.fromScale(fraction, 1)
        knob.Position = UDim2.fromScale(fraction, 0.5)
        leftTime.Text = clock(dragging and dragFraction * duration or state.Position)
        rightTime.Text = duration > 0 and clock(duration) or "--:--"
    end
    -- a new line slides in from below while the last one slides out on top; a gap between lines shows dots
    local shownLine = nil
    local function paintLyric(animate)
        local line = state.Lyric ~= nil and state.Lyric ~= "" and state.Lyric or nil
        local on = def.Lyrics ~= false and (state.HasLyrics == true or line ~= nil)
        lyricBox.Visible = on
        if not on then
            shownLine = nil
            return
        end
        local text = line or GAP
        local nextText = state.NextLyric or ""
        if nextLyric.Text ~= nextText then
            nextLyric.Text = nextText
            if animate then
                nextLyric.TextTransparency = 1
                Util.Tween(nextLyric, 0.35, { TextTransparency = 0 })
            end
        end
        if text == shownLine then return end
        shownLine = text
        local old, new = lineLabels[front], lineLabels[3 - front]
        front = 3 - front
        new.Text = text
        if animate then
            new.Position, new.TextTransparency = UDim2.fromOffset(0, 12), 1
            Util.Tween(new, 0.3, { Position = UDim2.fromOffset(0, 0), TextTransparency = 0 })
            Util.Tween(old, 0.25, { Position = UDim2.fromOffset(0, -12), TextTransparency = 1 })
        else
            new.Position, new.TextTransparency = UDim2.fromOffset(0, 0), 0
            old.TextTransparency = 1
        end
    end
    local function paint()
        local playing = state.Title ~= nil and state.Title ~= ""
        cover.Image = state.Image or ""
        placeholder.Visible = (state.Image or "") == ""
        title.Text = playing and state.Title or "Nothing playing"
        subtitle.Text = playing and (state.Subtitle or "") or (def.Empty or "")
        source.Text = state.Source and string.upper(tostring(state.Source)) or ""
        playGlyph.Image = Util.IconId(state.Playing and "pause" or "play") or ""
        if repeatButton then repeatButton.Image = Util.IconId(state.Repeat == "One" and "repeat-1" or "repeat") or "" end
        for _, b in { shuffle, repeatButton, like } do
            if b then Theme.Refresh(b, 0.1) end
        end
        for _, a in actions do
            a.Button.Visible = not a.Action.Visible or a.Action.Visible() ~= false
            Theme.Refresh(a.Button, 0.1)
        end
        paintPosition()
        paintLyric()
    end
    paint()

    local function paintLevel()
        if #bars == 0 then return end
        local level, now = self.Level, os.clock()
        for i, bar in bars do
            local wobble = (math.noise(i * 0.43, now * 2.6) + 0.5)
            local target = 2 + 14 * math.clamp(level * (0.35 + wobble * 0.9), 0, 1)
            if not state.Playing then target = 2 end
            heights[i] += (target - heights[i]) * 0.35
            bar.Size = UDim2.fromOffset(3, math.floor(heights[i] + 0.5))
        end
    end

    -- ── input ──
    local function fractionAt(x)
        local left, width = track.AbsolutePosition.X, math.max(track.AbsoluteSize.X, 1)
        return math.clamp((x - left) / width, 0, 1)
    end
    track.InputBegan:Connect(function(input)
        if self.Locked or (state.Duration or 0) <= 0 then return end
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
        dragging, dragFraction = true, fractionAt(input.Position.X)
        knob.Visible = true
        paintPosition()
    end)
    maid:Give(Services.UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragFraction = fractionAt(input.Position.X)
            paintPosition()
        end
    end))
    maid:Give(Services.UserInputService.InputEnded:Connect(function(input)
        if not dragging then return end
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
        dragging = false
        knob.Visible = false
        local seconds = dragFraction * (state.Duration or 0)
        state.Position = seconds
        paintPosition()
        Util.Safe(def.OnSeek, seconds)
    end))
    Util.Hover(track, function(on) knob.Visible = on or dragging end)

    play.MouseButton1Click:Connect(function()
        if self.Locked then return end
        Util.Safe(def.OnPlay, not state.Playing)
    end)
    prev.MouseButton1Click:Connect(function() if not self.Locked then Util.Safe(def.OnPrevious) end end)
    nextButton.MouseButton1Click:Connect(function() if not self.Locked then Util.Safe(def.OnNext) end end)
    if shuffle then shuffle.MouseButton1Click:Connect(function() if not self.Locked then Util.Safe(def.OnShuffle, not state.Shuffle) end end) end
    if repeatButton then repeatButton.MouseButton1Click:Connect(function() if not self.Locked then Util.Safe(def.OnRepeat, REPEAT_NEXT[state.Repeat] or "Off") end end) end
    if like then like.MouseButton1Click:Connect(function() if not self.Locked then Util.Safe(def.OnLike, not state.Liked) end end) end

    maid:Give(self.Changed:Connect(function(what)
        if what == "Level" then
            paintLevel()
        elseif what == "Position" then
            paintPosition()
        elseif what == "Lyric" then
            paintLyric(true)
        else
            paint()
        end
    end))
    maid:Give(self.StateChanged:Connect(function(what)
        if what == "Visible" then frame.Visible = self:Shown() end
    end))
    return frame
end

return Media
