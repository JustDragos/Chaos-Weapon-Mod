// Noble wrath (30 Nov): every N kills the blade takes (Mod Settings -> Mod specific ->
// "Deteriorate relationship threshold", 100 by default, 1-1000), the settlement nearest the
// company and the noble house that owns it think less of it, with a reason in their relations
// history. The town itself takes the bigger loss (TownLoss), its house a smaller one (HouseLoss)
// (30 Nov, you, after the house went hostile: "can you please apply this to Tangvall more and less
// to the house itself"). The kill happens in battle; the loss is queued in a world flag and paid on
// the world map right after, where the company is still standing on the battlefield, so "nearest"
// is the town nearest the fight. Several thresholds crossed in one battle are paid together.
::ChaosMind.NobleWrath <- {
    TownLoss = 10,
    HouseLoss = 3,
    PendingFlag = "ChaosMindNobleWrathPending",
    Reason = "Fear of the Chaos Mind's slaughter",
    LookupWarningShown = false,

    // Called by chaos_mind_effect after every blade kill (the count already includes it).
    function onSwordKill( _weapon, _user )
    {
        if (_weapon.m.Kills <= 0 || _weapon.m.Kills % ::ChaosMind.Settings.getNobleWrathKills() != 0)
        {
            return;
        }

        ::World.Flags.set(this.PendingFlag, this.getPending() + 1);
        local town = this.findTown();
        local who = town != null ? town.getName() : "The town nearby";
        ::logInfo("Chaos Mind: " + _weapon.m.Kills + " kills; " + who + " will lose " + this.TownLoss + " relation and its nobles " + this.HouseLoss + " after the battle.");

        try
        {
            local red = "[color=" + ::Const.UI.Color.NegativeValue + "]";
            ::Tactical.EventLog.log(who + " hears of " + _weapon.m.Kills + " souls taken by " + ::Const.UI.getColorizedEntityName(_user) + "'s blade " + red + "(-" + this.TownLoss + " relation, its nobles -" + this.HouseLoss + ")[/color]");
        }
        catch (e)
        {
        }
    }

    function getPending()
    {
        return ::World.Flags.has(this.PendingFlag) ? ::World.Flags.getAsInt(this.PendingFlag) : 0;
    }

    // The nearest living settlement to the company that has its own faction or an owner.
    function findTown()
    {
        local player = ::World.State.getPlayer();

        if (player == null)
        {
            return null;
        }

        local here = player.getTile();
        local nearest = null;
        local nearestDistance = 9999;

        foreach (town in ::World.EntityManager.getSettlements())
        {
            if (town == null || !town.isAlive() || (this.getTownFaction(town) == null && this.getOwnerFaction(town) == null))
            {
                continue;
            }

            local d = here.getDistanceTo(town.getTile());

            if (d < nearestDistance)
            {
                nearestDistance = d;
                nearest = town;
            }
        }

        return nearest;
    }

    // The town's own faction (the bar named after it in Factions & Relations). Southern city
    // states have none of their own; their owner is the city state.
    function getTownFaction( _town )
    {
        try
        {
            local faction = _town.getFactionOfType(::Const.FactionType.Settlement);

            if (!::MSU.isNull(faction))
            {
                return faction;
            }
        }
        catch (e)
        {
            if (!this.LookupWarningShown)
            {
                this.LookupWarningShown = true;
                ::logWarning("Chaos Mind: getFactionOfType failed on " + _town.getName() + " (" + e + "); finding town factions by name.");
            }
        }

        // Fallback: a town's own faction carries the town's name.
        try
        {
            foreach (faction in ::World.FactionManager.getFactions())
            {
                if (faction != null && faction.getType() == ::Const.FactionType.Settlement && faction.getName() == _town.getName())
                {
                    return faction;
                }
            }
        }
        catch (e)
        {
        }

        return null;
    }

    // The noble house (or southern city state) that owns the town. The settlement may keep it as
    // a weak reference (::MSU.isNull handles both); look the faction itself up by ID.
    function getOwnerFaction( _town )
    {
        try
        {
            local owner = _town.getOwner();

            if (::MSU.isNull(owner))
            {
                return null;
            }

            return ::World.FactionManager.getFaction(owner.getID());
        }
        catch (e)
        {
            return null;
        }
    }

    // World map: pay whatever the last battle queued.
    function check()
    {
        local pending = this.getPending();

        if (pending <= 0)
        {
            return;
        }

        local town = this.findTown();

        if (town == null)
        {
            return;
        }

        ::World.Flags.set(this.PendingFlag, 0);
        local townFaction = this.getTownFaction(town);
        local owner = this.getOwnerFaction(town);
        local text = "";

        // A town without a faction of its own (a southern city) puts the whole town loss on its owner.
        if (townFaction != null)
        {
            townFaction.addPlayerRelation(-this.TownLoss * pending, this.Reason);
            text = town.getName() + " loses " + (this.TownLoss * pending);
        }

        if (owner != null && (townFaction == null || owner.getID() != townFaction.getID()))
        {
            local loss = (townFaction != null ? this.HouseLoss : this.TownLoss) * pending;
            owner.addPlayerRelation(-loss, this.Reason);
            text += (text != "" ? ", " : "") + owner.getName() + " (its owners) " + loss;
        }

        ::logInfo("Chaos Mind: " + text + " relation for the blade's slaughter.");
    }
};

::ChaosMind.addWorldCheck("noble wrath", function()
{
    ::ChaosMind.NobleWrath.check();
});
