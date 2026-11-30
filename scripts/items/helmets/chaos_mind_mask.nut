// The Chameleon Mask (1 Dec; first the "Faceless Mask"): a helmet. While every brother in the company
// wears one, unfriendly noble houses, towns and city states show purple instead of red on the world
// map, don't attack the company, and let it into their towns; their relations don't change
// (chaos_mind/mask.nut).
//  - Art (1 Dec, you: "please use the top right mask for our new mask: the chameleon mask"): the hooded
//    chameleon head from Used_photos/chameleon_masks.jpg, cut by tools/make_chameleon_mask.py into
//    gfx/ui/items/helmets/inventory_chaos_mind_mask.png and brushes/chaos_mind_mask.brush.
//  - Built on the game's assassin face mask (Blazing Deserts) for its sounds and how it hides the head
//    and hair; updateVariant points at our own sprites instead of its.
//  - Only 15 durability (you: "I want to wearer to be weaker while wearing the mask").
this.chaos_mind_mask <- this.inherit("scripts/items/helmets/oriental/assassin_face_mask", {
	m = {},
	function create()
	{
		this.assassin_face_mask.create();
		this.m.ID = ::ChaosMind.Mask.ItemID;
		this.m.Name = "Chameleon Mask";
		this.m.Description = "A hooded mask in the shape of a goggle-eyed chameleon, with a collar of scales. Absurd up close; from the gate, one more hired sword among many. A company that all wears them blends into any crowd.";
		this.m.Value = ::ChaosMind.Mask.Value;
		this.m.Condition = ::ChaosMind.Mask.Durability;
		this.m.ConditionMax = ::ChaosMind.Mask.Durability;
		this.updateVariant();
	}

	// Our own sprites and icon. The game calls this again when a save is loaded.
	function updateVariant()
	{
		this.m.Sprite = "bust_chaos_mind_mask";
		this.m.SpriteDamaged = "bust_chaos_mind_mask_damaged";
		this.m.SpriteCorpse = "bust_chaos_mind_mask_dead";
		this.m.IconLarge = "";
		this.m.Icon = "helmets/inventory_chaos_mind_mask.png";
	}

	// A mask saved before 1 Dec kept the assassin mask's durability: cap it.
	function onDeserialize( _in )
	{
		this.assassin_face_mask.onDeserialize(_in);
		this.m.ConditionMax = ::ChaosMind.Mask.Durability;
		this.m.Condition = ::Math.minf(this.m.Condition, this.m.ConditionMax);
		this.updateVariant();
	}

	function getTooltip()
	{
		local result = this.assassin_face_mask.getTooltip();
		result.push({
			id = 20,
			type = "text",
			icon = "ui/icons/special.png",
			text = "When every brother in the company wears one: unfriendly nobles, towns and city states turn purple on the map, don't attack you, and let you into their towns. Their relations don't change."
		});
		return result;
	}
});
