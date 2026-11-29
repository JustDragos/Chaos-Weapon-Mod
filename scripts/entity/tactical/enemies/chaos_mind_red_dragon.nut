// The Red Dragon's body (chaos_mind/dragon.nut): the centre of seven hexes. It holds the shared
// health, the AI and every attack; the head, tail and four wings around it are
// chaos_mind_red_dragon_part entities that pass their hits on to it. One sprite, cut from
// Used_photos/red_dragon.webp, covers all seven hexes.
// Built after the readable Legends legend_stollwurm (a body that spawns and owns its tail).
this.chaos_mind_red_dragon <- this.inherit("scripts/entity/tactical/actor", {
	m = {
		Parts = [],
		HeadDirection = 5,
		TurnCount = 0,
		HasActed = false,
		FledAtTwoThirds = false,
		FledAtOneThird = false,
		// One attack, one hit (27 Nov, you: "aoe damage doesn't affect him multiple times"): the last
		// attack that hurt the dragon and the piece it landed on. ForwardingFrom is the piece passing a
		// hit on right now (chaos_mind_red_dragon_part.onDamageReceived).
		// The wing on the hex straight below the body (direction 3), which draws the dragon's picture
		// (28 Nov, see updatePicture).
		FrontPart = null,
		GroundWarned = false,
		// The picture on show and which piece shows it, for the crossfade (showPicture).
		ShownBrush = null,
		ShownOwner = -1,
		IsTakingOff = false,
		// The turn it last breathed fire (TurnCount), for Dragon.BreathEvery (28 Nov).
		LastBreathTurn = -99,
		// The hexes its last breath set on fire, put out when its next turn starts (Dragon.putOutFire).
		FireTiles = [],
		LastHitKey = null,
		LastHitPiece = null,
		ForwardingFrom = null
	},

	function getName()
	{
		return ::ChaosMind.Dragon.Name;
	}

	// Its picture in the turn-order bar (28 Nov, you: "there are 6 invisible characters when fighting the
	// dragon ... an invisible character attacks"): the bar draws a unit from its own sprites, and the
	// body's picture is drawn by its front piece, so its slot was empty and it seemed to attack out of
	// nowhere. A portrait of its head instead (tools/make_dragon_portrait.py), as the game shows
	// ui/images/undiscovered_opponent.png for an unseen enemy.
	// Always, seen or not (same day, you: "it gets like 3 attacks until the dragon icon shows in the
	// turn"): it starts every battle hidden in the air, so the game counted it as undiscovered and the
	// bar kept the "?" or nothing until a brother's sight next updated. It's a boss everyone hears coming.
	function getImagePath()
	{
		return ::ChaosMind.Dragon.PortraitImage;
	}

	// Redraws its slot in the turn-order bar (the bar only asks for the picture when it's told to).
	function refreshTurnBar()
	{
		try
		{
			if (::Tactical.isActive() && ::Tactical.TurnSequenceBar != null && this.isPlacedOnMap())
			{
				::Tactical.TurnSequenceBar.updateEntity(this.getID());
			}
		}
		catch (e)
		{
		}
	}

	function getHeadDirection()
	{
		return this.m.HeadDirection;
	}

	// In the air, or taking off this moment (Dragon.takeOff sets IsTakingOff before the parts go, so it
	// counts as airborne even if the game adds the effect a moment later; Dragon.finishLanding clears it).
	function isAirborne()
	{
		return this.m.IsTakingOff || this.getSkills().hasSkill("effects.chaos_mind_dragon_airborne");
	}

	function setHeadDirection( _d )
	{
		this.m.HeadDirection = _d;

		try
		{
			this.getSprite("body").setHorizontalFlipping(!::ChaosMind.Dragon.isFacingRight(_d));
		}
		catch (e)
		{
		}

		this.updatePicture();
	}

	function getFrontPart()
	{
		local p = this.m.FrontPart;
		return (p != null && !p.isNull() && p.isAlive()) ? p : null;
	}

	// Which entity draws the dragon's picture (28 Nov, you: "the lower tiles are part of the dragon but
	// they cover his face"). The game draws each row of hexes after the rows behind it, so a picture
	// drawn from the centre hex was painted over by the hexes in front of it, even its own. The wing on
	// the hex straight below the centre is the front of the footprint: it draws the picture, shifted up
	// by the distance between the two hexes, so it shows in the same place with nothing drawn over it.
	// Without that wing (it couldn't be placed, or the dragon is in the air) the body draws it as before.
	// The turn before it takes off (28 Nov): its turn count is one short of a take-off turn and it's on the
	// ground. Turn 4, 9, 14... with FlyEvery 5; it takes off on 5, 10, 15 (wantsToFly).
	// And on the take-off turn itself until it's gone (28 Nov, you: "before the dragon dives up, he switches
	// to the normal photo"): at the start of turn 5, 10, 15... the picture is redrawn, and it crossfaded
	// back to standing just before taking off. Now it stays rearing from turn 4 until it vanishes on turn
	// 5; the landing turn after shows it standing.
	function isAboutToFly()
	{
		local n = ::ChaosMind.Dragon.FlyEvery;
		local t = this.m.TurnCount % n;
		return !this.isAirborne() && this.m.TurnCount > 0 && (t == n - 1 || t == 0);
	}

	// Standing, or rearing up with its wings spread on the turn before it takes off.
	function getPictureBrush()
	{
		return this.isAboutToFly() ? ::ChaosMind.Dragon.FlyingBrush : ::ChaosMind.Dragon.Brush;
	}

	// Shows _brush as _owner's picture (its "body" sprite). Switching between standing and rearing up
	// crossfades (28 Nov, you: "the animation between the standing up and the normal one look way too
	// sudden"): the old picture moves to _owner's "head" sprite (unused, hidden, drawn just above "body"),
	// same offset and mirroring, and fades out while the new one fades in, over Dragon.PictureFadeMs. A
	// new owner (the dragon just landed, or the picture moved to another piece) shows it at once.
	function showPicture( _owner, _brush )
	{
		local pic = _owner.getSprite("body");
		local flip = !::ChaosMind.Dragon.isFacingRight(this.m.HeadDirection);
		local sameOwner = this.m.ShownOwner == _owner.getID() && this.m.ShownBrush != null;

		if (sameOwner && this.m.ShownBrush != _brush)
		{
			local ms = ::ChaosMind.Dragon.PictureFadeMs;
			local ghost = _owner.getSprite("head");
			ghost.setBrush(this.m.ShownBrush);
			ghost.setHorizontalFlipping(flip);
			_owner.setSpriteOffset("head", _owner.getSpriteOffset("body"));
			ghost.Alpha = 255;
			ghost.Visible = true;
			ghost.fadeOutAndHide(ms);
			pic.setBrush(_brush);
			pic.setHorizontalFlipping(flip);
			pic.Alpha = 0;
			pic.Visible = true;
			pic.fadeIn(ms);
		}
		else
		{
			pic.setBrush(_brush);
			pic.setHorizontalFlipping(flip);

			if (!sameOwner)
			{
				pic.Alpha = 255;
			}

			pic.Visible = true;
		}

		this.m.ShownBrush = _brush;
		this.m.ShownOwner = _owner.getID();
		_owner.setDirty(true);
	}

	function updatePicture()
	{
		this.updateGround();
		local front = this.getFrontPart();

		if (front == null)
		{
			try
			{
				if (this.isAirborne())
				{
					this.getSprite("body").Visible = false;
					this.m.ShownBrush = null;
				}
				else
				{
					this.showPicture(this, this.getPictureBrush());
				}

				this.setDirty(true);
				this.refreshTurnBar();
			}
			catch (e)
			{
			}

			return;
		}

		try
		{
			local here = this.getPos();
			local there = front.getPos();
			// Positive is up, as in the brush's own offset.
			local offset = this.createVec(here.X - there.X, ::Math.abs(here.Y - there.Y));
			front.setSpriteOffset("body", offset);
			this.showPicture(front, this.getPictureBrush());
			this.getSprite("body").Visible = false;
			this.setDirty(true);
			this.refreshTurnBar();
		}
		catch (e)
		{
			::logWarning("Chaos Mind: the Red Dragon's picture couldn't move to its front hex (" + e + ").");
			this.getSprite("body").Visible = !this.isAirborne();
		}
	}

	// The ground it stands on (28 Nov, you, with a screenshot of the lava oval: "can I make all the tiles
	// that the dragon normally is on be like what we already have? now the tile is under the dragon, but
	// not on the corresponding tiles"): while its pieces are on the board, lava covers exactly its seven
	// hexes. One plate in the footprint's shape (Dragon.LavaBrush), centred on the body's hex.
	// Drawn by the front part, just before the picture, with the picture's offset (same day, you: "there
	// are some empty spaces in here"): one lava hex per piece had been tried, and the game drew the stone
	// edges of each row of tiles over the lava of the pieces behind it, leaving grey bands across it. The
	// front part is the footprint's last row, so nothing behind it paints over the plate.
	// Without the front part the body draws it, centred on itself. In the air (no pieces) the body keeps
	// the small beast base, hidden with it.
	// (Never name a variable "base": it's a Squirrel keyword, and on 28 Nov it kept this whole script
	// from compiling, so the dragon couldn't spawn.)
	function updateGround()
	{
		try
		{
			local parts = this.getAliveParts();
			local front = this.getFrontPart();
			local socket = this.getSprite("socket");

			foreach (p in parts)
			{
				p.getSprite("socket").Visible = false;
				p.setDirty(true);
			}

			if (parts.len() == 0)
			{
				socket.setBrush(::ChaosMind.Dragon.BaseBrush);
				socket.Scale = ::ChaosMind.Dragon.BaseScale;
				socket.Visible = !this.isAirborne();
				this.setSpriteOffset("socket", this.createVec(0, 0));
			}
			else if (front != null)
			{
				local plate = front.getSprite("socket");
				plate.setBrush(::ChaosMind.Dragon.LavaBrush);
				plate.Scale = 1.0;
				plate.Visible = true;
				local here = this.getPos();
				local there = front.getPos();
				// Positive is up, as for the picture (updatePicture).
				front.setSpriteOffset("socket", this.createVec(here.X - there.X, ::Math.abs(here.Y - there.Y)));
				socket.Visible = false;
			}
			else
			{
				socket.setBrush(::ChaosMind.Dragon.LavaBrush);
				socket.Scale = 1.0;
				socket.Visible = !this.isAirborne();
				this.setSpriteOffset("socket", this.createVec(0, 0));
			}

			this.setDirty(true);
		}
		catch (e)
		{
			if (!this.m.GroundWarned)
			{
				this.m.GroundWarned = true;
				::logWarning("Chaos Mind: the Red Dragon's lava couldn't be drawn (" + e + ").");
			}
		}
	}

	function create()
	{
		this.m.Type = this.Const.EntityType.ChaosMindRedDragon;
		this.m.BloodType = this.Const.BloodType.Red;
		this.m.XP = this.Const.Tactical.Actor.ChaosMindRedDragon.XP;
		this.m.BloodSplatterOffset = this.createVec(0, 0);
		this.m.DecapitateSplatterOffset = this.createVec(0, 0);
		this.m.DecapitateBloodAmount = 2.0;
		this.m.ConfidentMoraleBrush = "icon_confident_orcs";
		this.m.IsUsingZoneOfControl = false;
		this.m.Parts = [];
		this.m.FireTiles = [];	// its own list, not the one in the class's m table (29 Nov review)
		this.actor.create();
		this.m.Name = ::ChaosMind.Dragon.Name;
		this.m.Sound[this.Const.Sound.ActorEvent.DamageReceived] = [
			"sounds/enemies/lindwurm_hurt_01.wav",
			"sounds/enemies/lindwurm_hurt_02.wav",
			"sounds/enemies/lindwurm_hurt_03.wav",
			"sounds/enemies/lindwurm_hurt_04.wav"
		];
		this.m.Sound[this.Const.Sound.ActorEvent.Death] = [
			"sounds/enemies/lindwurm_death_01.wav",
			"sounds/enemies/lindwurm_death_02.wav",
			"sounds/enemies/lindwurm_death_03.wav",
			"sounds/enemies/lindwurm_death_04.wav"
		];
		this.m.Sound[this.Const.Sound.ActorEvent.Idle] = [
			"sounds/enemies/lindwurm_idle_01.wav",
			"sounds/enemies/lindwurm_idle_02.wav",
			"sounds/enemies/lindwurm_idle_03.wav",
			"sounds/enemies/lindwurm_idle_04.wav"
		];
		this.m.Sound[this.Const.Sound.ActorEvent.Move] = this.m.Sound[this.Const.Sound.ActorEvent.Idle];
		this.m.SoundVolume[this.Const.Sound.ActorEvent.DamageReceived] = 1.5;
		this.m.SoundVolume[this.Const.Sound.ActorEvent.Death] = 2.0;
		this.m.SoundVolume[this.Const.Sound.ActorEvent.Idle] = 2.0;
		this.m.SoundPitch = 0.85;
		this.getFlags().add("chaos_mind_red_dragon");
		this.m.AIAgent = this.new("scripts/ai/tactical/agents/chaos_mind_red_dragon_agent");
		this.m.AIAgent.setActor(this);
	}

	function onInit()
	{
		this.actor.onInit();
		local b = this.m.BaseProperties;
		b.setValues(this.Const.Tactical.Actor.ChaosMindRedDragon);
		b.IsAffectedByNight = false;
		b.IsAffectedByInjuries = false;
		b.IsMovable = false;
		b.IsImmuneToKnockBackAndGrab = true;
		b.IsImmuneToStun = true;
		b.IsImmuneToRoot = true;
		b.IsImmuneToDisarm = true;
		b.IsImmuneToBleeding = true;
		b.IsImmuneToPoison = true;

		if ("IsImmuneToFire" in b)
		{
			b.IsImmuneToFire = true;
		}

		if ("IsAffectedByRain" in b)
		{
			b.IsAffectedByRain = false;
		}

		this.m.ActionPoints = b.ActionPoints;
		this.m.Hitpoints = b.Hitpoints;
		this.m.CurrentProperties = clone b;
		this.m.ActionPointCosts = this.Const.DefaultMovementAPCost;
		this.m.FatigueCosts = this.Const.DefaultMovementFatigueCost;
		this.m.MoraleState = this.Const.MoraleState.Ignore;

		// A base under it like every unit's (28 Nov, you: "The dragon has no tile under it. it makes it look
		// bad"): the beasts' base the Kraken and Lindwurm stand on, scaled to its body. Added first so it's
		// drawn underneath; hidden while it's in the air (chaos_mind_dragon_airborne_effect).
		local socket = this.hasSprite("socket") ? this.getSprite("socket") : this.addSprite("socket");
		socket.setBrush(::ChaosMind.Dragon.BaseBrush);
		socket.Scale = ::ChaosMind.Dragon.BaseScale;
		socket.Visible = true;

		local body = this.addSprite("body");
		body.setBrush(::ChaosMind.Dragon.Brush);
		local head = this.addSprite("head");
		head.Visible = false;
		local injury = this.addSprite("injury");
		injury.Visible = false;
		local blood = this.addSprite("body_blood");
		blood.Visible = false;
		// Asked for by the game's placement and faction code (log: "Could not get Sprite with ID
		// 'arrow'"); invisible. (The socket is the base above since 28 Nov.)
		foreach (name in [ "arrow" ])
		{
			// Legends already adds "arrow" (27 Nov log: "Could not add Sprite with ID 'arrow', because it
			// already exists"), so only the missing ones are added.
			local s = this.hasSprite(name) ? this.getSprite(name) : this.addSprite(name);
			s.Visible = false;
		}
		this.addDefaultStatusSprites();
		this.setHeadDirection(this.m.HeadDirection);

		// Chaos Protection (27 Nov): immune to Chaos Mind's black cloud and curse, can't be sacrificed.
		// ::ChaosMind.isProtected also covers its pieces.
		this.m.Skills.add(::new("scripts/skills/perks/perk_chaos_protection"));

		// Every battle starts with the dragon in the air; it lands on its first turn.
		::ChaosMind.Dragon.makeAirborne(this);

		// Its battlefield turns to scorched rock and lava (chaos_mind/dragon_ground.nut), once per battle.
		try
		{
			::ChaosMind.DragonGround.apply();
		}
		catch (e)
		{
			::logWarning("Chaos Mind: the dragon's ground wasn't drawn (" + e + ").");
		}
	}

	function onUpdateInjuryLayer()
	{
	}

	// Which attack a hit belongs to: the attacker, the skill, the round, and the attacker's action
	// points (spent once when the skill is used, so every hit of one use shares them and a second use
	// of the same skill doesn't). Null for damage with no attacking skill (fire, bleeding...).
	function getHitKey( _attacker, _skill )
	{
		if (_attacker == null || _skill == null)
		{
			return null;
		}

		try
		{
			return _attacker.getID() + ":" + _skill.getID() + ":" + ::Time.getRound() + ":" + _attacker.getActionPoints();
		}
		catch (e)
		{
			return null;
		}
	}

	// An area attack covering several of its seven hexes hurts it once: the first piece it lands on
	// takes the hit, the others take nothing. Several hits of one attack on the same piece (a
	// three-headed flail) all count.
	function onDamageReceived( _attacker, _skill, _hitInfo )
	{
		local key = this.getHitKey(_attacker, _skill);
		local piece = this.m.ForwardingFrom != null ? this.m.ForwardingFrom : this.getID();

		if (key != null)
		{
			if (key == this.m.LastHitKey && piece != this.m.LastHitPiece)
			{
				return 0;
			}

			this.m.LastHitKey = key;
			this.m.LastHitPiece = piece;
		}

		return this.actor.onDamageReceived(_attacker, _skill, _hitInfo);
	}

	function onTurnStart()
	{
		this.actor.onTurnStart();
		this.m.TurnCount = this.m.TurnCount + 1;
		this.m.HasActed = false;

		try
		{
			::ChaosMind.Dragon.logReach(this);
		}
		catch (e)
		{
		}

		try
		{
			::ChaosMind.Dragon.putOutFire(this);
		}
		catch (e)
		{
			::logWarning("Chaos Mind: the Red Dragon's old fire couldn't be put out (" + e + ").");
		}

		// Rears up on the turn before it takes off, back to standing after it lands.
		try
		{
			this.updatePicture();

			if (this.isAboutToFly() && this.m.TurnCount % ::ChaosMind.Dragon.FlyEvery == ::ChaosMind.Dragon.FlyEvery - 1)
			{
				::logInfo("Chaos Mind: the Red Dragon rears up; it takes off next turn (turn " + this.m.TurnCount + ").");
			}
		}
		catch (e)
		{
			::logWarning("Chaos Mind: the Red Dragon's rearing picture failed (" + e + ").");
		}
	}

	// Should it take off this turn? Only every FlyEvery-th turn (28 Nov, you: "the dragon only goes in
	// the air every 5 turns, starting at turn 0"): it starts every battle in the air (turn 0), lands on
	// its first turn, and takes off again on turns 5, 10, 15... The take-offs at 2/3 and 1/3 health
	// are gone (FledAtTwoThirds / FledAtOneThird are no longer used).
	function wantsToFly()
	{
		return this.m.TurnCount % ::ChaosMind.Dragon.FlyEvery == 0;
	}

	function wantsToRoar()
	{
		return this.m.TurnCount % ::ChaosMind.Dragon.RoarEvery == 0;
	}

	// ---- The six parts ----

	function spawnParts()
	{
		this.removeParts();
		local layout = ::ChaosMind.Dragon.getLayout(this.m.HeadDirection);
		local roles = [ [ layout.Head, "head" ], [ layout.Tail, "tail" ] ];

		foreach (w in layout.Wings)
		{
			roles.push([ w, "wing" ]);
		}

		local tile = this.getTile();

		foreach (r in roles)
		{
			if (!tile.hasNextTile(r[0]))
			{
				continue;
			}

			local t = tile.getNextTile(r[0]);

			if (!t.IsEmpty)
			{
				continue;
			}

			try
			{
				local part = this.Tactical.spawnEntity(::ChaosMind.Dragon.PartScript, t.Coords.X, t.Coords.Y, this.getID());
				// Recorded first (15 Nov): setFaction used to throw, and the part stayed on the board
				// untracked, so the body could never take it off again.
				this.m.Parts.push(this.WeakTableRef(part));

				if (r[0] == 3)
				{
					this.m.FrontPart = this.WeakTableRef(part);
				}

				part.setRole(r[1]);
				part.setDir(r[0]);
				part.setFaction(this.getFaction());
			}
			catch (e)
			{
				::logWarning("Chaos Mind: a Red Dragon " + r[1] + " could not be placed (" + e + ").");
			}
		}

		this.updatePicture();
	}

	// Takes the parts off the board without a death: no corpse, loot or experience.
	function removeParts()
	{
		foreach (p in this.m.Parts)
		{
			if (p != null && !p.isNull() && p.isAlive())
			{
				try
				{
					p.m.IsAlive = false;
					p.die();
				}
				catch (e)
				{
					::logWarning("Chaos Mind: a Red Dragon part could not be removed (" + e + ").");
				}
			}
		}

		this.m.Parts = [];
		this.m.FrontPart = null;
		this.updatePicture();
	}

	function getAliveParts()
	{
		local ret = [];

		foreach (p in this.m.Parts)
		{
			if (p != null && !p.isNull() && p.isAlive())
			{
				ret.push(p);
			}
		}

		return ret;
	}

	// ---- Linked to the parts, as legend_stollwurm is to its tail ----

	function kill( _killer = null, _skill = null, _fatalityType = this.Const.FatalityType.None, _silent = false )
	{
		this.m.IsDying = true;
		this.removeParts();
		this.actor.kill(_killer, _skill, _fatalityType, _silent);
	}

	function retreat()
	{
		this.removeParts();
		this.actor.retreat();
	}

	function setFaction( _f )
	{
		this.actor.setFaction(_f);

		foreach (p in this.getAliveParts())
		{
			p.setFaction(_f);
		}
	}

	function updateOverlay()
	{
		this.actor.updateOverlay();

		foreach (p in this.getAliveParts())
		{
			p.updateOverlay();
		}
	}

	function onDeath( _killer, _skill, _tile, _fatalityType )
	{
		if (_tile != null)
		{
			local flip = !::ChaosMind.Dragon.isFacingRight(this.m.HeadDirection);
			this.m.IsCorpseFlipped = flip;

			try
			{
				local decal = _tile.spawnDetail(::ChaosMind.Dragon.DeadBrush, this.Const.Tactical.DetailFlag.Corpse, flip);
				decal.Scale = 1.0;
			}
			catch (e)
			{
			}

			this.spawnTerrainDropdownEffect(_tile);

			// The hoard, and scales to work into armor.
			if (_killer == null || _killer.getFaction() == this.Const.Faction.Player || _killer.getFaction() == this.Const.Faction.PlayerAnimals)
			{
				foreach (script in [ "scripts/items/loot/lindwurm_hoard_item", "scripts/items/loot/lindwurm_hoard_item", "scripts/items/misc/lindwurm_scales_item", "scripts/items/misc/lindwurm_scales_item", "scripts/items/misc/lindwurm_blood_item" ])
				{
					try
					{
						this.new(script).drop(_tile);
					}
					catch (e)
					{
					}
				}
			}

			local corpse = clone this.Const.Corpse;
			corpse.CorpseName = "The Red Dragon";
			corpse.IsHeadAttached = true;
			corpse.Tile = _tile;
			_tile.Properties.set("Corpse", corpse);
			this.Tactical.Entities.addCorpse(_tile);
		}

		::logInfo("Chaos Mind: the Red Dragon is dead.");
		this.actor.onDeath(_killer, _skill, _tile, _fatalityType);
	}
});
