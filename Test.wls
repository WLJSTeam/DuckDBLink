#!/usr/bin/env wolframscript

PacletDirectoryLoad[DirectoryName[$InputFileName]];


toFixedString[x_, len_Integer] :=
Module[{s = ToString[x]},
    "| " <> s <> StringJoin[ConstantArray[" ", len - StringLength[s] + 1]] <> "|"
]


datasetToMarkdown[ds_] :=
Module[{
    keys,
    values,
    columns,
    maxLength,
    wights
},
    keys = First[Keys[ds]];
    values = Values[ds];

    wights = Map[Max @* Map[StringLength @* ToString]] @ Transpose @ Prepend[values, keys];

    StringReplace[StringRiffle[
        Join[
            {StringJoin[MapThread[toFixedString, {keys, wights}]],
            StringJoin[Table["| " <> StringJoin[ConstantArray["-", w]] <> " |", {w, wights}]]},
            Map[StringJoin][Table[MapThread[toFixedString, {v, wights}], {v, values}]]
        ],
        "\n"
    ], "||" -> "|"]
];


Print @
datasetToMarkdown @
Normal @
Function[#["ResultsDataset"][[All, {"TestID", "Outcome", "ExpectedOutput", "ActualOutput", "SameTest"}]]] @
TestReport @
FileNames["*.wlt", {#}]& @
FileNameJoin[{DirectoryName[$InputFileName], "Tests"}]
