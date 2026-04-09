#include "stringlist.h"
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

    duckdb_result *result;
    if (duckdb_query(conn, sql, result) == DuckDBError) {
        libData->UTF8String_disown(sql);
        return LIBRARY_FUNCTION_ERROR;
    }

    mint resptr = (mint)(uintptr_t)result;

    MArgument_setInteger(Res, resptr);
    return LIBRARY_NO_ERROR;
}

DLLEXPORT int duckDbDestroyResult(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res) {
    if (Argc != 1) return LIBRARY_FUNCTION_ERROR;

    duckdb_result* result = (duckdb_result*)MArgument_getInteger(Args[0]);
    duckdb_destroy_result(result);

    return LIBRARY_NO_ERROR;
}

DLLEXPORT int duckDbResultQ(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res) {
    if (Argc != 1) return LIBRARY_FUNCTION_ERROR;

    duckdb_result *result = (duckdb_result*)MArgument_getInteger(Args[0]);

    if (!result) {
        return LIBRARY_FUNCTION_ERROR;
    }

    mbool resultQ = duckdb_column_count(result) > 0;

    MArgument_setBoolean(Res, resultQ);
    return LIBRARY_NO_ERROR;
}

DLLEXPORT int duckDbResultDimension(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res) {
    if (Argc != 1) return LIBRARY_FUNCTION_ERROR;

    duckdb_result* result = (duckdb_result*)MArgument_getInteger(Args[0]);

    idx_t cols = duckdb_column_count(result);
    idx_t rows = duckdb_row_count(result);

    MTensor dimension;
    mint dims[1] = {2};
    libData->MTensor_new(MType_Integer, 1, dims, &dimension);

    mint* data = libData->MTensor_getIntegerData(dimension);
    data[0] = (mint)rows;
    data[1] = (mint)cols;

    MArgument_setMTensor(Res, dimension);
    return LIBRARY_NO_ERROR;
}

DLLEXPORT int duckDbResultTypes(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res) {
    if (Argc != 1) return LIBRARY_FUNCTION_ERROR;

    duckdb_result* result = (duckdb_result*)MArgument_getInteger(Args[0]);
    idx_t col_count = duckdb_column_count(result);

    MTensor types;
    mint dims[1] = {col_count};
    libData->MTensor_new(MType_Integer, 1, dims, &types);
    mint *typesArr = libData->MTensor_getIntegerData(types);

    for (idx_t i = 0; i < col_count; i++) {
        duckdb_type type = duckdb_column_type(result, i);
        typesArr[i] = type;
    }

    MArgument_setMTensor(Res, types);
    return LIBRARY_NO_ERROR;
}

DLLEXPORT int duckDbResultColumnNames(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res) {
    if (Argc != 1) return LIBRARY_FUNCTION_ERROR;

    duckdb_result* result = (duckdb_result*)MArgument_getInteger(Args[0]);
    idx_t columnCount = duckdb_column_count(result);

    mint totalLen = 1; // +1 for '\0' in the end
    mint *offsets = malloc(sizeof(mint) * columnCount * 2); // {{1, 2}, {3, 6}} for idname -> {[1] = i, [2] = d, [3] = n, ..}
    if (!offsets) {
        return LIBRARY_FUNCTION_ERROR;
    }
    for (idx_t i = 0; i < columnCount; i++) {
        const char* columnName = duckdb_column_name(result, i);
        offsets[2 * i] = totalLen;
        totalLen += strlen(columnName);
        offsets[2 * i + 1] = totalLen - 1;
    }

    char *data = malloc(totalLen);
    if (!data) {
        free(offsets);
        return LIBRARY_FUNCTION_ERROR;
    }

    for (idx_t i = 0; i < columnCount; i++) {
        const char* columnName = duckdb_column_name(result, i);
        size_t len = strlen(columnName);
        memcpy(&data[offsets[2 * i] - 1], columnName, len);
    }

    data[totalLen - 1] = '\0';

    StringList names = malloc(sizeof(struct StringList_st));
    if (!names) {
        free(offsets);
        free(data);
        return LIBRARY_FUNCTION_ERROR;
    }

    names->count = columnCount;
    names->data = data;
    names->offsets = offsets;

    MArgument_setInteger(Res, (mint)(uintptr_t)names);
    return LIBRARY_NO_ERROR;
}

DLLEXPORT int duckDbGetStringColumn(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res) {
    if (Argc != 2) return LIBRARY_FUNCTION_ERROR;

    duckdb_result* result = (duckdb_result*)MArgument_getInteger(Args[0]);
    idx_t col_idx = (idx_t)MArgument_getInteger(Args[1]);

    if (!result) {
        return LIBRARY_FUNCTION_ERROR;
    }

    idx_t row_count = duckdb_row_count(result);
    if (row_count == 0) {
        StringList empty = malloc(sizeof(struct StringList_st));
        if (!empty) return LIBRARY_FUNCTION_ERROR;

        empty->count = 0;
        empty->data = malloc(1);
        empty->offsets = malloc(0);
        if (!empty->data || !empty->offsets) {
            free(empty->data);
            free(empty->offsets);
            free(empty);
            return LIBRARY_FUNCTION_ERROR;
        }
        empty->data[0] = '\0';

        MArgument_setInteger(Res, (mint)(uintptr_t)empty);
        return LIBRARY_NO_ERROR;
    }

    mint total_length = 1;
    mint* offsets = malloc(sizeof(mint) * row_count * 2);
    if (!offsets) {
        return LIBRARY_FUNCTION_ERROR;
    }

    for (idx_t row = 0; row < row_count; row++) {
        duckdb_string str;
        if (duckdb_value_is_null(result, col_idx, row)) {
            offsets[2 * row] = total_length;
            offsets[2 * row + 1] = total_length;
            continue;
        }

        str = duckdb_value_string(result, col_idx, row);

        offsets[2 * row] = total_length;
        total_length += str.size;
        offsets[2 * row + 1] = total_length - 1;
    }

    char* data = malloc(total_length);
    if (!data) {
        free(offsets);
        return LIBRARY_FUNCTION_ERROR;
    }

    for (idx_t row = 0; row < row_count; row++) {
        if (duckdb_value_is_null(result, col_idx, row)) {
            continue;
        }

        duckdb_string str;
        str = duckdb_value_string(result, col_idx, row);
        memcpy(&data[offsets[2 * row - 1]], str.data, str.size);
    }
    data[total_length - 1] = '\0';

    StringList stringList = malloc(sizeof(struct StringList_st));
    if (!stringList) {
        free(offsets);
        free(data);
        return LIBRARY_FUNCTION_ERROR;
    }

    stringList->count = row_count;
    stringList->data = data;
    stringList->offsets = offsets;

    MArgument_setInteger(Res, (mint)(uintptr_t)stringList);
    return LIBRARY_NO_ERROR;
}

DLLEXPORT int duckDbGetIntegerColumn(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res) {
    if (Argc != 2) return LIBRARY_FUNCTION_ERROR;

    duckdb_result* result = (duckdb_result*)MArgument_getInteger(Args[0]);
    if (!result) {
        return LIBRARY_FUNCTION_ERROR;
    }

    idx_t col_idx = (idx_t)MArgument_getInteger(Args[1]);
    duckdb_type type = duckdb_column_type(result, col_idx);
    idx_t row_count = duckdb_row_count(result);

    MTensor column;
    mint dims[1] = {row_count};
    libData->MTensor_new(MType_Integer, 1, dims, &column);
    mint *data = libData->MTensor_getIntegerData(column);

    mint *(*get_column)(duckdb_result*, double*, idx_t*, idx_t*);

    switch (type) {
        case DUCKDB_TYPE_INTEGER:
            get_column = duckdb_value_int32;
            break;

        default:
            return LIBRARY_FUNCTION_ERROR;
            break;
    }

    for (mint i = 0; i < row_count; i++) {
        data[i] = get_column(result, col_idx, i);
    }

    MArgument_setMTensor(Res, result);
    return LIBRARY_NO_ERROR;
}
