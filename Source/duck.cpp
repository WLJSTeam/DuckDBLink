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

DLLEXPORT int duckDbTest(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res) {
    MArgument_setInteger(Res, 1);
    return LIBRARY_NO_ERROR;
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

    uintptr_t dbptr = (mint)(uintptr_t)db;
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

    uintptr_t connptr = (mint)(uintptr_t)conn;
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

    mint len = 4;

    MNumericArray array;
    libData->numericarrayLibraryFunctions->MNumericArray_new(MNumericArray_Type_UBit64, 1, &len, &array);

    TabularColumn column;
    libData->tabularColumnLibraryFunctions->TabularColumn_newString(MType_TabularColumn, "test", &len, array, &column);

    duckdb_destroy_result(&result);
    libData->UTF8String_disown(sql);

    MArgument_setTabularColumn(Res, column);
    return LIBRARY_NO_ERROR;
}