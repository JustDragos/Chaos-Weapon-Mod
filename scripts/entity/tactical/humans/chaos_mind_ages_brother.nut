// A brother from another save, fighting at the Duel Of Ages (chaos_mind/ages.nut). Starts as a plain
// human with the game's bounty hunter AI (ranged if he turns out to carry a bow); when the game equips
// him (assignRandomEquipment, after it handed him his troop table) he becomes the recorded brother:
// name, attributes, perks, traits, injuries, gear and face. Never a champion.
// 1 Dec, after the first duel stalled: perks and traits written for your own brothers may ask him
// things only they have (mood, level, background). He answers with harmless stand-ins below instead
// of an error that stops the battle.
this.chaos_mind_ages_brother <- this.inherit("scripts/entity/tactical/human", {
	m = {
		AgesLevel = 1
	},
	function create()
	{
		this.m.Type = this.Const.EntityType.Mercenary;
		this.m.BloodType = this.Const.BloodType.Red;
		this.m.XP = this.Const.Tactical.Actor.Mercenary.XP;
		this.human.create();
		this.m.Faces = this.Const.Faces.AllMale;
		this.m.Hairs = this.Const.Hair.AllMale;
		this.m.HairColors = this.Const.HairColors.All;
		this.m.Beards = this.Const.Beards.All;
		this.m.AIAgent = this.new("scripts/ai/tactical/agents/bounty_hunter_melee_agent");
		this.m.AIAgent.setActor(this);
	}

	function onInit()
	{
		this.human.onInit();
		local b = this.m.BaseProperties;
		b.setValues(this.Const.Tactical.Actor.Mercenary);
		this.m.ActionPoints = b.ActionPoints;
		this.m.Hitpoints = b.Hitpoints;
		this.m.CurrentProperties = clone b;
		this.setAppearance();
		this.getSprite("socket").setBrush("bust_base_militia");
	}

	function onAppearanceChanged( _appearance, _setDirty = true )
	{
		this.actor.onAppearanceChanged(_appearance, false);
		this.setDirty(true);
	}

	function assignRandomEquipment()
	{
		::ChaosMind.Ages.applyTo(this);
	}

	function makeMiniboss()
	{
		return false;
	}

	// ---- Stand-ins for what only your own brothers have ----

	function getLevel()
	{
		return this.m.AgesLevel;
	}

	function getMoodState()
	{
		return ("MoodState" in this.Const) && ("Neutral" in this.Const.MoodState) ? this.Const.MoodState.Neutral : 3;
	}

	function getMood()
	{
		return 3.5;
	}

	function improveMood( _a = 1.0, _reason = "" )
	{
	}

	function worsenMood( _a = 1.0, _reason = "" )
	{
	}

	function getBackground()
	{
		return null;
	}

	function isGuest()
	{
		return false;
	}

	function getPlaceInFormation()
	{
		return 0;
	}
});
