"use strict";

// Screen-edge effects for the Red Dragon battle (28 Nov): fog rolls in from the screen's edges when it
// roars, and the margins burn while one of your brothers stands in its fire. Full-screen layers that
// never take a click. Art: gfx/ui/chaos_mind/fx_fog_N.png, fx_fire_N.png (tools/make_screen_fx.py).
// Backend: scripts/mods/chaos_mind/screen_fx_screen.nut, chaos_mind/screen_fx.nut.
var ChaosMindScreenFx = function ()
{
	MSUUIScreen.call(this);
	this.mID = "ChaosMindScreenFx";
	this.mFogWrap = null;
	this.mFogLayers = [];
	this.mFireWrap = null;
	this.mFireLayers = [];
	this.mFogTimer = null;
	this.mFogDrift = null;
	this.mBite = null;
	this.mBiteFrames = [];
	this.mBiteTimer = null;
	this.mFireTimer = null;
	this.mFireFrame = 0;
	this.mFireOn = false;
	// World-map edges by blade kills (1 Dec): tier 1 at 250, 2 at 500, 3 at 750 (chaos_mind/world_edge.nut).
	this.mEdgeTier = 0;
	this.mEdgeThin = null;
	this.mEdgeThick = null;
	this.mEdgeThickLayers = [];
	this.mEdgeVeins = null;
	this.mEdgeVeinLayers = [];
	this.mEdgeTimer = null;
	this.mEdgeFrame = 0;
	this.mVeinFrame = 0;
	this.mVeinTick = 0;
};

ChaosMindScreenFx.prototype = Object.create(MSUUIScreen.prototype);
Object.defineProperty(ChaosMindScreenFx.prototype, 'constructor', {
	value: ChaosMindScreenFx,
	enumerable: false,
	writable: true
});

ChaosMindScreenFx.prototype.createDIV = function (_parentDiv)
{
	var i;
	this.mContainer = $('<div class="chaos-fx-screen"/>');
	_parentDiv.append(this.mContainer);

	// World-map edges, under the fog and fire. Art: tools/make_world_edge.py.
	this.mEdgeThin = $('<div class="chaos-fx-wrap"/>');
	this.mEdgeThin.append($('<div class="chaos-fx-layer"/>').css('background-image', 'url("coui://gfx/ui/chaos_mind/fx_edge.png")'));
	this.mContainer.append(this.mEdgeThin);
	this.mEdgeThick = $('<div class="chaos-fx-wrap"/>');
	this.mContainer.append(this.mEdgeThick);
	for (i = 1; i <= 3; ++i)
	{
		var thick = $('<div class="chaos-fx-layer"/>').css('background-image', 'url("coui://gfx/ui/chaos_mind/fx_edge500_' + i + '.png")');
		thick.css('opacity', i === 1 ? 1 : 0);
		this.mEdgeThick.append(thick);
		this.mEdgeThickLayers.push(thick);
	}
	this.mEdgeVeins = $('<div class="chaos-fx-wrap"/>');
	this.mContainer.append(this.mEdgeVeins);
	for (i = 1; i <= 2; ++i)
	{
		var veins = $('<div class="chaos-fx-layer"/>').css('background-image', 'url("coui://gfx/ui/chaos_mind/fx_veins_' + i + '.png")');
		veins.css('opacity', i === 1 ? 1 : 0);
		this.mEdgeVeins.append(veins);
		this.mEdgeVeinLayers.push(veins);
	}

	this.mFogWrap = $('<div class="chaos-fx-wrap"/>');
	this.mContainer.append(this.mFogWrap);
	for (i = 1; i <= 2; ++i)
	{
		var fog = $('<div class="chaos-fx-layer"/>').css('background-image', 'url("coui://gfx/ui/chaos_mind/fx_fog_' + i + '.png")');
		fog.css('opacity', i === 1 ? 1 : 0);
		this.mFogWrap.append(fog);
		this.mFogLayers.push(fog);
	}

	// The bite in the middle of the screen (28 Nov, you: "use this bite in the center of the screen. crop
	// and change the opacity so I only see the mouth", then "use the .gif named dragon_bite"): the 30
	// frames of Used_photos/dragon_bite.gif, only the jaws (fx_bite_00-29.png), played once at 0.1 s a
	// frame. Inside the fog's wrapper, so they come and go with the fog (and the fire still wins). One
	// layer per frame, so none has to load while it plays.
	this.mBite = $('<div class="chaos-fx-bite"/>');
	this.mFogWrap.append(this.mBite);
	for (i = 0; i < 30; ++i)
	{
		var frame = $('<div class="chaos-fx-layer"/>').css('background-image', 'url("coui://gfx/ui/chaos_mind/fx_bite_' + (i < 10 ? '0' : '') + i + '.png")');
		frame.css('opacity', 0);
		this.mBite.append(frame);
		this.mBiteFrames.push(frame);
	}

	this.mFireWrap = $('<div class="chaos-fx-wrap"/>');
	this.mContainer.append(this.mFireWrap);
	for (i = 1; i <= 3; ++i)
	{
		var fire = $('<div class="chaos-fx-layer"/>').css('background-image', 'url("coui://gfx/ui/chaos_mind/fx_fire_' + i + '.png")');
		fire.css('opacity', i === 1 ? 1 : 0);
		this.mFireWrap.append(fire);
		this.mFireLayers.push(fire);
	}
};

// The layers are always there, see-through until used; show/hide of the screen itself do nothing.
ChaosMindScreenFx.prototype.show = function () {};
ChaosMindScreenFx.prototype.hide = function () {};

// Fog in over 0.7 s, held for _ms, out over 1.8 s; the two fog layers drift into each other meanwhile.
ChaosMindScreenFx.prototype.fog = function (_ms)
{
	var self = this;
	var hold = (typeof _ms === 'number' && _ms > 0) ? _ms : 3000;

	// Fire wins (28 Nov, you: "when the character is affected by both the fire and the fog, make the
	// fire the priority, so the both don't appear at the same time"): no fog while the margins burn.
	if (this.mFireOn)
	{
		return;
	}

	if (this.mFogTimer !== null)
	{
		clearTimeout(this.mFogTimer);
	}
	if (this.mFogDrift !== null)
	{
		clearInterval(this.mFogDrift);
	}

	this.mFogWrap.stop(true).animate({ opacity: 1 }, 700);

	this.playBite();

	var flip = false;
	this.mFogDrift = setInterval(function ()
	{
		flip = !flip;
		self.mFogLayers[0].stop(true).animate({ opacity: flip ? 0.35 : 1 }, 1400);
		self.mFogLayers[1].stop(true).animate({ opacity: flip ? 1 : 0.35 }, 1400);
	}, 1400);

	this.mFogTimer = setTimeout(function ()
	{
		self.mFogTimer = null;
		self.mFogWrap.stop(true).animate({ opacity: 0 }, 1800, function ()
		{
			if (self.mFogDrift !== null)
			{
				clearInterval(self.mFogDrift);
				self.mFogDrift = null;
			}
		});
	}, 700 + hold);
};

// The bite: 26% of the screen wide, in the middle, the frames' shape (360x348); starts with the
// fog, plays its 30 frames once and stays on the last one until the fog fades.
ChaosMindScreenFx.prototype.playBite = function ()
{
	var self = this;
	var cw = this.mContainer.width();
	var ch = this.mContainer.height();
	var bw = Math.round(cw * 0.26);
	var bh = Math.round(bw * 348 / 360);
	this.mBite.css({ left: Math.round((cw - bw) / 2) + 'px', top: Math.round((ch - bh) / 2) + 'px', width: bw + 'px', height: bh + 'px', opacity: 1 });
	this.stopBite();

	var k = -1;
	this.mBiteTimer = setInterval(function ()
	{
		if (k >= 0)
		{
			self.mBiteFrames[k].css('opacity', 0);
		}
		++k;
		self.mBiteFrames[k].css('opacity', 1);
		if (k >= self.mBiteFrames.length - 1)
		{
			clearInterval(self.mBiteTimer);
			self.mBiteTimer = null;
		}
	}, 100);
};

ChaosMindScreenFx.prototype.stopBite = function ()
{
	if (this.mBiteTimer !== null)
	{
		clearInterval(this.mBiteTimer);
		this.mBiteTimer = null;
	}
	for (var i = 0; i < this.mBiteFrames.length; ++i)
	{
		this.mBiteFrames[i].css('opacity', 0);
	}
};

// Burning margins on (_on true) or off; while on, the three fire pictures flicker.
ChaosMindScreenFx.prototype.fire = function (_on)
{
	var self = this;

	if (_on === true)
	{
		if (this.mFireOn)
		{
			return;
		}
		this.mFireOn = true;
		this.stopFog(300);
		this.mFireWrap.stop(true).animate({ opacity: 1 }, 400);

		if (this.mFireTimer === null)
		{
			this.mFireTimer = setInterval(function ()
			{
				var next = (self.mFireFrame + 1 + Math.floor(Math.random() * 2)) % self.mFireLayers.length;
				self.mFireLayers[self.mFireFrame].css('opacity', 0);
				self.mFireLayers[next].css('opacity', 0.8 + Math.random() * 0.2);
				self.mFireFrame = next;
			}, 110);
		}
	}
	else
	{
		if (!this.mFireOn)
		{
			return;
		}
		this.mFireOn = false;
		this.mFireWrap.stop(true).animate({ opacity: 0 }, 700, function ()
		{
			if (!self.mFireOn && self.mFireTimer !== null)
			{
				clearInterval(self.mFireTimer);
				self.mFireTimer = null;
			}
		});
	}
};

// Fog away over _ms (the fire takes over).
ChaosMindScreenFx.prototype.stopFog = function (_ms)
{
	if (this.mFogTimer !== null)
	{
		clearTimeout(this.mFogTimer);
		this.mFogTimer = null;
	}
	if (this.mFogDrift !== null)
	{
		clearInterval(this.mFogDrift);
		this.mFogDrift = null;
	}
	this.mFogWrap.stop(true).animate({ opacity: 0 }, _ms);
	this.stopBite();
};

// World-map edges (1 Dec): 0 none, 1 thin purple band (250 kills), 2 plus thicker ragged glow that
// shifts at random between its three pictures (500), 3 plus veins that slowly trade places (750).
// Each layer fades in or out over 1.2 s.
ChaosMindScreenFx.prototype.edge = function (_tier)
{
	var self = this;
	var tier = (typeof _tier === 'number') ? _tier : 0;

	if (tier === this.mEdgeTier)
	{
		return;
	}
	this.mEdgeTier = tier;

	this.mEdgeThin.stop(true).animate({ opacity: tier >= 1 ? 1 : 0 }, 1200);
	this.mEdgeThick.stop(true).animate({ opacity: tier >= 2 ? 1 : 0 }, 1200);
	this.mEdgeVeins.stop(true).animate({ opacity: tier >= 3 ? 1 : 0 }, 1200);

	if (tier >= 2 && this.mEdgeTimer === null)
	{
		this.mEdgeTimer = setInterval(function ()
		{
			// The thick glow: every 1.6 s another of its pictures takes over, at a random strength.
			var next = (self.mEdgeFrame + 1 + Math.floor(Math.random() * 2)) % self.mEdgeThickLayers.length;
			self.mEdgeThickLayers[self.mEdgeFrame].stop(true).animate({ opacity: 0 }, 1500);
			self.mEdgeThickLayers[next].stop(true).animate({ opacity: 0.7 + Math.random() * 0.3 }, 1500);
			self.mEdgeFrame = next;

			// The veins: every third tick (about 5 s) the other set fades in.
			if (++self.mVeinTick % 3 === 0)
			{
				var other = 1 - self.mVeinFrame;
				self.mEdgeVeinLayers[self.mVeinFrame].stop(true).animate({ opacity: 0 }, 2500);
				self.mEdgeVeinLayers[other].stop(true).animate({ opacity: 1 }, 2500);
				self.mVeinFrame = other;
			}
		}, 1600);
	}
	else if (tier < 2 && this.mEdgeTimer !== null)
	{
		clearInterval(this.mEdgeTimer);
		this.mEdgeTimer = null;
	}
};

// Everything off at once (end of battle).
ChaosMindScreenFx.prototype.clear = function ()
{
	if (this.mFogTimer !== null)
	{
		clearTimeout(this.mFogTimer);
		this.mFogTimer = null;
	}
	if (this.mFogDrift !== null)
	{
		clearInterval(this.mFogDrift);
		this.mFogDrift = null;
	}
	if (this.mFireTimer !== null)
	{
		clearInterval(this.mFireTimer);
		this.mFireTimer = null;
	}
	this.mFireOn = false;
	this.stopBite();
	this.mFogWrap.stop(true).css('opacity', 0);
	this.mFireWrap.stop(true).css('opacity', 0);
};

registerScreen("ChaosMindScreenFx", new ChaosMindScreenFx());
