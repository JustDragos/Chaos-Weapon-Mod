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
//    (Const.Factions.HostileColor). For settlements, while the mask is active, red becomes black. A
//    world check notices the mask going on or off (or the blade changing hands) and refreshes every
//    settlement's label, so they turn red again without it.
//  - Sold: armorers (rarity ArmorerRarity) and, now and then, markets (MarketRarity), through
//    settlement.onUpdateShopList, which every shop building calls with its list before filling its
//    stash (a roll of 0-100 x the town's rarity multiplier must reach R).
::ChaosMind.Mask <- {
    ItemID = "armor.head.chaos_mind_mask",
    Script = "helmets/chaos_mind_mask",
    Value = 1500,
    ArmorerRarity = 10,
    MarketRarity = 85,
    BlackColor = null,
    LastActive = null,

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

    // An unfriendly town the mask lets the company into (its name is black now).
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

    function getBlack()
    {
        if (this.BlackColor == null)
        {
            this.BlackColor = ::createColor("#000000");
        }

        return this.BlackColor;
    }

    // World map: when the mask goes on or off, repaint every town's name.
    function check()
    {
        local active = this.isActive();

        if (active == this.LastActive)
        {
            return;
        }

        local first = this.LastActive == null;
        this.LastActive = active;
        local count = 0;

        foreach (town in ::World.EntityManager.getSettlements())
        {
            if (town != null && town.isAlive())
            {
                town.updatePlayerRelation();
                count += 1;
            }
        }

        if (!first || active)
        {
            local wearer = this.getWearer();
            ::logInfo("Chaos Mind: the Faceless Mask is " + (active ? "on (" + wearer.getName() + "): unfriendly towns open and show black names" : "off: unfriendly towns are closed and red again") + " (" + count + " towns repainted).");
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
    if (!q.contains("isEnterable", true) || !q.contains("updatePlayerRelation", true) || !q.contains("onUpdateShopList", true))
    {
        ::logWarning("Chaos Mind: the settlement class lacks isEnterable, updatePlayerRelation or onUpdateShopList; the Faceless Mask is incomplete.");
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

    if (q.contains("updatePlayerRelation", true)) q.updatePlayerRelation = @(__original) function()
    {
        __original();

        try
        {
            if (this.hasLabel("name") && !this.isAlliedWithPlayer() && ::ChaosMind.Mask.isActive())
            {
                this.getLabel("name").Color = ::ChaosMind.Mask.getBlack();
            }
        }
        catch (e)
        {
        }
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
