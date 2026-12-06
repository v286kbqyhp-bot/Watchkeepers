-- WATCHKEEPERS: Dora SSR 1.10.2 / Godot 4.7.2 entry point.
-- Uses Dora's documented GodotNode integration; the game remains in game/.
-- https://dora-ssr.net/docs/tutorial/Using%20Nodes/using-godot-node/
local Dora = require("Dora")

assert(Dora.GodotNode, "WATCHKEEPERS requires Dora SSR with the Godot runtime")
local unsupported = Dora.GodotNode.getUnsupportedReason()
assert(unsupported == "", unsupported)

local width, height = 1280, 720
local game = assert(
	Dora.GodotNode("game", "", width, height, 3),
	"WATCHKEEPERS: cannot load game/project.godot; see the Dora log"
)
game:addTo(Dora.Director.ui)

local ready = false
game:schedule(function()
	local size = Dora.View.size
	local output = game.viewportSize
	local outputWidth = output.width > 0 and output.width or width
	local outputHeight = output.height > 0 and output.height or height
	local scale = math.min(size.width / outputWidth, size.height / outputHeight)
	game.scaleX, game.scaleY = scale, scale
	if game.lastError ~= "" then
		print("WATCHKEEPERS Godot error: " .. game.lastError)
		game:removeFromParent()
		return true
	end
	if game.running and not ready then
		ready = true
		print("WATCHKEEPERS: Godot project ready")
	end
	return false
end)

return game
