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


$library = FileNameJoin[{$targetDirectory, "duckdblink.dylib"}];


test = LibraryFunctionLoad[$library, "test", {LibraryDataType[TabularColumn]}, LibraryDataType[TabularColumn]];


Print[test[TabularColumn[{1, 2, 3, 4}, "Integer64"]]]