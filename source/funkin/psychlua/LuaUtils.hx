package funkin.psychlua;

import funkin.backend.WeekData;
import funkin.objects.Character;

#if LUA_ALLOWED
import funkin.psychlua.objects.ModchartSprite;
#end

import flixel.util.FlxAxes;
import openfl.display.BlendMode;
import flixel.text.FlxText;

import haxe.Constraints.IMap;
import Type.ValueType;

import funkin.substates.GameOverSubstate;

typedef LuaTweenOptions = {
	type:FlxTweenType,
	startDelay:Float,
	onUpdate:Null<String>,
	onStart:Null<String>,
	onComplete:Null<String>,
	loopDelay:Float,
	ease:EaseFunction
}

interface ScriptInterface {
	public var scriptName:String;
    public function set(variable:String, data:Dynamic):Void;
	public function get(variable:String):Dynamic;
    public function call(func:String, args:Array<Dynamic>):Dynamic;
    public function stop():Void;
}

class LuaUtils
{
	public static final Function_Stop:Dynamic = "##PSYCHLUA_FUNCTIONSTOP";
	public static final Function_Continue:Dynamic = "##PSYCHLUA_FUNCTIONCONTINUE";
	public static final Function_StopLua:Dynamic = "##PSYCHLUA_FUNCTIONSTOPLUA";
	public static final Function_StopHScript:Dynamic = "##PSYCHLUA_FUNCTIONSTOPHSCRIPT";
	public static final Function_StopAll:Dynamic = "##PSYCHLUA_FUNCTIONSTOPALL";

	public static function getLuaTween(options:Dynamic)
	{
		return {
			type: getTweenTypeByString(options.type),
			startDelay: options.startDelay,
			onUpdate: options.onUpdate,
			onStart: options.onStart,
			onComplete: options.onComplete,
			loopDelay: options.loopDelay,
			ease: getTweenEaseByString(options.ease)
		};
	}

	public static function setVarInArray(instance:Dynamic, variable:String, value:Dynamic, allowMaps:Bool = false):Any
	{
		var splitProps:Array<String> = variable.split('[');
		if(splitProps.length > 1)
		{
			var target:Dynamic = null;
			if(PlayState.instance.variables.exists(splitProps[0]))
			{
				var retVal:Dynamic = PlayState.instance.variables.get(splitProps[0]);
				if(retVal != null)
					target = retVal;
			}
			else target = Reflect.getProperty(instance, splitProps[0]);

			for (i in 1...splitProps.length)
			{
				var j:Dynamic = splitProps[i].substr(0, splitProps[i].length - 1);
				if(i >= splitProps.length-1) //Last array
					target[j] = value;
				else //Anything else
					target = target[j];
			}
			return target;
		}

		if(allowMaps && isMap(instance))
		{
			//trace(instance);
			instance.set(variable, value);
			return value;
		}

		if(PlayState.instance.variables.exists(variable))
		{
			PlayState.instance.variables.set(variable, value);
			return value;
		}
		Reflect.setProperty(instance, variable, value);
		return value;
	}
	public static function getVarInArray(instance:Dynamic, variable:String, allowMaps:Bool = false):Any
	{
		var splitProps:Array<String> = variable.split('[');
		if(splitProps.length > 1)
		{
			var target:Dynamic = null;
			if(PlayState.instance.variables.exists(splitProps[0]))
			{
				var retVal:Dynamic = PlayState.instance.variables.get(splitProps[0]);
				if(retVal != null)
					target = retVal;
			}
			else
				target = Reflect.getProperty(instance, splitProps[0]);

			for (i in 1...splitProps.length)
			{
				var j:Dynamic = splitProps[i].substr(0, splitProps[i].length - 1);
				target = target[j];
			}
			return target;
		}
		
		if(allowMaps && isMap(instance))
		{
			//trace(instance);
			return instance.get(variable);
		}

		if(PlayState.instance.variables.exists(variable))
		{
			var retVal:Dynamic = PlayState.instance.variables.get(variable);
			if(retVal != null)
				return retVal;
		}
		return Reflect.getProperty(instance, variable);
	}

	public static function getModSetting(saveTag:String, ?modName:String = null)
	{
		#if MODS_ALLOWED
		if(FlxG.save.data.modSettings == null) FlxG.save.data.modSettings = new Map<String, Dynamic>();

		var settings:Map<String, Dynamic> = FlxG.save.data.modSettings.get(modName);
		var path:String = Paths.mods('$modName/data/settings.json');
		if(FileSystem.exists(path))
		{
			if(settings == null || !settings.exists(saveTag))
			{
				if(settings == null) settings = new Map<String, Dynamic>();
				var data:String = File.getContent(path);
				try
				{
					//FunkinLua.luaTrace('getModSetting: Trying to find default value for "$saveTag" in Mod: "$modName"');
					var parsedJson:Dynamic = tjson.TJSON.parse(data);
					for (i in 0...parsedJson.length)
					{
						var sub:Dynamic = parsedJson[i];
						if(sub != null && sub.save != null && !settings.exists(sub.save))
						{
							if(sub.type != 'keybind' && sub.type != 'key')
							{
								if(sub.value != null)
								{
									//FunkinLua.luaTrace('getModSetting: Found unsaved value "${sub.save}" in Mod: "$modName"');
									settings.set(sub.save, sub.value);
								}
							}
							else
							{
								//FunkinLua.luaTrace('getModSetting: Found unsaved keybind "${sub.save}" in Mod: "$modName"');
								settings.set(sub.save, {keyboard: (sub.keyboard != null ? sub.keyboard : 'NONE'), gamepad: (sub.gamepad != null ? sub.gamepad : 'NONE')});
							}
						}
					}
					FlxG.save.data.modSettings.set(modName, settings);
				}
				catch(e:Dynamic)
				{
					var errorTitle = 'Mod name: ' + Mods.currentModDirectory;
					var errorMsg = 'An error occurred: $e';
					#if windows
					FlxG.stage.window.alert(errorMsg, errorTitle);
					#end
					trace('$errorTitle - $errorMsg');
				}
			}
		}
		else
		{
			FlxG.save.data.modSettings.remove(modName);
			#if (LUA_ALLOWED || HSCRIPT_ALLOWED)
			LuaUtils.hxTrace('getModSetting: $path could not be found!', FlxColor.RED);
			#else
			FlxG.log.warn('getModSetting: $path could not be found!');
			#end
			return null;
		}

		if(settings.exists(saveTag)) return settings.get(saveTag);
		#if (LUA_ALLOWED || HSCRIPT_ALLOWED)
		LuaUtils.hxTrace('getModSetting: "$saveTag" could not be found inside $modName\'s settings!', FlxColor.RED);
		#else
		FlxG.log.warn('getModSetting: "$saveTag" could not be found inside $modName\'s settings!');
		#end
		#end
		return null;
	}
	
	public static function isMap(variable:Dynamic)
	{
		/*switch(Type.typeof(variable)){
			case ValueType.TClass(haxe.ds.StringMap) | ValueType.TClass(haxe.ds.ObjectMap) | ValueType.TClass(haxe.ds.IntMap) | ValueType.TClass(haxe.ds.EnumValueMap):
				return true;
			default:
				return false;
		}*/

		//trace(variable);
		if(variable.exists != null && variable.keyValueIterator != null) return true;
		return false;
	}

	public static function setGroupStuff(leArray:Dynamic, variable:String, value:Dynamic, ?allowMaps:Bool = false) {
		var split:Array<String> = variable.split('.');
		if(split.length > 1) {
			var obj:Dynamic = Reflect.getProperty(leArray, split[0]);
			for (i in 1...split.length-1)
				obj = Reflect.getProperty(obj, split[i]);

			leArray = obj;
			variable = split[split.length-1];
		}
		if(allowMaps && isMap(leArray)) leArray.set(variable, value);
		else Reflect.setProperty(leArray, variable, value);
		return value;
	}
	public static function getGroupStuff(leArray:Dynamic, variable:String, ?allowMaps:Bool = false) {
		var split:Array<String> = variable.split('.');
		if(split.length > 1) {
			var obj:Dynamic = Reflect.getProperty(leArray, split[0]);
			for (i in 1...split.length-1)
				obj = Reflect.getProperty(obj, split[i]);

			leArray = obj;
			variable = split[split.length-1];
		}

		if(allowMaps && isMap(leArray)) return leArray.get(variable);
		return Reflect.getProperty(leArray, variable);
	}

	public static function getPropertyLoop(split:Array<String>, ?checkForTextsToo:Bool = true, ?getProperty:Bool=true, ?allowMaps:Bool = false):Dynamic
	{
		var obj:Dynamic = getObjectDirectly(split[0], checkForTextsToo);
		var end = split.length;
		if(getProperty) end = split.length-1;

		for (i in 1...end) obj = getVarInArray(obj, split[i], allowMaps);
		return obj;
	}

	public static function getObjectDirectly(objectName:String, ?checkForTextsToo:Bool = true, ?allowMaps:Bool = false):Dynamic
	{
		switch(objectName) {
			case 'this' | 'instance' | 'game': return PlayState.instance;
			default:
				var obj:Dynamic = PlayState.instance.getLuaObject(objectName, checkForTextsToo);
				if(obj == null) obj = getVarInArray(getTargetInstance(), objectName, allowMaps);
				return obj;
		}
	}

	inline public static function getTextObject(name:String):FlxText
	{
		return #if LUA_ALLOWED PlayState.instance.modchartTexts.exists(name) ? PlayState.instance.modchartTexts.get(name) : #end Reflect.getProperty(PlayState.instance, name);
	}
	
	public static function isOfTypes(value:Any, types:Array<Dynamic>)
	{
		for (type in types) {
			if(Std.isOfType(value, type)) return true;
		}
		return false;
	}
	
	public static inline function getTargetInstance()
	{
		return PlayState.instance.isDead ? GameOverSubstate.instance : PlayState.instance;
	}

	public static inline function getLowestCharacterGroup():FlxSpriteGroup
	{
		var group:FlxSpriteGroup = PlayState.instance.gfGroup;
		var pos:Int = PlayState.instance.members.indexOf(group);

		var newPos:Int = PlayState.instance.members.indexOf(PlayState.instance.boyfriendGroup);
		if(newPos < pos)
		{
			group = PlayState.instance.boyfriendGroup;
			pos = newPos;
		}

		newPos = PlayState.instance.members.indexOf(PlayState.instance.dadGroup);
		if(newPos < pos)
		{
			group = PlayState.instance.dadGroup;
			pos = newPos;
		}
		return group;
	}

	public static function addAnimByIndices(obj:String, name:String, prefix:String, indices:Any = null, framerate:Int = 24, loop:Bool = false)
	{
		var obj:Dynamic = LuaUtils.getObjectDirectly(obj, false);
		if(obj != null && obj.animation != null)
		{
			if(indices == null)
				indices = [0];
			else if(Std.isOfType(indices, String))
			{
				var strIndices:Array<String> = cast (indices, String).trim().split(',');
				var myIndices:Array<Int> = [];
				for (i in 0...strIndices.length) {
					myIndices.push(Std.parseInt(strIndices[i]));
				}
				indices = myIndices;
			}

			obj.animation.addByIndices(name, prefix, indices, '', framerate, loop);
			if(obj.animation.curAnim == null)
			{
				if(obj.playAnim != null) obj.playAnim(name, true);
				else obj.animation.play(name, true);
			}
			return true;
		}
		return false;
	}

	public static function loadFrames(spr:FlxSprite, image:String, spriteType:String)
	{
		switch(spriteType.toLowerCase().trim())
		{
			/*
			case "texture" | "textureatlas" | "tex":
				spr.frames = AtlasFrameMaker.construct(image);
			case "texture_noaa" | "textureatlas_noaa" | "tex_noaa":
				spr.frames = AtlasFrameMaker.construct(image, null, true);
			*/
			case "packer" | "packeratlas" | "pac":
				spr.frames = Paths.getPackerAtlas(image);
			default:
				spr.frames = Paths.getSparrowAtlas(image);
		}
	}

	public static function resetTextTag(tag:String) {
		#if LUA_ALLOWED
		if(!PlayState.instance.modchartTexts.exists(tag)) {
			return;
		}

		var target:FlxText = PlayState.instance.modchartTexts.get(tag);
		target.kill();
		PlayState.instance.remove(target, true);
		target.destroy();
		PlayState.instance.modchartTexts.remove(tag);
		#end
	}

	public static function resetSpriteTag(tag:String) {
		#if LUA_ALLOWED
		if(!PlayState.instance.modchartSprites.exists(tag)) {
			return;
		}

		var target:ModchartSprite = PlayState.instance.modchartSprites.get(tag);
		target.kill();
		PlayState.instance.remove(target, true);
		target.destroy();
		PlayState.instance.modchartSprites.remove(tag);
		#end
	}

	public static function cancelTween(tag:String) {
		#if LUA_ALLOWED
		if(PlayState.instance.modchartTweens.exists(tag)) {
			PlayState.instance.modchartTweens.get(tag).cancel();
			PlayState.instance.modchartTweens.get(tag).destroy();
			PlayState.instance.modchartTweens.remove(tag);
		}
		#end
	}

	public static function tweenPrepare(tag:String, vars:String) {
		cancelTween(tag);
		var variables:Array<String> = vars.split('.');
		var sexyProp:Dynamic = LuaUtils.getObjectDirectly(variables[0]);
		if(variables.length > 1) sexyProp = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(variables), variables[variables.length-1]);
		return sexyProp;
	}

	public static function cancelTimer(tag:String) {
		#if LUA_ALLOWED
		if(PlayState.instance.modchartTimers.exists(tag)) {
			var theTimer:FlxTimer = PlayState.instance.modchartTimers.get(tag);
			theTimer.cancel();
			theTimer.destroy();
			PlayState.instance.modchartTimers.remove(tag);
		}
		#end
	}

	inline public static function getBuildTarget():String {
		#if windows
		return 'windows';
		#elseif linux
		return 'linux';
		#elseif mac
		return 'mac';
		#elseif html5
		return 'browser';
		#elseif android
		return 'android';
		#elseif ios
		return 'ios';
		#elseif switch
		return 'switch';
		#else
		return 'unknown';
		#end
	}

	inline public static function getBuildLanguage():String {
		#if cpp
		return 'c++';
		#elseif cppia
		return 'cppia';
		#elseif cs
		return 'c#';
		#elseif hl
		return 'hashlink';
		#elseif java
		return 'java';
		#elseif js
		return 'javascript';
		#elseif lua
		return 'lua';
		#elseif neko
		return 'neko';
		#elseif php
		return 'php';
		#elseif python
		return 'python';
		#elseif swf
		return 'swf';
		#else
		return 'unknown';
		#end
	}

	public static function typeof(obj:Dynamic):String {
		switch(Type.typeof(obj)) {
			case TNull: return "Null";
			case TFloat: return "Float";
			case TInt: return "Int";
			case TBool: return "Bool";
			case TFunction: return "Function";
			case TObject:
				var objStr:StringBuf = new StringBuf();
				objStr.add("{ ");

				for(i => field in Reflect.fields(obj)) {
					if(i > 0) objStr.add(", ");

					objStr.add(field);
					objStr.add(" : ");
					objStr.add(typeof(Reflect.field(obj, field)));
				}

				objStr.add(" }");
				return objStr.toString();

			case TClass(cls):
				var clsName:String = Type.getClassName(cls);
				switch(clsName) {
					#if HSCRIPT_ALLOWED
					/* Scripted Abstracts */
					case "hxscript.types.ScriptedAbstract":
						return "ScriptedAbstract<" + cast(obj, hxscript.types.ScriptedAbstract).name + ">";
					case "hxscript.types.ScriptedAbstractValue":
						return "ScriptedAbstractValue<" + cast(obj, hxscript.types.ScriptedAbstractValue).owner.name + ">";

					/* Scripted Enums */
					case "hxscript.types.ScriptedEnum":
						return "ScriptedEnum<" + cast(obj, hxscript.types.ScriptedEnum).name + ">";
					case "hxscript.types.ScriptedEnumValue":
						@:privateAccess return "ScriptedEnumValue<" + cast(obj, hxscript.types.ScriptedEnumValue).base.name + ">";

					/* Scripted Classes */
					case "hxscript.types.ScriptedClass": //Scripted classes
						return "ScriptedClass<" + cast(obj, hxscript.types.ScriptedClass).name + ">";
					#end

					case "Array":
						return "Array<" + getArrayType(obj) + ">";

					case "haxe.ds.StringMap" | "haxe.ds.IntMap" | "haxe.ds.EnumValueMap" | "haxe.ds.ObjectMap":
						var types = getMapType(obj);
						return "Map<" + types.key + ", " + types.value + ">";

				}
				return clsName;

			case TEnum(enm): return "Enum<" + Type.getEnumName(enm) + ">";
			default: return "Unknown";
		}
	}
	
	public static function getArrayType(arr:Array<Dynamic>):String {
		var targetType:String = "Unknown";
		for(item in arr) {
			var type:String = typeof(item);

			// Target type hasn't been set yet, so we're free to set it
			if(targetType == "Unknown") targetType = type;
			// If the current type is different from the target type and the
			// type is not Dynamic.
			else if(type != targetType && targetType != "Dynamic")
			{
				targetType = "Dynamic";
			}
		}

		return targetType;
	}

	public static function getMapType(map:IMap<Dynamic, Dynamic>):{key:String, value:String} {
		var targetKeyType:String = "Unknown";
		var targetValueType:String = "Unknown";

		for(item in map.keyValueIterator()) {
			var keyType:String = typeof(item.key);
			var valueType:String = typeof(item.value);

			if(targetKeyType == "Unknown") targetKeyType = keyType;
			else if(keyType != targetKeyType && targetKeyType != "Dynamic") {
				targetKeyType = "Dynamic";
			}

			if(targetValueType == "Unknown") targetValueType = valueType;
			else if(valueType != targetValueType && targetValueType != "Dynamic") {
				targetValueType = "Dynamic";
			}
		}

		return {key: targetKeyType, value: targetValueType};
	}

	//buncho string stuffs
	public static function getTweenTypeByString(?type:String = "") {
		switch(type.toLowerCase().trim())
		{
			case 'backward': return FlxTweenType.BACKWARD;
			case 'looping'|'loop': return FlxTweenType.LOOPING;
			case 'persist': return FlxTweenType.PERSIST;
			case 'pingpong': return FlxTweenType.PINGPONG;
		}
		return FlxTweenType.ONESHOT;
	}
	
	public static function getTextBorderFromString(?border:String = "") {
		switch(border.toLowerCase().trim()) {
			case "shadow": return FlxTextBorderStyle.SHADOW;
			case "outline"|"border": return FlxTextBorderStyle.OUTLINE;
			case "outline_fast"|"outlinefast": return FlxTextBorderStyle.OUTLINE_FAST;
		}
		return FlxTextBorderStyle.NONE;
	}

	public static function axisFromString(axis:String):FlxAxes {
		switch(axis.toLowerCase().trim()) {
			case "x": return FlxAxes.X;
			case "y": return FlxAxes.Y;
			case "none": return FlxAxes.NONE;
		}
		return FlxAxes.XY;
	}

	public static function getTweenEaseByString(?ease:String = "") {
		switch(ease.toLowerCase().trim()) {
			case 'backin': return FlxEase.backIn;
			case 'backinout': return FlxEase.backInOut;
			case 'backout': return FlxEase.backOut;
			case 'bouncein': return FlxEase.bounceIn;
			case 'bounceinout': return FlxEase.bounceInOut;
			case 'bounceout': return FlxEase.bounceOut;
			case 'circin': return FlxEase.circIn;
			case 'circinout': return FlxEase.circInOut;
			case 'circout': return FlxEase.circOut;
			case 'cubein': return FlxEase.cubeIn;
			case 'cubeinout': return FlxEase.cubeInOut;
			case 'cubeout': return FlxEase.cubeOut;
			case 'elasticin': return FlxEase.elasticIn;
			case 'elasticinout': return FlxEase.elasticInOut;
			case 'elasticout': return FlxEase.elasticOut;
			case 'expoin': return FlxEase.expoIn;
			case 'expoinout': return FlxEase.expoInOut;
			case 'expoout': return FlxEase.expoOut;
			case 'quadin': return FlxEase.quadIn;
			case 'quadinout': return FlxEase.quadInOut;
			case 'quadout': return FlxEase.quadOut;
			case 'quartin': return FlxEase.quartIn;
			case 'quartinout': return FlxEase.quartInOut;
			case 'quartout': return FlxEase.quartOut;
			case 'quintin': return FlxEase.quintIn;
			case 'quintinout': return FlxEase.quintInOut;
			case 'quintout': return FlxEase.quintOut;
			case 'sinein': return FlxEase.sineIn;
			case 'sineinout': return FlxEase.sineInOut;
			case 'sineout': return FlxEase.sineOut;
			case 'smoothstepin': return FlxEase.smoothStepIn;
			case 'smoothstepinout': return FlxEase.smoothStepInOut;
			case 'smoothstepout': return FlxEase.smoothStepInOut;
			case 'smootherstepin': return FlxEase.smootherStepIn;
			case 'smootherstepinout': return FlxEase.smootherStepInOut;
			case 'smootherstepout': return FlxEase.smootherStepOut;
		}
		return FlxEase.linear;
	}

	public static function blendModeFromString(?blend:String = ""):BlendMode {
		switch(blend.toLowerCase().trim()) {
			case 'add': return ADD;
			case 'alpha': return ALPHA;
			case 'darken': return DARKEN;
			case 'difference': return DIFFERENCE;
			case 'erase': return ERASE;
			case 'hardlight': return HARDLIGHT;
			case 'invert': return INVERT;
			case 'layer': return LAYER;
			case 'lighten': return LIGHTEN;
			case 'multiply': return MULTIPLY;
			case 'overlay': return OVERLAY;
			case 'screen': return SCREEN;
			case 'shader': return SHADER;
			case 'subtract': return SUBTRACT;
		}
		return NORMAL;
	}

	public static function typeToString(type:Int):String {
		#if LUA_ALLOWED
		switch(type) {
			case Lua.LUA_TBOOLEAN: return "boolean";
			case Lua.LUA_TNUMBER: return "number";
			case Lua.LUA_TSTRING: return "string";
			case Lua.LUA_TTABLE: return "table";
			case Lua.LUA_TFUNCTION: return "function";
		}
		if (type <= Lua.LUA_TNIL) return "nil";
		#end
		return "unknown";
	}

	public static function cameraFromString(cam:String):FlxCamera {
		switch(cam.toLowerCase()) {
			case 'camhud' | 'hud': return PlayState.instance.camHUD;
			case 'camother' | 'other': return PlayState.instance.camOther;
		}
		return PlayState.instance.camGame;
	}

	public static function hxTrace(text:Dynamic, color:FlxColor) { //temporary
		#if LUA_ALLOWED
		FunkinLua.luaTrace(Std.string(text), true, false, color);
		#elseif HSCRIPT_ALLOWED
		if(FlxG.state is PlayState) PlayState.instance.addTextToDebug(text, color);
		else trace(text);
		#else
		trace(text);
		#end
	}

	// https://github.com/ShadowMario/FNF-PsychEngine/commit/cf674627b40fa8f06a0a7b74ddc6b403ebfcf138
	public static function isLuaSupported(value:Any):Bool {
		return (value == null || isOfTypes(value, [Bool, Int, Float, String, Array]) || Type.typeof(value) == ValueType.TObject);
	}

	public static function getHScriptScriptObject() {
		return (FlxG.state.subState == null ? FlxG.state : FlxG.state.subState);
	}
	
	public static inline function isPlayStateScript(obj:Dynamic):Bool {
		return (obj is PlayState && !(obj is flixel.FlxSubState));
	}

	/**
	 * Gets the hscript preprocessors for haxe scripts and runHaxeCode
	 */
	public static dynamic function getDefines() {
		var preprocessors:Map<String, Dynamic> = funkin.backend.system.macros.CompilerMacro.defines;
		preprocessors.set("TBAR_ENGINE", true);
		preprocessors.set("TBAR_ENGINE_VER", openfl.Lib.application.meta["version"]);
		preprocessors.set("BUILD_TARGET", LuaUtils.getBuildTarget());
		preprocessors.set("INITIAL_STATE", CoolUtil.getStateName(FlxG.state));

		#if HSCRIPT_ALLOWED //for compatibility with older versions
		preprocessors.set("HXSCRIPT_ALLOWED", "1");
		#end

		#if(cpp && windows) //hxWindowColorMode functionality
		preprocessors.set("hxWindowColorMode", "1");
		#end

		#if LUA_ALLOWED
		preprocessors.set("luajit", StringTools.replace(Lua.versionJIT(), "LuaJIT ", "").trim());
		preprocessors.set("lua", StringTools.replace(Lua.version(), "Lua ", "").trim());
		#end

		return preprocessors;
	}

	/**
	 * Resolves an abstract.
	 * NOTE: This doesn't guarantee to work with all abstracts, just
	 * the ones that hscript has created a shadow class for.
	 *
	 * @param	name		The abstract path.
	 *
	 * @return	The abstract shadow class.
	 */
	public static inline function resolveAbstract(name:String):Class<#if HSCRIPT_ALLOWED hxscript.types.AbstractValue #else Dynamic #end> {
		#if HSCRIPT_ALLOWED
		return hxscript.types.AbstractTools.resolve(name);
		#else
		return null;
		#end
	}

	@:noUsing public static inline function getMacroAbstractClass(className:String) return resolveAbstract(className);
}