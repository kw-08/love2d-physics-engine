local Vector2 = require 'Utility.Vector2'
local Matrix22 = {}
Matrix22.__index = Matrix22
Matrix22.__ClassName = 'Matrix22'

Matrix22.__add = function(a, b)
    return Matrix22.new(
        a[1][1] + b[1][1],
        a[1][2] + b[1][2],
        a[2][1] + b[2][1],
        a[2][2] + b[2][2]
    )
end
Matrix22.__sub = function(a, b)
    return Matrix22.new(
        a[1][1] - b[1][1],
        a[1][2] - b[1][2],
        a[2][1] - b[2][1],
        a[2][2] - b[2][2]
    )
end
Matrix22.__mul = function(a, b)
    if type(b) == 'number' then
        return Matrix22.new(
            a[1][1] * b,
            a[1][2] * b,
            a[2][1] * b,
            a[2][2] * b
        )
    elseif type(b) == 'table' then
        if b.__ClassName == 'Vector2' then
            return Vector2.new(
                a[1][1] * b.X + a[1][2] * b.Y,
                a[2][1] * b.X + a[2][2] * b.Y
            )
        elseif b.__ClassName == 'Matrix22' then
            return Matrix22.new(
                a[1][1] * b[1][1] + a[1][2] * b[2][1],
                a[1][1] * b[1][2] + a[1][2] * b[2][2],
                a[2][1] * b[1][1] + a[2][2] * b[2][1],
                a[2][1] * b[1][2] + a[2][2] * b[2][2]
            )
        end
    end
end
Matrix22.__unm = function(a)
     return Matrix22.new(-a[1][1], -a[1][2], -a[2][1], -a[2][2])
end
Matrix22.__tostring = function(a)
    return string.format('[%.02f, %.02f,\n %.02f, %.02f]', a[1][1], a[1][2], a[2][1], a[2][2])
end

-- Returns a new 2x2 matrix given values
function Matrix22.new(a, b, c, d)
    local matrix = {{a, b}, {c, d}}

    matrix.Determinant = a * d - b * c

    setmetatable(matrix, Matrix22)
    return matrix
end

-- Returns a new 2x2 matrix given column vectors
function Matrix22.fromVectors(v1, v2)
    return Matrix22.new(v1.X, v2.X, v1.Y, v2.Y)
end

-- Returns a new 2x2 counter-clockwise rotation matrix an angle theta in radians
function Matrix22.fromRotation(theta)
    local matrix = {}
    matrix[1] = {math.cos(theta), -math.sin(theta)}
    matrix[2] = {math.sin(theta), math.cos(theta)}

    matrix.Determinant = 1

    setmetatable(matrix, Matrix22)
    return matrix
end

-- Zero matrix constant
Matrix22.zero = Matrix22.new(0, 0, 0, 0)

-- Identity matrix constant
Matrix22.identity = Matrix22.new(1, 0, 0, 1)

return Matrix22