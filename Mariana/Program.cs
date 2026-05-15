// ============================================================
//  Mariana.Tools — Program.cs
//
//  UE4SS UHT-compatible header processor for Subnautica 2.
//
//  Usage:
//    dotnet run --project Mariana/Mariana.csproj -- <dumpDir> [outputDir]
//
//  Where <dumpDir> is the folder produced by the UE4SS in-game
//  command "GenerateUHTCompatibleHeaders()" — typically:
//    <Win64>/UE4SS_Output/CXXHeaderDump/
//
//  The tool emits two files into <outputDir>
//  (defaults to Mods/Mariana/Scripts/generated/):
//    SN2Functions.lua  — every discovered UFunction path as a Lua constant
//    SN2Classes.lua    — every discovered UClass short name
//    SN2HookStubs.cpp  — pre-filled RegisterHook() calls ready to drop
//                        into MarianaCPP/src/hooks/
// ============================================================

using System.Text;
using System.Text.RegularExpressions;
using Mariana.Tools;

if (args.Length == 0)
{
    Console.Error.WriteLine("Usage: Mariana.Tools <dumpDir> [outputDir]");
    Console.Error.WriteLine("  dumpDir   — path to UE4SS CXXHeaderDump folder");
    Console.Error.WriteLine("  outputDir — where to write .lua/.cpp output files");
    Console.Error.WriteLine("              (defaults to ./generated/)");
    return 1;
}

var dumpDir   = args[0];
var outputDir = args.Length > 1 ? args[1] : Path.Combine("generated");

if (!Directory.Exists(dumpDir))
{
    Console.Error.WriteLine($"ERROR: dumpDir not found: {dumpDir}");
    return 2;
}

Directory.CreateDirectory(outputDir);

Console.WriteLine($"[Mariana.Tools] Scanning: {dumpDir}");

var headers = Directory.EnumerateFiles(dumpDir, "*.h", SearchOption.AllDirectories).ToList();
Console.WriteLine($"[Mariana.Tools] Found {headers.Count} header file(s)");

var processor = new HeaderProcessor();
foreach (var h in headers)
    processor.ProcessFile(h);

Console.WriteLine($"[Mariana.Tools] Classes  : {processor.Classes.Count}");
Console.WriteLine($"[Mariana.Tools] UFunctions: {processor.UFunctions.Count}");

// Write outputs
var luaFunctions = Path.Combine(outputDir, "SN2Functions.lua");
var luaClasses   = Path.Combine(outputDir, "SN2Classes.lua");
var cppStubs     = Path.Combine(outputDir, "SN2HookStubs.cpp");

File.WriteAllText(luaFunctions, processor.EmitLuaFunctions(),   Encoding.UTF8);
File.WriteAllText(luaClasses,   processor.EmitLuaClasses(),     Encoding.UTF8);
File.WriteAllText(cppStubs,     processor.EmitCppHookStubs(),   Encoding.UTF8);

Console.WriteLine($"[Mariana.Tools] Written → {luaFunctions}");
Console.WriteLine($"[Mariana.Tools] Written → {luaClasses}");
Console.WriteLine($"[Mariana.Tools] Written → {cppStubs}");
Console.WriteLine("[Mariana.Tools] Done.");
return 0;
