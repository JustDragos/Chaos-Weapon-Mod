::ChaosMind <- {
    ID = "mod_chaos_mind",
    Version = "2.0.1",
    Name = "Chaos Mind"
};

local mod = ::Hooks.register(
    ::ChaosMind.ID,
    ::ChaosMind.Version,
    ::ChaosMind.Name
);

::ChaosMind.HooksMod <- mod;

mod.require("mod_msu >= 1.2.0 (Modding Standards & Utilities)");

// After Legends when it's installed (27 Nov): Legends replaces many of the game functions this mod
// hooks (spawn, showCombatDialog, addXP...). Loading first, those hooks would be wiped.
mod.queue(">mod_msu", ">mod_legends", function()
{
    ::ChaosMind.Mod <- ::MSU.Class.Mod(
        ::ChaosMind.ID,
        ::ChaosMind.Version,
        ::ChaosMind.Name
    );

    ::include("chaos_mind/common");
    ::include("chaos_mind/settings");
    ::include("chaos_mind/cloud");
    ::include("chaos_mind/notice");
    ::include("chaos_mind/screen_fx");
    ::include("chaos_mind/carnal_storage");
    ::include("chaos_mind/altar");
    ::include("chaos_mind/only_chaos_matters");
    ::include("chaos_mind/chaos_armor");
    ::include("chaos_mind/chaos_protection");
    ::include("chaos_mind/fatigue_transfer");
    ::include("chaos_mind/chaos_circle");
    ::include("chaos_mind/soul_arrow");
    ::include("chaos_mind/armor_fixer");
    ::include("chaos_mind/used_to_it");
    ::include("chaos_mind/vampire_allegiance");
    ::include("chaos_mind/troll_allegiance");
    ::include("chaos_mind/duel");
    ::include("chaos_mind/noble_wrath");
    ::include("chaos_mind/storm");
    ::include("chaos_mind/mask");
    ::include("chaos_mind/world_edge");
    ::include("chaos_mind/rumors");
    ::include("chaos_mind/ages");
    ::include("chaos_mind/auto_battle");
    ::include("chaos_mind/guide");
    ::include("chaos_mind/quest");
    ::include("chaos_mind/aura");
    ::include("chaos_mind/army");
    ::include("chaos_mind/fast_turns");
    ::include("chaos_mind/dragon");
    ::include("chaos_mind/dragon_lair");
    ::include("chaos_mind/dragon_ground");
    ::include("chaos_mind/contracts");
    ::include("chaos_mind/bosses");
    ::include("chaos_mind/save_safety");
    ::include("chaos_mind/legends");
    ::include("chaos_mind/hooks/world_state");
});
