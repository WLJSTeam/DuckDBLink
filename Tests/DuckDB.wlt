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
    WLJS`DuckDBLink`DuckDBQuery[db, "CREATE TABLE IF NOT EXISTS test (id INTEGER, name TEXT);"],
    <|"Count" -> Null|>,
    "TestID" -> "CreateTable"
];


VerificationTest[
    WLJS`DuckDBLink`DuckDBQuery[db, "INSERT INTO test (id, name) VALUES (1, 'Kirill');"],
    <|"Count" -> Null|>,
    "TestID" -> "InsertValue"
];


EndTestSection[];
