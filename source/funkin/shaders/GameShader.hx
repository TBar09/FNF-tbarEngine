package funkin.objects;

#if SHADERS_ALLOWED
//import flixel.system.FlxAssets.FlxShader;
import flixel.addons.display.FlxRuntimeShader;

import openfl.display3D._internal.GLProgram;
import openfl.display.ShaderParameterType;
import openfl.display.ShaderParameter;
import openfl.display.BitmapData;

import funkin.backend.util.FileUtil;
import funkin.backend.util.NativeUtil;

/*
 * An alias to FlxRuntimeShaders that can prevent the game from crashing if the shader
 * fails to compile, better variable setting/getting, etc.
 *
 * This is taken from another project of mine.
 */
@:keep class GameShader extends FlxRuntimeShader {
	/**
	 * Creates a new game shader instance from a filepath.
	 *
	 * @param	fragmentFilePath		The file path for the fragment shader file,
	 *									if present. Leave null to skip.
	 * @param	vertexFilePath			The file path for the vertex shader file,
	 *									if present. Leave null to skip.
	 * @param	safeCompile				If set to true, shader errors will print to the
	 *									console instead of crashing, with the downside of
	 *									taking slightly longer to compile the shader.
	 * @param	returnValidInstance		If true, the method will always return an 
	 *									instance of GameShader if both file paths are null.
	 *									Else, method will return null if both file paths are null.
	 *
	 * @return	An instance of GameShader, or null if both file paths are not found
	 *			and `returnValidInstance` is not true.
	 */
	public static function fromFile(?fragmentFilePath:String, ?vertexFilePath:String, ?safeCompile:Bool, ?returnValidInstance:Bool):FunkinShader {
		var fragCode:Null<String> = (fragmentFilePath != null && FileUtil.exists(fragmentFilePath) ? FileUtil.getText(fragmentFilePath) : null);
		var vertCode:Null<String> = (vertexFilePath != null && FileUtil.exists(vertexFilePath) ? FileUtil.getText(vertexFilePath) : null);

		if(fragCode == null && vertCode == null && returnValidInstance != true) {
			return null;
		}

		return new GameShader(fragCode, vertCode, safeCompile);
	}

	/** Whether the shader contains fragment code. */
	public var isFragmentShader(get, never):Bool;

	/** Whether the shader contains vertex code. */
	public var isVertexShader(get, never):Bool;

	/** The raw fragment code, without any additional code snippets added by the class. */
	public var rawFragmentCode:String;

	/** The raw vertex code, without any additional code snippets added by the class. */
	public var rawVertexCode:String;

	/**
	 * Will be called whenever the shader fails to compile, passing the error message as
	 * an argument.
	 * This will only be called if the shader has `safeCompile` to true.
	 */
	public var onCompileError:String->Void;

	var safeCompile:Bool;

	/**
	 * Creates a new game shader instance from both fragment (glsl) and
	 * vertex (vert) code.
	 *
	 * @param	fragmentSource			The fragment code, if present. Leave null to skip.
	 * @param	vertexSource			The vertex code, if present. Leave null to skip.
	 * @param	safeCompile				If set to true, shader errors will print to the
	 *									console instead of crashing, with the downside of
	 *									taking slightly longer to compile the shader.
	 */
	override public function new(?fragmentSource:String, ?vertexSource:String, ?safeCompile:Bool) {
		this.rawFragmentCode = fragmentSource;
		this.rawVertexCode = vertexSource;
		this.safeCompile = (safeCompile != null && safeCompile == true);

		super(fragmentSource, vertexSource);
	}

	/**
	 * Gets a variable from inside the shader.
	 *
	 * @param	variable		The name of the variable.
	 *
	 * @return	The variable's value, or null if not found.
	 */
	public function get(variable:String):Dynamic {
		var property = Reflect.field(this.data, variable);

		if(property == null) {
			error('GameShader.get: Field ${variable} is does not exist or is null!');
			return null;
		}

		return switch(this.getParamType(Type.getClass(property))) {
			case PARAMETER: (property.__length > 1 ? Reflect.field(property, "value") : Reflect.field(property, "value")[0]);
			case INPUT: Reflect.field(property, "input");
			case OTHER: property;
		}
	}

	/**
	 * Sets a variable inside the shader.
	 *
	 * @param	variable		The name of the variable.
	 * @param	value			The new value.
	 * @param	index			If the variable has array access, `index`
	 *							determines which member of the array to set.
	 *
	 * @return	The new value, or null if the value isn't found.
	 */
	public function set(variable:String, value:Dynamic, ?index:Null<Int>):Dynamic {
		var property = Reflect.field(this.data, variable);

		if(property == null) {
			Reflect.setField(this.data, variable, value);
			return value;
		}

		switch(this.getParamType(Type.getClass(property))) {
			case PARAMETER:
				// Array of values
				if(property.__length > 1) {
					if(index != null) {
						var val:Dynamic = Reflect.field(property, "value");
						if(val == null) return value;

						val[index] = value;
					} else {
						Reflect.setField(property, "value", value);
					}
				} else { // Single value
					Reflect.setField(property, "value", [value]);
				}

			case INPUT:
				var targetBitmap:BitmapData;

				// We have to convert the given value to a BitmapData object
				if(value is BitmapData) targetBitmap = value;
				else if(value is flixel.graphics.FlxGraphic) targetBitmap = value.bitmap;
				else if(value is openfl.display.Bitmap) targetBitmap = value.bitmapData;
				else if(value is lime.graphics.Image) targetBitmap = BitmapData.fromImage(value);
				else {
					error('GameShader.set: Can\'t cast ${variable} to openfl.display.BitmapData!');
					return value;
				}

				Reflect.setField(property, "input", targetBitmap);

			case OTHER:
				Reflect.setField(this.data, variable, value);
		}

		return value;
	}

	override function __createGLProgram(vertexSource:String, fragmentSource:String):GLProgram {
		if(this.safeCompile != true) {
			return super.__createGLProgram(vertexSource, fragmentSource);
		}

		try {
			return super.__createGLProgram(vertexSource, fragmentSource);
		} catch(error) {
			this.doError(error);
			return null;
		}
	}

	// Backend

	public function doError(err:Dynamic) {
		var msg:String = Std.string(err);
		error("Error compiling shader:\n\n" + msg, null);

		saveCrashLog();

		if(this.onCompileError != null) this.onCompileError(msg);
	}

	public static dynamic function saveCrashLog():Void {
		#if (cpp && windows)
		final returnVal:MessageBoxReturn = NativeUtil.makeMessageBox('Error on shader!', 'There has been an error compiling this shader!\n\nWould you like to save the shader crash log?', MB_ICONWARNING, MB_YESNO);
		if(returnVal == IDYES)
		{
			final dateNow:String = Date.now().toString().replace(" ", "_").replace(":", "'");
			final crashLogPath:String = './crash/shader_${dateNow}.txt';

			if (!FileSystem.exists('./crash/')) {
				FileSystem.createDirectory('./crash/');
			}

			File.saveContent(crashLogPath, error);
			trace('Shader Crashlog saved at "${crashLogPath}"');
		}
		#elseif sys
		final dateNow:String = Date.now().toString().replace(" ", "_").replace(":", "'");
		final crashLogPath:String = './crash/shader_${dateNow}.txt';

		if(!FileSystem.exists('./crash/')) {
			FileSystem.createDirectory('./crash/');
		}

		File.saveContent(crashLogPath, error);
		NativeUtil.alert('Error on shader!', 'Error log saved at: $crashLogPath');
		#end
	}

	// Basically just another version of
	// https://github.com/CodenameCrew/CodenameEngine/blob/main/source/funkin/backend/shaders/FunkinShader.hx#L67
	#if cpp
	public var paramCache:haxe.ds.ObjectMap<Dynamic, ShaderVariableType> = new haxe.ds.ObjectMap();
	#else
	public var paramCache:Map<String, ShaderVariableType> = [];
	#end

	function getParamType(?cls:Class<Dynamic>):ShaderVariableType {
		if(cls == null) return OTHER;

		#if !cpp
		var name:String = Type.getClassName(cls);
		#end

		// We search the cache for the parameter type
		var param:Null<ShaderVariableType> = this.paramCache.get(#if cpp cls #else name #end);

		// If we can't find it, then we create it
		if(param == null) {
			#if cpp
			var name:String = Type.getClassName(cls);
			#end
			param = (name.startsWith("openfl.display.ShaderParameter") ? PARAMETER : (name.startsWith("openfl.display.ShaderInput") ? INPUT : OTHER));

			paramCache.set(#if cpp cls #else name #end, param);
		}

		return param;
	}

	// Accessors

	inline function get_isFragmentShader():Bool { return (rawFragmentCode != null); }
	inline function get_isVertexShader():Bool { return (rawVertexCode != null); }
}

enum abstract ShaderVariableType(Int) from Int to Int {
	var OTHER = 0;
	var PARAMETER = 1;
	var INPUT = 2;
}
#end
