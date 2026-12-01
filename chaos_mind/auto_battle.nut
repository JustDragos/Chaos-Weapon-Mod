// Let the AI fight (1 Dec, you: "give me an option to watch the ai battle it for me"). In any battle,
// Ctrl+A (rebindable, Mod Settings -> Keybinds) hands every brother to the game's soldier AI, and
// pressing it again takes them back.
//  - How: the battle runs a unit's AI brain whenever it isn't "player-controlled"
//    (tactical_state.onUpdate: !isPlayerControlled() -> agent.think(); auto-retreat uses the same
//    path). Your brothers normally carry an empty player_agent and IsControlledByPlayer = true. On:
//    IsControlledByPlayer = false and a real agent (military_ranged_agent with a ranged weapon,
//    military_melee_agent otherwise; no retreating). Off: their own agent back, control back.
//  - The brother whose turn it is gets his new agent started at once; turning it off during his turn
//    unlocks the input again.
//  - The battle's end (tactical_state.onFinish) and the next battle's start (onInit) always give the
//    brothers back, so nothing carries over into the campaign.
//  - Kills still count as yours: the blade's feeding checks your side, not who controls the brother.
::ChaosMind.AutoBattle <- {
    On = false,
    Saved = null,

    function getBrothers()
    {
        local out = [];

        foreach (actor in ::Tactical.Entities.getInstancesOfFaction(::Const.Faction.Player))
        {
            if (actor != null && actor.isAlive() && ::isKindOf(actor, "player"))
            {
                out.push(actor);
            }
        }

        return out;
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

    function toggle()
    {
        if (!("State" in ::Tactical) || ::Tactical.State == null)
        {
            return false;
        }

        this.set(!this.On);
        return true;
    }

    function set( _on )
    {
        if (this.Saved == null)
        {
            this.Saved = {};
        }

        local active = null;

        try
        {
            active = ::Tactical.TurnSequenceBar.getActiveEntity();
        }
        catch (e)
        {
        }

        local count = 0;

        foreach (bro in this.getBrothers())
        {
            if (_on)
            {
                if (!bro.m.IsControlledByPlayer)
                {
                    continue;   // already AI (charmed, fleeing…): leave it alone
                }

                this.Saved[bro.getID()] <- bro.m.AIAgent;
                bro.m.IsControlledByPlayer = false;
                bro.m.AIAgent = this.makeAgent(bro);

                if (active != null && active.getID() == bro.getID())
                {
                    try
                    {
                        bro.m.AIAgent.onTurnStarted();
                    }
                    catch (e)
                    {
                    }
                }
            }
            else
            {
                if (!(bro.getID() in this.Saved))
                {
                    continue;
                }

                bro.m.AIAgent = this.Saved[bro.getID()];
                bro.m.IsControlledByPlayer = true;
            }

            count += 1;
        }

        this.On = _on;

        if (!_on)
        {
            this.Saved = {};

            try
            {
                if (active != null && active.isPlayerControlled())
                {
                    ::Tactical.State.setInputLocked(false);
                }
            }
            catch (e)
            {
            }
        }

        local key = ::ChaosMind.getHotkey("autoBattleKey", "Ctrl+A");
        local text = _on
            ? "The company fights on its own (" + count + " brothers). " + key + " takes back control."
            : "You take back control of the company (" + count + " brothers).";
        ::logInfo("Chaos Mind: " + text);

        try
        {
            ::Tactical.EventLog.log("[color=" + ::Const.UI.Color.NegativeValue + "]" + text + "[/color]");
        }
        catch (e)
        {
        }
    }

    // End of a battle or start of the next: never leave brothers to the AI.
    function reset()
    {
        if (!this.On)
        {
            return;
        }

        try
        {
            this.set(false);
        }
        catch (e)
        {
            this.On = false;
            this.Saved = {};
        }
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
