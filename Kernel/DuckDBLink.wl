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
    db["Path"] = If[path === ":memory:", path, AbsoluteFileName[path]];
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

    If[$resultQ, convertResultToTable[$result]]
];


convertResultToTable[result_Integer] :=
With[{
    columnTypes = duckDbResultColumnTypes[result] /. $duckDbTypes,
    columnNames = getStringList[duckDbResultColumnNames[result]]
},
    <|MapIndexed[columnNames[[#2[[1]]]] -> getColumn[result, #2[[1]] - 1, #1]&, columnTypes]|>
];


getColumn[result_Integer, index_Integer, type_String] :=
Switch[type,
    "BLOB" | "VARCHAR", getStringList[duckDbGetStringColumn[result, index]],
    "TINYINT" | "SMALLINT" | "INTEGER" | "BIGINT" | "UTINYINT" | "USMALLINT" | "UINTEGER" | "UBIGINT", Normal[duckDbGetNumericColumn[result, index]],
    _, Null
];


getStringList[ptr_Integer] :=
With[{
    data = getStringListData[ptr],
    offsets = getStringListOffsets[ptr]
},
    StringTake[data, offsets]
];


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


$duckDbTypes = <|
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


$numericArrayTypes = <|
    "TINYINT" -> 1,
    "SMALLINT" -> 3,
    "INTEGER" -> 5,
    "BIGINT" -> 7,
    "UTINYINT" -> 2,
    "USMALLINT" -> 4,
    "UINTEGER" -> 6,
    "UBIGINT" -> 8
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


duckDbResultColumnTypes =
LibraryFunctionLoad[$DuckDBLibrary, "duckDbResultColumnTypes", {Integer}, {Integer, 1}];


duckDbResultColumnNames =
LibraryFunctionLoad[$DuckDBLibrary, "duckDbResultColumnNames", {Integer}, Integer];


duckDbGetStringColumn =
LibraryFunctionLoad[$DuckDBLibrary, "duckDbGetStringColumn", {Integer, Integer}, Integer];


duckDbGetNumericColumn =
LibraryFunctionLoad[$DuckDBLibrary, "duckDbGetNumericColumn", {Integer, Integer}, LibraryDataType[NumericArray]];



getStringListData =
LibraryFunctionLoad[$DuckDBLibrary, "getStringListData", {Integer}, String];


getStringListOffsets =
LibraryFunctionLoad[$DuckDBLibrary, "getStringListOffsets", {Integer}, {Integer, 2}];


freeStringList =
LibraryFunctionLoad[$DuckDBLibrary, "freeStringList", {Integer}, "Void"];


End[];


EndPackage[];
