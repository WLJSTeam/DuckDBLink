#!/usr/bin/env wolframscript

PacletDirectoryLoad[Directory[]];


Get["CCompilerDriver`"];


Get["LibraryLink`"];


Get["WLJS`DuckDBLink`"];


db = DuckDBOpen["test.db"];


DuckDBConnect[db];


result = DuckDBQuery[db, "SELECT * FROM test"];


Echo[result, "Query"];
