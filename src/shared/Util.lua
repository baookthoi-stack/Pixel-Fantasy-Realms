local Util = {}

-- Mọi khối của game đều tạo ở đây: bề mặt trơn, SmoothPlastic hoặc Neon.
function Util.part(parent, size, cf, color, neon, className)
	local p = Instance.new(className or "Part")
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = neon and Enum.Material.Neon or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.Parent = parent
	return p
end

function Util.flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

return Util
