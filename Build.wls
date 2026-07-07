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


$libraryLinkVersion =
Which[
    $VersionNumber >= 14.3,
        8,
    $VersionNumber >= 13.1,
        7,
    $VersionNumber >= 12.1,
        6,
    $VersionNumber >= 12.0,
        5,
    $VersionNumber >= 11.2,
        4,
    $VersionNumber >= 10.0,
        3,
    $VersionNumber >= 9.0,
        2,
    True,
        1
];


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


snakeToCamelCase[str_String] :=
StringReplace[str, "_" ~~ c: LetterCharacter :> ToUpperCase[c]];


parseDefinition[definition_String] :=
Module[{$name, $argTypes, $argNames, $argNumbers, $argLines, $resultLines},
    $name = StringCases[definition,
        Shortest[
            "DLLEXPORT int " ~~
            name__ ~~
            "(WolframLibraryData libData, mint Argc, MArgument *Args, MArgument Res)"] :> name][[1]];

    $argLines = Select[StringContainsQ[#, "MArgument_get"]&] @ StringSplit[definition, "\n"];

    $argNames = Map[StringCases[#,
        Shortest[LetterCharacter.. ~~ {" *", " ", "* "} ~~ (argName: {"_", LetterCharacter}..) ~~ {" =", "="} ~~ ___ ~~ "MArgument_get"] :>
            snakeToCamelCase[argName]
    ][[1]]&] @ $argLines;

    $argTypes = Map[StringCases[#,
        Shortest["MArgument_get" ~~ type__ ~~ "("] :> (type /. {
            "UTF8String" -> String,
            "Integer" -> Integer,
            "Real" -> Real,
            "Boolean" -> Boolean,
            "Complex" -> Complex,
            "MNumericArray" -> {"\"ByteArray\"", "\"Shared\""},
            "MTensor" -> {Integer, 1}
        })
    ][[1]]&] @ $argLines;

    $argNumbers = Map[StringCases[#,
        Shortest["MArgument_get" ~~ __ ~~ "(Args[" ~~ num__ ~~ "]"] :> ToExpression[num]
    ][[1]]&] @ $argLines;

    $resultLines = Select[StringContainsQ[#, "MArgument_set"]&] @ StringSplit[definition, "\n"];

    If[$resultLines =!= {},
        $resultType = StringCases[$resultLines[[1]], Shortest["MArgument_set" ~~ type__ ~~ "("] :> (type /. {
            "UTF8String" -> String,
            "Integer" -> Integer,
            "Real" -> Real,
            "Boolean" -> Boolean,
            "Complex" -> Complex,
            "MNumericArray" -> LibraryDataType[NumericArray],
            "MTensor" -> {Integer, 1}
        })][[1]],
        $resultType = "\"Void\""
    ];

    If[$resultType == {Integer, 1},
        $resultType = {Integer, First[StringCases[definition,
            Shortest["MTensor_new(MType_Integer," ~~ n__ ~~ ","] :> ToExpression[n]
        ]]}
    ];

    $resultName = If[$resultType === "\"Void\"",
        "",
        StringCases[$resultLines[[-1]], Shortest["MArgument_set" ~~ __ ~~ "(Res," ~~ ___ ~~ name: Longest[LetterCharacter..] ~~ ");"] :>
            snakeToCamelCase[StringTrim[name]]][[1]]
    ];

    StringTemplate["`1`::usage =\n\"`1`[`3`]`6`.\";\n\n\n`1` =\nLibraryFunctionLoad[$library, \"`1`\", `2`, `5`];"][
        $name, $argTypes, StringRiffle[$argNames, ", "], $argNumbers, $resultType, If[# === "", "", " -> " <> #]& @ $resultName]
];


$packageDirectory =
FileNameJoin[{$directory, "Kernel"}];


$packageFile =
FileNameJoin[{$packageDirectory, "DuckDBLink.wl"}];


$packageCode =
Import[$packageFile, "String"];


$bindCode =
Module[{code, definitions, bindCode},
    code = StringRiffle[Map[Import[#, "String"]&] @ $sourceFiles, "\n\n\n"];
    definitions = StringCases[code, Shortest["DLLEXPORT int " ~~ LetterCharacter.. ~~ "(WolframLibraryData libData, mint Argc, MArgument *Args, MArgument Res)" ~~ __ ~~ "\n}"]];
    StringRiffle[Map[parseDefinition] @ definitions, "\n\n\n"]
];


If[StringContainsQ[$packageCode, "(* :LibraryLoad: *)"],
    $packageCode = StringReplace[$packageCode, {
        "(* :LibraryLoad: *)" ~~ __ ~~ "End[];" :>
        "(* :LibraryLoad: *)\n\n\n" <> $bindCode <> "\n\n\nEnd[];",
        "\r" -> ""
    }];

    WriteString[$packageFile, $packageCode];
];