// Chaos Protection (tier 1 perk, perk.chaos_protection): immune to Chaos Mind's black cloud and
// curse, can't be sacrificed (Brother / Mass Sacrifice), doesn't flee from sacrifice terror.
// No morale check from being hit or injured (28 Nov, you: "make the perk chaos protection make it so
// you don't get a morale check when hit or getting an injury"): the game's one on-hit check, which also
// covers injuring hits (Legends actor.onDamageReceived), is skipped when IsAffectedByLosingHitpoints is
// off; the perk turns it off. Costs -20 Resolve (perk_chaos_protection.nut).
::ChaosMind.ChaosProtectionResolvePenalty <- 20;

// The Red Dragon has it too (27 Nov, you: "give the dragon the chaos protection perk"), and it counts
// for all seven of its pieces: the body holds the perk, the head, tail and wings share its flag.
::ChaosMind.isProtected <- function( _actor )
{
    if (_actor == null)
    {
        return false;
    }

    return _actor.getSkills().hasSkill("perk.chaos_protection") || _actor.getFlags().has("chaos_mind_red_dragon");
};

::Const.Strings.PerkName.ChaosProtection <- "Chaos Protection";
::Const.Strings.PerkDescription.ChaosProtection <- "A ward of runes keeps the blade's hunger at bay. Immune to Chaos Mind's black cloud and its curse, "
    + "can't be sacrificed with Brother Sacrifice or Mass Sacrifice, and never flees from seeing a sacrifice. "
    + "Being hit or injured never shakes his resolve: no morale check from losing hitpoints. "
    + "Holding the ward weighs on the mind: [color=" + ::Const.UI.Color.NegativeValue + "]-" + ::ChaosMind.ChaosProtectionResolvePenalty + "[/color] Resolve.";

local chaosProtectionPerk = {
    ID = "perk.chaos_protection",
    Script = "scripts/skills/perks/perk_chaos_protection",
    Name = ::Const.Strings.PerkName.ChaosProtection,
    Tooltip = ::Const.Strings.PerkDescription.ChaosProtection,
    Icon = "skills/chaos_mind/chaos_protection.png",
    IconDisabled = "skills/chaos_mind/chaos_protection_sw.png",
    Row = 0,
    Unlocks = 0
};
::Const.Perks.Perks[0].push(chaosProtectionPerk);
::Const.Perks.LookupMap[chaosProtectionPerk.ID] <- chaosProtectionPerk;
