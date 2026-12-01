"use strict";

// Scrolling event buttons (1 Dec, you, with the Duel Of Ages window cut off below its first option:
// "the scrollbar bugged. implement a scrollbar btw"). The game's event window puts every option in its
// footer, one row each, and grows the footer to fit (world_event_screen.js renderButtons ->
// changeDialogFooterRows); with more than a handful the buttons run off the bottom of the window.
// Here, an event with more than MaxRows options gets them in the game's own scrolling list
// (createList: scroll container + aciScrollBar, mouse wheel included), MaxRows buttons high, and the
// footer sized for MaxRows rows. Events with few options, or big buttons, are left exactly as they were.
(function ()
{
	var MaxRows = 5;
	var RowRem = 4.3;
	var GapRem = 0.4;

	if (typeof WorldEventScreen === 'undefined' || WorldEventScreen.prototype.renderButtons === undefined)
	{
		console.error('Chaos Mind: no WorldEventScreen.renderButtons; event buttons won\'t scroll.');
		return;
	}

	var original = WorldEventScreen.prototype.renderButtons;

	WorldEventScreen.prototype.renderButtons = function (_data, _hasBigButtons)
	{
		original.call(this, _data, _hasBigButtons);

		try
		{
			if (_hasBigButtons === true || _data === undefined || _data === null || _data.length <= MaxRows)
			{
				return;
			}

			var rows = this.mButtonContainer.children('.row').detach();
			this.mButtonContainer.empty();

			var holder = $('<div class="chaos-event-buttons-scroll"/>');
			holder.css({
				position: 'relative',
				width: '100%',
				height: (MaxRows * RowRem - (MaxRows - 1) * GapRem) + 'rem'
			});
			this.mButtonContainer.append(holder);

			var list = holder.createList(20, null, true);
			var container = list.findListScrollContainer();
			(container !== null ? container : holder).append(rows);

			this.mDialogContainer.changeDialogFooterRows(MaxRows, _hasBigButtons);
		}
		catch (e)
		{
			console.error('Chaos Mind: event buttons couldn\'t be made to scroll: ' + e);
		}
	};
})();
