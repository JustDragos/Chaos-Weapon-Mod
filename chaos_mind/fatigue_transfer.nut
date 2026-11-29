// Fatigue Transfer (tier 6 perk, perk.fatigue_transfer). Grants actives.fatigue_transfer.
::Const.Strings.PerkName.FatigueTransfer <- "Fatigue Transfer";
::Const.Strings.PerkDescription.FatigueTransfer <- "Unlocks the 'Fatigue Transfer' skill: for [color=" + ::Const.UI.Color.PositiveValue
    + "]1[/color] AP, move all of your fatigue onto an adjacent enemy, up to his maximum, and drop to [color="
    + ::Const.UI.Color.PositiveValue + "]0[/color] fatigue yourself. Can be used once every 3 turns.";

local fatigueTransferPerk = {
    ID = "perk.fatigue_transfer",
    Script = "scripts/skills/perks/perk_fatigue_transfer",
    Name = ::Const.Strings.PerkName.FatigueTransfer,
    Tooltip = ::Const.Strings.PerkDescription.FatigueTransfer,
    Icon = "skills/chaos_mind/fatigue_transfer_perk.png",
    IconDisabled = "skills/chaos_mind/fatigue_transfer_perk_sw.png",
    Row = 5,
    Unlocks = 5
};
::Const.Perks.Perks[5].push(fatigueTransferPerk);
::Const.Perks.LookupMap[fatigueTransferPerk.ID] <- fatigueTransferPerk;

// 27 Nov (you: "when having 1 action point, the game skips the turn when I have fatigue transfer
// available"): the game ends a brother's turn by itself once he has fewer than
// Const.Movement.AutoEndTurnBelowAP (2) action points, unless he could still use Adrenaline
// (actor.isTurnDone, readable in the Legends copy): Adrenaline counts while it's affordable (AP and
// fatigue) and its effect isn't already on him.
// Same day, second version (you: "pls use the same algorithm adrenaline uses for both fatigue
// transfer and carnal storage (which costs 0 ap btw)"): both skills get exactly that rule. Each keeps
// the turn open while it's usable and affordable and hasn't been used this turn (Adrenaline's "effect
// already on him"): Fatigue Transfer's cooldown starts when it's used; Carnal Storage remembers its
// use until the brother's next turn. No adjacent-enemy check any more, as Adrenaline has none.
// The AI, a stunned brother, and a turn you end or skip yourself are unchanged.
::ChaosMind.KeepTurnOpen <- {
    SkillIDs = [ "actives.fatigue_transfer", "actives.carnal_storage" ],

    function canStillUse( _actor )
    {
        foreach (id in this.SkillIDs)
        {
            local skill = _actor.getSkills().getSkillByID(id);

            if (skill == null || !skill.isUsable() || !skill.isAffordable())
            {
                continue;
            }

            if (("UsedThisTurn" in skill.m) && skill.m.UsedThisTurn)
            {
                continue;
            }

            return true;
        }

        return false;
    }
};

::ChaosMind.HooksMod.hook("scripts/entity/tactical/actor", function(q)
{
    if (!q.contains("isTurnDone", true))
    {
        ::logWarning("Chaos Mind: actor has no isTurnDone; Fatigue Transfer and Carnal Storage may end the turn early.");
        return;
    }

    q.isTurnDone = @(__original) function()
    {
        local done = __original();

        if (!done || this.m.IsTurnDone || this.m.IsSkippingTurn)
        {
            return done;
        }

        try
        {
            if (this.isPlayerControlled() && this.isPlacedOnMap() && !this.m.CurrentProperties.IsStunned
                && ::ChaosMind.KeepTurnOpen.canStillUse(this))
            {
                return false;
            }
        }
        catch (e)
        {
        }

        return done;
    }
});
