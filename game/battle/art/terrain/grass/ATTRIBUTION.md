# Original Dynamic 2D Grass integration

Grass assets by Dylearn — https://github.com/Dylearn
Art: CC BY 4.0, https://creativecommons.org/licenses/by/4.0/
Code: MIT, Jomoho Games, based on original work by Dylearn.
Source: https://github.com/mlaass/dynamic-2d-grass
Revision: 44845221e43838271b13441b841961ecb8b26259
Full notice: upstream/LICENSE.txt and res://addons/dynamic_2d_grass/LICENSE.txt.

Current scene uses the unchanged original addon (GrassChunkManager2D, GrassEffectManager2D, GrassEffector2D, Grass2D shader, original material/noise/atlas) and the original demo atlas region and displace texture. 17 source/material/texture files were byte-compared with upstream and are identical. Density 20 and sprite size 16x12 match Demo2D; all other grass appearance settings use original defaults. Runtime binding only replaces the source demo ViewportTexture with the current scene's effect viewport.

Project integration: intersect the six isometric planting cells with 16x16 source tiles and supply coverage through the original navigation-polygon API; connect the existing preview actor's foot position to the original effector. The project scenery and character remain ours. Cloud overlay/CRT and original demo level are not enabled; the grass itself is upstream. The earlier custom grass shader, spring response and fire layer are no longer loaded by this scene. No art pixels were edited.
