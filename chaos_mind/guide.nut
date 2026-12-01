// Chaos Guide: a book (scripts/items/misc/chaos_guide_item.nut) holding the full explanation of
// every item and perk in this mod, so their tooltips can stay short.
//  - Given with Chaos Mind at The Frozen Eye (::ChaosMind.Altar).
//  - Given back whenever Chaos Mind kills and the company has no guide (chaos_mind_effect).
//  - Given once on the world map to a company that already owns Chaos Mind (older saves).
//  - Read with Ctrl+G (world map and battle, rebindable) or by right-clicking it in the stash.
::ChaosMind.Guide <- {
    ItemID = "misc.chaos_guide",
    Script = "scripts/items/misc/chaos_guide_item",
    GivenFlag = "ChaosMind.GuideGiven",
    KeybindID = "openChaosGuide",
    LastHourChecked = -1,
    Screen = null,

    function find()
    {
        foreach (item in ::World.Assets.getStash().getItems())
        {
            if (item != null && item.getID() == this.ItemID)
            {
                return item;
            }
        }

        return null;
    }

    // Puts a new guide in the stash. Returns it, or null if the stash is full.
    function give( _why )
    {
        local guide = ::new(this.Script);

        if (!::World.Assets.getStash().add(guide))
        {
            ::logInfo("Chaos Mind: no room in the stash for the Chaos Guide (" + _why + ").");
            return null;
        }

        ::World.Flags.set(this.GivenFlag, true);
        ::logInfo("Chaos Mind: the Chaos Guide was put in the stash (" + _why + ").");
        return guide;
    }

    // After a Chaos Mind kill: the company gets the guide back if it has none.
    function onSwordKill( _user )
    {
        if (this.find() != null || this.give("Chaos Mind killed and the company had no guide") == null)
        {
            return;
        }

        try
        {
            ::Tactical.EventLog.log("The Chaos Guide returns to the company's stash");
        }
        catch (e)
        {
        }
    }

    // World map, once an hour: a company that owns Chaos Mind but was never given the guide
    // (a save from before it existed) gets one.
    function check()
    {
        if (::World.Flags.has(this.GivenFlag) && ::World.Flags.get(this.GivenFlag))
        {
            return;
        }

        local hour = ::ChaosMind.getHour();

        if (hour == this.LastHourChecked)
        {
            return;
        }

        this.LastHourChecked = hour;

        if (::ChaosMind.findSword() != null && this.find() == null)
        {
            this.give("the company owns Chaos Mind");
        }
    }

    function open()
    {
        if (this.Screen == null)
        {
            ::logWarning("Chaos Mind: the Chaos Guide window isn't there; it can't open.");
            return false;
        }

        this.Screen.show({ Title = "Chaos Guide", Chapters = this.getChapters() });
        return true;
    }

    // Hotkey: opens or closes the guide, if the company owns one. Otherwise the key is passed on.
    function toggle()
    {
        if (this.Screen != null && this.Screen.isShowing())
        {
            this.Screen.hide();
            return true;
        }

        if (this.find() == null)
        {
            return false;
        }

        return this.open();
    }

    // The book's text. Each chapter has a title, an optional kind shown after it ("ability", "perk"...)
    // and lines: "# " starts a heading, "- " a bullet, anything else is a paragraph.
    function getChapters()
    {
        local cs = ::ChaosMind.CarnalStorage;
        local cc = ::ChaosMind.ChaosCircle;
        local sa = ::ChaosMind.SoulArrow;
        local ut = ::ChaosMind.UsedToIt;
        local chapters = [];

        local blade = [
            "A legendary two-handed greatsword. It swings with Overhead Strike, Split and Swing, like any greatsword, and deals 100 to 120 base damage.",
            "# Armor penetration",
            "- +" + (::ChaosMind.ArmorPenetrationBonus * 100).tointeger() + "% more of each hit goes past armor straight to hitpoints than with a greatsword. The weapon's tooltip shows the total.",
            "# Damage",
            "- +0.5% damage for every point of the wielder's Melee Skill. With the Chaos Armor perk this doubles to +1% per point.",
            "- +1% damage for every 10 kills the blade has taken, with no cap.",
            "# The black cloud",
            "- Every hit spreads damage to everyone around the target, friend or foe, except the wielder: 50% of the hit's damage 1 tile away, 25% at 2 tiles.",
            "- Armor still applies. Swing and Split make one cloud for each enemy they hit.",
            "- Brothers with Chaos Protection are untouched by it.",
            "# The curse",
            "- Every hit also deals 200% of its damage to each of the wielder's allies within 2 tiles of him.",
            "- Keep your other brothers at least 3 tiles away, or give them Chaos Protection.",
            "# Kills",
            "- Every death the blade causes counts, brothers included: its attacks, the black cloud, the curse, Brother Sacrifice and Mass Sacrifice. The count is saved with the sword.",
            "- Every enemy it kills, by attack or cloud, gives Carnal Storage energy: the hitpoints he lost to the killing blow divided by " + cs.HitpointsPerEnergy + ".",
            "# Drawing champions",
            "- +2% chance for every 20 kills, up to 35%: at the start of each battle the wielder fights in, every enemy that can become a champion rolls this chance on top of the normal one.",
            "# Milestones",
            "- 100 kills: the blade awakens as Chaos Mind, the Devourer, and gives the company the Soul Arrow.",
            "- 100, 200 and 500 kills: each opens a part of the Black Skull hunt, which makes the blade give its wielder more max fatigue (see The Black Skull).",
            "- Every " + ::ChaosMind.Settings.getNobleWrathKills() + " kills (Mod Settings, Mod specific: Deteriorate relationship threshold): the town nearest the fight hears of the slaughter and loses " + ::ChaosMind.NobleWrath.TownLoss + " relation with your company, and the noble house that owns it " + ::ChaosMind.NobleWrath.HouseLoss + ", paid when you're back on the world map.",
            "- 100, 250 and 500 kills: tavern patrons start telling rumors about your company and its blade, more often the more it has killed.",
            "- 250, 500 and 750 kills: the world map grows purple edges, a thin band, then a thicker shifting glow, then veins like the blade's own.",
            "- 500 kills: the gorged form. The blade changes its look. Every kill the wielder makes improves his mood by 1, and after a Brother or Mass Sacrifice he becomes Confident.",
            "# Granted skills",
            "- Carnal Storage, Brother Sacrifice and Mass Sacrifice, while it's equipped. Each has its own chapter."
        ];

        local sword = ::ChaosMind.findSword();

        if (sword != null)
        {
            blade.insert(1, "Your blade has " + sword.m.Kills + " kills: +" + sword.getKillBonus() + "% damage and +" + sword.getChampionBonus() + "% chance to draw champions.");
        }

        chapters.push({ Title = "The Frozen Eye", Kind = "location", Lines = [
            "Chaos Mind is buried point-first in a mound of snow far in the frozen north: The Frozen Eye. There is one in every campaign, on snow or snowy forest, at least 6 tiles from any settlement.",
            "Press " + ::ChaosMind.getLocateKey() + " on the world map to see which way it lies and how far, until the sword is claimed.",
            "# The price",
            "- The eye demands eight lives. You choose the eight brothers yourself in a window; Offer them unlocks once exactly eight are chosen.",
            "- You need at least eight eligible brothers and one more who stays. Your player character can never be offered.",
            "- The sword goes to the stash first. If the stash is full, nothing happens and nobody dies.",
            "- Each offered brother's gear goes to the stash, and he is recorded as fallen.",
            "- The blade starts with 8 kills, one for each of them. This guide comes with it."
        ]});
        chapters.push({ Title = "Chaos Mind", Kind = "weapon", Lines = blade });
        local q = ::ChaosMind.Quest;
        local skull = [
            "A three-part hunt that opens as the blade feeds. Each part must be finished before the next.",
            "# When it's offered",
            "- Part 1 at " + q.Tiers[0].Kills + " kills, part 2 at " + q.Tiers[1].Kills + ", part 3 at " + q.Tiers[2].Kills + ". The kills count is your Chaos Mind's.",
            "- Once the blade has enough kills, the next town you come to offers it as a contract, with a purple banner. Negotiate it like any other: it pays crowns on your return as well as its own reward, and while it runs it is your one active contract.",
            "# The hunt",
            "- Accepting spawns a party under a black skull banner " + q.MinSpawnDistance + " to " + q.MaxSpawnDistance + " tiles from that town, led by a champion. It's marked on the map with a ring, and other parties leave it alone.",
            "- Part 1: " + q.Tiers[0].Name + " (five brigand champions). Part 2: " + q.Tiers[1].Name + " (twelve barbarian champions). Part 3: " + q.Tiers[2].Name + " (fourteen orc champions).",
            "- " + ::ChaosMind.getLocateKey() + " shows where it is.",
            "- Its leader must die to Chaos Mind: the wielder's attacks, the black cloud or the curse. Once the party is gone, the part is done if he did.",
            "- If he dies any other way (another brother, a duel won by someone else), the part fails and is offered again from the next day, with a new party.",
            "# The reward",
            "- While wielding Chaos Mind, extra max fatigue for every +1% damage the blade has from kills: +" + q.Tiers[0].Rate + " after part 1, +" + q.Tiers[1].Rate + " after part 2, +" + q.Tiers[2].Rate + " after part 3 (rounded down). It grows as the blade keeps killing.",
            "- Example: at 500 kills (+50% damage) with all three parts done, +" + ::Math.floor(q.Tiers[2].Rate * 50) + " max fatigue."
        ];

        local done = q.getDone();

        if (q.getActive() != 0)
        {
            skull.insert(1, "Now hunting: part " + q.getActive() + ", " + q.Tiers[q.getActive() - 1].Name + ".");
        }
        else if (done < q.Tiers.len())
        {
            skull.insert(1, "Parts done: " + done + " of " + q.Tiers.len() + ". The next opens at " + q.Tiers[done].Kills + " kills.");
        }
        else
        {
            skull.insert(1, "All three parts are done.");
        }

        if (sword != null && done > 0)
        {
            skull.insert(2, "Your blade gives its wielder +" + q.getStaminaBonus(sword) + " max fatigue.");
        }

        chapters.push({ Title = "The Black Skull", Kind = "quest", Lines = skull });

        local army = ::ChaosMind.Army;
        local armyLines = [
            "A three-part contract against hosts of the dead. Each part opens with the blade's kills and is offered like the Black Skull: the next town you come to has it as a contract (purple banner, white skull).",
            "# The parts",
            "- Part 1 at " + army.Tiers[0].Kills + " kills: " + army.Tiers[0].Count + " skeletons. Part 2 at " + army.Tiers[1].Kills + ": " + army.Tiers[1].Count + ". Part 3 at " + army.Tiers[2].Kills + ": " + army.Tiers[2].Count + ".",
            "- The host stands in groups of " + army.GroupSize + " near the town, each a battle of its own. Destroy every group to finish, then return to the town to be paid.",
            "- It can't fail.",
            "# The skeletons",
            "- Plain Ancient Auxiliaries, the weakest of the dead, with " + (army.HitpointsMult * 100).tointeger() + "% of their usual hitpoints. Never champions, not even from the blade.",
            "- Their turns play " + ::ChaosMind.Settings.getHiddenEnemySpeed().tointeger() + " times faster (the hidden enemy turn speed in Mod Settings), even in sight, so you don't wait on fifty skeletons walking one by one. Your brothers' turns run at normal speed.",
            "- Every one the blade kills counts towards its kills."
        ];
        local armyActive = army.getActive();

        if (armyActive != 0)
        {
            armyLines.insert(1, "Now fighting part " + armyActive + ": " + army.getTargets().len() + " group(s) left.");
        }
        else if (army.getDone() < army.Tiers.len())
        {
            armyLines.insert(1, "Parts done: " + army.getDone() + " of " + army.Tiers.len() + ". The next opens at " + army.Tiers[army.getDone()].Kills + " kills.");
        }
        else
        {
            armyLines.insert(1, "All three parts are done.");
        }

        chapters.push({ Title = "Army of the Past", Kind = "quest", Lines = armyLines });

        local aura = ::ChaosMind.Aura;
        local auraLines = [
            "A hunt that opens at " + aura.AuraKills + " Chaos Mind kills. Its reward is the amulet Aura of 10.",
            "# The hunt",
            "- Once the blade has enough kills, the next town you come to offers it as a contract, with a purple banner. Negotiate it like any other: it pays crowns on your return as well as its own reward, and while it runs it is your one active contract.",
            "- Accepting brings out The Ten: one party of ten named human champions, marked on the map near that town. Other parties leave it alone, and " + ::ChaosMind.getLocateKey() + " shows where it is.",
            "- Kill all ten, any way you like. The hunt can't fail; whatever is left of them waits for you.",
            "# Aura of 10",
            "- An amulet for the accessory slot.",
            "- While any brother wears it, the company counts on the world map as at least a company of ten seasoned men (strength " + aura.CompanyStrength + "). Small and weak parties won't attack you and keep away, so you skip easy fights.",
            "- Parties strong enough to take on such a company still come for you."
        ];
        local auraState = aura.getState();

        if (auraState == 1)
        {
            auraLines.insert(1, "Now hunting The Ten.");
        }
        else if (auraState == 2)
        {
            auraLines.insert(1, "The Ten are dead; the amulet is yours.");
        }

        chapters.push({ Title = "Aura of 10", Kind = "quest", Lines = auraLines });


        local dragon = ::ChaosMind.Dragon;

        local dragonLines = [

            "It sleeps in its lair, the " + ::ChaosMind.DragonLair.Name + ", among the mountains, from the start of the campaign. " + ::ChaosMind.getHotkey("showFrozenEyeDirection", "Ctrl+F") + " shows where it is. Go there and attack it whenever you are ready; leave or lose and it waits for you.", "At " + dragon.Kills + " Chaos Mind kills a contract opens: the next town you come to has it, with a purple banner. It marks the lair on the map, and the town pays " + dragon.ContractPay + " crowns on your return. Slay the dragon before taking the contract and the bounty is paid on the spot instead; the contract is then never offered.",

            "# The dragon",

            "- It fills seven hexes: its body in the middle, its head in front, its tail behind and two wings on each side. Strike any of them: they share one pool of " + ::Const.Tactical.Actor.ChaosMindRedDragon.Hitpoints + " health.",

            "- It starts every battle in the air and lands on its first turn, near your company. Everyone next to where it lands takes " + dragon.LandingDamageMin + "-" + dragon.LandingDamageMax + " crushing damage and is thrown back a hex.",

            "- It starts every battle in the sky, and every " + dragon.FlyEvery + "th turn it takes to the sky again: for a turn it can't be seen or hurt, then it lands again somewhere else. The turn before, it rears up with its wings spread.",

            "- It breathes fire on everything up to " + dragon.BreathRange + " hexes in front of its head, and the ground burns until its next turn. It needs " + (dragon.BreathEvery - 1) + (dragon.BreathEvery == 2 ? " turn" : " turns") + " to draw breath again. Stay beside it or behind it.",

            "- Every " + dragon.RoarEvery + "rd turn it roars: every brother within " + dragon.RoarRange + " hexes checks morale, twice if close.",

            "- Where it fights, the ground turns to scorched rock with " + ::ChaosMind.DragonGround.LavaMin + "-" + ::ChaosMind.DragonGround.LavaMax + " tiles of lava. Stepping onto lava or ending a turn on it burns for 15-30 fire damage; hover over a tile to see it.",
            "- Its hoard and scales go to the company that slays it."

        ];

        local dragonState = dragon.getState();

        local back = dragon.getReturnText();
        local backDays = ::ChaosMind.Settings.getDragonRespawnDays();
        dragonLines.insert(0, dragonState == 2 ? "The Red Dragon is slain." + (back != null ? " " + back : "")
            : dragonState == 1 ? "The hunt is on: the lair is marked on your map."
            : dragon.getRespawns() > 0 ? "It has returned to its lair. No contract this time: its hoard is the reward."
            : "It waits in its lair; the contract isn't offered yet.");
        dragonLines.push(backDays > 0
            ? "- Once slain, it returns after " + backDays + " day" + (backDays == 1 ? "" : "s") + " to the same lair, which stays on the map while it's gone (Mod Settings, Mod specific: Dragon respawn). A returned dragon brings no contract and no bounty."
            : "- Once slain, it never returns (Mod Settings, Mod specific: Dragon respawn is 0).");

        chapters.push({ Title = "The Red Dragon", Kind = "quest", Lines = dragonLines });
        local storm = ::ChaosMind.Storm;
        chapters.push({ Title = "Storming Towns", Kind = "event", Lines = [
            "A town whose gates are shut on your company can be taken by force.",
            "# When",
            "- Walk into a town that won't let you in: it no longer likes your company (its own bar in Factions & Relations, or for castles and southern cities its lords').",
            "- Blade kills sour the nearest town (see Chaos Mind, Milestones), so the blade's slaughter closes gates on its own.",
            "# The attack",
            "- Choosing to storm costs " + storm.StormTownLoss + " relation with the town and " + storm.StormHouseLoss + " with its lords, win or lose.",
            "- Defenders: its militia, plus its lords' soldiers if the lords are hostile too (southern cities: the city's soldiers), behind a palisade (villages) or stone walls (castles, southern cities). They grow with the town's size and your company's strength. Parties standing at the town may join.",
            "# The spoils",
            "- Win: about " + storm.LootPerSize + " crowns per size of the town, up to " + storm.LootItems + " goods from its market, and the town is Raided for " + storm.RaidedDays + " days (fewer recruits, poorer shops). It can't be stormed again while Raided.",
            "- Lose or retreat: nothing more; the relation is already lost.",
            "- Turn it off in Mod Settings, Mod specific: Storm hostile towns" + (::ChaosMind.Settings.isStormOn() ? " (on now)." : " (off now)."),
            "- While the whole company wears Chameleon Masks, closed towns let you in instead; unmask to storm one."
        ]});
        chapters.push({ Title = "Duel Of Ages", Kind = "location", Lines = [
            "Ruins with every company's name cut into the stones. One in every world, always there (Ctrl+B finds it).",
            "# Leave your mark",
            "- Enter and carve your company's name: its battle line as it is today (every brother in the two battle rows, not the reserves) is recorded with names, levels, attributes, perks, traits, injuries, gear and faces.",
            "- The record is kept outside the save, so every other campaign can see it. Marking again from the same campaign replaces it.",
            "# Call out a company",
            "- Enter and pick a company that left its mark, in this save or any other: it fights you here, man for man, in its old rows, under its own banner.",
            "- The game's AI fights for them. Their gear doesn't drop: the fight is the whole reward. Win or lose, you can come back and fight again.",
            "- A blade carried by the other side feeds nothing of yours."
        ]});
        local maskCount = ::ChaosMind.Mask.count();
        chapters.push({ Title = "Chameleon Mask", Kind = "item", Lines = [
            "A hooded chameleon mask. Absurd up close; from the gate, one more hired sword among many.",
            "- It only works when every brother in the company wears one in his head slot. The blade plays no part.",
            "- It protects little: only " + ::ChaosMind.Mask.Durability + " durability, so a masked brother takes head hits almost bare.",
            "- While the whole company is masked, unfriendly noble houses, towns and southern city states (red names on the map) turn purple: their parties don't attack you, and their towns let you in to trade, hire and take contracts. Unmask anyone and they're red, hostile and closed again.",
            "- Your relations with them don't change; the masks only hide who you are. You can still attack them.",
            "- Bandits, beasts and the rest still come for you.",
            "- A masked company can't storm a town: it simply walks in.",
            "- Sold by armorers, and now and then at a market.",
            "- Masked now: " + maskCount[0] + " of " + maskCount[1] + " brothers" + (::ChaosMind.Mask.isActive() ? " (the masks work)." : ".")
        ]});
        chapters.push({ Title = "Carnal Storage", Kind = "ability", Lines = [
            "A skill granted by Chaos Mind. 0 AP. It opens a window where the wielder trades his own body for energy, and spends energy on damage.",
            "# Sacrifices",
            "- Fatigue: " + cs.FatiguePerEnergy + " fatigue for 1 energy.",
            "- Blood: " + cs.HitpointsPerEnergy + " hitpoints for 1 energy. It always leaves him at least 1 hitpoint.",
            "- Flesh: one random minor injury he doesn't already have, for " + cs.InjuryEnergy + " energy.",
            "- Choose how many at once. A sacrifice you can't afford is greyed out.",
            "# Other sources of energy",
            "- Enemies killed by the blade or its cloud: the hitpoints they lost to the killing blow divided by " + cs.HitpointsPerEnergy + ".",
            "- Brothers struck by Brother or Mass Sacrifice: all the hitpoints they had, divided by " + cs.HitpointsPerEnergy + ".",
            "# Spending",
            "- Unleash: " + cs.UnleashCost + " energy for +" + (cs.DamagePerStack * 100).tointeger() + "% damage until the battle ends, up to " + cs.MaxStacks + " times (+" + (cs.DamagePerStack * cs.MaxStacks * 100).tointeger() + "%).",
            "- Overflow: once fully unleashed, every " + cs.OverflowCost + " stored energy automatically becomes another +" + (cs.OverflowDamage * 100).tointeger() + "% damage until the battle ends.",
            "# After the battle",
            "- Energy and every bonus are lost when the battle ends.",
            "- The status effect Carnal Storage shows the energy stored and the current bonus."
        ]});
        chapters.push({ Title = "Brother Sacrifice", Kind = "ability", Lines = [
            "A skill granted by Chaos Mind. 4 AP, 10 fatigue. Targets one adjacent brother.",
            "- He takes a full Chaos Mind strike: the weapon's damage with the Melee Skill bonus, the kill bonus and the wielder's damage bonuses. It always hits and ignores armor.",
            "- He always dies. He can't survive with a permanent injury, and Nine Lives doesn't save him.",
            "- All the hitpoints he had become energy: " + cs.HitpointsPerEnergy + " hitpoints for 1.",
            "- His death counts as a kill for the blade. There is no cloud or curse.",
            "- Brothers with Chaos Protection can't be chosen.",
            "- Every other brother's mood drops, and on the field they flee in terror (see Sacrifice Terror)."
        ]});
        chapters.push({ Title = "Mass Sacrifice", Kind = "ability", Lines = [
            "A skill granted by Chaos Mind. 6 AP, 25 fatigue. Only usable while at least one brother stands next to the wielder.",
            "- Every brother in the 6 tiles around him takes the same strike as Brother Sacrifice, and every one of them dies.",
            "- Brothers with Chaos Protection are skipped.",
            "- All the hitpoints lost become energy (" + cs.HitpointsPerEnergy + " for 1), and every death counts as a kill for the blade.",
            "- Every other brother's mood drops, and on the field they flee in terror (see Sacrifice Terror)."
        ]});
        chapters.push({ Title = "Sacrifice Terror", Kind = "effect", Lines = [
            "After any Brother or Mass Sacrifice, every other brother on the field is Terrified by the Sacrifice.",
            "- He drops to Fleeing at once and can't rally until the battle ends. Rally the Troops doesn't help him.",
            "- The wielder who did it is spared, as is anyone with Only Chaos Matters or Chaos Protection.",
            "- It is removed when the battle ends.",
            "# Hatred",
            "If the wielder has Only Chaos Matters, the company hates him for it: see that perk."
        ]});
        chapters.push({ Title = "Soul Arrow", Kind = "item", Lines = [
            "The Devourer's gift. The first time any Chaos Mind the company owns reaches 100 kills, the event The Devourer's Gift puts a Soul Arrow in the stash. Once per campaign. If the stash is full, it asks you to make room and tries again the next day.",
            "# The arrow",
            "- It goes in the quiver (ammo) slot, but holds no arrows or bolts: a bow or crossbow can't shoot with it.",
            "- If the brother carrying it falls, it can be looted like any item.",
            "# The skill",
            "- Soul Arrow: 0 AP, " + sa.FatigueCost + " fatigue, once per battle. +" + sa.BonusAP + " Action Points this turn, even when he is already at full AP.",
            "# Recharging",
            "- After each battle, a spent arrow takes " + sa.RefillCost + " ammo from the company's supplies to recharge.",
            "- With less than " + sa.RefillCost + " ammo it stays empty and tries again after the next battle.",
            "- Only an arrow equipped by a brother who fought in the battle recharges, not one in the stash."
        ]});
        chapters.push({ Title = "Armor Fixer", Kind = "item", Lines = [
            "A field repair kit. Every armorer, north and south, sells up to 3.",
            "- Carried in a bag slot.",
            "- Right-click it in the bag on the world map: repairs him at once, free.",
            "- Use Armor Fixer: 3 AP, no fatigue, single use (its button, or right-click it in the bag on his turn). Repairs up to " + ::ChaosMind.ArmorFixer.Repair + " armor: body armor first, the rest to the helmet. Never above maximum.",
            "- Greyed out when there's nothing to repair, so it can't be wasted.",
            "- Several in one bag give one button each."
        ]});
        chapters.push({ Title = "Chaos Protection", Kind = "perk", Lines = [
            "Perk, tier 1.",
            "- Immune to Chaos Mind's black cloud and its curse.",
            "- Can't be sacrificed: Brother Sacrifice can't target him, Mass Sacrifice skips him.",
            "- Never flees from Sacrifice Terror.",
            "- Not touched by a Chaos Circle: neither screamed at nor slowed.",
            "- No morale check when hit or injured.",
            "- The cost: -" + ::ChaosMind.ChaosProtectionResolvePenalty + " Resolve while he has the perk."
        ]});
        chapters.push({ Title = "Vampire Allegiance", Kind = "perk", Lines = [
            "Perk, tier 2. Works for any brother with any weapon; Chaos Mind isn't needed.",
            "- Every kill he makes heals him for " + ::ChaosMind.VampireAllegiance.HealPercent + "% of the victim's maximum hitpoints (at least 1).",
            "- Example: killing a 100 hitpoint enemy heals him " + ::ChaosMind.VampireAllegiance.HealPercent + ".",
            "- Never above his own maximum.",
            "- Kills by the blade's black cloud and curse, and Brother or Mass Sacrifice, count too when he made them."
        ]});
        local ta = ::ChaosMind.TrollAllegiance;
        local taPercent = ::Math.round((ta.RecoveryMult - 1.0) * 100);
        chapters.push({ Title = "Troll Allegiance", Kind = "perk", Lines = [
            "Perk, tier 3. Works for any brother; Chaos Mind isn't needed. All his recovery is +" + taPercent + "%.",
            "# In battle",
            "- The fatigue he recovers each turn: 15 becomes " + ::Math.round(15 * ta.RecoveryMult) + ", and bonuses from other perks are raised too.",
            "- Healing from Vampire Allegiance.",
            "# On the world map",
            "- His hitpoints heal " + taPercent + "% faster.",
            "- His injuries heal " + taPercent + "% faster, as long as the company has medicine."
        ]});
        chapters.push({ Title = "Only Chaos Matters", Kind = "perk", Lines = [
            "Perk, tier 3.",
            "- Immune to a Hexe's Charm and a Geist's Horrific Scream, including the scream of a Chaos Circle.",
            "- Never loses morale when an ally dies.",
            "- Never flees from Sacrifice Terror.",
            "- Isolated: other brothers can't raise his morale. Rally the Troops and Inspiring Presence do nothing for him. Resolve auras such as a banner still apply.",
            "# Hated by the company",
            "- Every other brother's mood drops by 1.5 each time he performs a Brother or Mass Sacrifice.",
            "- By 0.5 after every battle he fights in.",
            "- By 0.25 every day."
        ]});
        chapters.push({ Title = "Used to It", Kind = "perk", Lines = [
            "Perk, tier 4. Works for any brother; Chaos Mind isn't needed.",
            "- Every attack, melee or ranged, that misses him gives +" + ut.DefensePerStack + " Melee Defense and +" + ut.DefensePerStack + " Ranged Defense until the battle ends, up to " + ut.MaxStacks + " stacks (+" + (ut.DefensePerStack * ut.MaxStacks) + ").",
            "- A new stack already counts against the very next attack.",
            "- Dodging an attack costs him no fatigue.",
            "- The status effect Used to It (+N) shows the current bonus."
        ]});
        chapters.push({ Title = "Chaos Armor", Kind = "perk", Lines = [
            "Perk, tier 5. Only works while wielding Chaos Mind.",
            "- +1 Melee Defense and +1 Ranged Defense for every +1% damage the blade has gained from kills (one per 10 kills), with no cap.",
            "- Doubles the blade's Melee Skill scaling, from +0.5% to +1% damage per point. This also strengthens Brother and Mass Sacrifice."
        ]});
        chapters.push({ Title = "Fatigue Transfer", Kind = "perk", Lines = [
            "Perk, tier 6. Grants the skill Fatigue Transfer.",
            "- 1 AP. Targets one adjacent enemy.",
            "- All of the user's fatigue moves onto the enemy, up to the enemy's maximum, and the user drops to 0 fatigue.",
            "- Can be used once every 3 turns. Not usable at 0 fatigue."
        ]});
        chapters.push({ Title = "Chaos Circle", Kind = "perk", Lines = [
            "Perk, tier 7. Grants the skill Chaos Circle, usable only while wielding Chaos Mind.",
            "- 6 AP, 30 fatigue, once every 3 turns.",
            "- Target any visible tile 1 to 5 tiles away. The circle covers that tile and the 6 around it.",
            "# On cast",
            "- Everyone inside, friend or foe, is hit by a Geist's Horrific Scream.",
            "- How well each one resists depends on the gap between your Resolve and his. On the centre tile his Resolve for the check drops by the full gap (x" + cc.CenterMult + "); on the 6 tiles around it, by half (x" + cc.RingMult + ").",
            "- Example: you have 80 Resolve. A 40 Resolve brigand in the centre resists with 0; on the ring with 20.",
            "- Someone as brave as you or braver resists it like a Geist's scream, with no bonus. Aim the centre at the most fearful target.",
            "# The slow zone",
            "- Lasts " + cc.Rounds + " rounds: the round it's cast and the next two. Casting again moves it.",
            "- Anyone who starts a move inside pays +" + cc.MoveAPCost + " AP and +" + cc.MoveFatigueCost + " fatigue for every tile of that move. Someone walking in from outside pays nothing on that move, and is slowed from then on.",
            "# Exempt",
            "- The caster, and anyone with Chaos Protection: neither screamed at nor slowed.",
            "- Only Chaos Matters and Iron Mind shake off the scream, but are still slowed."
        ]});
        chapters.push({ Title = "Leader Duels", Kind = "event", Lines = [
            "Not tied to Chaos Mind, and off unless switched on in Mod Settings (Chaos Mind, Mod specific): duels have crashed the game. When you engage a hostile party that has a leader, he may step forward and challenge one of your men. Each party challenges at most once.",
            "- His buff for the duel only: +20% to every combat stat for each 300 armor his whole party wears, up to +300%.",
            "- Chance of a challenge: 49% plus half his buff, up to 95%.",
            "- Pick one of up to 5 duelists (the Chaos Mind wielder first), or refuse for a normal battle.",
            "- Win: the leader is gone and his men start the battle Breaking.",
            "- Lose: his men start the battle Confident."
        ]});
        chapters.push({ Title = "Hotkeys", Lines = [
            "All of them can be changed in Mod Settings.",
            "- Mod Settings, Chaos Mind, Dev / Game breaking: perk points per level (now " + ::ChaosMind.Settings.getPerkPointsPerLevel() + "), attribute level-ups per level (now " + ::ChaosMind.Settings.getAttributeLevelUpsPerLevel() + "), min and max attribute roll (now " + (::ChaosMind.Settings.getMinRoll() > 0 ? ::ChaosMind.Settings.getMinRoll() : "the game's") + " and " + (::ChaosMind.Settings.getMaxRoll() > 0 ? ::ChaosMind.Settings.getMaxRoll() : "the game's") + "; past level 11 the game gives +1 to every attribute) and an XP multiplier (now x" + ::ChaosMind.Settings.getXPMult() + ").",
            "- Mod Settings, Chaos Mind, Dev / Game breaking: extra recruits in every town (now " + ::ChaosMind.Settings.getExtraRecruits() + "), a max hiring cost (now " + (::ChaosMind.Settings.getMaxHiringCost() > 0 ? ::ChaosMind.Settings.getMaxHiringCost() + " crowns" : "no cap") + ").",
            "- Mod Settings, Chaos Mind, Mod specific: can spawn dragon (dev purpose) and the Summon Red Dragon button, dragon respawn (now " + (::ChaosMind.Settings.getDragonRespawnDays() > 0 ? ::ChaosMind.Settings.getDragonRespawnDays() + " days" : "never") + "), leader duels and saves without the mod (both experimental).",
            "- Mod Settings, Chaos Mind, Dev / Game breaking: hidden enemy turn speed (now x" + ::ChaosMind.Settings.getHiddenEnemySpeed().tointeger() + "). In every battle, an enemy out of sight when its turn starts plays the whole turn that much faster; 1 turns it off.",
            "- Mod Settings, Chaos Mind, Dev / Game breaking: normal enemy turn speed (now x" + ::ChaosMind.Settings.getNormalEnemySpeed().tointeger() + "). The same for enemies you can see when their turn starts; 1 is the normal game.",
            "- " + ::ChaosMind.getGuideKey() + ": open or close this guide, on the world map or in battle.",
            "- " + ::ChaosMind.getHotkey("redDragonKey", "Ctrl+D") + " (experimental, world map only, with \"Can spawn dragon (dev purpose)\" on in Mod Settings): a Red Dragon lands beside your company and attacks it.",
            "- " + ::ChaosMind.getHotkey("showBosses", "Ctrl+B") + ": on the world map, where every boss is, nearest first: the game's legendary locations (also ones not found yet) and this mod's hunts while they run.",
            "- " + ::ChaosMind.getLocateKey() + ": which way The Frozen Eye lies, on the world map, until the sword is claimed. Afterwards, where the Black Skull's marked party is while you hunt it. It also says where the Dragon's Roost and the Duel Of Ages are.",
            "- " + ::ChaosMind.getHotkey("autoBattleKey", "Ctrl+A") + ": in any battle, let the game's AI fight for your company and watch; press again to take back control. Kills still count as yours, and the brothers are always yours again when the battle ends."
        ]});

        return chapters;
    }
};


// Gives the guide to companies that owned Chaos Mind before it existed.
::ChaosMind.addWorldCheck("Chaos Guide check", function()
{
    ::ChaosMind.Guide.check();
});


// Ctrl+G on the world map and in battle: read the guide. Rebindable in Mod Settings.
::ChaosMind.Mod.Keybinds.addSQKeybind(
    ::ChaosMind.Guide.KeybindID,
    "ctrl+g",
    ::MSU.Key.State.World | ::MSU.Key.State.Tactical,
    function()
    {
        return ::ChaosMind.Guide.toggle();
    },
    "Open the Chaos Guide"
);


::ChaosMind.Guide.Screen = ::new("scripts/mods/chaos_mind/guide_screen");
::MSU.UI.registerConnection(::ChaosMind.Guide.Screen);
::Hooks.registerJS("ui/mods/chaos_mind/guide.js");
::Hooks.registerCSS("ui/mods/chaos_mind/guide.css");

// Right-click in the stash (28 Nov, you: "chaos guide does not open on right click"). It relied on the
// game's generic "use" path (item.m.IsUsable + onUse, names never confirmed), and it never opened. The
// right-click goes through the character screen's onEquipInventoryItem (the inventory list's JS calls
// equipInventoryItem on every right-click, Legends' copy too; read in Legends' character_screen.nut,
// 16.3.3), so that is hooked: when the clicked stash item is the guide, the guide opens and the screen
// gets its normal stash data back (no "failed to equip"). Every right-click on it is logged, so if it
// still doesn't open, log.html shows where it stopped. Other items go on as before.
::ChaosMind.HooksMod.hook("scripts/ui/screens/character/character_screen", function(q)
{
    if (!q.contains("onEquipInventoryItem", true))
    {
        ::logWarning("Chaos Mind: character_screen has no onEquipInventoryItem; right-click the Chaos Guide won't open it (Ctrl+G still does).");
        return;
    }

    q.onEquipInventoryItem = @(__original) function( _data )
    {
        try
        {
            local ground = ::Tactical.isActive() && this.m.InventoryMode == ::Const.CharacterScreen.InventoryMode.Ground;
            local found = (!ground && _data.len() >= 2 && ::World.Assets.getStash() != null) ? ::World.Assets.getStash().getItemByInstanceID(_data[1]) : null;

            if (found != null && found.item != null && found.item.getID() == ::ChaosMind.Guide.ItemID)
            {
                local opened = ::ChaosMind.Guide.open();
                ::logInfo("Chaos Mind: the Chaos Guide was right-clicked in the stash; " + (opened ? "it opens." : "it couldn't open (no window)."));
                local entity = ::Tactical.getEntityByID(_data[0]);
                local active = ::Tactical.isActive() ? ::Tactical.TurnSequenceBar.getActiveEntity() : null;
                return ::UIDataHelper.convertStashAndEntityToUIData(entity, active, false, this.m.InventoryFilter);
            }
        }
        catch (e)
        {
            ::logWarning("Chaos Mind: right-clicking the Chaos Guide failed (" + e + "); trying the game's own way.");
        }

        return __original(_data);
    }
});
