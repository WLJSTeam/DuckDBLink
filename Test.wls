#!/usr/bin/env wolframscript

PacletDirectoryLoad[Directory[]];


Get["CCompilerDriver`"];


Get["LibraryLink`"];


Get["WLJS`DuckDBLink`"];


$ContextPath = Append[$ContextPath, "WLJS`DuckDBLink`Private`"];


db = DuckDBOpen["test.db"];


Echo[db[[1]], "DATABASE1"];


DuckDBConnect[db];


Echo[db[[1]], "DATABASE2"];


result = DuckDBQuery[db, "SELECT * FROM users;"];


Echo[result, "RESULT"];
