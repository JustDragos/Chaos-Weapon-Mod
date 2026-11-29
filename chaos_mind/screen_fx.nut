// Red Dragon screen effects (28 Nov, you: "can we make it so when the dragon roars the screen gets
// like a fog effect? like at the screen borders there is fog. when the character is in the fire of
// the dragon, the screen margins are on fire"):
//  - fog(): fog rolls in from the screen edges for FogMs when it roars (Dragon.roar);
//  - while any of your brothers stands on a hex of the dragon's breath fire (the fire tiles carry
//    ChaosMindDragonFire, Dragon.setOnFire), the screen's margins burn. Checked every PollMs from the
//    start of a dragon battle (DragonGround.apply) until the battle ends, then everything is cleared.
//  - 29 Nov (you: "when we get a fire breath on a brother there is no fire screen margin on there"):
//    the game drops timed events when a battle ends, so the check from the first dragon battle of a
//    session could end without clearing Watching, and every later battle's watch() returned at once:
//    no burning margins after the first dragon battle. Now each battle starts its own check (the
//    battle's state is new every battle and carries a mark), Gen ends any older one, and the end of a
//    battle (skill_container.onCombatFinished, which every unit gets) clears everything.
// The picture work is in ui/mods/chaos_mind/screen_fx.js; the art from tools/make_screen_fx.py.
::ChaosMind.ScreenFx <- {
    Screen = null,
    FogMs = 3000,
    PollMs = 300,
    FireOn = false,
    Watching = false,
    Warned = false,
    // Which check is the live one: each watch() counts up, an older check stops at its next poll.
    Gen = 0,

    function send( _name, _data )
    {
        try
        {
            if (this.Screen != null)
            {
                this.Screen.send(_name, _data);
            }
        }
        catch (e)
        {
            if (!this.Warned)
            {
                this.Warned = true;
                ::logWarning("Chaos Mind: the dragon's screen effect couldn't be shown (" + e + ").");
            }
        }
    }

    function fog()
    {
        this.send("fog", this.FogMs);
    }

    function setFire( _on )
    {
        if (_on == this.FireOn)
        {
            return;
        }

        this.FireOn = _on;
        this.send("fire", _on);
    }

    function isInDragonFire( _actor )
    {
        if (_actor == null || !_actor.isAlive() || !_actor.isPlacedOnMap())
        {
            return false;
        }

        local fx = _actor.getTile().Properties.Effect;
        return fx != null && ("ChaosMindDragonFire" in fx) && fx.ChaosMindDragonFire;
    }

    function anyBrotherInFire()
    {
        foreach (b in ::Tactical.Entities.getInstancesOfFaction(::Const.Faction.Player))
        {
            if (this.isInDragonFire(b))
            {
                return true;
            }
        }

        return false;
    }

    // From the start of a dragon battle until it ends. Called at the start of the battle and at every
    // breath; starts a check once per battle.
    function watch()
    {
        local state = null;

        try
        {
            state = ::Tactical.State;
        }
        catch (e)
        {
        }

        if (this.Watching && state != null && ("ChaosMindFxWatch" in state.m))
        {
            return;
        }

        if (state != null && !("ChaosMindFxWatch" in state.m))
        {
            state.m.ChaosMindFxWatch <- true;
        }

        this.Watching = true;
        this.Gen += 1;
        this.FireOn = false;
        this.send("clear", null);
        this.schedule();
    }

    // The battle is over: no check, nothing on screen. Every unit's end of combat calls it; only the
    // first does anything.
    function reset()
    {
        if (!this.Watching && !this.FireOn)
        {
            return;
        }

        this.Watching = false;
        this.Gen += 1;
        this.FireOn = false;
        this.send("clear", null);
    }

    function schedule()
    {
        try
        {
            ::Time.scheduleEvent(::TimeUnit.Real, this.PollMs, function( _data )
            {
                ::ChaosMind.ScreenFx.poll(_data.Gen);
            }, { Gen = this.Gen });
        }
        catch (e)
        {
            this.Watching = false;
            ::logWarning("Chaos Mind: the dragon's fire screen effect couldn't keep watch (" + e + ").");
        }
    }

    function poll( _gen )
    {
        if (_gen != this.Gen)
        {
            return;   // an older check; a newer one runs
        }

        local inBattle = false;

        try
        {
            inBattle = ::Tactical.isActive() && ::Tactical.State != null;
        }
        catch (e)
        {
        }

        if (!inBattle)
        {
            this.Watching = false;
            this.FireOn = false;
            this.send("clear", null);
            return;
        }

        try
        {
            this.setFire(this.anyBrotherInFire());
        }
        catch (e)
        {
            if (!this.Warned)
            {
                this.Warned = true;
                ::logWarning("Chaos Mind: the dragon's fire screen effect couldn't check the brothers (" + e + ").");
            }
        }

        this.schedule();
    }
};

::ChaosMind.ScreenFx.Screen = ::new("scripts/mods/chaos_mind/screen_fx_screen");
::MSU.UI.registerConnection(::ChaosMind.ScreenFx.Screen);
::Hooks.registerJS("ui/mods/chaos_mind/screen_fx.js");
::Hooks.registerCSS("ui/mods/chaos_mind/screen_fx.css");

// The end of every battle clears the margins and the check (29 Nov, see the top). The same end of
// combat chaos_mind/fast_turns.nut uses (tactical_state is compiled, its own end can't be read).
::ChaosMind.HooksMod.hook("scripts/skills/skill_container", function(q)
{
    if (!q.contains("onCombatFinished", true))
    {
        ::logWarning("Chaos Mind: skill_container.onCombatFinished not found; the dragon's screen effects rely on their own check to end.");
        return;
    }

    q.onCombatFinished = @(__original) function( ... )
    {
        try
        {
            ::ChaosMind.ScreenFx.reset();
        }
        catch (e)
        {
            ::logWarning("Chaos Mind: the dragon's screen effects couldn't be cleared at the end of the battle (" + e + ").");
        }

        local args = [ this ];
        args.extend(vargv);
        return __original.acall(args);
    }
});
