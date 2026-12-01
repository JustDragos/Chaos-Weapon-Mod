// Let the AI fight (1 Dec, you: "give me an option to watch the ai battle it for me"). In any battle,
// Ctrl+A (rebindable, Mod Settings -> Keybinds) hands the brothers to the game's soldier AI, and
// pressing it again takes them back.
//  - How: the battle runs a unit's AI brain whenever it isn't "player-controlled"
//    (tactical_state: !isPlayerControlled() -> agent.think(); auto-retreat uses the same path). Your
//    brothers normally carry an empty player_agent and IsControlledByPlayer = true. AI: control off and
//    a real agent (military_ranged_agent with a ranged weapon, military_melee_agent otherwise; no
//    retreating). Back: their own agent and control.
//  - Second version (1 Dec, you: "the game bugged. I am soft locked when I am in the ctrl + a state").
//    The first one swapped every brain at once, the acting brother's too, and started his new brain by
//    hand. His AI ran out of step (his next turn ended at once, then he shot during another brother's
//    turn), the turn order broke, and a brother killed meanwhile was handed a turn ("Failed to query
//    entity data"); the battle froze. Now a brain is only swapped while that brother isn't acting:
//    the others at once, the acting one when his next turn starts (actor.onTurnStart, before the game
//    starts the brain). So Ctrl+A on your turn: finish that brother's turn yourself; the AI takes the
//    next ones.
//  - Watchdog while the AI fights: if the turn order is stuck on a dead or removed unit for a second,
//    its turn is skipped (logged).
//  - The battle's end (tactical_state.onFinish) and the next battle's start (onInit) always give the
//    brothers back, so nothing carries over into the campaign.
//  - Kills still count as yours: the blade's feeding checks your side, not who controls the brother.
::ChaosMind.AutoBattle <- {
    On = false,
    Saved = null,
    Gen = 0,
    PollMs = 500,
    StuckID = null,
    StuckPolls = 0,
    // Taking back control during an AI brother's turn: he finishes it, but at most PendingMaxSeconds.
    PendingOffID = null,
    PendingSince = 0.0,
    PendingMaxSeconds = 8.0,

    function isBrother( _actor )
    {
        return _actor != null && _actor.isAlive() && _actor.getFaction() == ::Const.Faction.Player && ::isKindOf(_actor, "player");
    }

    function getBrothers()
    {
        local out = [];

        foreach (actor in ::Tactical.Entities.getInstancesOfFaction(::Const.Faction.Player))
        {
            if (this.isBrother(actor))
            {
                out.push(actor);
            }
        }

        return out;
    }

    function getActive()
    {
        try
        {
            return ::Tactical.TurnSequenceBar.getActiveEntity();
        }
        catch (e)
        {
            return null;
        }
    }

    function makeAgent( _bro )
    {
        local script = "scripts/ai/tactical/agents/military_melee_agent";

        try
        {
            local weapon = _bro.getMainhandItem();

            if (weapon != null && weapon.isItemType(::Const.Items.ItemType.RangedWeapon))
            {
                script = "scripts/ai/tactical/agents/military_ranged_agent";
            }
        }
        catch (e)
        {
        }

        local agent = ::new(script);
        agent.setActor(_bro);

        try
        {
            agent.getProperties().BehaviorMult[::Const.AI.Behavior.ID.Retreat] = 0.0;
        }
        catch (e)
        {
        }

        return agent;
    }

    // Brings one brother in line with On. Only called while he isn't acting.
    function sync( _bro )
    {
        if (this.Saved == null)
        {
            this.Saved = {};
        }

        local id = _bro.getID();

        if (this.On)
        {
            if (!(id in this.Saved) && _bro.m.IsControlledByPlayer)
            {
                this.Saved[id] <- _bro.m.AIAgent;
                _bro.m.IsControlledByPlayer = false;
                _bro.m.AIAgent = this.makeAgent(_bro);
            }
        }
        else if (id in this.Saved)
        {
            _bro.m.AIAgent = this.Saved[id];
            _bro.m.IsControlledByPlayer = true;
            delete this.Saved[id];
        }
    }

    function syncAllButActive()
    {
        local active = this.getActive();
        local count = 0;

        foreach (bro in this.getBrothers())
        {
            if (active != null && active.getID() == bro.getID())
            {
                continue;
            }

            this.sync(bro);
            count += 1;
        }

        return count;
    }

    function toggle()
    {
        if (!("State" in ::Tactical) || ::Tactical.State == null)
        {
            return false;
        }

        this.On = !this.On;
        this.syncAllButActive();

        local key = ::ChaosMind.getHotkey("autoBattleKey", "Ctrl+A");
        local active = this.getActive();
        local busy = active != null && this.isBrother(active);

        // Third version (1 Dec, you: "ctrl + A doesn't work"; the log showed six presses on one brother's
        // turn, each saying "finish this brother's turn yourself", each undone by the next): the AI takes
        // over at once. The acting brother does what the game's Wait key does (wait if he still can,
        // else end his turn); when his turn comes back, onTurnResumed swaps his brain before the game
        // starts it, so no brain is ever swapped mid-turn.
        local waited = null;

        if (this.On && busy && active.isPlayerControlled())
        {
            try
            {
                waited = ::Tactical.TurnSequenceBar.entityWaitTurn(active);

                if (!waited)
                {
                    ::Tactical.TurnSequenceBar.initNextTurn();
                }
            }
            catch (e)
            {
                ::logWarning("Chaos Mind: couldn't hand " + active.getName() + "'s turn to the AI (" + e + ").");
            }
        }

        local text = this.On
            ? "The company fights on its own" + (waited == null ? "" : (waited ? ": " + active.getName() + " waits, and the AI plays him when his turn comes back" : ": " + active.getName() + " couldn't wait, so his turn ends")) + ". " + key + " takes back control."
            : "You take back control of the company" + (busy && !active.isPlayerControlled() ? " once this brother's turn ends" : "") + ".";
        ::logInfo("Chaos Mind: " + text);

        try
        {
            ::Tactical.EventLog.log("[color=" + ::Const.UI.Color.NegativeValue + "]" + text + "[/color]");
        }
        catch (e)
        {
        }

        if (this.On)
        {
            this.PendingOffID = null;
            this.startWatch();
        }
        else if (busy && !active.isPlayerControlled())
        {
            // (1 Dec, you: "the taking back of control doesn't work yet") He finishes his turn, but if his
            // AI hangs, his turn is ended for him after PendingMaxSeconds (poll).
            this.PendingOffID = active.getID();
            this.PendingSince = ::Time.getRealTimeF();
            this.startWatch();
        }
        else
        {
            this.PendingOffID = null;
            this.Gen += 1;
        }

        return true;
    }

    // ---- Watchdog ----

    function startWatch()
    {
        this.Gen += 1;
        this.StuckID = null;
        this.StuckPolls = 0;
        this.schedule();
    }

    function schedule()
    {
        try
        {
            ::Time.scheduleEvent(::TimeUnit.Real, this.PollMs, function( _data )
            {
                ::ChaosMind.AutoBattle.poll(_data.Gen);
            }, { Gen = this.Gen });
        }
        catch (e)
        {
        }
    }

    function poll( _gen )
    {
        if (_gen != this.Gen || (!this.On && this.PendingOffID == null))
        {
            return;
        }

        try
        {
            if (!::Tactical.isActive() || ::Tactical.State == null)
            {
                return;
            }

            local active = this.getActive();

            // Control was taken back during an AI brother's turn: done once his turn is over; ended for
            // him if it drags on.
            if (this.PendingOffID != null)
            {
                if (active == null || active.getID() != this.PendingOffID)
                {
                    this.PendingOffID = null;

                    if (!this.On)
                    {
                        return;   // nothing left to watch
                    }
                }
                else if (::Time.getRealTimeF() - this.PendingSince > this.PendingMaxSeconds)
                {
                    ::logWarning("Chaos Mind: " + active.getName() + "'s AI turn didn't end after control was taken back; ending it.");
                    this.PendingOffID = null;
                    ::Tactical.TurnSequenceBar.initNextTurn();

                    if (!this.On)
                    {
                        return;
                    }
                }
            }

            local broken = active != null && (!active.isAlive() || !active.isPlacedOnMap());

            if (broken)
            {
                local id = active.getID();
                this.StuckPolls = (this.StuckID == id) ? this.StuckPolls + 1 : 1;
                this.StuckID = id;

                if (this.StuckPolls >= 2)
                {
                    ::logWarning("Chaos Mind: the turn order was stuck on a dead or removed unit (" + id + "); skipping its turn.");
                    this.StuckID = null;
                    this.StuckPolls = 0;
                    ::Tactical.TurnSequenceBar.initNextTurn();
                }
            }
            else
            {
                this.StuckID = null;
                this.StuckPolls = 0;
            }
        }
        catch (e)
        {
        }

        this.schedule();
    }

    // End of a battle or start of the next: never leave brothers to the AI. Nobody acts at these times.
    function reset()
    {
        this.Gen += 1;
        this.PendingOffID = null;

        if (!this.On && (this.Saved == null || this.Saved.len() == 0))
        {
            return;
        }

        this.On = false;

        try
        {
            foreach (bro in this.getBrothers())
            {
                this.sync(bro);
            }
        }
        catch (e)
        {
        }

        this.Saved = {};
    }
};

::ChaosMind.Mod.Keybinds.addSQKeybind(
    "autoBattleKey",
    "ctrl+a",
    ::MSU.Key.State.Tactical,
    function()
    {
        return ::ChaosMind.AutoBattle.toggle();
    },
    "Battle: let the AI fight for my company (press again to take back control)",
    ::MSU.Key.KeyState.Press
);

// The acting brother switches when his next turn starts or his waited turn resumes, before the game
// starts his brain (actor.onTurnStart / onTurnResumed start the agent themselves).
::ChaosMind.HooksMod.hook("scripts/entity/tactical/player", function(q)
{
    foreach (name in [ "onTurnStart", "onTurnResumed" ])
    {
        if (!q.contains(name, true))
        {
            continue;
        }

        local fname = name;
        q[fname] = @(__original) function()
        {
            try
            {
                local ab = ::ChaosMind.AutoBattle;

                if (ab.On || (ab.Saved != null && (this.getID() in ab.Saved)))
                {
                    ab.sync(this);
                }
            }
            catch (e)
            {
            }

            return __original();
        }
    }
});

::ChaosMind.HooksMod.hook("scripts/states/tactical_state", function(q)
{
    foreach (name in [ "onInit", "onFinish" ])
    {
        if (!q.contains(name, true))
        {
            continue;
        }

        local fname = name;
        q[fname] = @(__original) function()
        {
            try
            {
                ::ChaosMind.AutoBattle.reset();
            }
            catch (e)
            {
            }

            return __original();
        }
    }
});
