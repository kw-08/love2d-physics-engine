local Vector2 = require('Utility.Vector2')
local Matrix22 = require('Utility.Matrix22')

local Shape = {}
Shape.__index = Shape
Shape.__ClassName = 'Shape'

-- Returns a new Shape as a polygon given vertices and position
function Shape.fromVertices(vertices, position)
	local self = {}

    local area = 0
    local c = Vector2.zero
    for i = 1, #vertices do -- shoelace formula, gets area, centroid, and moment of inertia
        local next = i % #vertices + 1
        local v1 = vertices[i]
        local v2 = vertices[next]
        local cross = v1:Cross(v2)

        area = area + cross / 2
        c = c + (v1 + v2) * cross
    end

    self.Position = position -- actual position
    self.Rotation = 0 -- radians, 0 to 2pi
    self.Centroid = c / (6 * area) -- local value

    local globalVertices = {}
    for i = 1, #vertices do
        vertices[i] = vertices[i] - self.Centroid -- reset vertices to be local (centered on centroid)
        globalVertices[i] = vertices[i] + self.Position
    end
    self.LocalVertices = vertices
    self.GlobalVertices = globalVertices
    self.Area = math.abs(area)

	setmetatable(self, Shape)
    self:RecalculateGlobalFields()
	return self
end

-- Returns a new Shape as a circle given radius and position
function Shape.fromRadius(radius, position)
	local self = {}

    self.Position = position
    self.Rotation = 0
    self.Centroid = Vector2.zero

    self.Radius = radius
    self.Area = math.pi * radius * radius

	setmetatable(self, Shape)
    self:RecalculateGlobalFields()
	return self
end

-- Returns the moment of inertia of the Shape given the density of the Body
function Shape.GetMomentOfInertia(self, density)
    local i0 = 0
    if self.Radius then
        return density * self.Area * self.Radius * self.Radius / 2
    end

    for i = 1, #self.LocalVertices do -- shoelace formula again
        local next = i % #self.LocalVertices + 1
        local v1 = self.LocalVertices[i]
        local v2 = self.LocalVertices[next]
        local cross = v1:Cross(v2)

        i0 = i0 + cross * (v1 * v1 + v1 * v2 + v2 * v2)
    end

    i0 = math.abs(i0) / 12
    return i0 * density
end

-- Returns the farthest vertex along a direction from the centroid of the Shape
function Shape.GetSupportPoint(self, direction)
    -- farthest vertex along a direction from centroid
    direction = direction:Unit()
    if self.Radius then
        return direction * self.Radius
    end

    local farthestVertex = self.GlobalVertices[1]
    for i = 2, #self.GlobalVertices do
        if self.GlobalVertices[i] * direction > farthestVertex * direction then
            farthestVertex = self.GlobalVertices[i]
        end
    end
    return farthestVertex
end

-- Recalculates the AABB box and global vertices for the Shape
function Shape.RecalculateGlobalFields(self)
    if self.Radius then
        self.AABB = Matrix22.fromVectors(
            Vector2.new(self.Position.X - self.Radius, self.Position.Y - self.Radius),
            Vector2.new(self.Position.X + self.Radius, self.Position.Y + self.Radius)
        )
        return
    end
    
    local rotation = Matrix22.fromRotation(self.Rotation) -- rotation matrix
    for i = 1, #self.LocalVertices do
        self.GlobalVertices[i] = self.Position + rotation * self.LocalVertices[i]
    end

    local min = Vector2.one * math.huge
    local max = Vector2.one * -math.huge

    for i, vertex in pairs(self.GlobalVertices) do
        min = Vector2.new(math.min(min.X, vertex.X), math.min(min.Y, vertex.Y))
        max = Vector2.new(math.max(max.X, vertex.X), math.max(max.Y, vertex.Y))
    end

    self.AABB = Matrix22.fromVectors(min, max)
end

-- Rotates the Shape by theta radians
function Shape.Rotate(self, theta)
	self.Rotation = (self.Rotation + theta) % (math.pi * 2)
    self:RecalculateGlobalFields()
end

-- Translates the Shape by a Vector2 offset
function Shape.Translate(self, offset)
    self.Position = self.Position + offset
    self:RecalculateGlobalFields()
end

-- Returns two numbers that represents the relative positions (interval) of the shape projected on an axis
function Shape.Project(self, axis)
    if self.Radius then
        local centerProj = self.Position * axis
        return centerProj - self.Radius, centerProj + self.Radius
    end
    local min = math.huge
    local max = -math.huge

    for i, vertex in pairs(self.GlobalVertices) do
        local p = vertex * axis
        min = math.min(p, min)
        max = math.max(p, max)
    end

    return min, max
end

-- Broad phase check, only able to determine possibility of collision between two Shapes
function Shape.PossibleCollision(self, otherShape)
    -- broad phase (AABB check)
	if self.Radius and otherShape.Radius then
        -- circle-circle check, compare distance against sum of radii
        local x = self.Position.X - otherShape.Position.X
        local y = self.Position.Y - otherShape.Position.Y
        if x * x + y * y > (self.Radius + otherShape.Radius) * (self.Radius + otherShape.Radius) then
            return false
        end
    end

    local a = self.AABB
    local b = otherShape.AABB

    if a[1][2] < b[1][1] or a[1][1] > b[1][2] then return false end -- x overlap check
    if a[2][2] < b[2][1] or a[2][1] > b[2][2] then return false end -- y overlap check
    return true
end

-- Clips a line segment against a normal
local function ClipSegment(p1, p2, normal, planePoint)
    local outputPoints = {}

    local offset = normal * planePoint
    local d1 = normal * p1 - offset
    local d2 = normal * p2 - offset

    if d1 <= 0 then -- p1 is not clipped
        table.insert(outputPoints, p1)
    end
    if d2 <= 0 then -- p2 is not clipped
        table.insert(outputPoints, p2)
    end

    if d1 * d2 < 0 then -- there is an intersection, get intersection point
        -- if this condition was met, there was only one output point in the table because one of the distances was negative
        -- alpha = d1 / (d1 - d2)
        table.insert(outputPoints, p1 + (p2 - p1) * (d1 / (d1 - d2)))
    end

    return outputPoints
end

-- Narrow phase check, actually determines if two Shapes are colliding and returns collision info if so
function Shape.IsCollidingWith(self, otherShape, relativeVelocity)
    --[[
    consider cases: polygon-polygon, polygon-circle, circle-circle
    polygon-polygon and polygon-circle: use separating axis theorem
    circle-circle: check distance between centers with sum of radii
    return collision normal and collision points in a list if colliding
    ]]
    local collisionInfo = {}
    local c1 = self.Position
    local c2 = otherShape.Position
    if self.Radius then
        if otherShape.Radius then
            --[[
            circle-circle algorithm:
            penetration = sum of radii - distance
            collision normal = (center B - center A):Unit()
            contact point = normal * radius A
            ]]
            local radiiSum = self.Radius + otherShape.Radius
            local abVector = (c2 - c1)
            collisionInfo.Penetration = radiiSum - abVector:Magnitude()
            collisionInfo.Normal = abVector:Unit()
            collisionInfo.ContactPoints = {collisionInfo.Normal * self.Radius + c1}

            return collisionInfo.Penetration > 0 and collisionInfo or nil
        end

        -- convert circle-polygon to polygon-circle
        return otherShape:IsCollidingWith(self, -relativeVelocity)
    end

    local axes = {} -- list of elements in the order {polygon, axis, v1Index}, where polygon is the shape that produced the axis
    local leastPenetration = math.huge
    local leastPenetrationAxis
    local closestPoint
    if otherShape.Radius then
        -- polygon-circle axes
        -- extra axis: unit vector from circle center to closest vertex, use Voronoi regions

        local smallestDistance = math.huge
        for i = 1, #self.GlobalVertices do
            local v1 = self.GlobalVertices[i]
            local v2 = self.GlobalVertices[i % #self.GlobalVertices + 1]
            local edge = v1 - v2
            table.insert(axes, {self, edge:Orthogonalize():Unit(), i})

            -- goal: find closest point by Voronoi regions and optimized distance
            local t = math.min(math.max((c2 - v2) * edge / (edge * edge), 0), 1)
            local projectedPoint = edge * t + v2 -- either v1 or v2 or on the segment

            local sqDistance = (c2 - projectedPoint) * (c2 - projectedPoint)
            if sqDistance < smallestDistance then
                smallestDistance = sqDistance
                closestPoint = projectedPoint
            end
        end
        table.insert(axes, {otherShape, (closestPoint - c2):Unit()})
    else
        -- polygon-polygon axes
        for i = 1, #self.GlobalVertices do
            local v1 = self.GlobalVertices[i]
            local v2 = self.GlobalVertices[i % #self.GlobalVertices + 1]
            table.insert(axes, {self, (v1 - v2):Orthogonalize():Unit(), i})
        end
        for i = 1, #otherShape.GlobalVertices do
            local v1 = otherShape.GlobalVertices[i]
            local v2 = otherShape.GlobalVertices[i % #otherShape.GlobalVertices + 1]
            table.insert(axes, {otherShape, (v1 - v2):Orthogonalize():Unit(), i})
        end
    end

    -- project all axes on both shapes to determine separation and penetration
    local referenceBody
    local incidenceBody
    local referenceV1
    local referenceV2

    for i, axisData in pairs(axes) do
        local axis = axisData[2]
        local a1, a2 = self:Project(axis)
        local b1, b2 = otherShape:Project(axis)

        -- check if projections overlap, if no overlap, known from SAT that shapes are not colliding
        if a2 < b1 or a1 > b2 then return end
        local penetration = (a2 - a1) + (b2 - b1) - (math.max(a2, b2) - math.min(a1, b1))

        if penetration < leastPenetration then
            leastPenetration = penetration
            leastPenetrationAxis = axis
            referenceBody = axisData[1]
            if referenceBody.GlobalVertices then
                local i = axisData[3]
                referenceV1 = referenceBody.GlobalVertices[i]
                referenceV2 = referenceBody.GlobalVertices[i % #referenceBody.GlobalVertices + 1]
            end
        end
    end

    local direction = (otherShape.Position - self.Position) * leastPenetrationAxis

    collisionInfo.Penetration = leastPenetration
    collisionInfo.Normal = direction < 0 and -leastPenetrationAxis or leastPenetrationAxis
    if otherShape.Radius then
        collisionInfo.ContactPoints = closestPoint and {closestPoint} or {}
        return collisionInfo
    end

    -- polygon-polygon part 2: clip incidence points against reference and side planes

    incidenceBody = referenceBody == self and otherShape or self
    local incidenceV1
    local incidenceV2

    -- find incidence face
    local minDot = math.huge
    for i = 1, #incidenceBody.GlobalVertices do
        local v1 = incidenceBody.GlobalVertices[i]
        local v2 = incidenceBody.GlobalVertices[i % #incidenceBody.GlobalVertices + 1]
        local dot = (v1 - v2):Orthogonalize():Unit() * leastPenetrationAxis

        if dot < minDot then
            minDot = dot
            incidenceV1 = v1
            incidenceV2 = v2
        end
    end

    -- clip incidence points against reference face
    -- three clipping operations: side plane 1, side plane 2, normal

    local sidePlaneNormal = (referenceV2 - referenceV1):Unit()
    local points = ClipSegment(incidenceV1, incidenceV2, sidePlaneNormal, referenceV2)
    if #points < 2 then return end
    points = ClipSegment(points[1], points[2], -sidePlaneNormal, referenceV1)
    if #points < 2 then return end
    points = ClipSegment(points[1], points[2], leastPenetrationAxis, referenceV1)
    if #points < 2 then return end

    collisionInfo.ContactPoints = points
    return collisionInfo
end

function Shape.Draw(self)
    local position = self.Position

    local x, y = position:ToTuple()

    if _G.DrawCentroids then
        -- draw centroid
        love.graphics.circle('line', x, y, 2)

        -- draw directional indicator
        love.graphics.line(x, y, (Matrix22.fromRotation(self.Rotation) * Vector2.new(20, 0) + position):ToTuple())
    end

    -- draw aabb box
    if _G.DrawAABB then
        love.graphics.setColor(255, 0, 0)
        love.graphics.polygon('line', {
            self.AABB[1][1], self.AABB[2][1],
            self.AABB[1][2], self.AABB[2][1],
            self.AABB[1][2], self.AABB[2][2],
            self.AABB[1][1], self.AABB[2][2],
        })
        love.graphics.setColor(255, 255, 255)
    end

    -- draw object
    if self.Radius then
        love.graphics.circle('line', x, y, self.Radius)
        return
    end
    local points = {}
    for i, vertex in ipairs(self.GlobalVertices) do
        table.insert(points, vertex.X)
        table.insert(points, vertex.Y)
    end

    love.graphics.polygon('line', points)
end

return Shape