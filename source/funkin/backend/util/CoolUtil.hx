package funkin.backend.util;

import openfl.utils.Assets;
import lime.utils.Assets as LimeAssets;
#if hl
import hl.UI;
import haxe.EnumFlags;
#end

class CoolUtil
{
	inline public static function quantize(f:Float, snap:Float){
		// changed so this actually works lol
		var m:Float = Math.fround(f * snap);
		//trace(snap);
		return (m / snap);
	}

	/*
	 * Capitalizes the first letter of the string, easy enough.
	 */
	inline public static function capitalize(text:String)
		return text.charAt(0).toUpperCase() + text.substr(1).toLowerCase();

	/*
	 * Gets the data from a text file specified by `path` & is split between "\n".
	 */
	inline public static function coolTextFile(path:String):Array<String>
	{
		var daList:String = null;
		#if (sys && MODS_ALLOWED)
		var formatted:Array<String> = path.split(':'); //prevent "shared:", "preload:" and other library names on file path
		path = formatted[formatted.length-1];
		if(FileSystem.exists(path)) daList = File.getContent(path);
		#else
		if(Assets.exists(path)) daList = Assets.getText(path);
		#end
		return daList != null ? listFromString(daList) : [];
	}

	/*
	 * Gets a color from a string. Example: "0xFF00FF00"
	 */
	inline public static function colorFromString(color:String):FlxColor {
		var hideChars = ~/[\t\n\r]/;
		var color:String = hideChars.split(color).join('').trim();
		if(color.startsWith('0x')) color = color.substring(color.length - 6);

		var colorNum:Null<FlxColor> = FlxColor.fromString(color);
		if(colorNum == null) colorNum = FlxColor.fromString('#$color');
		return colorNum != null ? colorNum : FlxColor.WHITE;
	}

	/*
	inline public static function listFromString(string:String):Array<String> {
		return [for(item in string.trim().split('\n')) item.trim()];
	}
	*/

	inline public static function listFromString(string:String):Array<String> {
		var daList:Array<String> = [];
		daList = string.trim().split('\n');

		for (i in 0...daList.length) daList[i] = daList[i].trim();

		return daList;
	}

	/*
	 * Floors a float to contain a limited amount of decimals.
	 * @param value		The number to floor
	 * @param decimals	How many decimal places to keep
	 *
	 * @return The floored float
	 */
	public static function floorDecimal(value:Float, decimals:Int):Float {
		if(decimals < 1) return Math.floor(value);

		var tempMult:Float = 1;
		for (i in 0...decimals) tempMult *= 10;

		return Math.floor(value * tempMult) / tempMult;
	}

	/*
	 * Gets the most frequent color of `sprite`.
	 */
	public static function dominantColor(sprite:flixel.FlxSprite):Int
	{
		var countByColor:Map<Int, Int> = [];
		for(col in 0...sprite.frameWidth) {
			for(row in 0...sprite.frameHeight) {
				var colorOfThisPixel:Int = sprite.pixels.getPixel32(col, row);
				if(colorOfThisPixel != 0) {
					if(countByColor.exists(colorOfThisPixel))
						countByColor[colorOfThisPixel] = countByColor[colorOfThisPixel] + 1;
					else if(countByColor[colorOfThisPixel] != 13520687 - (2*13520687))
						countByColor[colorOfThisPixel] = 1;
				}
			}
		}

		var maxCount = 0;
		var maxKey:Int = 0; //after the loop this will store the max color
		countByColor[FlxColor.BLACK] = 0;
		for(key in countByColor.keys()) {
			if(countByColor[key] >= maxCount) {
				maxCount = countByColor[key];
				maxKey = key;
			}
		}
		countByColor = [];
		return maxKey;
	}

	/*
	 * Creates an array of integers from `min` to `max`.
	 */
	inline public static function numberArray(max:Int, ?min = 0):Array<Int>
		return [for (i in min...max) i];


	/**
		Helper Function to Fix Save Files for Flixel 5

		-- EDIT: [November 29, 2023] --

		this function is used to get the save path, period.
		since newer flixel versions are being enforced anyways.
		@crowplexus
	**/
	@:access(flixel.util.FlxSave.validate)
	inline public static function getSavePath():String {
		final company:String = FlxG.stage.application.meta.get('company');
		// #if (flixel < "5.0.0") return company; #else
		return '${company}/${flixel.util.FlxSave.validate(FlxG.stage.application.meta.get('file'))}';
		// #end
	}
	
	/*
	 * Loads up a browser tab to `site`.
	 */
	inline public static function browserLoad(site:String) {
		#if linux
		Sys.command('/usr/bin/xdg-open', [site]);
		#else
		FlxG.openURL(site);
		#end
	}

	/*
	 * Opens up a folder in File Explorer.
	 * @param	folder		The folder to open, starting from the executable directory.
	 * @param	absolute	Whether to use an absolute path for `folder`.
	 */
	inline public static function openFolder(folder:String, absolute:Bool = false) {
		#if sys
			if(!absolute) folder =  Sys.getCwd() + '$folder';

			folder = folder.replace('/', '\\');
			if(folder.endsWith('/')) folder.substr(0, folder.length - 1);

			#if linux
			var command:String = '/usr/bin/xdg-open';
			#else
			var command:String = 'explorer.exe';
			#end
			Sys.command(command, [folder]);
			trace('$command $folder');
		#else
			FlxG.log.error("Platform is not supported for CoolUtil.openFolder");
		#end
	}

	/*
	 * Window dialog box.
	 * @param	title		The title at the top of the window box.
	 * @param	body		The text inside of the window box.
	 */
	inline public static function windowAlert(title:String, body:String) {
		#if hl
		UI.dialog(title, body, new EnumFlags<DialogFlags>());
		#else
		FlxG.stage.window.alert(body, title);
		#end
	}

	/* Misc Stuff */

	/*
	 * Returns the name of a class with no packages. Example: "backend.util.CoolUtil" becomes "CoolUtil".
	 */
	inline public static function getStateName(classInstance:Dynamic) {
		if(classInstance == null) return null;
		var classStr = (Type.getClassName(Type.getClass(classInstance))).split('.');
		return classStr[classStr.length-1];
	}

	/* (DEPRECATED) */
	public static function setTextBorderFromString(text:FlxText, border:String) {
		switch(border.toLowerCase().trim()) {
			case 'shadow': text.borderStyle = SHADOW;
			case 'outline': text.borderStyle = OUTLINE;
			case 'outline_fast', 'outlinefast': text.borderStyle = OUTLINE_FAST;
			default: text.borderStyle = NONE;
		}
	}

	/* HTML5 Left overs */
	#if html5
	public static function safeSetProperty(obj:Dynamic, prop:String, newValue:Dynamic) {
		if(Reflect.getProperty(obj, prop) != null)
			Reflect.setProperty(obj, prop, newValue);
	}

	public static function safeGetProperty(obj:Dynamic, prop:String, fallbackValue:Dynamic):Dynamic {
		if(Reflect.getProperty(obj, prop) != null) return Reflect.getProperty(obj, prop);
		return fallbackValue;
	}
	#end
}
