-- Original low-resolution art rendered with ordinary GUI pixels on all clients.
-- Trees (wild and fruit) are proper sheet sprites now (tools/art/trees.py),
-- so only the landmarks and the bench are drawn here.
local drawings = {}
for id, drawing in require(script.Parent.CoastalDrawings) do
	if id == "Well" or id == "Bench" then
		drawings[id] = drawing
	end
end
for id, drawing in require(script.Parent.LandmarkArt) do drawings[id] = drawing end
local Art = {}
Art.drawings = drawings

function Art.mount(parent, id)
	local drawing = drawings[id]
	local frame = Instance.new("Frame")
	frame.Name = "CoastalArt"
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromScale(1,1)
	for _, run in drawing.runs do
		local pixel = Instance.new("Frame")
		pixel.BorderSizePixel = 0
		pixel.BackgroundColor3 = Color3.fromHex(string.format("%06x", run[5]))
		pixel.Position = UDim2.fromScale(run[1]/drawing.w,run[2]/drawing.h)
		pixel.Size = UDim2.fromScale(run[3]/drawing.w,run[4]/drawing.h)
		pixel.Parent = frame
	end
	if id == "Fountain" then
		for phase = 1,4 do
			local spray = Instance.new("Frame")
			spray.Name = "Spray"..phase
			spray.BackgroundTransparency = 1
			spray.Size = UDim2.fromScale(1,1)
			spray.Visible = phase == 1
			for _, p in {{17,36},{63,36},{25,45},{55,45},{40,6}} do
				for _, side in {-1,1} do
					local drop = Instance.new("Frame")
					drop.BorderSizePixel = 0
					drop.BackgroundColor3 = Color3.fromRGB(198,237,226)
					drop.Position = UDim2.fromScale((p[1]+side*phase)/80,(p[2]+phase%2)/64)
					drop.Size = UDim2.fromScale(2/80,1/64)
					drop.Parent = spray
				end
			end
			spray.Parent = frame
		end
	end
	frame.Parent = parent
	return frame
end

return Art
