-------------------------------------------------
-- SPFortOverlayLoader.lua
-- Loads the Great River fort markers inside WorldViewControls, before
-- UnitFlagManager/CityBannerManager, so they sit at the world-marker layer
-- instead of on top of every city and unit panel.
-------------------------------------------------
local function loadFortMarkers()
    if not Modding or not Modding.GetActivatedModEntryPoints then return end
    for addin in Modding.GetActivatedModEntryPoints("InGameUIAddin") do
        local file = Modding.GetEvaluatedFilePath(addin.ModID, addin.Version, addin.File)
        local path = file and file.EvaluatedPath
        if path then
            local root = path:match("^(.*)[\\/]UI[\\/]CityBanner[\\/]SPGR_WaterBanner%.lua$")
            if root then
                local sep = path:find("\\", 1, true) and "\\" or "/"
                local context = root .. sep .. "UI" .. sep .. "Fort" .. sep .. "SPGRFortUI"
                local ok, err = pcall(function() ContextPtr:LoadNewContext(context) end)
                if not ok then
                    print("SPFortOverlayLoader: could not load Great River fort markers: " .. tostring(err))
                end
                return
            end
        end
    end
end

loadFortMarkers()
