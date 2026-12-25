package funkin.backend.external.native;

#if(cpp && windows)
import funkin.backend.util.NativeUtil.MessageBoxIcon;
import funkin.backend.util.NativeUtil.MessageBoxType;
import funkin.backend.util.NativeUtil.MessageBoxReturn;
#end

#if(cpp && linux)
@:cppFileCode("#include <stdio.h>")
#end
class Linux
{
	#if(cpp && linux)
	@:functionCode('
		FILE *meminfo = fopen("/proc/meminfo", "r");
		if(meminfo == NULL)	return -1;

		char line[256];
		while(fgets(line, sizeof(line), meminfo)) {
			int ram;
			if(sscanf(line, "MemTotal: %d kB", &ram) == 1) {
				fclose(meminfo);
				return (ram / 1024);
			}
		}

		fclose(meminfo);
		return -1;
	')
	#end
	public static function obtainRAM() { return 0; }
}
