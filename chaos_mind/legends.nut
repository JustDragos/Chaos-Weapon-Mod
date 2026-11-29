// Legends support (27 Nov). Legends doesn't use the vanilla perk rows (Const.Perks.Perks) for
// brothers' trees: each background builds its own tree from Const.Perks.PerkDefs
// (character_background.buildPerkTree / rebuildPerkTree, Legends 16.3.3 and 19.4.23). So under
// Legends the mod's perks are registered as Legends perk definitions too, and added to every
// brother's tree at the same tier as in vanilla, the way origins add theirs (background.addPerk).
// Without Legends this file does nothing. Loaded after Legends (">mod_legends" in the preload).
::ChaosMind.Legends <- {
    PerkIDs = [
        "perk.chaos_protection",
        "perk.vampire_allegiance",
        "perk.only_chaos_matters",
        "perk.troll_allegiance",
        "perk.used_to_it",
        "perk.chaos_armor",
        "perk.fatigue_transfer",
        "perk.chaos_circle"
    ],

    // [ { Def = index in Const.Perks.PerkDefObjects, Row = tier - 1 } ], filled by register().
    Perks = [],

    function isActive()
    {
        return "Legends" in ::getroottable() && "Perks" in ::Const && "addPerkDefObjects" in ::Const.Perks
            && "PerkDefs" in ::Const.Perks && "PerkDefObjects" in ::Const.Perks;
    }

    function register()
    {
        local defs = [];
        local rows = [];

        foreach (id in this.PerkIDs)
        {
            if (!(id in ::Const.Perks.LookupMap))
            {
                ::logWarning("Chaos Mind: Legends: perk " + id + " isn't defined; left out of the trees.");
                continue;
            }

            local p = ::Const.Perks.LookupMap[id];
            local def = clone p;
            // Legends names each perk definition; "ChaosMind" keeps ours apart from its own.
            def.Const <- "ChaosMind" + ::split(id, ".")[1];
            defs.push(def);
            rows.push(("Row" in p) ? p.Row : 0);
        }

        local start = ::Const.Perks.PerkDefObjects.len();
        ::Const.Perks.addPerkDefObjects(defs);

        foreach (i, def in defs)
        {
            this.Perks.push({ Def = start + i, Row = rows[i] });
        }

        ::logInfo("Chaos Mind: Legends found; " + defs.len() + " perks added to every brother's perk tree.");
    }

    // Adds the mod's perks to one background's tree. addPerk skips perks already there (a save
    // keeps them in the background's CustomPerkTree).
    function addToTree( _background )
    {
        if (!("PerkTree" in _background.m) || !("PerkTreeMap" in _background.m)
            || _background.m.PerkTree == null || _background.m.PerkTreeMap == null)
        {
            return;
        }

        foreach (p in this.Perks)
        {
            try
            {
                _background.addPerk(p.Def, p.Row);
            }
            catch (e)
            {
                ::logWarning("Chaos Mind: Legends: a perk couldn't be added to a perk tree (" + e + ").");
            }
        }
    }
};

if (::ChaosMind.Legends.isActive())
{
    ::ChaosMind.Legends.register();

    ::ChaosMind.HooksMod.hook("scripts/skills/backgrounds/character_background", function(q)
    {
        foreach (name in [ "buildPerkTree", "rebuildPerkTree" ])
        {
            if (!q.contains(name, true))
            {
                ::logWarning("Chaos Mind: Legends: character_background." + name + " not found; the mod's perks may be missing from some trees.");
                continue;
            }

            q[name] = @(__original) function( ... )
            {
                vargv.insert(0, this);
                local ret = __original.acall(vargv);
                ::ChaosMind.Legends.addToTree(this);
                return ret;
            }
        }
    });
}
