#!/usr/bin/env wolframscript

Get["CCompilerDriver`"];
Get["LibraryLink`"];


$directory = DirectoryName[If[$InputFileName == "", NotebookFileName[], $InputFileName], 1];


$libraryResourcesDirectory = FileNameJoin[{$directory, "LibraryResources"}];


$libraryLinkVersion = LibraryVersionInformation[FindLibrary["demo"]]["WolframLibraryVersion"];


$targetDirectory = FileNameJoin[{
    $libraryResourcesDirectory,
    $SystemID <> "-v" <> ToString[$libraryLinkVersion]
}];


If[$OperatingSystem === "Windows",
    SetEnvironment["PATH" -> $targetDirectory <> ";" <> Environment["PATH"]]
];


$library = FileNameJoin[{$targetDirectory, "duckdblink." <> Switch[$OperatingSystem, "MacOSX", "dylib", "Windows", "dll", "Unix", "so"]}];


duckDbOpen = LibraryFunctionLoad[$library, "duckDbOpen", {String}, Integer];


duckDbConnect = LibraryFunctionLoad[$library, "duckDbConnect", {Integer}, Integer];


duckDbQuery = LibraryFunctionLoad[$library, "duckDbQuery", {Integer, String}, Integer];


db = duckDbOpen["test.db"];


conn = duckDbConnect[db];


duckDbQuery[conn, "CREATE TABLE test (id INTEGER, name TEXT);"]


duckDbQuery[conn, "INSERT INTO test VALUES (1, 'Hello'), (2, 'World');"]
