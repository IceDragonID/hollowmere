--!strict
local Atlas = {}
local storage = game:GetService("ReplicatedStorage")
local encoding = game:GetService("EncodingService")
local assets = game:GetService("AssetService")
local names = {}
for name, id in require(storage.ArtAssets) do names[id] = name end
local cache: {[string]: Content} = {}

function Atlas.content(id: string): Content
	if cache[id] then return cache[id] end
	local name = names[id]
	local fallback = Content.fromUri(id)
	if not name then return fallback end
	local ok, result = pcall(function()
		local source = require(storage.AtlasPixels[name])
		local raw = encoding:DecompressBuffer(encoding:Base64Decode(buffer.fromstring(source.data)), Enum.CompressionAlgorithm.Zstd)
		local size = Vector2.new(source.w,source.h)
		local image = assets:CreateEditableImage({Size=size})
		assert(image, "Image memory unavailable")
		image:WritePixelsBuffer(Vector2.zero,size,raw)
		return Content.fromObject(image)
	end)
	if not ok then warn("Hollowmere atlas", name, result) end
	cache[id] = if ok then result else fallback
	return cache[id]
end

return Atlas
