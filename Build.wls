#!/usr/bin/env wolframscript

Needs["CCompilerDriver`"];
Needs["LibraryLink`"];


$directory = DirectoryName[If[$InputFileName == "", NotebookFileName[], $InputFileName], 1];


$librariesDirectory = FileNameJoin[{$directory, "Libraries"}];


$downloadURL = Switch[$OperatingSystem,
    "Windows",
        "https://install.duckdb.org/v1.5.1/libduckdb-windows-amd64.zip",
    "Unix",
        "https://install.duckdb.org/v1.5.2/libduckdb-linux-amd64.zip",
    "MacOSX",
        "https://install.duckdb.org/v1.5.1/libduckdb-osx-universal.zip"
];


If[Length[FileNames[{"*.dll", "*.lib", "*.dylib", "*.so"}, {$librariesDirectory}]] == 0,
    $duckDbArchive =
    URLDownload[
        $downloadURL,
        FileNameJoin[{$directory, "duckdb.zip"}]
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


$libraries = FileNames[{"*.lib", "*.dll", "*.dylib", "*.so"}, {$librariesDirectory}];


$libraryNames =
Select[
    StringMatchQ[#, Switch[$OperatingSystem,
        "Windows",
            __ ~~ ".lib",
        "MacOSX",
            __ ~~ ".dylib",
        "Unix",
            __ ~~ ".so"
    ]]&
] @
$libraries;


$libraryResourcesDirectory = FileNameJoin[{$directory, "LibraryResources"}];


$libraryLinkVersion = LibraryVersionInformation[FindLibrary["demo"]]["WolframLibraryVersion"];


$targetDirectory = FileNameJoin[{
    $libraryResourcesDirectory,
    $SystemID <> "-v" <> ToString[$libraryLinkVersion]
}];


If[!FileExistsQ[$targetDirectory], CreateDirectory[$targetDirectory]];


Map[DeleteFile] @
Select[Not[DirectoryQ[#]]&] @
FileNames["*", {$targetDirectory}];


Map[CopyFile[
    #,
    FileNameJoin[{$targetDirectory, FileNameTake[#]}]
]&] @ $libraries;


build[lib_String, prot_: Automatic] :=
CreateLibrary @@ {$sourceFiles, lib,
    "TargetDirectory" -> $targetDirectory,
    "Debug" -> True,
    If[prot === Automatic, Nothing, "TransferProtocolLibrary" -> "WSTP"],
    "ShellCommandFunction" -> Print,
    "ShellOutputFunction" -> Print,
    "SystemCompileOptions" -> "/Ox /GL /MT",
    "LinkerOptions" -> Switch[$OperatingSystem,
        "MacOSX", {"-rpath", "@loader_path/"}, 
        "Unix", {"-rpath", "$ORIGIN"},
        "Windows", {}
    ],
    "IncludeDirectories" -> {$librariesDirectory, $sourceDirectory},
    "LibraryDirectories" -> {$targetDirectory},
    "Libraries" -> $libraryNames
};


build["duckdblink", "WSTP"];
