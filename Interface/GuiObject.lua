local Vector2 = require("Utility.Vector2")
local Color3 = require("Utility.Color3")
local UDim2 = require("Utility.UDim2")

local GuiObject = {}
GuiObject.__index = GuiObject

function GuiObject.new()
    local ui = {}

    ui.AnchorPoint = Vector2.new(0, 0)
    ui.BackgroundColor3 = Color3.new(255, 255, 255, 1)
    ui.Size = UDim2.new(0, 0, 0, 0)
    ui.Position = UDim2.new(0, 0, 0, 0)
    ui.Rotation = 0
    ui.Visible = true
    ui.ZIndex = 0
    ui.Rounding = 0

    ui.Parent = nil

    setmetatable(ui, GuiObject)
    return ui
end

function GuiObject:Render()
    local sizeOffsetX = self.Size:ToOffset().X.Offset
    local sizeOffsetY = self.Size:ToOffset().Y.Offset
    local anchor = self.AnchorPoint

    local leftX = -sizeOffsetX * anchor.X
    local rightX = sizeOffsetX * (1 - anchor.X)
    local topY = sizeOffsetY * anchor.Y
    local bottomY = sizeOffsetY * (1 - anchor.Y)

    local temp = {}
    local vertices = {}

    if self.Rounding == 0 then
        table.insert(temp, UDim2.fromOffset(leftX, bottomY):ToVertex(self))
        table.insert(temp, UDim2.fromOffset(leftX, topY):ToVertex(self))
        table.insert(temp, UDim2.fromOffset(rightX, topY):ToVertex(self))
        table.insert(temp, UDim2.fromOffset(rightX, bottomY):ToVertex(self))

        for i, v in pairs(temp) do
            for i, x in pairs(v) do
                table.insert(vertices, x)
            end
        end

        love.graphics.setColor(unpack(self.BackgroundColor3))
        love.graphics.polygon("fill", vertices)
        love.graphics.polygon("line", vertices)

        return
    end

    local circleRadius
    local circlePositions = {}

    circleRadius = sizeOffsetX > sizeOffsetY and sizeOffsetY * self.Rounding or sizeOffsetX * self.Rounding

    table.insert(circlePositions, UDim2.fromOffset(leftX + circleRadius, bottomY - circleRadius):ToVertex(self))
    table.insert(circlePositions, UDim2.fromOffset(rightX - circleRadius, bottomY - circleRadius):ToVertex(self))
    table.insert(circlePositions, UDim2.fromOffset(leftX + circleRadius, -topY + circleRadius):ToVertex(self))
    table.insert(circlePositions, UDim2.fromOffset(rightX - circleRadius, -topY + circleRadius):ToVertex(self))

    table.insert(temp, UDim2.fromOffset(leftX + circleRadius, bottomY):ToVertex(self))
    table.insert(temp, UDim2.fromOffset(leftX, bottomY - circleRadius):ToVertex(self))

    table.insert(temp, UDim2.fromOffset(leftX, topY + circleRadius):ToVertex(self))
    table.insert(temp, UDim2.fromOffset(leftX + circleRadius, topY):ToVertex(self))

    table.insert(temp, UDim2.fromOffset(rightX - circleRadius, topY):ToVertex(self))
    table.insert(temp, UDim2.fromOffset(rightX, topY + circleRadius):ToVertex(self))

    table.insert(temp, UDim2.fromOffset(rightX, bottomY - circleRadius):ToVertex(self))
    table.insert(temp, UDim2.fromOffset(rightX - circleRadius, bottomY):ToVertex(self))

    for i, v in pairs(temp) do
        for i, x in pairs(v) do
            table.insert(vertices, x)
        end
    end

    love.graphics.setColor(self.BackgroundColor3.R, self.BackgroundColor3.G, self.BackgroundColor3.B, self.BackgroundColor3.A)

    for i, v in pairs(circlePositions) do
        love.graphics.circle("fill", v[1], v[2], circleRadius)
        love.graphics.circle("line", v[1], v[2], circleRadius)
    end
    love.graphics.polygon("fill", vertices)
    love.graphics.polygon("line", vertices)
end

return GuiObject