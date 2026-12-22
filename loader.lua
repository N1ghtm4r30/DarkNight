-- DarkNight - loader.lua
-- Chargeur court : à héberger tel quel, puis exécuter :
--   loadstring(game:HttpGet("<URL de ce fichier>"))()
--
-- 1. Remplace TON_COMPTE/TON_DEPOT par ton dépôt GitHub (ou ton hébergement).
-- 2. Envoie dist/DarkNight.lua dans ce dépôt (build.ps1 le génère à chaque build).
-- 3. Dans l'executor, colle simplement :
--   loadstring(game:HttpGet("https://raw.githubusercontent.com/TON_COMPTE/TON_DEPOT/main/loader.lua"))()

local URL = "https://raw.githubusercontent.com/N1ghtm4r30/DarkNight/main/DarkNight.lua"

local ok, source = pcall(function()
    return game:HttpGet(URL)
end)
if not ok or type(source) ~= "string" or source == "" then
    warn("[DarkNight] Chargement impossible : " .. tostring(source))
    return
end

local chunk, err = loadstring(source)
if not chunk then
    warn("[DarkNight] Script invalide : " .. tostring(err))
    return
end

chunk()
