--!strict
-- Local player movement: input -> velocity -> axis-separated collision against
-- the tile grid (slides along walls), facing, tap-to-move paths, and the
-- target tile the player acts on. Movement is predicted on the client; the
-- server sanity-checks speed and owns map changes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config)
local TileMap = require(ReplicatedStorage.Util.TileMap)
local PathGrid = require(ReplicatedStorage.Util.PathGrid)
local Signal = require(ReplicatedStorage.Util.Signal)
local Input = require(script.Parent.Input)
local Characters = require(script.Parent.Characters)

local P = Config.Player
local TS = Config.Render.TileSize

local PlayerController = {}

PlayerController.character = nil :: Characters.Character?
PlayerController.map = nil :: TileMap.Map?
local freezeReasons: { [string]: boolean } = {}
PlayerController.noclip = false -- debug
PlayerController.speedMultiplier = 1 -- debug / buffs / horse later
PlayerController.speedOverride = nil :: number? -- e.g. exhausted (Phase 2)

-- Fired when the player's feet enter a warp tile: (warpIndex, warp)
PlayerController.WarpTouched = Signal.new()

local path: { { number } }? = nil
local onPathDone: (() -> ())? = nil
local warpArmed = false -- must step off warps once before another can trigger

local DIR_VEC = {
	Up = Vector2.new(0, -1),
	Down = Vector2.new(0, 1),
	Left = Vector2.new(-1, 0),
	Right = Vector2.new(1, 0),
}

-- Freezes movement for a named reason ("warp", "sleep", "day", cutscenes...).
-- Movement resumes only when every reason is cleared.
function PlayerController.setFrozen(reason: string, on: boolean)
	freezeReasons[reason] = on or nil
	if on then
		path = nil
	end
end

function PlayerController.isFrozen(): boolean
	return next(freezeReasons) ~= nil
end

function PlayerController.init(character: Characters.Character)
	PlayerController.character = character
end

function PlayerController.place(map: TileMap.Map, tx: number, ty: number, facing: string)
	local c = PlayerController.character :: Characters.Character
	PlayerController.map = map
	c.x, c.y = TileMap.tileCenter(tx, ty)
	c.y += 4 -- feet sit a bit below tile center
	c.facing = facing
	c.moving = false
	path = nil
	warpArmed = TileMap.warpAt(map, tx, ty) == nil
end

-- Moves to an exact pixel position on the current map (server corrections).
function PlayerController.setPixel(x: number, y: number)
	local c = PlayerController.character :: Characters.Character
	c.x, c.y = x, y
	path = nil
end

-- The tile under the center of the feet hitbox (what the player "stands on").
function PlayerController.feetTile(): (number, number)
	local c = PlayerController.character :: Characters.Character
	return TileMap.tileAt(c.x, c.y - P.HitboxHeight / 2)
end

local function blocked(map: TileMap.Map, x: number, y: number): boolean
	if PlayerController.noclip then
		return not TileMap.inBounds(map, math.floor(x / TS), math.floor(y / TS))
	end
	local hw, hh = P.HitboxWidth / 2, P.HitboxHeight
	return TileMap.boxBlocked(map, x - hw, y - hh, x + hw, y)
end

local function moveBy(map: TileMap.Map, dx: number, dy: number)
	local c = PlayerController.character :: Characters.Character
	if dx ~= 0 and not blocked(map, c.x + dx, c.y) then
		c.x += dx
	end
	if dy ~= 0 and not blocked(map, c.x, c.y + dy) then
		c.y += dy
	end
end

local function faceToward(v: Vector2)
	local c = PlayerController.character :: Characters.Character
	if math.abs(v.X) > math.abs(v.Y) then
		c.facing = if v.X > 0 then "Right" else "Left"
	elseif v.Y ~= 0 then
		c.facing = if v.Y > 0 then "Down" else "Up"
	end
end

-- Walks along a tile path; `done` runs on arrival (e.g. interact with the target).
function PlayerController.walkTo(tx: number, ty: number, done: (() -> ())?): boolean
	local map = PlayerController.map
	if not map then
		return false
	end
	local sx, sy = PlayerController.feetTile()
	local found = PathGrid.find(map, sx, sy, tx, ty, 3000)
	if not found then
		return false
	end
	path = found
	onPathDone = done
	return true
end

function PlayerController.cancelPath()
	path = nil
	onPathDone = nil
end

function PlayerController.update(dt: number)
	local c = PlayerController.character
	local map = PlayerController.map
	if not c or not map then
		return
	end
	if PlayerController.isFrozen() then
		c.moving = false
		return
	end

	local speed = (PlayerController.speedOverride or (if Input.isSlow() then P.SlowSpeed else P.WalkSpeed))
		* PlayerController.speedMultiplier
		* TS
	local move = Input.moveVector()

	if move.Magnitude > 0 then
		path = nil -- manual input cancels tap-to-move
	elseif path then
		local nextTile = path[1]
		local gx, gy = TileMap.tileCenter(nextTile[1], nextTile[2])
		gy += 4
		local to = Vector2.new(gx - c.x, gy - c.y)
		if to.Magnitude <= speed * dt then
			c.x, c.y = gx, gy
			table.remove(path, 1)
			if #path == 0 then
				path = nil
				local done = onPathDone
				onPathDone = nil
				if done then
					done()
				end
			end
			move = Vector2.zero
			c.moving = true
		else
			move = to.Unit
		end
	end

	if move.Magnitude > 0 then
		faceToward(move)
		-- Sub-step so fast debug speeds can't tunnel through 1-tile walls.
		local total = move * speed * dt
		local steps = math.max(1, math.ceil(total.Magnitude / 4))
		for _ = 1, steps do
			moveBy(map, total.X / steps, total.Y / steps)
		end
		c.moving = true
	elseif not path then
		c.moving = false
	end

	-- Warps trigger once the feet enter the warp rect.
	local tx, ty = PlayerController.feetTile()
	local index, warp = TileMap.warpAt(map, tx, ty)
	if index and warp then
		if warpArmed then
			warpArmed = false
			PlayerController.WarpTouched:Fire(index, warp)
		end
	else
		warpArmed = true
	end
end

-- Tile in front of the player.
function PlayerController.facingTile(): (number, number)
	local c = PlayerController.character :: Characters.Character
	local tx, ty = PlayerController.feetTile()
	local d = DIR_VEC[c.facing]
	return tx + d.X, ty + d.Y
end

-- Target tile: the hovered/clicked tile if it's within reach, else the facing tile.
function PlayerController.targetTile(pointerTx: number?, pointerTy: number?): (number, number)
	if pointerTx and pointerTy then
		local tx, ty = PlayerController.feetTile()
		local r = P.InteractRange
		if math.abs(pointerTx - tx) <= r and math.abs(pointerTy - ty) <= r and not (pointerTx == tx and pointerTy == ty) then
			return pointerTx, pointerTy
		end
	end
	return PlayerController.facingTile()
end

-- Turns the player toward a tile (used when acting on a clicked tile).
function PlayerController.faceTile(tx: number, ty: number)
	local fx, fy = PlayerController.feetTile()
	if tx ~= fx or ty ~= fy then
		faceToward(Vector2.new(tx - fx, ty - fy))
	end
end

return PlayerController
