package funkin.backend.util;

#if(cpp && windows)
import funkin.backend.external.native.Windows;
#elseif(cpp && linux)
import funkin.backend.external.native.Linux;
#end

#if hl
import hl.UI;
import haxe.EnumFlags;
#end

class NativeUtil
{
	/*
	 * Window dialog box.
	 * @param	title		The title at the top of the window box.
	 * @param	body		The text inside of the window box.
	 */
	inline public static function alert(title:String, body:String) {
		#if hl
		UI.dialog(title, body, new EnumFlags<DialogFlags>());
		#else
		FlxG.stage.window.alert(body, title);
		#end
	}

	public static function obtainRAM():Int {
		#if(cpp && windows)
		return Windows.obtainRAM();
		#elseif(cpp && linux)
		return Linux.obtainRAM();
		#else
		return -1;
		#end
	}

	#if(cpp && windows)
	//Detects if you are currently using a certain version of windows
	public static function hasWindowsVersion(vers:String = "windows 10"):Bool {
		return lime.system.System.platformLabel.toLowerCase().contains(vers.toLowerCase());
	}

	public static inline function setDarkMode() {
		Windows.setWindowColorMode(true);
	}

	public static inline function setLightMode() {
		Windows.setWindowColorMode(false);
	}

	public static function setWindowColorMode(isDarkMode:Bool = false, redrawHeader:Bool = false) {
		Windows.setWindowColorMode(isDarkMode);

		if(redrawHeader) redrawWindowHeader();
	}

	public static function setWindowBorderColor(color:Array<Int>, setHeader:Bool = true, setBorder:Bool = false) {
		if(color != null) Windows.setWindowBorderColor([color[0], color[1], color[2], color[3]], setHeader, setBorder);
		else Windows.setWindowBorderColor([-1, -1, -1, -1], setHeader, setBorder);
	}

	public static function setWindowTitleColor(color:Array<Int>) {
		if(color != null) Windows.setWindowTitleColor([color[0], color[1], color[2], color[3]]);
		else Windows.setWindowTitleColor([-1, -1, -1, -1]);
	}

	public static function redrawWindowHeader() {
		// for(i in 0...2) FlxG.stage.window.borderless = !FlxG.stage.window.borderless;
		FlxG.stage.window.borderless = !FlxG.stage.window.borderless;
		FlxG.stage.window.borderless = !FlxG.stage.window.borderless;
	}

	public static function allocConsole() {
		Windows.allocConsole();
		Windows.clearConsole();
	}

	public static function clearConsole() {
		Windows.clearConsole();
	}
	#end

	public static function makeMessageBox(title:String, text:String, ?icon:MessageBoxIcon = MB_ICONINFORMATION, ?msgType:MessageBoxType = MB_OK):MessageBoxReturn {
		#if (cpp && windows)
		if(title != null && text != null) return Windows.makeMessageBox(title, text, icon, msgType);
		else {
			trace('Error: "title" or "text" parameter is null.');
			return ERROR;
		}
		#else
		FlxG.stage.window.alert(text, title);
		return ERROR;
		#end
	}
}

enum abstract MessageBoxIcon(Int) {
	var MB_ICONWARNING = 0x00000030;
	var MB_ICONINFORMATION = 0x00000040;
	var MB_ICONQUESTION = 0x00000020;
	var MB_ICONERROR = 0x00000010;
	var MB_NONE = 0x00;
}

enum abstract MessageBoxType(Int) {
	var MB_ABORTRETRYIGNORE = 0x00000002;
	var MB_CANCELTRYCONTINUE = 0x00000006;
	var MB_HELP = 0x00004000;
	var MB_OKCANCEL = 0x00000001;
	var MB_RETRYCANCEL = 0x00000005;
	var MB_YESNO = 0x00000004;
	var MB_YESNOCANCEL = 0x00000003;
	var MB_OK = 0x00000000;
}

enum abstract MessageBoxReturn(Int) {
	var ERROR = 0;
	var IDOK = 1;
	var IDCANCEL = 2;
	var IDABORT = 3;
	var IDRETRY = 4;
	var IDIGNORE = 5;
	var IDYES = 6;
	var IDNO = 7;
	var IDTRYAGAIN = 10;
	var IDCONTINUE = 11;
}