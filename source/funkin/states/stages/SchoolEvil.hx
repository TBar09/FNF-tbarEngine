package funkin.states.stages;

import funkin.shaders.WiggleEffect;
import flixel.addons.effects.FlxTrail;
import funkin.substates.GameOverSubstate;
import funkin.backend.cutscenes.DialogueBox;
#if (!MODS_ALLOWED || !sys)
import openfl.utils.Assets as OpenFlAssets;
#end
#if SHADERS_ALLOWED
import funkin.shaders.WiggleEffect;
#end

class SchoolEvil extends BaseStage
{
	#if SHADERS_ALLOWED
	var wiggleShaderBack:WiggleEffect;
	var wiggleShaderSchool:WiggleEffect;
	var wiggleShaderGround:WiggleEffect;
	var wiggleShaderTrees:WiggleEffect;

	function createWiggleShader(speed:Float, freq:Float, amplitude:Float, ?effect:WiggleEffectType = DREAMY):WiggleEffect {
		var wiggleShader:WiggleEffect = new WiggleEffect();
		wiggleShader.waveSpeed = speed;
		wiggleShader.waveFrequency = freq;
		wiggleShader.waveAmplitude = amplitude;
		wiggleShader.effectType = effect;
		wiggleShader.isPixel = true;
		return wiggleShader;
	}
	#end
	override function create()
	{
		var _song = PlayState.SONG;
		if(_song.gameOverSound == null || _song.gameOverSound.trim().length < 1) GameOverSubstate.deathSoundName = 'fnf_loss_sfx-pixel';
		if(_song.gameOverLoop == null || _song.gameOverLoop.trim().length < 1) GameOverSubstate.loopSoundName = 'gameOver-pixel';
		if(_song.gameOverEnd == null || _song.gameOverEnd.trim().length < 1) GameOverSubstate.endSoundName = 'gameOverEnd-pixel';
		if(_song.gameOverChar == null || _song.gameOverChar.trim().length < 1) GameOverSubstate.characterName = 'bf-pixel-dead';

		var posX = 400;
		var posY = 380;

		if(ClientPrefs.data.lowQuality) {
			var bg:BGSprite = new BGSprite('weeb/evil/animatedEvilSchool_low', posX, posY - 180, 1, 1);
			bg.scale.set(PlayState.daPixelZoom, PlayState.daPixelZoom);
			bg.antialiasing = false;
			add(bg);
		} else {
			var bg:BGSprite = new BGSprite("weeb/evil/weebBackTrees", posX, posY - 30, 0.5, 0.5);
			bg.scale.set(PlayState.daPixelZoom, PlayState.daPixelZoom);
			bg.antialiasing = false;
			add(bg);

			var school:BGSprite = new BGSprite("weeb/evil/weebSchool", posX, posY - 40, 0.75, 0.75);
			school.scale.set(PlayState.daPixelZoom, PlayState.daPixelZoom);
			school.antialiasing = false;
			add(school);

			var ground:BGSprite = new BGSprite("weeb/evil/weebStreet", posX, posY, 1, 1);
			ground.scale.set(PlayState.daPixelZoom, PlayState.daPixelZoom);
			ground.antialiasing = false;
			add(ground);

			var trees:BGSprite = new BGSprite("weeb/evil/weebTrees", posX, posY, 1, 1);
			trees.scale.set(PlayState.daPixelZoom, PlayState.daPixelZoom);
			trees.antialiasing = false;
			add(trees);

			#if SHADERS_ALLOWED
			if(ClientPrefs.data.shaders) {
				wiggleShaderBack = createWiggleShader(2 * 0.8, 4 * 0.4, 0.011, DREAMY);
				wiggleShaderSchool = createWiggleShader(2, 4, 0.017, DREAMY);
				wiggleShaderGround = createWiggleShader(2, 4, 0.007, DREAMY);
				wiggleShaderTrees = createWiggleShader(2, 4, 0.007, DREAMY);

				bg.shader = wiggleShaderBack;
				school.shader = wiggleShaderSchool;
				ground.shader = wiggleShaderGround;
				trees.shader = wiggleShaderTrees;
			}
			#end
		}

		setDefaultGF('gf-pixel');

		FlxG.sound.playMusic(Paths.music('LunchboxScary'), 0);
		FlxG.sound.music.fadeIn(1, 0, 0.8);
		if(isStoryMode && !seenCutscene)
		{
			initDoof();
			setStartCallback(schoolIntro);
		}
	}

	override function createPost()
	{
		var trail:FlxTrail = new FlxTrail(dad, null, 4, 24, 0.3, 0.067);
		addBehindDad(trail);
	}

	#if SHADERS_ALLOWED
	override function update(elapsed:Float)
	{
		if(wiggleShaderBack != null) {
			wiggleShaderBack.update(elapsed);
			wiggleShaderSchool.update(elapsed);
			wiggleShaderGround.update(elapsed);
			wiggleShaderTrees.update(elapsed);
		}
	}
	#end

	// Ghouls event
	var bgGhouls:BGSprite;
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		switch(eventName)
		{
			case "Trigger BG Ghouls":
				//We don't need a lowQuality check here since bgGhouls will only be created if lowQuality is on
				if(/* !ClientPrefs.data.lowQuality && */ bgGhouls != null)
				{
					bgGhouls.dance(true);
					bgGhouls.visible = true;
				}
		}
	}
	override function eventPushed(event:funkin.objects.Note.EventNote)
	{
		// used for preloading assets used on events
		switch(event.event)
		{
			case "Trigger BG Ghouls":
				if(!ClientPrefs.data.lowQuality)
				{
					bgGhouls = new BGSprite('weeb/bgGhouls', -300, 190, 1, 1, ['BG freaks glitch instance'], false);
					bgGhouls.setGraphicSize(Std.int(bgGhouls.width * PlayState.daPixelZoom));
					bgGhouls.updateHitbox();
					bgGhouls.visible = false;
					bgGhouls.antialiasing = false;
					bgGhouls.animation.finishCallback = function(name:String) {
						if(name == 'BG freaks glitch instance')
							bgGhouls.visible = false;
					}
					addBehindGF(bgGhouls);
				}
		}
	}

	var doof:DialogueBox = null;
	function initDoof()
	{
		var file:String = Paths.txt(songName + '/' + songName + 'Dialogue'); //Checks for vanilla/Senpai dialogue
		#if MODS_ALLOWED
		if (!FileSystem.exists(file))
		#else
		if (!OpenFlAssets.exists(file))
		#end
		{
			startCountdown();
			return;
		}

		doof = new DialogueBox(false, CoolUtil.coolTextFile(file));
		doof.cameras = [camHUD];
		doof.scrollFactor.set();
		doof.finishThing = startCountdown;
		doof.nextDialogueThing = PlayState.instance.startNextDialogue;
		doof.skipDialogueThing = PlayState.instance.skipDialogue;
	}
	
	function schoolIntro():Void
	{
		inCutscene = true;
		var red:FlxSprite = new FlxSprite(-100, -100).makeGraphic(FlxG.width * 2, FlxG.height * 2, 0xFFff1b31);
		red.scrollFactor.set();
		add(red);

		var senpaiEvil:FlxSprite = new FlxSprite();
		senpaiEvil.frames = Paths.getSparrowAtlas('weeb/senpaiCrazy');
		senpaiEvil.animation.addByPrefix('idle', 'Senpai Pre Explosion', 24, false);
		senpaiEvil.setGraphicSize(Std.int(senpaiEvil.width * 6));
		senpaiEvil.scrollFactor.set();
		senpaiEvil.updateHitbox();
		senpaiEvil.screenCenter();
		senpaiEvil.x += 300;
		camHUD.visible = false;

		new FlxTimer().start(2.1, function(tmr:FlxTimer)
		{
			if (doof != null)
			{
				add(senpaiEvil);
				senpaiEvil.alpha = 0;
				new FlxTimer().start(0.3, function(swagTimer:FlxTimer)
				{
					senpaiEvil.alpha += 0.15;
					if (senpaiEvil.alpha < 1)
					{
						swagTimer.reset();
					}
					else
					{
						senpaiEvil.animation.play('idle');
						FlxG.sound.play(Paths.sound('Senpai_Dies'), 1, false, null, true, function()
						{
							remove(senpaiEvil);
							senpaiEvil.destroy();
							remove(red);
							red.destroy();
							FlxG.camera.fade(FlxColor.WHITE, 0.01, true, function()
							{
								add(doof);
								camHUD.visible = true;
							}, true);
						});
						new FlxTimer().start(3.2, function(deadTime:FlxTimer)
						{
							FlxG.camera.fade(FlxColor.WHITE, 1.6, false);
						});
					}
				});
			}
		});
	}
}