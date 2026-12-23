package funkin.backend.system.macros.scripting;

#if macro
import haxe.macro.Compiler;
import haxe.macro.Context;

final class AbstractMacro {
	public static final ALLOWED_ABSTRACTS:Array<String> = [
		#if ghost_ui
		"ghostui",
		#end
		"funkin"
	];

	@:dox(hide) @:unreflective
	public static function compile() {
		if(!Context.defined("HSCRIPT_ALLOWED") || !Context.defined("HSCRIPT_ABSTRACTS_ALLOWED")) return;

		for(abs in ALLOWED_ABSTRACTS) {
			Compiler.addGlobalMetadata(abs, '@:build(hxscript.macro.Abstract.build())');
		}
	}
}
#end
