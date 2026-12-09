return {
    run = function()
        fassert(rawget(_G, "new_mod"), "SuperSyrum requires Darktide Mod Framework.")
        local path = "supersyrum/scripts/mods/supersyrum/"
        new_mod("supersyrum", {
            mod_script = path .. "supersyrum",
            mod_data = path .. "supersyrum_data",
            mod_localization = path .. "supersyrum_localization",
        })
    end,
    packages = {},
}
