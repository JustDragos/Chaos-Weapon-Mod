// Duel Of Ages (1 Dec, you: "I have a big grand idea. Can you make a legendary location called "Duel Of
// Ages" where you can start a fight with a squad you have in a different save"). Your choices: a squad
// is recorded by visiting the location ("leave your mark"); the recorded company's battle formation
// fights you; nothing extra for winning; one location per world, always there, duel any time.
//  - Across saves: MSU's persistent files (::ChaosMind.Mod.PersistentData, MSU 1.3+), written by the
//    game's PersistenceManager next to the saves, readable from any campaign. One file per campaign,
//    "ages_<campaign id>", rewritten each time that campaign leaves its mark. The campaign id is a
//    random number kept in the save's world flags (IdFlag).
//  - A record: company name, banner, day, and every brother in the battle formation (formation places
//    0-17; reserves stay home): name and title, level, place, base attributes, perks, traits and
//    permanent injuries (as script paths, from each skill's ClassNameHash), equipped and bag items
//    (script, condition, name, the blade's kills, ammo) and the face (head, hair, beard, tattoo and
//    body brushes).
//  - The fight: the recorded brothers come back as enemies (scripts/entity/tactical/humans/
//    chaos_mind_ages_brother.nut), each rebuilt from his record when the game equips him, in his
//    row (front for places 0-8, back for 9-17), under the recorded company's banner. Their gear never
//    drops (no reward beyond the fight itself, as chosen), and they're never made champions.
//  - The location: scripts/entity/world/locations/chaos_mind_ages_location.nut, the game's fortress
//    ruins figure, on open land away from towns; placed on new campaigns, on load and hourly if missing.
//    Entering it: event.location.chaos_mind_ages.
::ChaosMind.Ages <- {
    TypeID = "location.chaos_mind_ages",
    Script = "scripts/entity/world/locations/chaos_mind_ages_location",
    EventID = "event.location.chaos_mind_ages",
    BrotherScript = "scripts/entity/tactical/humans/chaos_mind_ages_brother",
    CombatID = "ChaosMind.Ages",
    Name = "Duel Of Ages",
    FilePrefix = "ages_",
    IdFlag = "ChaosMind.AgesID",
    MaxFormationPlace = 17,
    // Event buttons scroll since 1 Dec (ui/mods/chaos_mind/event_scroll.js), so more fit.
    MaxChoices = 10,
    MaxErase = 12,
    MinPlayerDistance = 12,
    // Placement passes: [ unused mountain count (0), tiles from any town ].
    Passes = [ [ 0, 10 ], [ 0, 7 ], [ 0, 4 ] ],
    // Only these come back on an enemy (1 Dec, after the first duel stalled: the record also held the
    // background and the game's mood check, whose onCombatStarted asks for getMoodState, which only
    // your own brothers have; the error stopped the battle's start). Gifted levels a brother up when
    // added, which only works on your own brothers.
    SkillFolders = [ "/skills/perks/", "/skills/traits/", "/skills/injury_permanent/" ],
    SkippedSkills = [ "scripts/skills/perks/perk_gifted" ],
    SpriteNames = [ "body", "head", "hair", "beard", "beard_top", "tattoo_head", "tattoo_body" ],
    ItemSlots = [ "Mainhand", "Offhand", "Head", "Body", "Accessory", "Ammo" ],

    // The record being fought, and the next brother for spawns without their troop table.
    Fighting = null,
    NextIndex = 0,
    LastHourChecked = -1,
    Warned = false,

    // ---- Battle state ----

    function isAgesBattle()
    {
        try
        {
            local p = ::Tactical.State.getStrategicProperties();
            return p != null && p.CombatID == this.CombatID;
        }
        catch (e)
        {
            return false;
        }
    }

    // ---- Cross-save records ----

    function storage()
    {
        return ::ChaosMind.Mod.PersistentData;
    }

    function getCampaignID()
    {
        if (!::World.Flags.has(this.IdFlag))
        {
            ::World.Flags.set(this.IdFlag, "" + ::Math.rand(100000, 999999) + "" + ::Math.rand(100, 999));
        }

        return "" + ::World.Flags.get(this.IdFlag);
    }

    function scriptOf( _object )
    {
        try
        {
            return ::IO.scriptFilenameByHash(_object.ClassNameHash);
        }
        catch (e)
        {
            return null;
        }
    }

    function isWantedSkill( _script )
    {
        if (this.SkippedSkills.find(_script) != null)
        {
            return false;
        }

        foreach (folder in this.SkillFolders)
        {
            if (_script.find(folder) != null)
            {
                return true;
            }
        }

        return false;
    }

    function recordItem( _item, _slot )
    {
        local script = this.scriptOf(_item);

        if (script == null)
        {
            return null;
        }

        local r = { Script = script, Slot = _slot, Name = _item.getName() };

        try
        {
            r.Condition <- _item.getCondition();
        }
        catch (e)
        {
        }

        if ("Kills" in _item.m)
        {
            r.Kills <- _item.m.Kills;
        }

        if ("Ammo" in _item.m)
        {
            r.Ammo <- _item.m.Ammo;
        }

        return r;
    }

    function recordBrother( _bro )
    {
        local b = _bro.getBaseProperties();
        local title = "";

        try
        {
            title = _bro.getTitle();
        }
        catch (e)
        {
        }

        local r = {
            Name = _bro.getName(),
            Title = title,
            Level = _bro.getLevel(),
            Place = _bro.getPlaceInFormation(),
            Props = {
                Hitpoints = b.Hitpoints, Stamina = b.Stamina, Bravery = b.Bravery, Initiative = b.Initiative,
                MeleeSkill = b.MeleeSkill, RangedSkill = b.RangedSkill, MeleeDefense = b.MeleeDefense, RangedDefense = b.RangedDefense
            },
            Skills = [],
            Items = [],
            Sprites = {}
        };

        foreach (s in _bro.getSkills().m.Skills)
        {
            if (s == null || s.isGarbage())
            {
                continue;
            }

            if (s.isType(::Const.SkillType.Perk) || s.isType(::Const.SkillType.Trait) || s.isType(::Const.SkillType.PermanentInjury))
            {
                local script = this.scriptOf(s);

                if (script != null && this.isWantedSkill(script) && r.Skills.find(script) == null)
                {
                    r.Skills.push(script);
                }
            }
        }

        local items = _bro.getItems();

        foreach (slotName in this.ItemSlots)
        {
            local item = items.getItemAtSlot(::Const.ItemSlot[slotName]);

            if (item != null)
            {
                local rec = this.recordItem(item, slotName);

                if (rec != null)
                {
                    r.Items.push(rec);
                }
            }
        }

        foreach (item in items.getAllItemsAtSlot(::Const.ItemSlot.Bag))
        {
            if (item != null)
            {
                local rec = this.recordItem(item, "Bag");

                if (rec != null)
                {
                    r.Items.push(rec);
                }
            }
        }

        foreach (name in this.SpriteNames)
        {
            try
            {
                if (_bro.hasSprite(name))
                {
                    local sprite = _bro.getSprite(name);

                    if (sprite.HasBrush)
                    {
                        r.Sprites[name] <- sprite.getBrush().Name;
                    }
                }
            }
            catch (e)
            {
            }
        }

        return r;
    }

    // "Leave your mark": the company's battle formation as it stands now. Returns the brothers recorded.
    function record()
    {
        local id = this.getCampaignID();
        local brothers = [];

        foreach (bro in ::World.getPlayerRoster().getAll())
        {
            if (bro.getPlaceInFormation() <= this.MaxFormationPlace)
            {
                brothers.push(this.recordBrother(bro));
            }
        }

        local banner = "banner_01";

        try
        {
            banner = ::World.Assets.getBanner();
        }
        catch (e)
        {
        }

        local data = {
            Version = 1,
            CampaignID = id,
            Company = ::World.Assets.getName(),
            Banner = banner,
            Day = ::World.getTime().Days,
            Brothers = brothers
        };

        this.storage().createFile(this.FilePrefix + id, data);
        ::logInfo("Chaos Mind: Duel Of Ages: " + data.Company + " left its mark (" + brothers.len() + " brothers, day " + data.Day + ", file " + this.FilePrefix + id + ").");
        return brothers.len();
    }

    // Every recorded company: [ { File, Company, Day, Count, AvgLevel, Own } ], by company name.
    function listRecords()
    {
        local out = [];
        local own = ::World.Flags.has(this.IdFlag) ? "" + ::World.Flags.get(this.IdFlag) : null;

        foreach (file in this.storage().getFiles())
        {
            if (file.find(this.FilePrefix) != 0)
            {
                continue;
            }

            try
            {
                local data = this.storage().readFile(file);
                local total = 0;

                foreach (b in data.Brothers)
                {
                    total += b.Level;
                }

                local cid = "" + data.CampaignID;

                out.push({
                    File = file,
                    // A short tag to tell same-named companies apart (1 Dec: duplicates).
                    Tag = cid.len() > 4 ? cid.slice(cid.len() - 4) : cid,
                    Company = data.Company,
                    Day = data.Day,
                    Count = data.Brothers.len(),
                    AvgLevel = data.Brothers.len() > 0 ? ::Math.round(total * 1.0 / data.Brothers.len()) : 0,
                    Own = own != null && ("" + data.CampaignID) == own
                });
            }
            catch (e)
            {
                ::logWarning("Chaos Mind: Duel Of Ages record " + file + " couldn't be read (" + e + ").");
            }
        }

        out.sort(@(a, b) a.Company <=> b.Company);
        return out;
    }

    // Erase a record (1 Dec, you: "we have duplicates, can we have an option or button that deletes
    // some marked saves?"): the file is deleted for every save.
    function deleteRecord( _file )
    {
        this.storage().deleteFile(_file);
        ::logInfo("Chaos Mind: Duel Of Ages: record " + _file + " erased.");
    }

    // ---- The fight ----

    function startFight( _event, _file )
    {
        local data = this.storage().readFile(_file);

        if (data == null || data.Brothers.len() == 0)
        {
            ::logWarning("Chaos Mind: Duel Of Ages record " + _file + " has no brothers.");
            return;
        }

        this.Fighting = data;
        this.NextIndex = 0;

        local p = ::World.State.getLocalCombatProperties(::World.State.getPlayer().getPos());
        p.Entities = [];

        foreach (i, b in data.Brothers)
        {
            p.Entities.push({
                ID = ::Const.EntityType.Mercenary,
                Variant = 0,
                Row = b.Place < 9 ? 0 : 1,
                Script = this.BrotherScript,
                Faction = ::Const.Faction.Enemy,
                Strength = 30,
                Cost = 30,
                AgesIndex = i
            });
        }

        p.CombatID = this.CombatID;
        p.LocationTemplate = null;
        p.PlayerDeploymentType = ::Const.Tactical.DeploymentType.Line;
        p.EnemyDeploymentType = ::Const.Tactical.DeploymentType.Line;

        try
        {
            p.Music = ::Const.Music.NobleTracks;
        }
        catch (e)
        {
        }

        try
        {
            p.EnemyBanners = [ data.Banner ];
        }
        catch (e)
        {
        }

        _event.registerToShowAfterCombat("Victory", "Defeat");
        ::logInfo("Chaos Mind: Duel Of Ages: the company faces " + data.Company + " (day " + data.Day + ", " + data.Brothers.len() + " brothers).");
        ::World.State.startScriptedCombat(p, false, false, true);
    }

    // The recorded brother a spawned enemy should become: by its troop table's AgesIndex (the game
    // hands the entity its troop table before equipping it), else the next one in order.
    function getBrotherFor( _entity )
    {
        if (this.Fighting == null)
        {
            return null;
        }

        local index = null;

        try
        {
            local t = _entity.m.WorldTroop;

            if (t != null && ("AgesIndex" in t))
            {
                index = t.AgesIndex;
            }
        }
        catch (e)
        {
        }

        if (index == null)
        {
            index = this.NextIndex;
        }

        this.NextIndex = index + 1;
        return index < this.Fighting.Brothers.len() ? this.Fighting.Brothers[index] : null;
    }

    // Rebuilds a spawned enemy as the recorded brother (from chaos_mind_ages_brother.assignRandomEquipment).
    function applyTo( _e )
    {
        local r = this.getBrotherFor(_e);

        if (r == null)
        {
            ::logWarning("Chaos Mind: Duel Of Ages: a spawned brother has no record; he fights with a plain greatsword.");
            _e.getItems().equip(::new("scripts/items/weapons/greatsword"));
            return;
        }

        // A brother's getName() already includes his title ("Hartmut the Lone Wolf").
        _e.setName(r.Name);
        _e.m.AgesLevel = r.Level;
        _e.m.IsGeneratingKillName = false;

        local b = _e.m.BaseProperties;

        foreach (key, value in r.Props)
        {
            if (key in b)
            {
                b[key] = value;
            }
        }

        local failed = [];

        foreach (script in r.Skills)
        {
            // Records from the first build may hold backgrounds and special skills: skip them.
            if (!this.isWantedSkill(script))
            {
                continue;
            }

            local skill = null;

            try
            {
                skill = ::new(script);
                _e.getSkills().add(skill);
            }
            catch (e)
            {
                failed.push(script);

                // Added but broken: take it out again, so it can't fail later in the battle.
                if (skill != null)
                {
                    try
                    {
                        _e.getSkills().remove(skill);
                    }
                    catch (e2)
                    {
                    }
                }
            }
        }

        foreach (it in r.Items)
        {
            try
            {
                local item = ::new(it.Script);

                if (("Kills" in it) && ("Kills" in item.m))
                {
                    item.m.Kills = it.Kills;

                    try
                    {
                        item.updateName();
                    }
                    catch (e)
                    {
                    }
                }

                if (("Ammo" in it) && ("Ammo" in item.m))
                {
                    item.m.Ammo = it.Ammo;
                }

                if ("Condition" in it)
                {
                    item.m.Condition = ::Math.minf(it.Condition, item.m.ConditionMax);
                }

                if (it.Name != item.getName())
                {
                    item.m.Name = it.Name;
                }

                // Nothing is won but the fight: their gear never drops.
                item.m.IsDroppedAsLoot = false;

                if (it.Slot == "Bag")
                {
                    _e.getItems().addToBag(item);
                }
                else
                {
                    _e.getItems().equip(item);
                }
            }
            catch (e)
            {
                failed.push(it.Script);
            }
        }

        foreach (name, brush in r.Sprites)
        {
            try
            {
                if (_e.hasSprite(name))
                {
                    _e.getSprite(name).setBrush(brush);
                }
            }
            catch (e)
            {
            }
        }

        // Archers keep their distance.
        try
        {
            local weapon = _e.getMainhandItem();

            if (weapon != null && weapon.isItemType(::Const.Items.ItemType.RangedWeapon))
            {
                _e.m.AIAgent = ::new("scripts/ai/tactical/agents/bounty_hunter_ranged_agent");
                _e.m.AIAgent.setActor(_e);
            }
        }
        catch (e)
        {
        }

        _e.getSkills().update();
        _e.m.Hitpoints = _e.getHitpointsMax();
        _e.m.ActionPoints = _e.getActionPointsMax();

        if (failed.len() > 0)
        {
            ::logWarning("Chaos Mind: Duel Of Ages: " + r.Name + " came back without " + failed.len() + " thing(s): " + failed.reduce(@(a, c) a + ", " + c));
        }
    }

    function onBattleOver( _won )
    {
        local who = this.Fighting != null ? this.Fighting.Company : "the recorded company";
        ::logInfo("Chaos Mind: Duel Of Ages: " + (_won ? "the company defeated " : "the company fell to ") + who + ".");
        this.Fighting = null;
        this.NextIndex = 0;
    }

    // ---- The location ----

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

    // Ctrl+F's line (::ChaosMind.Dragon.withLair adds it to every Ctrl+F notice).
    function getLine()
    {
        local location = this.find();

        if (location == null)
        {
            return null;
        }

        return "The " + this.Name + " is " + ::ChaosMind.Altar.describeLocation(location.getTile())
            + (location.isDiscovered() ? "." : " (not found yet).");
    }

    function findSpawnTile()
    {
        local lair = ::ChaosMind.DragonLair;
        local mountains = lair.getTerrain("Mountains");
        local blocked = [];

        foreach (name in [ "Mountains", "Ocean", "Shore", "Impassable" ])
        {
            local t = lair.getTerrain(name);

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

                if (lair.isGoodTile(tile, mountains, blocked, settlements, player, pass[0], pass[1]))
                {
                    return tile;
                }
            }
        }

        return null;
    }

    function spawn()
    {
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
                ::logError("Chaos Mind: no tile for the Duel Of Ages.");
            }

            return null;
        }

        local location = ::World.spawnEntity(this.Script, tile.Coords.X, tile.Coords.Y);
        ::logInfo("Chaos Mind: the Duel Of Ages appeared " + ::ChaosMind.Altar.describeLocation(tile) + ".");
        return location;
    }

    function check()
    {
        local hour = ::ChaosMind.getHour();

        if (hour == this.LastHourChecked)
        {
            return;
        }

        this.LastHourChecked = hour;
        this.spawn();
    }
};

::ChaosMind.addWorldCheck("Duel Of Ages check", function()
{
    ::ChaosMind.Ages.check();
});

// The event window's buttons scroll when there are more than five (Duel Of Ages lists, 1 Dec).
::Hooks.registerJS("ui/mods/chaos_mind/event_scroll.js");
