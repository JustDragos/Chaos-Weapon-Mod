// Purple edges on the world map as the blade feeds (1 Dec, you: "at 250 kills can you add small purple
// edges to the world map", then "at 500 kills add some thicker and random purple effects and at 750
// add some random veins on there too, just like the sword one"):
//  - 250 kills: a thin purple band round the screen;
//  - 500: plus a thicker, ragged glow that keeps shifting;
//  - 750: plus veins growing in from the edges, in the sword veins' colours.
// Drawn by the dragon's screen-effects layer (ui/mods/chaos_mind/screen_fx.js, edge()); the art comes
// from tools/make_world_edge.py. Only on the world map: a world check sends the tier when it changes,
// a battle's start clears it (the check sends it again afterwards), and so does leaving the campaign.
// The kills are those of the company's blade (::ChaosMind.findSword: a brother's hands or the stash).
::ChaosMind.WorldEdge <- {
    Tiers = [ 250, 500, 750 ],
    Sent = 0,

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

    function send( _tier )
    {
        this.Sent = _tier;
        ::ChaosMind.ScreenFx.send("edge", _tier);
    }

    function check()
    {
        local tier = this.getTier();

        if (tier != this.Sent)
        {
            ::logInfo("Chaos Mind: world map edges, tier " + tier + " (" + (tier == 0 ? "none" : this.Tiers[tier - 1] + "+ blade kills") + ").");
            this.send(tier);
        }
    }

    function clear()
    {
        if (this.Sent != 0)
        {
            this.send(0);
        }
    }
};

::ChaosMind.addWorldCheck("world map edges", function()
{
    ::ChaosMind.WorldEdge.check();
});

::ChaosMind.HooksMod.hook("scripts/states/tactical_state", function(q)
{
    if (!q.contains("onInit", true))
    {
        ::logWarning("Chaos Mind: tactical_state has no onInit; the world map edges may show in battle.");
        return;
    }

    q.onInit = @(__original) function()
    {
        try
        {
            ::ChaosMind.WorldEdge.clear();
        }
        catch (e)
        {
        }

        return __original();
    }
});

::ChaosMind.HooksMod.hook("scripts/states/world_state", function(q)
{
    if (!q.contains("onFinish", true))
    {
        return;
    }

    q.onFinish = @(__original) function()
    {
        try
        {
            ::ChaosMind.WorldEdge.clear();
        }
        catch (e)
        {
        }

        return __original();
    }
});
