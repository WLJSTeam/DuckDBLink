(* ::Package:: *)

BeginPackage["WLJS`DuckDBLink`", {
    "CCompilerDriver`",
    "LibraryLink`"
}];


$DuckDBLibrary::usage =
"$DuckDBLibrary";


DuckDB::usage =
"DuckDB[<|\"Database\" -> db, \"Connection\" -> conn, \"Result\" -> result|>]";


DuckDBOpen::usage =
"DuckDBOpen[file.db] -> DuckDB[<>]";


DuckDBConnect::usage =
"DuckDBConnect[db] -> DuckDB[<>]";


DuckDBQuery::usage =
"DuckDBQuery[db] -> DuckDB[<>]";


Begin["`Private`"];


DuckDBOpen[path_String: ":memory:"] :=
With[{db = DuckDB[]},
    db["Path"] = AbsoluteFileName[path];
    db["Database"] = duckDbOpen[path];

    (*Return*)
    db
];


DuckDBConnect[db_DuckDB] :=
With[{$db = db},
    $db["Connection"] = duckDbConnect[db["Database"]];

    (*Return*)
    db
];


DuckDBQuery[db_DuckDB, query_String] :=
With[{$db = db, $conn = db["Connection"]},
    {$result = duckDbQuery[$conn, query]},
    {$resultQ = duckDbResultQ[$result]},

    Module[{
        columnTypes,
        columnNames,
        columns
    },
        If[$resultQ,
            columnTypes = duckDbResultTypes[$result] /. $duckdbTypes;
            columnNames = getStringList @ duckDbResultColumnNames[$result];
            columns = MapIndexed[
                Switch[#,
                    "BLOB", getStringList @ duckDbGetStringColumn[$result, #2[[1]] - 1],
                    _, Null
                ]&,
                columnTypes
            ];
            {columnTypes, columnNames, columns}
        ]
    ]
];


getStringList[ptr_Integer] :=
StringTake[getStringListData[ptr], getStringListOffsets[ptr]];


SetAttributes[DuckDB, HoldFirst];


DuckDB[] :=
With[{
    symbol = Unique["WLJS`DuckDB`$DB$"]
},
    symbol = <||>;

    (*Return*)
    DuckDB[symbol]
];


DuckDB[symbol_Symbol?AssociationQ][key_String] :=
symbol[key];


DuckDB /: Set[DuckDB[symbol_Symbol?AssociationQ][key_String], value_] :=
symbol[key] = value;


$duckdbTypes = <|
    0 -> "BOOLEAN",
    1 -> "TINYINT",
    2 -> "SMALLINT",
    3 -> "INTEGER",
    4 -> "BIGINT",
    5 -> "UTINYINT",
    6 -> "USMALLINT",
    7 -> "UINTEGER",
    8 -> "UBIGINT",
    9 -> "FLOAT",
    10 -> "DOUBLE",
    11 -> "DECIMAL",
    12 -> "DATE",
    13 -> "TIME",
    14 -> "TIMESTAMP",
    15 -> "INTERVAL",
    16 -> "VARCHAR",
    17 -> "BLOB",
    18 -> "LIST",
    19 -> "STRUCT",
    20 -> "MAP"
|>;


$directory =
DirectoryName[$InputFileName, 2];


$libraryLinkVersion =
LibraryVersionInformation[FindLibrary["demo"]]["WolframLibraryVersion"];


$DuckDBLibrary =
FileNameJoin[{
    $directory,
    "LibraryResources",
    $SystemID <> "-v" <> ToString[$libraryLinkVersion],
    "duckdblink." <> Internal`DynamicLibraryExtension[]
}];


If[$OperatingSystem === "Windows",
    SetEnvironment["PATH" -> DirectoryName[$DuckDBLibrary] <> ";" <> Environment["PATH"]]
];


duckDbOpen =
LibraryFunctionLoad[$DuckDBLibrary, "duckDbOpen", {String}, Integer];


duckDbConnect =
LibraryFunctionLoad[$DuckDBLibrary, "duckDbConnect", {Integer}, Integer];


duckDbQuery =
LibraryFunctionLoad[$DuckDBLibrary, "duckDbQuery", {Integer, String}, Integer];


duckDbDestroyResult =
LibraryFunctionLoad[$DuckDBLibrary, "duckDbDestroyResult", {Integer}, "Void"];


duckDbResultQ =
LibraryFunctionLoad[$DuckDBLibrary, "duckDbResultQ", {Integer}, True|False];


duckDbResultDimension =
LibraryFunctionLoad[$DuckDBLibrary, "duckDbResultDimension", {Integer}, {Integer, 1}];


duckDbResultTypes =
LibraryFunctionLoad[$DuckDBLibrary, "duckDbResultTypes", {Integer}, {Integer, 1}];


duckDbResultColumnNames =
LibraryFunctionLoad[$DuckDBLibrary, "duckDbResultColumnNames", {Integer}, Integer];


duckDbGetStringColumn =
LibraryFunctionLoad[$DuckDBLibrary, "duckDbGetStringColumn", {Integer, Integer}, Integer];


getStringListData =
LibraryFunctionLoad[$DuckDBLibrary, "getStringListData", {Integer}, String];


getStringListOffsets =
LibraryFunctionLoad[$DuckDBLibrary, "getStringListOffsets", {Integer}, {Integer, 2}];


freeStringList =
LibraryFunctionLoad[$DuckDBLibrary, "freeStringList", {Integer}, "Void"];


End[];


EndPackage[];
