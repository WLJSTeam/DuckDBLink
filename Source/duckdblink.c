#include "duckdblink.h"

DLLEXPORT mint WolframLibrary_getVersion( ) {
    return WolframLibraryVersion;
}

DLLEXPORT int WolframLibrary_initialize( WolframLibraryData libData) {
    return 0;
}

DLLEXPORT void WolframLibrary_uninitialize( WolframLibraryData libData) {
    return;
}

DLLEXPORT int duckDbOpen(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res) {
    if (Argc != 1) return LIBRARY_FUNCTION_ERROR;

    char* path = MArgument_getUTF8String(Args[0]);

    duckdb_database db;
    if(duckdb_open(path, &db) == DuckDBError) {
        libData->UTF8String_disown(path);
        return LIBRARY_FUNCTION_ERROR;
    }

    libData->UTF8String_disown(path);

    mint dbptr = (mint)(uintptr_t)db;
    MArgument_setInteger(Res, dbptr);
    return LIBRARY_NO_ERROR;
}

DLLEXPORT int duckDbConnect(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res) {
    if (Argc != 1) return LIBRARY_FUNCTION_ERROR;

    duckdb_database db = (duckdb_database)MArgument_getInteger(Args[0]);

    duckdb_connection conn;
    if (duckdb_connect(db, &conn) == DuckDBError) {
        return LIBRARY_FUNCTION_ERROR;
    }

    mint connptr = (mint)(uintptr_t)conn;
    MArgument_setInteger(Res, connptr);
    return LIBRARY_NO_ERROR;
}

DLLEXPORT int duckDbQuery(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res) {
    if (Argc != 2) return LIBRARY_FUNCTION_ERROR;

    duckdb_connection conn = (duckdb_connection)MArgument_getInteger(Args[0]);
    char* sql = MArgument_getUTF8String(Args[1]);

    duckdb_result result;
    if (duckdb_query(conn, sql, &result) == DuckDBError) {
        libData->UTF8String_disown(sql);
        return LIBRARY_FUNCTION_ERROR;
    }

    mint resptr = (mint)(uintptr_t)&result;

    MArgument_setInteger(Res, resptr);
    return LIBRARY_NO_ERROR;
}

//Print[test[TabularColumn[{"foo", "bar", "fizz", "buzz"}]]]
DLLEXPORT int test(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res) {

    TabularColumn column = MArgument_getTabularColumn(Args[0]);

    printf("TEST!\n");

    TabularColumn col;
    //libData->tabularColumnLibraryFunctions->TabularColumn_newString(len?, joinedString?, positions?, indexes?, &col);

    MNumericArray indexes;
    mint len[1] = {0};
    libData->numericarrayLibraryFunctions->MNumericArray_new(MNumericArray_Type_UBit64, 1, len, &indexes);
    mint positions[4] = {0, 1, 2, 3};
    libData->tabularColumnLibraryFunctions->TabularColumn_newString(3, "abc", positions, indexes, &col);

    MArgument_setTabularColumn(Res, col);

    return LIBRARY_NO_ERROR;
}
