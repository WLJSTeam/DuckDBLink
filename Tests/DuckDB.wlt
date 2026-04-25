(* :Package: *)

BeginTestSection["DuckDBOpen"];


Get["WLJS`DuckDBLink`"];


db = WLJS`DuckDBLink`DuckDB[":memory:"];


VerificationTest[
    db["Database"],
    Integer,
    "SameTest" -> Function[Head[#] === #2],
    "TestID" -> "Open"
];


VerificationTest[
    db["Connection"],
    Integer,
    "SameTest" -> Function[Head[#] === #2],
    "TestID" -> "Connect"
];


VerificationTest[
    Query["CREATE TABLE IF NOT EXISTS users (id INTEGER, name TEXT);"] @ db,
    <|"Count" -> {}|>,
    "TestID" -> "CreateTable"
];


VerificationTest[
    Query["INSERT INTO users (id, name) VALUES (1, 'Kirill');"] @ db,
    <|"Count" -> {1}|>,
    "TestID" -> "InsertValue"
];


VerificationTest[
    Query["SELECT * FROM users;"] @ db,
    <|"id" -> {1}, "name" -> {"Kirill"}|>,
    "TestID" -> "Select"
];


EndTestSection[];
