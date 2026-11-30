// The Faceless Mask (1 Dec, you: "make a "mask" that makes me be able to enter the town. make the
// title of the towns black"; then: "the blade owner needs to have it equipped as a helmet. sold in
// the armory, maybe at random markets" and "Every red town (red title; not friendly) becomes black.
// They turn red again the mask is not equipped").
//  - Item: scripts/items/helmets/chaos_mind_mask.nut, built on the game's assassin face mask.
//  - Active while the brother holding Chaos Mind in his main hand wears it in his head slot.
//  - Active: settlement.isEnterable() also says yes for a town that would refuse the company, so it
//    opens the normal town screen (and, being enterable, isn't offered to Storm: take the mask off
//    to storm a town).
//  - Labels: the game paints an unfriendly entity's name red in world_entity.updatePlayerRelation
//    (Const.Factions.HostileColor). While the mask is active, unfriendly towns and the parties of the
//    factions it fools are painted purple instead (black until 1 Dec). A world check notices the mask
//    going on or off (or the blade changing hands) and repaints them, so they turn red again without it.
//  - No attacks (1 Dec): parties of noble houses, towns (militia) and southern city states don't
//    attack the masked company (ai_world_attack hook at the bottom). Bandits, beasts and the rest do.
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
    // Purple since 1 Dec (you: "instead of red use purple. instead of our dark use purple"); black before.
    PurpleColor = null,
    LastActive = null,
    LastPartyRefresh = 0.0,
    // Factions fooled by the mask: their parties don't attack the masked company (1 Dec, you: "make
    // the nobles not be able to attack me", with a screenshot of village militia attacking).
    PacifiedTypes = null,

    function isMask( _item )
    {
        return _item != null && _item.getID() == this.ItemID;
    }

    // The blade's wielder, if he wears the mask.
    function getWearer()
    {
        foreach (bro in ::World.getPlayerRoster().getAll())
        {
            if (::ChaosMind.isSword(bro.getMainhandItem()))
            {
                return this.isMask(bro.getItems().getItemAtSlot(::Const.ItemSlot.Head)) ? bro : null;
            }
        }

        return null;
    }

    function isActive()
    {
        try
        {
            return this.getWearer() != null;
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
        local count = this.repaint();

        if (!first || active)
        {
            local wearer = this.getWearer();
            ::logInfo("Chaos Mind: the Faceless Mask is " + (active ? "on (" + wearer.getName() + "): unfriendly towns open, nobles and militia leave you be, their names are purple" : "off: unfriendly towns are closed, nobles and militia hunt you again, names red") + " (" + count + " towns repainted).");
        }
    }
};

::ChaosMind.addWorldCheck("Faceless Mask", function()
{
    ::ChaosMind.Mask.check();
});

::ChaosMind.HooksMod.hook("scripts/entity/world/settlement", function(q)
{
    // Each guarded like Armor Fixer's shop hook: a missing function is logged, never a load error.
    if (!q.contains("isEnterable", true) || !q.contains("onUpdateShopList", true))
    {
        ::logWarning("Chaos Mind: the settlement class lacks isEnterable or onUpdateShopList; the Faceless Mask is incomplete.");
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
        ::logWarning("Chaos Mind: world_entity has no updatePlayerRelation; the Faceless Mask can't recolour names.");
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
