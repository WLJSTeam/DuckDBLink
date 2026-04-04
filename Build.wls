#!/usr/bin/env wolframscript

Get["CCompilerDriver`"];
Get["LibraryLink`"];


$directory = DirectoryName[If[$InputFileName == "", NotebookFileName[], $InputFileName], 1];


$librariesDirectory = FileNameJoin[{$directory, "Libraries"}];


$windowsURL = 
"https://install.duckdb.org/v1.5.1/libduckdb-windows-amd64.zip";


If[Length[FileNames["*.dll", {$librariesDirectory}]] == 0, 
    $duckDbArchive = 
    URLDownload[
        $windowsURL, 
        FileNameJoin[{$directory, "libduckdb.zip"}]
    ];

    $duckDbFiles = ExtractArchive[
        $duckDbArchive, 
        $librariesDirectory, 
        OverwriteTarget -> True
    ];

    DeleteFile[$duckDbArchive];
];


$sourceDirectory = FileNameJoin[{$directory, "Source"}];


$sourceFiles = FileNames["*.c", {$sourceDirectory}];


$librariesDirectory = FileNameJoin[{$directory, "Libraries"}];


$libraries = Map[FileNameTake] @ FileNames["*.dll", {$librariesDirectory}];


$libraryResourcesDirectory = FileNameJoin[{$directory, "LibraryResources"}];


$libraryLinkVersion = LibraryVersionInformation[FindLibrary["demo"]]["WolframLibraryVersion"];


$targetDirectory = FileNameJoin[{
    $libraryResourcesDirectory,
    $SystemID <> "-v" <> ToString[$libraryLinkVersion]
}];


build[lib_String, prot_: Automatic] :=
Block[{},
    If[!FileExistsQ[$targetDirectory], CreateDirectory[$targetDirectory]];

    CreateLibrary @@ {$sourceFiles, lib,
        "TargetDirectory" -> $targetDirectory,
        "Debug" -> True,
        If[prot === Automatic, Nothing, "TransferProtocolLibrary" -> "WSTP"],
        "ShellCommandFunction" -> Print,
        "ShellOutputFunction" -> Print,
        "SystemCompileOptions" -> "/Ox /GL",
        "LinkerOptions" -> {"-rpath", "@loader_path/"},
        "IncludeDirectories" -> {$librariesDirectory},
        "LibraryDirectories" -> {$librariesDirectory},
        "Libraries" -> $libraries
    }
];


build["duckdblink", "WSTP"];
