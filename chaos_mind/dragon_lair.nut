// The Red Dragon's lair (27 Nov, "let's make the dragon a legendary location. it shows on ctrl+f"):
//  - Dragon's Roost (scripts/entity/world/locations/chaos_mind_dragon_lair_location.nut), a
//    legendary location on walkable ground among the mountains (mountain tiles themselves can't be
//    walked on), far from towns. In every campaign from its start (the Red Dragon setting is gone
//    since 28 Nov); a campaign that had it off gets the lair within the first in-game hour.
//  - Entering it: an event (attack or leave). Attacking starts a scripted battle against the Red
//    Dragon (as the game's Icy Cave does). Losing or leaving keeps the lair.
//  - Slaying it ends the dragon (::ChaosMind.Dragon state 2). The lair stays (29 Nov, you: "when the
//    dragon is defeated, please don't despawn the base, there I should find the new dragon in 21 days
//    or when the respawn is there"): entering it while the dragon is gone shows an empty roost and when
//    it returns (the event's Empty screen). Without the contract, the contract's crowns are paid on the
//    spot and the contract is never offered.
//  - It returns (29 Nov, you: "can you make a respawn timer of 21 days. there should be a setting
//    that let's you change the respawn time"; asked what returns, you chose the Red Dragon alone):
//    Settings.getDragonRespawnDays() (21 by default, 0 = never) after the day it was slain, it is back
//    in the same Dragon's Roost (checkRespawn, hourly; a save whose roost was removed before 29 Nov
//    gets a new one). A returned dragon brings no contract (Dragon.isOpen)
//    and pays no bounty when slain (onVictory); its hoard is the reward. While the first dragon's
//    contract waits to be turned in, it waits too.
//  - The 750-kill contract (chaos_mind_dragon_contract) now sends the company to the lair: accepting
//    it marks the lair on the map, and the town pays on return.
//  - Ctrl+F always adds a line for the lair (::ChaosMind.Dragon.withLair), and while the dragon is
//    gone, when it returns.
::ChaosMind.DragonLair <- {
    TypeID = "location.chaos_mind_dragon_lair",
    Script = "scripts/entity/world/locations/chaos_mind_dragon_lair_location",
    EventID = "event.location.chaos_mind_dragon_lair",
    Name = "Dragon's Roost",

    MinPlayerDistance = 12,
    // Placement passes, strictest first: [ mountains among the six neighbours, tiles from any town ].
    // The looser ones only matter on maps with few mountains, so every map gets a lair.
    Passes = [ [ 2, 10 ], [ 1, 8 ], [ 1, 5 ] ],

    // Slain without the contract: the contract's base pay (::ChaosMind.Dragon.ContractPay) and twice
    // a contract's reputation, as the contract gives.
    Reputation = 2,

    LastHourChecked = -1,
    Warned = false,

    function find()
    {
        foreach (location in ::World.EntityManager.getLocations())
        {
            if (location.getTypeID() == this.TypeID && (!("isAlive" in location) || location.isAlive()))
            {
                return location;
            }
        }

        return null;
    }

    // Parties may have no TypeID, so this never throws.
    function isLair( _entity )
    {
        try
        {
            return _entity != null && _entity.getTypeID() == this.TypeID;
        }
        catch (e)
        {
            return false;
        }
    }

    function isDefeated()
    {
        return ::ChaosMind.Dragon.getState() == 2;
    }

    // Always, slain or not (29 Nov): the returned dragon is found in the same roost.
    function shouldExist()
    {
        return ::ChaosMind.Settings.isRedDragonOn();
    }

    // Is the accepted contract after this lair (so the town pays, not the lair)?
    function isContractTarget( _lair )
    {
        return ::ChaosMind.Dragon.getState() == 1 && _lair != null
            && ::ChaosMind.Quest.getFlag(::ChaosMind.Dragon.TargetFlag) == _lair.getID();
    }

    // ---- Placing it ----

    function getTerrain( _name )
    {
        return (_name in ::Const.World.TerrainType) ? ::Const.World.TerrainType[_name] : null;
    }

    function countMountainNeighbours( _tile, _mountains )
    {
        local n = 0;

        for (local i = 0; i < 6; ++i)
        {
            if (_tile.hasNextTile(i) && _tile.getNextTile(i).Type == _mountains)
            {
                ++n;
            }
        }

        return n;
    }

    function isGoodTile( _tile, _mountains, _blocked, _settlements, _player, _minMountains, _minTownDistance )
    {
        if (_tile.IsOccupied || _blocked.find(_tile.Type) != null)
        {
            return false;
        }

        if (this.countMountainNeighbours(_tile, _mountains) < _minMountains)
        {
            return false;
        }

        if (_player != null && _tile.getDistanceTo(_player.getTile()) < this.MinPlayerDistance)
        {
            return false;
        }

        local nearest = null;
        local nearestDistance = 9999;

        foreach (settlement in _settlements)
        {
            local d = _tile.getDistanceTo(settlement.getTile());

            if (d < _minTownDistance)
            {
                return false;
            }

            if (d < nearestDistance)
            {
                nearestDistance = d;
                nearest = settlement;
            }
        }

        // Must be reachable over land from the nearest town, as The Frozen Eye is.
        if (nearest != null)
        {
            local nav = ::World.getNavigator().createSettings();
            nav.ActionPointCosts = ::Const.World.TerrainTypeNavCost_Flat;

            if (::World.getNavigator().findPath(_tile, nearest.getTile(), nav, 0).isEmpty())
            {
                return false;
            }
        }

        return true;
    }

    function findSpawnTile()
    {
        local mountains = this.getTerrain("Mountains");

        if (mountains == null)
        {
            ::logError("Chaos Mind: no mountain terrain type; the Dragon's Roost can't be placed.");
            return null;
        }

        local blocked = [];

        foreach (name in [ "Mountains", "Ocean", "Shore", "Impassable" ])
        {
            local t = this.getTerrain(name);

            if (t != null)
            {
                blocked.push(t);
            }
        }

        local settlements = ::World.EntityManager.getSettlements();
        local player = ::World.State.getPlayer();
        local sizeX = ::Const.World.Settings.SizeX;
        local sizeY = ::Const.World.Settings.SizeY;

        foreach (pass in this.Passes)
        {
            for (local attempt = 0; attempt < 4000; ++attempt)
            {
                local x = ::Math.rand(2, sizeX - 3);
                local y = ::Math.rand(2, sizeY - 3);

                if (!::World.isValidTileSquare(x, y))
                {
                    continue;
                }

                local tile = ::World.getTileSquare(x, y);

                if (this.isGoodTile(tile, mountains, blocked, settlements, player, pass[0], pass[1]))
                {
                    return tile;
                }
            }
        }

        return null;
    }

    // New campaigns, loading, and the hourly check: places the lair if it should be there and isn't.
    function spawn()
    {
        if (!this.shouldExist())
        {
            return null;
        }

        local existing = this.find();

        if (existing != null)
        {
            return existing;
        }

        local tile = this.findSpawnTile();

        if (tile == null)
        {
            if (!this.Warned)
            {
                this.Warned = true;
                ::logError("Chaos Mind: no tile among the mountains for the Dragon's Roost.");
            }

            return null;
        }

        local lair = ::World.spawnEntity(this.Script, tile.Coords.X, tile.Coords.Y);
        ::logInfo("Chaos Mind: the Dragon's Roost appeared " + ::ChaosMind.Altar.describeLocation(tile) + ".");
        return lair;
    }

    function check()
    {
        local hour = ::ChaosMind.getHour();

        if (hour == this.LastHourChecked)
        {
            return;
        }

        this.LastHourChecked = hour;
        this.checkRespawn();
        this.spawn();
    }

    // Slain long enough ago: the dragon comes back to its roost (state 0 again, one more return
    // counted). A save from before 29 Nov with the dragon already slain has no slain day:
    // the timer starts at its first check.
    function checkRespawn()
    {
        local d = ::ChaosMind.Dragon;

        if (d.getState() != 2 || ::ChaosMind.Settings.getDragonRespawnDays() <= 0)
        {
            return;
        }

        if (!::World.Flags.has(d.SlainDayFlag))
        {
            ::World.Flags.set(d.SlainDayFlag, ::World.getTime().Days);
            ::logInfo("Chaos Mind: the Red Dragon was slain before it could return; it returns in " + ::ChaosMind.Settings.getDragonRespawnDays() + " days.");
            return;
        }

        if (d.getDaysUntilRespawn() > 0)
        {
            return;
        }

        if (d.isContractWaiting())
        {
            return;   // its contract still waits to be turned in
        }

        ::World.Flags.set(d.StateFlag, 0);
        ::World.Flags.set(d.TargetFlag, 0);
        ::World.Flags.set(d.RespawnsFlag, d.getRespawns() + 1);
        ::World.Flags.remove(d.SlainDayFlag);
        ::logInfo("Chaos Mind: the Red Dragon returns (" + ::ChaosMind.Settings.getDragonRespawnDays() + " days after it was slain; return " + d.getRespawns() + ").");
    }

    // ---- Ctrl+F ----

    // "The Dragon's Roost is at X, Y." while the dragon lives; while it's gone, also that the roost is
    // empty and when it returns (29 Nov).
    function getLine()
    {
        local lair = this.find();
        local slain = null;

        if (this.isDefeated())
        {
            local back = ::ChaosMind.Dragon.getReturnText();
            slain = "The Red Dragon is slain. " + (back != null ? back : "It never returns.");
        }

        if (lair == null)
        {
            return slain;
        }

        // Short, like The Frozen Eye's line (27 Nov: "cut the red dragon text").
        return "The " + this.Name + " is " + ::ChaosMind.Altar.describeLocation(lair.getTile())
            + (lair.isDiscovered() ? "" : " (not found yet)")
            + (slain != null ? ", empty. " + slain : ".");
    }

    // ---- The fight ----

    // From the event's "attack" option.
    function startFight( _event )
    {
        local p = ::World.State.getLocalCombatProperties(::World.State.getPlayer().getPos());
        local troop = ::Const.World.Spawn.Troops.ChaosMindRedDragon;

        // Its own music (28 Nov, Dragon.MusicTracks); the game's beast tracks if that's ever missing.
        try
        {
            p.Music = ("MusicTracks" in ::ChaosMind.Dragon) ? ::ChaosMind.Dragon.MusicTracks : ::Const.Music.BeastsTracks;
        }
        catch (e)
        {
        }

        p.Entities = [];
        p.Entities.push({
            ID = troop.ID,
            Variant = 0,
            Row = troop.Row,
            Script = troop.Script,
            Faction = ::Const.Faction.Enemy
        });

        // The game's mountain battlefield, with its height levels (28 Nov, you: "can you add some kind of
        // levels to this?"). The map used to be flattened to level 1 here, as the Icy Cave fight does.
        p.TerrainTemplate = ::ChaosMind.Dragon.BattleTerrain;
        p.LocationTemplate = null;

        _event.registerToShowAfterCombat("Victory", "Defeat");
        ::logInfo("Chaos Mind: the company attacks the Dragon's Roost.");
        ::World.State.startScriptedCombat(p, false, false, true);
    }

    // So the company can come back after leaving or losing.
    function unvisit()
    {
        try
        {
            local last = ::World.State.getLastLocation();

            if (last != null)
            {
                last.setVisited(false);
            }
        }
        catch (e)
        {
        }
    }

    // The event's Victory screen. Returns the crowns paid here (0 when the contract pays instead).
    function onVictory()
    {
        local lair = this.find();
        local contractPays = this.isContractTarget(lair);
        local paid = 0;

        // A returned dragon pays no bounty (29 Nov), or the lair would be a money farm.
        if (!contractPays && ::ChaosMind.Dragon.getRespawns() == 0)
        {
            paid = ::ChaosMind.Dragon.ContractPay;
            ::World.Assets.addMoney(paid);

            try
            {
                ::World.Assets.addBusinessReputation(::Const.World.Assets.ReputationOnContractSuccess * this.Reputation);
            }
            catch (e)
            {
            }
        }

        // Done until it returns (checkRespawn): no contract is offered after this, and an accepted one
        // moves on to its Return state (it sees the dragon slain).
        ::ChaosMind.Dragon.markSlain();

        if (!contractPays)
        {
            ::World.Flags.set(::ChaosMind.Dragon.TargetFlag, 0);
        }

        // The roost stays (29 Nov), without the contract's ring, and can be entered again.
        if (lair != null)
        {
            try
            {
                lair.getSprite("selection").Visible = false;
            }
            catch (e)
            {
            }
        }

        this.unvisit();

        local back = ::ChaosMind.Settings.getDragonRespawnDays();
        ::logInfo("Chaos Mind: the Red Dragon is slain in its lair; " + (contractPays ? "the contract pays on return." : paid > 0 ? paid + " crowns paid, the contract is done." : "a returned dragon pays no bounty.")
            + (back > 0 ? " It returns to the roost in " + back + " days." : " It never returns (Mod Settings)."));
        return paid;
    }
};

::ChaosMind.addWorldCheck("Dragon's Roost check", function()
{
    ::ChaosMind.DragonLair.check();
});
