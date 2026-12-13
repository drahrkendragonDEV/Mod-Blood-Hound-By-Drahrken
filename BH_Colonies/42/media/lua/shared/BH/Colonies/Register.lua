require "BH/Core/Util"
if not BH.registerModule("colonies", 1, "1.11") then return end
-- Migrar aqui: dens/*, campaign/*, alpha/*, Controller (separar em ouvintes).
-- Eventos a emitir: bhKilled, denDestroyed, queenKilled, alphaDied, alphaReborn, regionCleared
