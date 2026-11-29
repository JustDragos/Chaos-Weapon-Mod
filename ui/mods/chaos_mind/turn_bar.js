/*
 * Chaos Mind: lets the turn-order bar show a plain image as a unit's picture (28 Nov).
 *
 * The bar draws a seen unit from a procedural render of its sprites ("tacticalentity(...)", loaded
 * from Path.PROCEDURAL) and only an unseen one from an image file ("imagePathFoW", loaded from
 * Path.GFX; the game's own ui/images/undiscovered_opponent.png). The Red Dragon has no sprites of its
 * own to render (its front hex draws its picture), so it sends its portrait,
 * ui/images/chaos_mind_red_dragon.png; as a procedural path that failed ("Failed to find procedural
 * content handler"). Any picture path starting with "ui/" is moved to imagePathFoW before the bar's
 * own updateEntityImage (the one function that sets the picture: add, insert, select, update), so it
 * loads as a normal image. Every other unit is untouched.
 */
(function ()
{
	var tries = 0;

	var patch = function ()
	{
		if (typeof TacticalScreenTurnSequenceBarModule === 'undefined' || !('updateEntityImage' in TacticalScreenTurnSequenceBarModule.prototype))
		{
			if (++tries < 50)
			{
				setTimeout(patch, 200);
			}
			return;
		}

		var original = TacticalScreenTurnSequenceBarModule.prototype.updateEntityImage;

		if (original.chaosMindPatched === true)
		{
			return;
		}

		var wrapped = function (_entityData, _entityDIV)
		{
			if (_entityData !== null && typeof _entityData === 'object' && 'imagePath' in _entityData
				&& typeof _entityData.imagePath === 'string' && _entityData.imagePath.indexOf('ui/') === 0)
			{
				_entityData.imagePathFoW = _entityData.imagePath;
				delete _entityData.imagePath;
			}

			return original.call(this, _entityData, _entityDIV);
		};

		wrapped.chaosMindPatched = true;
		TacticalScreenTurnSequenceBarModule.prototype.updateEntityImage = wrapped;
	};

	patch();
})();
