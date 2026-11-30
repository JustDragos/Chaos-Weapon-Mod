// Mod Settings -> Chaos Mind -> Dev / Game breaking -> Leveling (MSU; saved with MSU's own
// settings). Added 13 Nov; moved from its own Leveling page 14 Nov.
//  - Perk points per level: every perk point the game gives on a level-up is multiplied by this
//    (player.updateLevel). Levels that give none, such as the veteran levels, stay at none.
//  - Attribute level-ups per level: every level-up's round of raising three attributes is
//    multiplied by this. The game rolls each round's values in advance (one set per level up to
//    the last perk level, m.Attributes); each extra round gets its own fresh set
//    (fillAttributeLevelUpValues), so talents still count. Extra rounds on veteran levels give +1s,
//    like the game's own veteran rounds.
//  - XP multiplier: all XP a brother gains is multiplied by this (player.addXP), which also speeds
//    up leveling for testing.
// Names from the Legends copy of player.nut: addXP( _xp, _scale = true ), updateLevel(),
// fillAttributeLevelUpValues( _amount ), m.PerkPoints, m.LevelUps, m.Level.
::ChaosMind.Settings <- {
    PerkPoints = null,
    AttributeLevelUps = null,
    XPMult = null,
    ExtraRecruits = null,
    SaveSafety = null,
    CanSpawnDragon = null,
    Duels = null,
    HiddenEnemySpeed = null,
    NormalEnemySpeed = null,

    // The Red Dragon (lair and contract) is always on since 28 Nov (you: "remove the option to disable
    // it"); its setting is gone. Kept as a function so every caller still reads it in one place.
    function isRedDragonOn()
    {
        return true;
    }

    // Mod Settings -> Mod specific -> "Can spawn dragon (dev purpose)", off by default (28 Nov,
    // you: "make a button that is off by default with "Can spawn dragon (dev purpose)""): the Ctrl+D
    // key and the Summon Red Dragon button only bring a dragon while it's on. The lair and the
    // contract don't depend on it.
    function canSpawnDragon()
    {
        return this.CanSpawnDragon != null && this.CanSpawnDragon.getValue() == true;
    }

    // Mod Settings -> Mod specific -> "Dragon respawn (days, 0 = never)", 21 by default (29 Nov, you:
    // "can you make a respawn timer of 21 days. there should be a setting that let's you change the
    // respawn time"): days after the Red Dragon is slain until it is back in its Dragon's Roost
    // (chaos_mind/dragon_lair.nut, checkRespawn). 0: it stays dead.
    DragonRespawnDays = null,

    function getDragonRespawnDays()
    {
        return this.DragonRespawnDays != null ? this.DragonRespawnDays.getValue().tointeger() : 21;
    }

    // Mod Settings -> Mod specific -> "Deteriorate relationship threshold", 100 by default, 1-1000
    // (30 Nov, you: "make a mod specific setting with "deteriorate relationship threshold" initially at
    // 100 kills, I can change it to let's say 1 to 1000"): every this many blade kills, the nobles of
    // the nearest town lose relation (chaos_mind/noble_wrath.nut).
    NobleWrathKills = null,

    // Mod Settings -> Mod specific -> "Storm hostile towns", on by default (30 Nov, you: "is there no
    // way to attack the town?" ... "Yes, build it"): chaos_mind/storm.nut.
    StormTowns = null,

    function isStormOn()
    {
        return this.StormTowns == null || this.StormTowns.getValue() == true;
    }

    function getNobleWrathKills()
    {
        return this.NobleWrathKills != null ? ::Math.max(1, this.NobleWrathKills.getValue().tointeger()) : 100;
    }

    // Mod Settings -> Chaos Mind -> Dev / Game breaking (Gameplay until 29 Nov): game speed for enemy turns that start in sight.
    function getNormalEnemySpeed()
    {
        return this.NormalEnemySpeed != null ? this.NormalEnemySpeed.getValue().tofloat() : 1.0;
    }

    // Mod Settings -> Chaos Mind -> Dev / Game breaking (Gameplay until 29 Nov): game speed for enemy turns that start out of sight
    // (chaos_mind/fast_turns.nut). 1 is the normal game.
    function getHiddenEnemySpeed()
    {
        return this.HiddenEnemySpeed != null ? this.HiddenEnemySpeed.getValue().tofloat() : 1.0;
    }

    // Mod Settings -> Chaos Mind -> Mod specific: leader duels (chaos_mind/duel.nut), off by default.
    function areDuelsOn()
    {
        return this.Duels != null && this.Duels.getValue() == true;
    }

    // Mod Settings -> Chaos Mind -> Mod specific: chaos_mind/save_safety.nut, off unless switched on.
    function isSaveSafetyOn()
    {
        return this.SaveSafety != null && this.SaveSafety.getValue() == true;
    }

    function getExtraRecruits()
    {
        return this.ExtraRecruits != null ? this.ExtraRecruits.getValue().tointeger() : 0;
    }

    // Mod Settings -> Dev / Game breaking -> Recruiting: the most a recruit costs to hire, in
    // crowns; 0 is no cap (the default).
    MaxHiringCost = null,
    HiringCapLogged = false,

    function getMaxHiringCost()
    {
        return this.MaxHiringCost != null ? this.MaxHiringCost.getValue().tointeger() : 0;
    }

    // Changed in a running campaign: every town refreshes its recruits at once. Not while a save
    // is loading (MSU puts each save's stored settings back then).
    function refreshTowns()
    {
        if ((("Serialization" in ::MSU) && ("IsLoading" in ::MSU.Serialization) && ::MSU.Serialization.IsLoading) || !("State" in ::World) || ::World.State == null || !("EntityManager" in ::World) || ::World.EntityManager == null)
        {
            return;
        }

        foreach (town in ::World.EntityManager.getSettlements())
        {
            try
            {
                town.updateRoster(true);
            }
            catch (e)
            {
            }
        }

        ::logInfo("Chaos Mind: every town's recruits refreshed (" + this.getExtraRecruits() + " extra).");
    }

    function getPerkPointsPerLevel()
    {
        return this.PerkPoints != null ? this.PerkPoints.getValue().tointeger() : 1;
    }

    function getAttributeLevelUpsPerLevel()
    {
        return this.AttributeLevelUps != null ? this.AttributeLevelUps.getValue().tointeger() : 1;
    }

    function getXPMult()
    {
        return this.XPMult != null ? this.XPMult.getValue().tofloat() : 1.0;
    }

    // Min / max attribute roll (28 Nov, you, with the level-up window showing +1 on every attribute:
    // "why is the stat blocked at 1? can we add a setting with "min roll" and "max roll" on stats?").
    // The +1s are the game's: it rolls values only for the level-ups up to level 11
    // (Const.XP.MaxLevelWithPerkpoints, fillAttributeLevelUpValues when hired); every level after that
    // (and every extra round of the setting above on those levels) finds nothing rolled and gives +1
    // (getAttributeLevelUpValues pushes a 1). With either setting above 0, the values about to be shown
    // are rolled again between min and max, veteran levels included; each attribute's talent stars
    // still add as in the game (+1/+2 to the low end, three stars +2 low, +1 high). 0 leaves that end as
    // the game's own range (Const.AttributesLevelUp, e.g. HP 2-4). Rolled once per level-up: closing
    // and reopening the window shows the same numbers (RollKey).
    MinRoll = null,
    MaxRoll = null,

    function getMinRoll()
    {
        return this.MinRoll != null ? this.MinRoll.getValue().tointeger() : 0;
    }

    function getMaxRoll()
    {
        return this.MaxRoll != null ? this.MaxRoll.getValue().tointeger() : 0;
    }

    function rerollLevelUp( _bro )
    {
        local lo = this.getMinRoll();
        local hi = this.getMaxRoll();

        if ((lo <= 0 && hi <= 0) || _bro.m.LevelUps <= 0 || _bro.m.Attributes.len() == 0)
        {
            return;
        }

        local key = _bro.m.LevelUps + ":" + _bro.m.Attributes[0].len() + ":" + lo + ":" + hi;

        if (("ChaosMindRollKey" in _bro.m) && _bro.m.ChaosMindRollKey == key)
        {
            return;
        }

        local shown = "";

        for (local i = 0; i < ::Const.Attributes.COUNT; ++i)
        {
            local range = ::Const.AttributesLevelUp[i];
            local talent = i < _bro.m.Talents.len() ? _bro.m.Talents[i] : 0;
            local min = (lo > 0 ? lo : range.Min) + (talent == 3 ? 2 : talent);
            local max = (hi > 0 ? hi : range.Max) + (talent == 3 ? 1 : 0);
            local v = ::Math.rand(min, ::Math.max(min, max));
            _bro.m.Attributes[i][0] = v;
            shown += (i > 0 ? ", " : "") + v;
        }

        _bro.m.ChaosMindRollKey <- key;
        ::logInfo("Chaos Mind: " + _bro.getName() + "'s level-up rolled " + (lo > 0 ? lo : "game") + "-" + (hi > 0 ? hi : "game") + " (Mod Settings): " + shown + ".");
    }

    // After the game's updateLevel: multiplies what it just gave.
    function onLevelsGained( _bro, _levelBefore, _perkPointsBefore, _levelUpsBefore )
    {
        local extraPerks = (_bro.m.PerkPoints - _perkPointsBefore) * (this.getPerkPointsPerLevel() - 1);

        if (extraPerks > 0)
        {
            _bro.m.PerkPoints += extraPerks;
        }

        local roundsMult = this.getAttributeLevelUpsPerLevel() - 1;
        local extraRounds = (_bro.m.LevelUps - _levelUpsBefore) * roundsMult;

        if (extraRounds > 0)
        {
            _bro.m.LevelUps += extraRounds;

            // Fresh rolls for the extra rounds of levels that come with rolled values.
            local maxRolled = ("XP" in ::Const && "MaxLevelWithPerkpoints" in ::Const.XP) ? ::Const.XP.MaxLevelWithPerkpoints : 11;
            local rolledLevels = ::Math.max(0, ::Math.min(_bro.m.Level, maxRolled) - ::Math.max(_levelBefore, 1));

            if (rolledLevels > 0 && ("fillAttributeLevelUpValues" in _bro))
            {
                try
                {
                    _bro.fillAttributeLevelUpValues(rolledLevels * roundsMult);
                }
                catch (e)
                {
                    ::logWarning("Chaos Mind: could not roll values for the extra attribute level-ups (" + e + "); they give +1 each.");
                }
            }
        }

        if (extraPerks > 0 || extraRounds > 0)
        {
            ::logInfo("Chaos Mind: " + _bro.getName() + " gets " + extraPerks + " extra perk point(s) and " + extraRounds + " extra attribute level-up(s) (Mod Settings).");
        }
    }

    // A new campaign: some origins hand their starting brothers levels directly, without a
    // level-up (the Lone Wolf: PerkPoints, LevelUps = 3 and Level = 4 in onSpawnAssets, readable in
    // the Legends copy). Their unspent ones are multiplied here the same way, once.
    function onNewCampaign()
    {
        foreach (bro in ::World.getPlayerRoster().getAll())
        {
            if (bro.m.Level > 1 && (bro.m.LevelUps > 0 || bro.m.PerkPoints > 0))
            {
                this.onLevelsGained(bro, 1, 0, 0);
            }
        }
    }
};

// Pages (14 Nov, "put features that modify the game experience like additional recruits per town,
// red dragon, etc into dev/game breaking category"; split 29 Nov, you: "can we change it so we have a
// game altering screen (dev) and then we have another tab "Mod specific" or something similar. I may
// want to put all the vanilla altering settings inside another mod"):
//  - Gameplay: the turn-speed sliders, until 29 Nov (you: "put the turn speeds inside that part too");
//    the tab is gone, they're on Dev / Game breaking.
//  - Dev / Game breaking: only settings that change the normal game and have nothing to do with Chaos
//    Mind: leveling, recruiting and enemy turn speeds (chaos_mind/fast_turns.nut). They, their getters in ::ChaosMind.Settings and the settlement /
//    player hooks at the end of this file can move to another mod together.
//  - Mod specific: this mod's own switches: dragon spawning (+ the Summon Red Dragon button,
//    chaos_mind/dragon.nut), leader duels, save safety.
// Setting IDs are unchanged, so values already saved carry over: MSU stores each setting by mod and
// setting ID (abstract_setting.getSerDeFlag), not by page.
local page = ::ChaosMind.Mod.ModSettings.addPage("DevGameBreaking", "Dev / Game breaking");
local modPage = ::ChaosMind.Mod.ModSettings.addPage("ModSpecific", "Mod specific");

// A "Default" button at the top of each tab (27 Nov, asked for "for every tab: gameplay, dev/game
// and keybinds"): puts that tab's settings back to the values they're declared with below (MSU's
// page.resetSettings, the per-tab version of the bottom Reset button). Every default is the normal
// game's value (27 Nov), so Default turns the tab's changes off. The values change on screen
// at once; keybinds take effect at once too. Added before the settings so it's the first row; MSU
// makes the Keybinds page when the mod registers, before any key is added.
::ChaosMind.Settings.addDefaultButton <- function( _page, _description )
{
    try
    {
        local button = _page.addButtonSetting(_page.getID() + "Default", "", "Default", _description);
        button.addCallback(function()
        {
            _page.resetSettings();
            ::logInfo("Chaos Mind: Mod Settings tab '" + _page.getID() + "' set back to its defaults.");
        });

        // MSU lays settings out two to a row (35rem each); an empty half-row beside the button puts
        // the tab's settings on rows of their own (27 Nov: "move hidden enemy in the same line as
        // normal enemy. same with the keybinds screen").
        _page.addSpacer(_page.getID() + "DefaultSpacer", "35rem", "1rem");
    }
    catch (e)
    {
        ::logWarning("Chaos Mind: the Default button for the '" + _page.getID() + "' tab could not be added (" + e + ").");
    }
};

::ChaosMind.Settings.addDefaultButton(page,
    "Puts every setting on this tab back to the normal game: 1 perk point and 1 attribute level-up per level, the game's own attribute rolls, XP x1, no extra recruits, no hiring cap, both enemy turn speeds x1.");
::ChaosMind.Settings.addDefaultButton(modPage,
    "Puts this tab back to its defaults: dragon spawning off, the dragon back after 21 days, the nearest town angered every 100 blade kills, hostile towns can be stormed, leader duels off, save safety off.");

try
{
    ::ChaosMind.Settings.addDefaultButton(::ChaosMind.Mod.ModSettings.getPage("Keybinds"),
        "Puts every Chaos Mind key back to its original key.");
}
catch (e)
{
    ::logWarning("Chaos Mind: no Keybinds tab to add a Default button to (" + e + ").");
}

page.addTitle("LevelingTitle", "Leveling");
::ChaosMind.Settings.PerkPoints = page.addRangeSetting("PerkPointsPerLevel", 1, 1, 10, 1, "Perk points per level",
    "How many perk points a brother gets for each level that gives one. 1 is the normal game. Levels without a perk point stay without.");
// Defaulted to 2 until 27 Nov; every default is now the normal game ("the mod should have no
// defaults"). MSU keeps each save's own value.
::ChaosMind.Settings.AttributeLevelUps = page.addRangeSetting("AttributeLevelUpsPerLevel", 1, 1, 5, 1, "Attribute level-ups per level",
    "How many times a brother raises three attributes for each level he gains. 1 (the default) is the normal game; 2 lets him pick three attributes twice. Each extra time gets its own rolled values.");
::ChaosMind.Settings.MinRoll = page.addRangeSetting("MinAttributeRoll", 0, 0, 20, 1, "Min attribute roll (0 = game's)",
    "Every attribute in a level-up rolls at least this much (talent stars add to it as in the game). Also replaces the flat +1s of levels past 11. 0 (the default) keeps the game's own minimum.");
::ChaosMind.Settings.MaxRoll = page.addRangeSetting("MaxAttributeRoll", 0, 0, 20, 1, "Max attribute roll (0 = game's)",
    "Every attribute in a level-up rolls at most this much (three talent stars add 1). Also replaces the flat +1s of levels past 11. 0 (the default) keeps the game's own maximum. If it's below the min, the min is used.");
::ChaosMind.Settings.XPMult = page.addRangeSetting("XPMultiplier", 1.0, 0.5, 20.0, 0.5, "XP multiplier",
    "All experience brothers gain is multiplied by this. 1 is the normal game; raise it to level brothers quickly, e.g. for testing.");

// Recruiting (13 Nov). Defaulted to 12 ("12 more recruits every town") until 27 Nov, now 0, the
// normal game. MSU keeps each save's own value.
page.addTitle("RecruitingTitle", "Recruiting");
::ChaosMind.Settings.ExtraRecruits = page.addRangeSetting("ExtraRecruits", 0, 0, 20, 1, "Extra recruits per town",
    "Every town offers this many more recruits each time its recruits refresh (every few days). 0 (the default) is the normal game. Changing it in a campaign refreshes every town's recruits at once.");
// 14 Nov, asked for as "a max buy out cost option. A trackbar, default is not capped and I could
// cap it at let's say 70 gold or 200". 0 = no cap. Only the price to hire; wages and the tryout fee
// are unchanged.
::ChaosMind.Settings.MaxHiringCost = page.addRangeSetting("MaxHiringCost", 0, 0, 3000, 10, "Max hiring cost (0 = no cap)",
    "No recruit costs more than this many crowns to hire. 0 (the default) leaves prices as they are. Their daily wage and the tryout fee don't change.");

// Enemy turns: on the Gameplay tab until 29 Nov (you: "put the turn speeds inside that part too"),
// now with the other settings that change the normal game; the Gameplay tab is gone.
page.addTitle("EnemyTurnsTitle", "Enemy turns");
// 14 Nov, asked for as "20-30x": enemies out of sight when their turn starts play it this fast.
// Defaulted to 25 until 27 Nov, now 1, the normal game.
::ChaosMind.Settings.HiddenEnemySpeed = page.addRangeSetting("HiddenEnemySpeed", 1, 1, 30, 1, "Hidden enemy turn speed",
    "In every battle, an enemy that is out of sight when its turn starts plays that whole turn this many times faster, even if it walks into view and attacks. 1 (the default) is the normal game. Enemies in sight play at the normal enemy turn speed; your brothers at normal speed.");
// 14 Nov: the same for enemies in sight when their turn starts. Army of the Past skeletons use the
// hidden speed either way.
::ChaosMind.Settings.NormalEnemySpeed = page.addRangeSetting("NormalEnemySpeed", 1, 1, 30, 1, "Normal enemy turn speed",
    "In every battle, an enemy you can see when its turn starts plays that whole turn this many times faster. 1 (the default) is the normal game. Your brothers and allies always play at normal speed; Army of the Past skeletons use the hidden enemy turn speed.");

// Red Dragon (14 Nov): the contract at 750 kills. Its on/off setting was removed 28 Nov (you:
// "remove the option to disable it"): the Dragon's Roost and the contract are always in the game. A
// value an older save stored for "RedDragon" is simply not read any more. The title stays for the
// Summon Red Dragon button (chaos_mind/dragon.nut).
modPage.addTitle("ContentTitle", "Extra content");
::ChaosMind.Settings.CanSpawnDragon = modPage.addBooleanSetting("CanSpawnDragon", false, "Can spawn dragon (dev purpose)",
    "On: the dragon key (Ctrl+D) and the Summon Red Dragon button land a Red Dragon next to your company on the world map. Off (the default): both do nothing but say it's off. For testing; the Dragon's Roost and the 750-kill contract are there either way.");
// The Summon Red Dragon button (15 Nov), right under the setting it needs (29 Nov: it was added in
// chaos_mind/dragon.nut, which loads later, so it sat last on the tab, under Experimental). The
// callback runs on the press, when chaos_mind/dragon.nut is long loaded.
try
{
    local summon = modPage.addButtonSetting("SummonRedDragon", "", "Summon Red Dragon",
        "After you close Mod Settings, a Red Dragon lands next to your company on the world map and attacks it (pressed in a battle, it comes once you're back on the map). The same as the Ctrl+D key. Needs 'Can spawn dragon (dev purpose)' on.");
    summon.addCallback(function()
    {
        ::ChaosMind.Dragon.requestSummon();
    });
}
catch (e)
{
    ::logWarning("Chaos Mind: the 'Summon the Red Dragon' button could not be added (" + e + ").");
}
::ChaosMind.Settings.DragonRespawnDays = modPage.addRangeSetting("DragonRespawnDays", 21, 0, 100, 1, "Dragon respawn (days, 0 = never)",
    "Days after the Red Dragon is slain until it returns to its Dragon's Roost, which stays on the map, empty, until then (Ctrl+F shows where and when). A returned dragon pays no bounty and brings no new contract; its hoard is the reward. 0: it never returns. Changing it counts from the day it was slain.");

// Noble wrath (30 Nov): how many blade kills between each loss of relation with the nobles of the
// nearest town (chaos_mind/noble_wrath.nut). On its own row, under its own title.
modPage.addTitle("DifficultyTitle", "Difficulty");
::ChaosMind.Settings.NobleWrathKills = modPage.addRangeSetting("NobleWrathKills", 100, 1, 1000, 1, "Deteriorate relationship threshold",
    "Every this many Chaos Mind kills (100 by default), the town nearest the fight loses 10 relation with your company and the noble house that owns it 3, once you're back on the world map. Counted on the blade's total: at 100 it happens at 100, 200, 300 kills and so on.");
::ChaosMind.Settings.StormTowns = modPage.addBooleanSetting("StormTowns", true, "Storm hostile towns",
    "On (the default): a town that shuts its gates on your company can be stormed. Walk into it and choose to attack: it costs relation with the town and its lords, and you fight its militia (and its lords' soldiers if they're hostile too) behind its walls. Win, and you take coin and market goods and leave it Raided for 7 days. Off: closed towns stay closed, as in the normal game.");

// Leader duels (13 Nov, evening), off by default because every duel crashed at round start
// ("Class/Structure with key "" is not registered").
modPage.addTitle("ExperimentalTitle", "Experimental");
::ChaosMind.Settings.Duels = modPage.addBooleanSetting("LeaderDuels", false, "Leader duels (experimental)",
    "When you engage a party with a leader, he may challenge one of your men to a duel first. Off by default: duels have crashed the game at their first round. Turn on only to test them.");

// Saves that load without the mod (13 Nov, evening), off by default after its first version
// corrupted a save (chaos_mind/save_safety.nut).
::ChaosMind.Settings.SaveSafety = modPage.addBooleanSetting("SaveSafety", false, "Saves load without the mod (experimental)",
    "When saving, keep this mod's items, perks and contracts as plain data so the save still loads if the mod is removed; they come back when it's installed again. Off by default: its first version corrupted a save. Before the sword is claimed, saves always need the mod.");

try
{
    ::ChaosMind.Settings.ExtraRecruits.addAfterChangeCallback(function( _oldValue )
    {
        if (_oldValue != this.getValue())
        {
            ::ChaosMind.Settings.refreshTowns();
        }
    });
}
catch (e)
{
}

::ChaosMind.HooksMod.hook("scripts/entity/world/settlement", function(q)
{
    if (!q.contains("updateRoster", true))
    {
        ::logWarning("Chaos Mind: settlement has no updateRoster; the extra recruits setting is off.");
        return;
    }

    // As if a recruiter follower added the setting to both ends of the roster size
    // (World.Assets.m.RosterSizeAdditionalMin / Max): raised for this call only and put back after,
    // the way Legends adds its Braggart bonus.
    q.updateRoster = @(__original) function( ... )
    {
        local args = [ this ];
        args.extend(vargv);
        local extra = ::ChaosMind.Settings.getExtraRecruits();
        local assets = ::World.Assets.m;

        if (extra <= 0 || !("RosterSizeAdditionalMin" in assets) || !("RosterSizeAdditionalMax" in assets))
        {
            return __original.acall(args);
        }

        local min = assets.RosterSizeAdditionalMin;
        local max = assets.RosterSizeAdditionalMax;
        assets.RosterSizeAdditionalMin = min + extra;
        assets.RosterSizeAdditionalMax = max + extra;
        local ret = null;

        try
        {
            ret = __original.acall(args);
        }
        catch (e)
        {
            assets.RosterSizeAdditionalMin = min;
            assets.RosterSizeAdditionalMax = max;
            throw e;
        }

        assets.RosterSizeAdditionalMin = min;
        assets.RosterSizeAdditionalMax = max;
        return ret;
    }
});

::ChaosMind.HooksMod.hook("scripts/entity/tactical/player", function(q)
{
    // Max hiring cost: the hire screen shows and charges getHiringCost(), so capping its result
    // covers both. Name from memory of vanilla player.nut (encrypted); guarded.
    if (q.contains("getHiringCost", true))
    {
        q.getHiringCost = @(__original) function( ... )
        {
            local args = [ this ];
            args.extend(vargv);
            local cost = __original.acall(args);
            local cap = ::ChaosMind.Settings.getMaxHiringCost();

            if (cap > 0 && cost > cap)
            {
                if (!::ChaosMind.Settings.HiringCapLogged)
                {
                    ::ChaosMind.Settings.HiringCapLogged = true;
                    ::logInfo("Chaos Mind: hiring cost capped at " + cap + " crowns (" + this.getName() + " would cost " + cost + ").");
                }

                return cap;
            }

            return cost;
        }
    }
    else
    {
        ::logWarning("Chaos Mind: player has no getHiringCost; the max hiring cost setting is off.");
    }

    if (q.contains("updateLevel", true))
    {
        q.updateLevel = @(__original) function( ... )
        {
            local levelBefore = this.m.Level;
            local perkPointsBefore = this.m.PerkPoints;
            local levelUpsBefore = this.m.LevelUps;
            local args = [ this ];
            args.extend(vargv);
            local ret = __original.acall(args);

            if (this.m.Level > levelBefore)
            {
                try
                {
                    ::ChaosMind.Settings.onLevelsGained(this, levelBefore, perkPointsBefore, levelUpsBefore);
                }
                catch (e)
                {
                    ::logWarning("Chaos Mind: the leveling settings could not be applied (" + e + ").");
                }
            }

            return ret;
        }
    }
    else
    {
        ::logWarning("Chaos Mind: player has no updateLevel; the perk point and attribute settings are off.");
    }

    if (q.contains("getAttributeLevelUpValues", true))
    {
        q.getAttributeLevelUpValues = @(__original) function( ... )
        {
            local args = [ this ];
            args.extend(vargv);

            // The game fills in its +1s first (veteran levels); then the setting's roll replaces them.
            // A second call returns the rolled values.
            local ret = __original.acall(args);

            try
            {
                local key = ("ChaosMindRollKey" in this.m) ? this.m.ChaosMindRollKey : null;
                ::ChaosMind.Settings.rerollLevelUp(this);

                if ((("ChaosMindRollKey" in this.m) ? this.m.ChaosMindRollKey : null) != key)
                {
                    ret = __original.acall(args);
                }
            }
            catch (e)
            {
                ::logWarning("Chaos Mind: the min/max attribute roll could not be applied (" + e + ").");
            }

            return ret;
        }
    }
    else
    {
        ::logWarning("Chaos Mind: player has no getAttributeLevelUpValues; the min/max attribute roll settings are off.");
    }

    if (q.contains("addXP", true))
    {
        q.addXP = @(__original) function( _xp, ... )
        {
            local args = [ this, _xp * ::ChaosMind.Settings.getXPMult() ];
            args.extend(vargv);
            return __original.acall(args);
        }
    }
    else
    {
        ::logWarning("Chaos Mind: player has no addXP; the XP multiplier setting is off.");
    }
});
