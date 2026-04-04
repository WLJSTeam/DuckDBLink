#!/usr/bin/env wolframscript

Get["CCompilerDriver`"];
Get["LibraryLink`"];


$libraryLinkVersion =
LibraryVersionInformation[FindLibrary["demo"]]["WolframLibraryVersion"];


build[lib_String, prot_: Automatic] :=
Block[{$directory, $libSrcs, $libSrcDir, $libDir, $linkerOptions},
    $directory = DirectoryName[If[$InputFileName == "",
        NotebookFileName[],
        $InputFileName
    ], 1];

    $libSrcDir = FileNameJoin[{$directory, "Source"}];

    $libSrcs = FileNames["*.c", {$libSrcDir}];

    $libDir = FileNameJoin[{
        $directory,
        "LibraryResources",
        $SystemID <> "-v" <> ToString[$libraryLinkVersion]
    }];

    $libs = FileNames["*.*", {FileNameJoin[{$directory, "Libraries"}]}];

    $refDir = FileNameJoin[{$directory, "Libraries"}];

    $refs = FileNames["*.*", {$refDir}];

    If[!FileExistsQ[$libDir], CreateDirectory[]];

    CreateLibrary @@ {$libSrcs, lib,
        "TargetDirectory" -> $libDir,
        "Debug" -> True,
        If[prot === Automatic, Nothing, "TransferProtocolLibrary" -> "WSTP"],
        "ShellCommandFunction" -> Print,
        "ShellOutputFunction" -> Print,
        "SystemCompileOptions" -> "/Ox /GL",
        "LinkerOptions" -> {"-rpath", "@loader_path/"},
        "IncludeDirectories" -> {$libSrcDir},
        "LibraryDirectories" -> {$refDir},
        "Libraries" -> $refs
    }
];


version = "1.1.3";
targetDir = FileNameJoin[{$HomeDirectory, "Downloads", "duckdb_c_lib"}];
url = "https://github.com" <> version <> "/libduckdb-osx-universal.zip";

If[!FileExistsQ[targetDir], CreateDirectory[targetDir]];

zipFile = URLDownload[url, CreateTemporaryFile[]];

If[FileExistsQ[zipFile],
  ExtractArchive[zipFile, targetDir];
  FileNames["*", targetDir],

];

build["duckdblink"];