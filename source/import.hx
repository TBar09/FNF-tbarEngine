#if !macro
//Discord API
#if DISCORD_ALLOWED
import funkin.backend.util.DiscordClient;
#end

//Lua API
#if LUA_ALLOWED
import llua.*;
import llua.Lua;
#end

#if flxanimate
import flxanimate.*;
#end

//Psych Classes
#if ACHIEVEMENTS_ALLOWED
import funkin.backend.Achievements;
#end

import funkin.backend.system.Mods;
import funkin.backend.system.Paths;
import funkin.backend.system.Controls;
import funkin.backend.system.Conductor;
import funkin.backend.system.ClientPrefs;
import funkin.backend.system.MusicBeatState;
import funkin.backend.system.MusicBeatSubstate;

import funkin.backend.util.CoolUtil;
import funkin.backend.CustomFadeTransition;
import funkin.backend.BaseStage;
import funkin.backend.Difficulty;

import funkin.objects.Alphabet;
import funkin.objects.BGSprite;

import funkin.states.PlayState;
import funkin.states.LoadingState;

//System classes
#if sys
import sys.*;
import sys.io.*;
#elseif js
import js.html.*;
#end

//Flixel Classes
#if (flixel >= "5.3.0") 
import flixel.sound.FlxSound;
#else
import flixel.system.FlxSound;
#end
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxCamera;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.group.FlxSpriteGroup;
import flixel.group.FlxGroup.FlxTypedGroup;

import funkin.backend.system.Log.*;

using StringTools;
#end
