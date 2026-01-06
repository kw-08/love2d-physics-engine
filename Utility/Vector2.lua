local Vector2 = {}
Vector2.__index = Vector2
Vector2.__ClassName = 'Vector2'

Vector2.__add = function(a, b)
    return Vector2.new(
        a.X + b.X,
        a.Y + b.Y
    )
end
Vector2.__sub = function(a, b)
    return Vector2.new(
        a.X - b.X,
        a.Y - b.Y
    )
end
Vector2.__mul = function(a, b)
    if type(b) == 'number' then
        return Vector2.new(a.X * b, a.Y * b)
    elseif type(a) == 'number' then
        return Vector2.new(b.X * a, b.Y * a)
    elseif a.__ClassName == 'Vector2' then
        return a.X * b.X + a.Y * b.Y
    end
end
Vector2.__div = function(a, b)
    if type(b) == 'number' then
        return Vector2.new(a.X / b, a.Y / b)
    else
        return Vector2.new(a.X / b.X, a.Y / b.Y)
    end
end
Vector2.__unm = function(a)
    return Vector2.new(-a.X, -a.Y)
end
Vector2.__tostring = function(a)
    return string.format('(%.02f, %.02f)', a.X, a.Y)
end

-- Returns a new Vector2 given x and y coordinates (unit is unused)
function Vector2.new(x, y, unit)
    local vector = {}
    vector.X = x
    vector.Y = y

    setmetatable(vector, Vector2)
    return vector
end

-- Zero vector constant
Vector2.zero = Vector2.new(0, 0)

-- One vector constant
Vector2.one = Vector2.new(1, 1)

-- First elementary basis vector constant
Vector2.unitX = Vector2.new(1, 0)

-- Second elementary basis vector constant
Vector2.unitY = Vector2.new(0, 1)

-- Returns magnitude of Vector2
function Vector2.Magnitude(self)
    return math.abs(math.sqrt(self.X * self.X + self.Y * self.Y))
end

-- Returns unit vector of Vector2
function Vector2.Unit(self)
    local magnitude = self:Magnitude()
    if magnitude == 0 then return Vector2.new(0, 0) end
    return Vector2.new(self.X / magnitude, self.Y / magnitude)
end

-- Dot product of two vectors
function Vector2.Dot(self, otherVector)
    return self.X * otherVector.X + self.Y * otherVector.Y
end

-- Cross product of two vectors, returns scalar representing area of parallelogram
function Vector2.Cross(self, otherVector)
    return self.X * otherVector.Y - self.Y * otherVector.X
end

-- Scalar cross product of two vectors, returns perpendicular vector multiplied by scalar
function Vector2.ScalarCross(self, scalar)
    return scalar * Vector2.new(-self.Y, self.X)
end

-- Returns an orthogonal copy of the vector
function Vector2.Orthogonalize(self)
    return Vector2.new(-self.Y, self.X)
end

-- Converts vector to tuple (x, y)
function Vector2.ToTuple(self) -- makes it easier for me to use in drawing
    return self.X, self.Y
end

return Vector2