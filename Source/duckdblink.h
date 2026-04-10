#ifndef DUCKDBLINK_H
#define DUCKDBLINK_H

#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <stdbool.h>
#include <stddef.h>
#include <time.h>

#include "duckdb.h"

#include "WolframLibrary.h"
#include "WolframIOLibraryFunctions.h"
#include "WolframNumericArrayLibrary.h"
#include "WolframCompileLibrary.h"
#include "WolframRawArrayLibrary.h"
#include "WolframImageLibrary.h"
#include "WolframTabularColumnLibrary.h"

DLLEXPORT int duckDbOpen(WolframLibraryData libData, mint Argc, MArgument *Args, MArgument Res);

DLLEXPORT int duckDbConnect(WolframLibraryData libData, mint Argc, MArgument *Args, MArgument Res);

DLLEXPORT int duckDbQuery(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res);

DLLEXPORT int duckDbDestroyResult(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res);

DLLEXPORT int duckDbResultQ(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res);

DLLEXPORT int duckDbResultDimension(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res);

DLLEXPORT int duckDbResultColumnTypes(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res);

DLLEXPORT int duckDbResultColumnNames(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res);

DLLEXPORT int duckDbGetStringColumn(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res);

DLLEXPORT int duckDbGetNumericColumn(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res);

typedef struct DuckDBResult_st {
    duckdb_result *result;
    bool alive;
} *DuckDBResult;

#endif
