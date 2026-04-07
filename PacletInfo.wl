(* ::Package:: *)

PacletObject[
  <|
    "Name" -> "WLJS/DuckDBLink",
    "Description" -> "DuckDB implementation powered by LibraryLink.",
    "Creator" -> "Kirill",
    "License" -> "MIT",
    "PublisherID" -> "WLJS",
    "Version" -> "1.0.0",
    "WolframVersion" -> "13.3+",
    "PrimaryContext" -> "WLJS`DuckDBLink`",
    "Extensions" -> {
      {
        "Kernel",
        "Root" -> "Kernel",
        "Context" -> {
          {"WLJS`DuckDBLink`", "DuckDBLink.wl"}
        },
        "Symbols" -> {}
      },
      {"Documentation", "Language" -> "English"},
      {"LibraryLink", "Root" -> "LibraryResources"},
      {
        "Asset",
        "Assets" -> {
          {"Images", "./LibraryResources"}
        }
      }
    }
  |>
]
