// Tavern rumors about the company (1 Dec, you, with the Tavern screen: "can you also add some news and
// rumors about us when we get to 100kills, 250 and 500 kills?").
// The game's tavern_building.getRumor builds a rumor as an intro, then one quoted line in
// [color=#bcad8c]"…"[/color], picked from the game's lists; it keeps the last one in m.LastRumor and
// shows that again until a new one is bought. Here, whenever it has just built a new one and the blade
// has 100+ kills, the quoted line is swapped for one about the company with Chance[tier] (30% / 40% /
// 50% at 100 / 250 / 500 kills). Lines come from every tier reached so far, the newest tier twice as
// likely. %company% is the company's name, %wielder% the brother holding the blade (or "their captain").
::ChaosMind.Rumors <- {
    Tiers = [ 100, 250, 500 ],
    Chance = [ 30, 40, 50 ],
    Quote = "[color=#bcad8c]\"",
    QuoteEnd = "\"[/color]",

    Lines = [
        [
            "There's a sellsword company calls itself %company%. One of them carries a black blade with an eye in it. They say it blinked at a man before it took his head off.",
            "Steer clear of %company%. Fought beside them once. That %wielder% swings a sword that cuts his own men near as much as the enemy, and none of them seem to mind.",
            "A hundred dead, they say. A hundred, to one sword. Belongs to %company%. I don't believe it, but I wouldn't stand next to it either.",
            "Fellow came through with a cart of bodies from a fight with %company%. Cold as winter, every one of them, and that was in the midday sun.",
            "My cousin swears the sword of %company% hums at night. Wants feeding, he says."
        ],
        [
            "%company%? Mothers use that name to frighten children now. Two hundred and more dead to the one blade, and still it's hungry.",
            "They say the lords have put a price on %company%. Nobody's fool enough to try and collect it.",
            "The priests ring the bells when %company% passes through. Not to welcome them. To tell the dead to stay down.",
            "Folk say %wielder% of %company% doesn't sleep anymore. Just sits by the fire, talking to his sword.",
            "A trader told me the sky turns purple at the edges wherever %company% makes camp. Strange days, these."
        ],
        [
            "Five hundred souls. The blade of %company% has eaten five hundred souls, and it's changed its shape for it.",
            "Don't say the name. Don't say %company%. Every time someone does, something out there listens.",
            "Whole villages empty out when word comes that %company% is on the road. Can't say I blame them.",
            "The nobles meet in secret over %company%, I hear. Can't decide whether to hire them or burn them.",
            "Met a man who lived through a fight with %company%. Never said a word. Just drew an eye in the dirt, over and over."
        ]
    ],

    function getTier()
    {
        local sword = ::ChaosMind.findSword();

        if (sword == null)
        {
            return 0;
        }

        local tier = 0;

        foreach (kills in this.Tiers)
        {
            if (sword.m.Kills >= kills)
            {
                tier += 1;
            }
        }

        return tier;
    }

    function getWielderName()
    {
        foreach (bro in ::World.getPlayerRoster().getAll())
        {
            if (::ChaosMind.isSword(bro.getMainhandItem()))
            {
                return bro.getName();
            }
        }

        return "their captain";
    }

    function replaceAll( _text, _key, _value )
    {
        local out = "";
        local from = 0;

        while (true)
        {
            local i = _text.find(_key, from);

            if (i == null)
            {
                return out + _text.slice(from);
            }

            out += _text.slice(from, i) + _value;
            from = i + _key.len();
        }
    }

    function pickLine( _tier )
    {
        local pool = [];

        for (local t = 0; t < _tier; t++)
        {
            pool.extend(this.Lines[t]);

            if (t == _tier - 1)
            {
                pool.extend(this.Lines[t]);
            }
        }

        local line = pool[::Math.rand(0, pool.len() - 1)];
        line = this.replaceAll(line, "%company%", ::World.Assets.getName());
        return this.replaceAll(line, "%wielder%", this.getWielderName());
    }

    // A freshly built rumor: maybe swap its quoted line for one about the company.
    function apply( _rumor )
    {
        local tier = this.getTier();

        if (tier == 0 || ::Math.rand(1, 100) > this.Chance[tier - 1])
        {
            return _rumor;
        }

        local a = _rumor.find(this.Quote);

        if (a == null)
        {
            return _rumor;
        }

        local b = _rumor.find(this.QuoteEnd, a + this.Quote.len());

        if (b == null)
        {
            return _rumor;
        }

        return _rumor.slice(0, a + this.Quote.len()) + this.pickLine(tier) + _rumor.slice(b);
    }
};

::ChaosMind.HooksMod.hook("scripts/entity/world/settlements/buildings/tavern_building", function(q)
{
    if (!q.contains("getRumor", true))
    {
        ::logWarning("Chaos Mind: the tavern has no getRumor; no rumors about your company.");
        return;
    }

    q.getRumor = @(__original) function( _isPaidFor = false )
    {
        local before = this.m.LastRumor;
        local rumor = __original(_isPaidFor);

        try
        {
            if (rumor != null && rumor != before && this.m.LastRumor == rumor)
            {
                rumor = ::ChaosMind.Rumors.apply(rumor);
                this.m.LastRumor = rumor;
            }
        }
        catch (e)
        {
            ::logWarning("Chaos Mind: could not tell a rumor about your company (" + e + ").");
        }

        return rumor;
    }
});
