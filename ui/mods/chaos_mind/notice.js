"use strict";

// Small message window for hotkey notices (where is The Frozen Eye, etc.).
// Unlike MSU's popup it closes completely instead of shrinking to a badge.
// Backend: scripts/mods/chaos_mind/notice_screen.nut.
var ChaosMindNoticeScreen = function ()
{
	MSUUIScreen.call(this);
	this.mID = "ChaosMindNoticeScreen";
	this.mTitle = null;
	this.mBody = null;
};

ChaosMindNoticeScreen.prototype = Object.create(MSUUIScreen.prototype);
Object.defineProperty(ChaosMindNoticeScreen.prototype, 'constructor', {
	value: ChaosMindNoticeScreen,
	enumerable: false,
	writable: true
});

ChaosMindNoticeScreen.prototype.createDIV = function (_parentDiv)
{
	var self = this;

	this.mContainer = $('<div class="chaos-notice-screen display-none"/>');
	_parentDiv.append(this.mContainer);

	var dialog = $('<div class="chaos-notice-dialog"/>');
	this.mContainer.append(dialog);

	this.mTitle = $('<div class="chaos-notice-title title-font-big font-bold font-bottom-shadow font-color-title"/>');
	dialog.append(this.mTitle);

	this.mBody = $('<div class="chaos-notice-body text-font-normal font-color-description"/>');
	dialog.append(this.mBody);

	var okLayout = $('<div class="chaos-notice-button-layout"/>');
	dialog.append(okLayout);
	okLayout.createTextButton("OK", function ()
	{
		SQ.call(self.mSQHandle, 'onClosePressed');
	}, 'chaos-notice-button', 1);
};

ChaosMindNoticeScreen.prototype.show = function (_data)
{
	this.mTitle.text(_data.Title);
	this.mBody.empty();

	var body = this.mBody;
	_data.Lines.forEach(function (_line)
	{
		body.append($('<div class="chaos-notice-line"/>').text(_line));
	});

	// A list that scrolls in a fixed-height box (28 Nov, the Ctrl+B boss list).
	// 1 Dec (you: "It says 20 bosses in the list of bosses. I only can see/scroll up to 6"): the box
	// relied on the browser's own overflow scrolling, which the game's UI doesn't scroll. Now it is the
	// game's own list (createList: a scroll container with the aciScrollBar scrollbar, which takes the
	// mouse wheel), as the game's screens use; without it, the wheel moves the box by hand.
	if ('Rows' in _data && _data.Rows !== null && _data.Rows.length > 0)
	{
		var holder = $('<div class="chaos-notice-list"/>');
		body.append(holder);
		var target = holder;

		if (typeof holder.createList === 'function')
		{
			var list = holder.createList(8, null, true);
			var container = list.findListScrollContainer();

			if (container !== null)
			{
				target = container;
				holder.addClass('is-game-list');
			}
		}

		_data.Rows.forEach(function (_row)
		{
			var row = $('<div class="chaos-notice-row"/>');
			row.append($('<div class="chaos-notice-row-name text-font-normal font-bold font-color-title"/>').text(_row.Name));
			row.append($('<div class="chaos-notice-row-detail text-font-normal font-color-description"/>').text(_row.Detail));
			target.append(row);
		});

		if (target === holder)
		{
			holder.on('mousewheel DOMMouseScroll wheel', function (_event)
			{
				var e = _event.originalEvent || _event;
				var delta = e.wheelDelta !== undefined ? e.wheelDelta : (e.deltaY !== undefined ? -e.deltaY : -e.detail);
				holder.scrollTop(holder.scrollTop() + (delta > 0 ? -60 : 60));
				_event.preventDefault();
				return false;
			});
			holder.scrollTop(0);
		}
	}

	MSUUIScreen.prototype.show.call(this);
};

registerScreen("ChaosMindNoticeScreen", new ChaosMindNoticeScreen());
