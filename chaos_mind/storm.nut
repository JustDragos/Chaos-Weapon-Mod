// Storm the town (30 Nov, you: "is there no way to attack the town?", then "Yes, build it").
// A town that shuts its gates on the company (settlement.isEnterable() is false: its own faction,
// or for castles and southern cities its owner, is no longer friendly) can be stormed instead.
//  - Clicking it works again: the game only walks into a closed town when it has an on-enter
//    callback (world_state's click and cursor code), so getOnEnterCallback returns a placeholder
//    for a closed town, and settlement.onEnter fires event.chaos_mind_storm.
//  - The event: storm it or leave. Storming is the act of war itself: the town loses StormTownLoss
//    relation and its owner house StormHouseLoss before the fight. Then the defenders are picked:
//    the town's militia (its own faction), plus the house's soldiers if the house isn't friendly
//    with the company any more (southern cities: the city state's soldiers). Parties standing at
//    the town join the battle as the game decides.
//  - The battle: walls (castles, southern cities) or a palisade (villages), defenders in their camp,
//    the company in a line in front. Strength scales with the town's size and the company's
//    strength, the way the game scales contracts.
//  - Victory: crowns (LootPerSize per size step, randomised), up to LootItems items from its
//    market, and the game's own Raided situation for RaidedDays days (fewer recruits, poorer shops,
//    smoke). While it's Raided the town can't be stormed again.
//  - Defeat or retreat: nothing more; the relations are already spent.
// Settings: Mod Settings -> Mod specific -> Difficulty -> "Storm hostile towns" (on by default).
// Game functions from the readable Legends 16.3.3 copies of settlement.nut, world_state.nut,
// tactical_entity_manager.nut, contract.nut and conquer_holy_site_contract.nut.
::ChaosMind.Storm <- {
    EventID = "event.chaos_mind_storm",
    CombatID = "ChaosMind.Storm",
    StormTownLoss = 25,
    StormHouseLoss = 10,
    RaidedDays = 7,
    LootPerSize = 350,
    LootItems = 3,
    Reason = "Stormed by your company",

    // The town the event is about, between the click and the end of the battle.
    Town = null,
    Started = false,
    Placeholder = null,

    function isOn()
    {
        return ::ChaosMind.Settings.isStormOn();
    }

    // A closed town the company may storm (raided or not: a raided one shows the ashes screen).
    function canTarget( _town )
    {
        if (!this.isOn() || _town == null || !_town.isAlive())
        {
            return false;
        }

        try
        {
            return _town.isActive() && !_town.isEnterable();
        }
        catch (e)
        {
            return false;
        }
    }

    function isRaided( _town )
    {
        try
        {
            return _town.hasSituation("situation.raided");
        }
        catch (e)
        {
            return false;
        }
    }

    function getTown()
    {
        return ::MSU.isNull(this.Town) ? null : this.Town;
    }

    // From settlement.onEnter on a closed town.
    function offer( _town )
    {
        this.Town = _town;
        this.Started = false;
        ::logInfo("Chaos Mind: the gates of " + _town.getName() + " are shut; offering to storm it" + (this.isRaided(_town) ? " (it's still Raided)." : "."));
        ::World.Events.fire(this.EventID);
    }

    function isSouthernTown( _town )
    {
        try
        {
            return _town.isSouthern();
        }
        catch (e)
        {
            return false;
        }
    }

    function isMilitaryTown( _town )
    {
        try
        {
            return _town.isMilitary();
        }
        catch (e)
        {
            return false;
        }
    }

    function getSize( _town )
    {
        try
        {
            return ::Math.max(1, ::Math.min(3, _town.getSize()));
        }
        catch (e)
        {
            return 1;
        }
    }

    // contract.getScaledDifficultyMult: the company's strength and the combat difficulty.
    function getDifficultyMult()
    {
        local s = ::Math.maxf(0.75, 0.94 * ::Math.pow(0.01 * ::World.State.getPlayer().getStrength(), 0.89));
        return ::Math.minf(5.0, s) * ::Const.Difficulty.EnemyMult[::World.Assets.getCombatDifficulty()];
    }

    // Who holds the walls: [{ Faction, Spawn, Resources, What }], after the relation loss.
    function getDefenders( _town )
    {
        local wrath = ::ChaosMind.NobleWrath;
        local townFaction = wrath.getTownFaction(_town);
        local owner = wrath.getOwnerFaction(_town);
        local size = this.getSize(_town);
        local mult = this.getDifficultyMult();
        local result = [];

        if (this.isSouthernTown(_town))
        {
            local f = owner != null ? owner : townFaction;

            if (f != null)
            {
                result.push({ Faction = f, Spawn = ::Const.World.Spawn.Southern, Resources = (150 + 50 * size) * mult, What = "the city's soldiers" });
            }

            return result;
        }

        if (townFaction != null && !townFaction.isAlliedWithPlayer())
        {
            result.push({ Faction = townFaction, Spawn = ::Const.World.Spawn.Militia, Resources = (70 + 40 * size) * mult, What = "its militia" });
        }

        if (owner != null && !owner.isAlliedWithPlayer() && (townFaction == null || owner.getID() != townFaction.getID()))
        {
            local r = (60 + 50 * size) * mult * (this.isMilitaryTown(_town) ? 1.5 : 1.0);
            result.push({ Faction = owner, Spawn = ::Const.World.Spawn.Noble, Resources = r, What = owner.getName() + "'s soldiers" });
        }

        // Nobody hostile left (a friendly house, and the town's own faction missing): its militia
        // fights anyway, under the town's or the owner's colours.
        if (result.len() == 0)
        {
            local f = townFaction != null ? townFaction : owner;

            if (f != null)
            {
                result.push({ Faction = f, Spawn = ::Const.World.Spawn.Militia, Resources = (70 + 40 * size) * mult, What = "its militia" });
            }
        }

        return result;
    }

    // The relation cost of the attack itself, paid when the company commits.
    function declareWar( _town )
    {
        local wrath = ::ChaosMind.NobleWrath;
        local townFaction = wrath.getTownFaction(_town);
        local owner = wrath.getOwnerFaction(_town);

        if (townFaction != null)
        {
            townFaction.addPlayerRelation(-this.StormTownLoss, this.Reason);
        }

        if (owner != null && (townFaction == null || owner.getID() != townFaction.getID()))
        {
            owner.addPlayerRelation(-(townFaction != null ? this.StormHouseLoss : this.StormTownLoss), this.Reason);
        }
    }

    // From the event's "storm" option.
    function startFight( _event )
    {
        local town = this.getTown();

        // Once per offer: the first build charged the relation on every click while the battle
        // failed to start.
        if (town == null || this.Started)
        {
            return;
        }

        this.Started = true;
        this.declareWar(town);
        local defenders = this.getDefenders(town);

        if (defenders.len() == 0)
        {
            ::logWarning("Chaos Mind: " + town.getName() + " has no faction to defend it; no battle.");
            return;
        }

        local p = ::World.State.getLocalCombatProperties(::World.State.getPlayer().getPos());
        local southern = this.isSouthernTown(town);
        local walled = southern || this.isMilitaryTown(town);
        local holder = defenders[0].Faction;

        p.CombatID = this.CombatID;
        p.IsAttackingLocation = true;
        p.LocationTemplate = clone ::Const.Tactical.LocationTemplate;
        p.LocationTemplate.Template = clone ::Const.Tactical.LocationTemplate.Template;
        p.LocationTemplate.Template[0] = southern ? "tactical.southern_ruins" : "tactical.ruins";
        p.LocationTemplate.Fortification = walled ? ::Const.Tactical.FortificationType.Walls : ::Const.Tactical.FortificationType.Palisade;
        p.LocationTemplate.OwnedByFaction = holder.getID();
        p.LocationTemplate.CutDownTrees = true;

        try
        {
            p.Music = southern ? ::Const.Music.OrientalCityStateTracks : ::Const.Music.NobleTracks;
        }
        catch (e)
        {
        }

        local text = [];

        foreach (d in defenders)
        {
            ::Const.World.Common.addUnitsToCombat(p.Entities, d.Spawn, d.Resources, d.Faction.getID());
            text.push(d.What + " (" + d.Faction.getName() + ", " + ::Math.round(d.Resources) + ")");

            try
            {
                p.EnemyBanners.push(d.Faction.getPartyBanner());
            }
            catch (e)
            {
            }
        }

        try
        {
            local banner = ::World.Assets.getBanner();

            if (p.AllyBanners.find(banner) == null)
            {
                p.AllyBanners.insert(0, banner);
            }
        }
        catch (e)
        {
        }

        _event.registerToShowAfterCombat("Victory", "Defeat");
        ::logInfo("Chaos Mind: the company storms " + town.getName() + " (size " + this.getSize(town) + (walled ? ", walls" : ", palisade") + "); defenders: " + text.reduce(@(a, b) a + "; " + b) + ".");
        // Not player-initiated, combatants hidden: the loading-screen path every game event uses.
        // (true, true) asks for the pre-battle dialog, which never opens over the event screen;
        // the first build did that and nothing happened (1 Dec).
        ::World.State.startScriptedCombat(p, false, false, true);
    }

    // The event's Victory screen: what the company takes. Returns { Crowns, Items = [names] }.
    function onVictory()
    {
        local town = this.getTown();
        local result = { Crowns = 0, Items = [] };

        if (town == null)
        {
            return result;
        }

        local size = this.getSize(town);
        result.Crowns = ::Math.rand(this.LootPerSize * size * 7 / 10, this.LootPerSize * size * 13 / 10);
        ::World.Assets.addMoney(result.Crowns);

        try
        {
            result.Items = this.plunderMarket(town);
        }
        catch (e)
        {
            ::logWarning("Chaos Mind: could not plunder the market of " + town.getName() + " (" + e + ").");
        }

        try
        {
            town.addSituation(::new("scripts/entity/world/settlements/situations/raided_situation"), this.RaidedDays);
        }
        catch (e)
        {
            ::logWarning("Chaos Mind: could not mark " + town.getName() + " as Raided (" + e + ").");
        }

        try
        {
            town.onRaided();
        }
        catch (e)
        {
        }

        ::logInfo("Chaos Mind: " + town.getName() + " is sacked: " + result.Crowns + " crowns" + (result.Items.len() > 0 ? ", " + result.Items.reduce(@(a, b) a + ", " + b) : "") + "; Raided for " + this.RaidedDays + " days.");
        this.Town = null;
        return result;
    }

    function onDefeat()
    {
        local town = this.getTown();
        ::logInfo("Chaos Mind: the storming of " + (town != null ? town.getName() : "the town") + " failed.");
        this.Town = null;
    }

    // Up to LootItems random items from the town's marketplace, while the company's stash has room.
    function plunderMarket( _town )
    {
        local taken = [];
        local market = null;

        foreach (b in _town.getBuildings())
        {
            if (b != null && b.getID() == "building.marketplace")
            {
                market = b;
                break;
            }
        }

        if (market == null || market.getStash() == null)
        {
            return taken;
        }

        local goods = [];

        foreach (item in market.getStash().getItems())
        {
            if (item != null)
            {
                goods.push(item);
            }
        }

        local stash = ::World.Assets.getStash();

        while (taken.len() < this.LootItems && goods.len() > 0 && stash.hasEmptySlot())
        {
            local item = goods.remove(::Math.rand(0, goods.len() - 1));
            market.getStash().remove(item);
            stash.add(item);
            taken.push(item.getName());
        }

        return taken;
    }
};

// A placeholder callback, only so the game lets the company walk into a closed town; never called
// (location.onEnter reads m.OnEnterCallback, not this getter).
::ChaosMind.Storm.Placeholder = function( _location )
{
};

::ChaosMind.HooksMod.hook("scripts/entity/world/settlement", function(q)
{
    q.getOnEnterCallback = @(__original) function()
    {
        local cb = __original();

        if (cb != null)
        {
            return cb;
        }

        try
        {
            // A town the Faceless Mask opens too (1 Dec, you: "I don't see the icon while hovering over
            // the town. I entered the town though"): the enter cursor only shows over a friendly
            // settlement or one with an on-enter callback (world_state.updateCursorAndTooltip).
            if (::ChaosMind.Storm.canTarget(this) || ::ChaosMind.Mask.opens(this))
            {
                return ::ChaosMind.Storm.Placeholder;
            }
        }
        catch (e)
        {
        }

        return null;
    }

    q.onEnter = @(__original) function()
    {
        local closed = false;

        try
        {
            closed = ::ChaosMind.Storm.canTarget(this) && this.m.OnEnterCallback == null;
        }
        catch (e)
        {
        }

        local ret = __original();

        if (closed)
        {
            try
            {
                ::ChaosMind.Storm.offer(this);
            }
            catch (e)
            {
                ::logWarning("Chaos Mind: could not offer to storm " + this.getName() + " (" + e + ").");
            }
        }

        return ret;
    }
});
