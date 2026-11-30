// The Chameleon Mask (1 Dec; the "Faceless Mask" until the same day). You, in order: "make a "mask" that
// makes me be able to enter the town. make the title of the towns black"; "sold in the armory, maybe at
// random markets"; "make the nobles not be able to attack me. instead of red use purple"; and finally
// "make it so that everyone in the company needs to wear this to be able to enter towns that are red
// (red becomes purple now). Make it so the mask works even when the sword is not used at all. All red
// factions / nobles become purple. The relationships don't change. You don't get attacked."
//  - Item: scripts/items/helmets/chaos_mind_mask.nut (art: tools/make_chameleon_mask.py).
//  - Active while EVERY brother in the company wears one in his head slot. The blade plays no part.
//  - Active: settlement.isEnterable() also says yes for a town that would refuse the company, so it
//    opens the normal town screen (and, being enterable, isn't offered to Storm: take the masks off
//    to storm a town).
//  - Labels: the game paints an unfriendly entity's name red in world_entity.updatePlayerRelation
//    (Const.Factions.HostileColor). While active, unfriendly towns and the parties of the factions it
//    fools (noble houses, towns' own factions, southern city states) are painted purple instead. A
//    world check notices the masks going on or off and repaints them, so they turn red again.
//  - No attacks: those factions' parties don't attack the masked company (ai_world_attack hook at the
//    bottom). Bandits, beasts and the rest still do. Relations are never touched by the mask.
//  - Sold: armorers (rarity ArmorerRarity) and, now and then, markets (MarketRarity), through
//    settlement.onUpdateShopList, which every shop building calls with its list before filling its
//    stash (a roll of 0-100 x the town's rarity multiplier must reach R).
::ChaosMind.Mask <- {
    ItemID = "armor.head.chaos_mind_mask",
    Script = "helmets/chaos_mind_mask",
    Value = 1500,
    Durability = 15,
    ArmorerRarity = 10,
    MarketRarity = 85,
    PurpleColor = null,
    LastActive = null,
    PacifiedTypes = null,
    // isActive is asked often (cursor, labels, every AI party's attack check): cached briefly.
    CacheTime = -1.0,
    CacheValue = false,
    CacheSeconds = 0.25,

    function isMask( _item )
    {
        return _item != null && _item.getID() == this.ItemID;
    }

    // [ masked brothers, brothers ].
    function count()
    {
        local masked = 0;
        local all = 0;

        foreach (bro in ::World.getPlayerRoster().getAll())
        {
            all += 1;

            if (this.isMask(bro.getItems().getItemAtSlot(::Const.ItemSlot.Head)))
            {
                masked += 1;
            }
        }

        return [ masked, all ];
    }

    function isActive()
    {
        try
        {
            local now = ::Time.getRealTimeF();

            if (this.CacheTime >= 0 && now - this.CacheTime < this.CacheSeconds)
            {
                return this.CacheValue;
            }

            local c = this.count();
            this.CacheValue = c[1] > 0 && c[0] == c[1];
            this.CacheTime = now;
            return this.CacheValue;
        }
        catch (e)
        {
            return false;
        }
    }

    function getPacifiedTypes()
    {
        if (this.PacifiedTypes == null)
        {
            this.PacifiedTypes = [ ::Const.FactionType.NobleHouse, ::Const.FactionType.Settlement, ::Const.FactionType.OrientalCityState ];
        }

        return this.PacifiedTypes;
    }

    // A noble house, a town's own faction (its militia) or a southern city state.
    function isPacifiedFaction( _factionID )
    {
        try
        {
            local f = ::World.FactionManager.getFaction(_factionID);
            return f != null && this.getPacifiedTypes().find(f.getType()) != null;
        }
        catch (e)
        {
            return false;
        }
    }

    // A world party that would attack the company, but doesn't while the mask is on.
    function isPacified( _party )
    {
        return this.isActive() && this.isPacifiedFaction(_party.getFaction());
    }

    // An unfriendly town the mask lets the company into (its name is purple now).
    function opens( _town )
    {
        try
        {
            return _town.m.IsActive && !_town.isAlliedWithPlayer() && this.isActive();
        }
        catch (e)
        {
            return false;
        }
    }

    function getPurple()
    {
        if (this.PurpleColor == null)
        {
            this.PurpleColor = ::createColor("#b366ff");
        }

        return this.PurpleColor;
    }

    // Repaint unfriendly names on the map: purple while masked, the game's own colours otherwise.
    function repaint()
    {
        local count = 0;

        foreach (f in ::World.FactionManager.getFactions())
        {
            if (f != null && this.getPacifiedTypes().find(f.getType()) != null)
            {
                f.updatePlayerRelation();
            }
        }

        foreach (town in ::World.EntityManager.getSettlements())
        {
            if (town != null && town.isAlive())
            {
                town.updatePlayerRelation();
                count += 1;
            }
        }

        return count;
    }

    // World map: when the mask goes on or off, repaint every town's and party's name.
    function check()
    {
        local active = this.isActive();

        if (active == this.LastActive)
        {
            return;
        }

        local first = this.LastActive == null;
        this.LastActive = active;
        local repainted = this.repaint();

        if (!first || active)
        {
            local c = this.count();
            ::logInfo("Chaos Mind: Chameleon Masks " + (active ? "on (all " + c[1] + " brothers): unfriendly nobles, towns and city states are purple, open and leave you be" : "off (" + c[0] + " of " + c[1] + " brothers masked): unfriendly names red again, towns closed") + " (" + repainted + " towns repainted).");
        }
    }
};

::ChaosMind.addWorldCheck("Chameleon Mask", function()
{
    ::ChaosMind.Mask.check();
});

::ChaosMind.HooksMod.hook("scripts/entity/world/settlement", function(q)
{
    // Each guarded like Armor Fixer's shop hook: a missing function is logged, never a load error.
    if (!q.contains("isEnterable", true) || !q.contains("onUpdateShopList", true))
    {
        ::logWarning("Chaos Mind: the settlement class lacks isEnterable or onUpdateShopList; the Chameleon Mask is incomplete.");
    }

    if (q.contains("isEnterable", true)) q.isEnterable = @(__original) function()
    {
        local ret = __original();

        if (!ret && this.m.IsActive && ::ChaosMind.Mask.isActive())
        {
            return true;
        }

        return ret;
    }

    if (q.contains("onUpdateShopList", true)) q.onUpdateShopList = @(__original) function( _id, _list )
    {
        try
        {
            if (_id.find("armorsmith") != null)
            {
                _list.push({ R = ::ChaosMind.Mask.ArmorerRarity, P = 1.0, S = ::ChaosMind.Mask.Script });
            }
            else if (_id.find("marketplace") != null)
            {
                _list.push({ R = ::ChaosMind.Mask.MarketRarity, P = 1.0, S = ::ChaosMind.Mask.Script });
            }
        }
        catch (e)
        {
        }

        return __original(_id, _list);
    }
});

// Names: the game paints an unfriendly entity's name red in world_entity.updatePlayerRelation. While
// masked, unfriendly towns and the parties of the factions the mask fools are painted purple.
::ChaosMind.HooksMod.hook("scripts/entity/world/world_entity", function(q)
{
    if (!q.contains("updatePlayerRelation", true))
    {
        ::logWarning("Chaos Mind: world_entity has no updatePlayerRelation; the Chameleon Mask can't recolour names.");
        return;
    }

    q.updatePlayerRelation = @(__original) function()
    {
        __original();

        try
        {
            if (!this.hasLabel("name") || this.isPlayerControlled() || this.isAlliedWithPlayer() || !::ChaosMind.Mask.isActive())
            {
                return;
            }

            local purple = this.isLocation()
                ? this.isLocationType(::Const.World.LocationType.Settlement)
                : ::ChaosMind.Mask.isPacifiedFaction(this.getFaction());

            if (purple)
            {
                this.getLabel("name").Color = ::ChaosMind.Mask.getPurple();
            }
        }
        catch (e)
        {
        }
    }
});

// No attacks: the world AI's attack behaviour picks the best known opponent in onEvaluate and walks
// to it in onExecute (ai_world_attack.nut, m.Target). A masked company is dropped as its target when
// the attacker belongs to a fooled faction. The company can still attack them itself.
::ChaosMind.HooksMod.hook("scripts/ai/world/behaviors/ai_world_attack", function(q)
{
    q.onEvaluate = @(__original) function( _entity )
    {
        local score = __original(_entity);

        try
        {
            if (this.m.Target != null && !::MSU.isNull(this.m.Target) && this.m.Target.isPlayerControlled() && ::ChaosMind.Mask.isPacified(_entity))
            {
                this.m.Target = null;
                return ::Const.World.AI.Behavior.Score.Zero;
            }
        }
        catch (e)
        {
        }

        return score;
    }

    q.onExecute = @(__original) function( _entity, _hasChanged )
    {
        try
        {
            if (this.m.Target != null && !::MSU.isNull(this.m.Target) && this.m.Target.isPlayerControlled() && ::ChaosMind.Mask.isPacified(_entity))
            {
                this.m.Target = null;
                return true;
            }
        }
        catch (e)
        {
        }

        return __original(_entity, _hasChanged);
    }
});
