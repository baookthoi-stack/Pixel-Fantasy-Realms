local Config = {}

Config.Remotes = { "Attack", "Skill", "Sprint", "Eat", "Drink", "ChooseSpecies", "Notify", "Fx" }

Config.SpeciesOrder = { "FlameLion", "FrostUnicorn", "TerraDrake", "MoonKitsune" }
Config.Species = {
	FlameLion = { name = "Hỏa Sư", hp = 130, damage = 18, speed = 20, sprint = 30, skill = "Gầm Lửa", cooldown = 8, color = Color3.fromRGB(255, 140, 40) },
	FrostUnicorn = { name = "Kỳ Lân Băng", hp = 105, damage = 15, speed = 24, sprint = 38, skill = "Lướt Băng", cooldown = 6, color = Color3.fromRGB(130, 220, 255) },
	TerraDrake = { name = "Rồng Đất", hp = 180, damage = 24, speed = 17, sprint = 26, skill = "Dậm Đất", cooldown = 10, color = Color3.fromRGB(110, 180, 80) },
	MoonKitsune = { name = "Cáo Ánh Trăng", hp = 110, damage = 16, speed = 22, sprint = 34, skill = "Cầu Ánh Trăng", cooldown = 5, color = Color3.fromRGB(190, 150, 255) },
}

Config.Wild = {
	Rabbit = { name = "Thỏ Ngọc", count = 10, hp = 30, damage = 0, speed = 17, aggro = 35, reach = 0, radius = 2, height = 0, meat = 1, essence = 2, respawn = 15, leash = 400 },
	Wolf = { name = "Sói Bóng Tối", count = 6, hp = 90, damage = 11, speed = 18, aggro = 38, reach = 7, radius = 3, height = 0, meat = 2, essence = 5, respawn = 25, leash = 110 },
	Golem = { name = "Boss Khổng Lồ Đá", count = 1, hp = 900, damage = 28, speed = 11, aggro = 40, reach = 14, radius = 7, height = 0, meat = 10, essence = 40, respawn = 120, leash = 70 },
}

Config.MaxLevel = 5
Config.EvolveCost = { 10, 25, 45, 70 } -- Tinh hoa cần để lên cấp 2..5
Config.HalfSize = 292 -- nửa cạnh vùng chơi (bản đồ 680x680 gồm cả vách núi)
Config.SpawnPoint = Vector3.new(0, 0, 160)
Config.Lakes = {
	{ pos = Vector3.new(-150, 0, 90), radius = 34 },
	{ pos = Vector3.new(160, 0, -120), radius = 40 },
}
Config.AttackCooldown = 0.6
Config.DayLengthSeconds = 480

function Config.levelScale(level)
	return 1 + (level - 1) * 0.18
end

function Config.maxHp(species, level)
	return math.floor(Config.Species[species].hp * (1 + (level - 1) * 0.3))
end

function Config.damage(species, level)
	return math.floor(Config.Species[species].damage * (1 + (level - 1) * 0.25))
end

return Config
