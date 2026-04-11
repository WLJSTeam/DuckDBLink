(* :Package: *)

BeginTestSection["DuckDBOpen"];


Get["WLJS`DuckDBLink`"];


db = WLJS`DuckDBLink`DuckDBOpen[":memory:"];


WLJS`DuckDBLink`DuckDBConnect[db];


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
    WLJS`DuckDBLink`DuckDBQuery[db, "CREATE TABLE IF NOT EXISTS users (id INTEGER, name TEXT);"],
    <|"Count" -> {}|>,
    "TestID" -> "CreateTable"
];


VerificationTest[
    WLJS`DuckDBLink`DuckDBQuery[db, "INSERT INTO users (id, name) VALUES (1, 'Kirill');"],
    <|"Count" -> {1}|>,
    "TestID" -> "InsertValue"
];


VerificationTest[
    WLJS`DuckDBLink`DuckDBQuery[db, "SELECT * FROM users;"],
    <|"id" -> {1}, "name" -> {"Kirill"}|>,
    "TestID" -> "Select"
];


EndTestSection[];
