(* ::Package:: *)

BeginPackage["WLJS`DuckDBLink`", {
    "CCompilerDriver`",
    "LibraryLink`"
}];


DuckDB::usage =
"DuckDB[\"file.db\"] -> DuckDB[<||>]";


Begin["`Private`"];


DuckDB[db_Association][key_String] :=
db[key];


DuckDB[file_String: ":memory:"] :=
With[{
    path = If[file === ":memory:", file, AbsoluteFileName[file]]}, {
    database = duckDbOpen[path]}, {
    connection = duckDbConnect[database]},
    DuckDB[<|"Path" -> path, "Database" -> database, "Connection" -> connection|>]
];


DuckDB /: Query[query_String][db_DuckDB]:=
With[{connection = db["Connection"]},
    {result = duckDbQuery[connection, query]},
    {resultQ = duckDbResultQ[result]},

    If[resultQ, convertResultToTable[result]]
];


convertResultToTable[result_Integer] :=
With[{
    columnTypes = duckDbResultColumnTypes[result] /. $duckDbTypes,
    columnNames = getStringList[duckDbResultColumnNames[result]],
    dimensions = duckDbResultDimension[result]
},
    <|MapIndexed[columnNames[[#2[[1]]]] -> If[dimensions[[1]] > 0, getColumn[result, #2[[1]] - 1, #1], {}]&, columnTypes]|>
];


getColumn[result_Integer, index_Integer, type_String] :=
Switch[type,
    "BLOB" | "VARCHAR", getStringList[duckDbGetStringColumn[result, index]],
    "TINYINT" | "SMALLINT" | "INTEGER" | "BIGINT" | "UTINYINT" | "USMALLINT" | "UINTEGER" | "UBIGINT" | "FLOAT" | "DOUBLE" | "DECIMAL", Normal[duckDbGetNumericColumn[result, index]],
    _, Null
];


getStringList[ptr_Integer] :=
With[{
    data = getStringListData[ptr],
    offsets = getStringListOffsets[ptr]
},
    StringTake[data, offsets]
];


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
    "UBIGINT" -> 8,
    "FLOAT" -> "Real32",
    "DOUBLE" -> "Real64",
    "DECIMAL" -> "Real64"
|>;


$directory =
DirectoryName[$InputFileName, 2];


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


$dblibName = If[$OperatingSystem === "Windows", "duckdb", "libduckdb"]


$dblib =
FileNameJoin[{
    $directory,
    "LibraryResources",
    $SystemID <> "-v" <> ToString[$libraryLinkVersion],
    $dblibName <> "." <> Internal`DynamicLibraryExtension[]
}];


LibraryLoad[$dblib];


$library =
FileNameJoin[{
    $directory,
    "LibraryResources",
    $SystemID <> "-v" <> ToString[$libraryLinkVersion],
    "duckdblink." <> Internal`DynamicLibraryExtension[]
}];


(* :LibraryLoad: *)


duckDbOpen::usage =
"duckDbOpen[path] -> dbptr.";


duckDbOpen =
LibraryFunctionLoad[$library, "duckDbOpen", {String}, Integer];


duckDbConnect::usage =
"duckDbConnect[db] -> connptr.";


duckDbConnect =
LibraryFunctionLoad[$library, "duckDbConnect", {Integer}, Integer];


duckDbQuery::usage =
"duckDbQuery[conn, sql] -> resptr.";


duckDbQuery =
LibraryFunctionLoad[$library, "duckDbQuery", {Integer, String}, Integer];


duckDbGetResultChunkCount::usage =
"duckDbGetResultChunkCount[res] -> count.";


duckDbGetResultChunkCount =
LibraryFunctionLoad[$library, "duckDbGetResultChunkCount", {Integer}, Integer];


duckDbGetResultChunk::usage =
"duckDbGetResultChunk[res, chunkIdx] -> chunk.";


duckDbGetResultChunk =
LibraryFunctionLoad[$library, "duckDbGetResultChunk", {Integer, Integer}, Integer];


duckDbDestroyResult::usage =
"duckDbDestroyResult[res].";


duckDbDestroyResult =
LibraryFunctionLoad[$library, "duckDbDestroyResult", {Integer}, "Void"];


duckDbResultQ::usage =
"duckDbResultQ[res] -> resultQ.";


duckDbResultQ =
LibraryFunctionLoad[$library, "duckDbResultQ", {Integer}, Boolean];


duckDbResultDimension::usage =
"duckDbResultDimension[res] -> dimension.";


duckDbResultDimension =
LibraryFunctionLoad[$library, "duckDbResultDimension", {Integer}, {Integer, 1}];


duckDbResultColumnTypes::usage =
"duckDbResultColumnTypes[res] -> types.";


duckDbResultColumnTypes =
LibraryFunctionLoad[$library, "duckDbResultColumnTypes", {Integer}, {Integer, 1}];


duckDbResultColumnNames::usage =
"duckDbResultColumnNames[res] -> names.";


duckDbResultColumnNames =
LibraryFunctionLoad[$library, "duckDbResultColumnNames", {Integer}, Integer];


duckDbGetStringColumn::usage =
"duckDbGetStringColumn[res, colIdx] -> stringList.";


duckDbGetStringColumn =
LibraryFunctionLoad[$library, "duckDbGetStringColumn", {Integer, Integer}, Integer];


duckDbGetNumericColumn::usage =
"duckDbGetNumericColumn[res, colIdx] -> numericArray.";


duckDbGetNumericColumn =
LibraryFunctionLoad[$library, "duckDbGetNumericColumn", {Integer, Integer}, LibraryDataType[NumericArray]];


End[];


EndPackage[];
