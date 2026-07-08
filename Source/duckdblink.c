#include "stringlist.h"
#include "duckdblink.h"


DLLEXPORT mint WolframLibrary_getVersion( )
{
    return WolframLibraryVersion;
}


DLLEXPORT int WolframLibrary_initialize(WolframLibraryData libData)
{
    return 0;
}


DLLEXPORT void WolframLibrary_uninitialize(WolframLibraryData libData)
{
    return;
}


DLLEXPORT int duckDbOpen(WolframLibraryData libData, mint Argc, MArgument *Args, MArgument Res)
{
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


DLLEXPORT int duckDbConnect(WolframLibraryData libData, mint Argc, MArgument *Args, MArgument Res)
{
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


DLLEXPORT int duckDbQuery(WolframLibraryData libData, mint Argc, MArgument *Args, MArgument Res)
{
    if (Argc != 2) return LIBRARY_FUNCTION_ERROR;

    duckdb_connection conn = (duckdb_connection)MArgument_getInteger(Args[0]);
    char* sql = MArgument_getUTF8String(Args[1]);

    DuckDBResult res = malloc(sizeof(struct DuckDBResult_st));
    if (!res) {
        libData->UTF8String_disown(sql);
        return LIBRARY_MEMORY_ERROR;
    }

    duckdb_result *result = malloc(sizeof(duckdb_result));
    if (!result) {
        libData->UTF8String_disown(sql);
        return LIBRARY_MEMORY_ERROR;
    }
    if (duckdb_query(conn, sql, result) == DuckDBError) {
        free(result);
        libData->UTF8String_disown(sql);
        return LIBRARY_FUNCTION_ERROR;
    }

    libData->UTF8String_disown(sql);
    res->result = result;
    res->alive = True;
    mint resptr = (mint)(uintptr_t)res;

    MArgument_setInteger(Res, resptr);
    return LIBRARY_NO_ERROR;
}


DLLEXPORT int duckDbGetResultChunkCount(WolframLibraryData libData, mint Argc, MArgument *Args, MArgument Res)
{
    if (Argc != 1) return LIBRARY_FUNCTION_ERROR;

    DuckDBResult res = (DuckDBResult)MArgument_getInteger(Args[0]);
    if (!res->alive) {
        return LIBRARY_FUNCTION_ERROR;
    }

    idx_t count = duckdb_result_chunk_count(*res->result);
    if (count == 0) {
        return LIBRARY_FUNCTION_ERROR;
    }

    MArgument_setInteger(Res, (mint)count);
    return LIBRARY_NO_ERROR;
}


DLLEXPORT int duckDbGetResultChunk(WolframLibraryData libData, mint Argc, MArgument *Args, MArgument Res)
{
    if (Argc != 2) return LIBRARY_FUNCTION_ERROR;

    DuckDBResult res = (DuckDBResult)MArgument_getInteger(Args[0]);
    if (!res->alive) {
        return LIBRARY_FUNCTION_ERROR;
    }
    idx_t chunk_idx = (idx_t)MArgument_getInteger(Args[1]);

    duckdb_result *result = res->result;

    duckdb_data_chunk *chunk = duckdb_result_get_chunk(*result, chunk_idx);
    if (!chunk) {
        return LIBRARY_MEMORY_ERROR;
    }

    MArgument_setInteger(Res, (mint)(uintptr_t)chunk);
    return LIBRARY_NO_ERROR;
}


DLLEXPORT int duckDbDestroyResult(WolframLibraryData libData, mint Argc, MArgument *Args, MArgument Res)
{
    if (Argc != 1) return LIBRARY_FUNCTION_ERROR;

    DuckDBResult res = (DuckDBResult)MArgument_getInteger(Args[0]);

    if (!res || !res->alive) {
        return LIBRARY_FUNCTION_ERROR;
    }

    res->alive = false;
    duckdb_destroy_result(res->result);
    free(res);

    return LIBRARY_NO_ERROR;
}


DLLEXPORT int duckDbResultQ(WolframLibraryData libData, mint Argc, MArgument *Args, MArgument Res)
{
    if (Argc != 1) return LIBRARY_FUNCTION_ERROR;

    DuckDBResult res = (DuckDBResult)MArgument_getInteger(Args[0]);
    if (!res->alive) {
        return LIBRARY_FUNCTION_ERROR;
    }

    duckdb_result *result = res->result;

    if (!result) {
        return LIBRARY_FUNCTION_ERROR;
    }

    mbool resultQ = duckdb_column_count(result) > 0;

    MArgument_setBoolean(Res, resultQ);
    return LIBRARY_NO_ERROR;
}


DLLEXPORT int duckDbResultDimension(WolframLibraryData libData, mint Argc, MArgument *Args, MArgument Res)
{
    if (Argc != 1) return LIBRARY_FUNCTION_ERROR;

    DuckDBResult res = (DuckDBResult)MArgument_getInteger(Args[0]);
    if (!res->alive) {
        return LIBRARY_FUNCTION_ERROR;
    }

    duckdb_result *result = res->result;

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


DLLEXPORT int duckDbResultColumnTypes(WolframLibraryData libData, mint Argc, MArgument *Args, MArgument Res)
{
    if (Argc != 1) return LIBRARY_FUNCTION_ERROR;

    DuckDBResult res = (DuckDBResult)MArgument_getInteger(Args[0]);
    if (!res->alive) {
        return LIBRARY_FUNCTION_ERROR;
    }

    duckdb_result *result = res->result;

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


DLLEXPORT int duckDbResultColumnNames(WolframLibraryData libData, mint Argc, MArgument *Args, MArgument Res)
{
    if (Argc != 1) return LIBRARY_FUNCTION_ERROR;

    DuckDBResult res = (DuckDBResult)MArgument_getInteger(Args[0]);
    if (!res->alive) {
        return LIBRARY_FUNCTION_ERROR;
    }

    duckdb_result *result = res->result;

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


DLLEXPORT int duckDbGetStringColumn(WolframLibraryData libData, mint Argc, MArgument *Args, MArgument Res)
{
    if (Argc != 2) return LIBRARY_FUNCTION_ERROR;

    DuckDBResult res = (DuckDBResult)MArgument_getInteger(Args[0]);
    if (!res->alive) return LIBRARY_FUNCTION_ERROR;

    duckdb_result *result = res->result;
    idx_t col_idx = (idx_t)MArgument_getInteger(Args[1]);

    if (!result) return LIBRARY_FUNCTION_ERROR;

    idx_t row_count = duckdb_row_count(result);

    mint* offsets = malloc(sizeof(mint) * row_count * 2);
    if (!offsets) return LIBRARY_MEMORY_ERROR;

    mint total_length = 1;
    for (idx_t row = 0; row < row_count; row++) {
        offsets[row * 2] = total_length;

        if (!duckdb_value_is_null(result, col_idx, row)) {
            duckdb_string str = duckdb_value_string(result, col_idx, row);
            total_length += str.size;
        }

        offsets[row * 2 + 1] = total_length - 1;
    }

    char* data = malloc(total_length);
    if (!data && total_length > 0) {
        free(offsets);
        return LIBRARY_MEMORY_ERROR;
    }

    for (idx_t row = 0; row < row_count; row++) {
        if (!duckdb_value_is_null(result, col_idx, row)) {
            duckdb_string str = duckdb_value_string(result, col_idx, row);
            memcpy(&data[offsets[2 * row] - 1], str.data, str.size);
        }
    }

    data[total_length - 1] = '\0';

    StringList stringList = malloc(sizeof(struct StringList_st));
    if (!stringList) {
        free(offsets);
        free(data);
        return LIBRARY_MEMORY_ERROR;
    }

    stringList->count = row_count;
    stringList->data = data;
    stringList->offsets = offsets;

    MArgument_setInteger(Res, (mint)(uintptr_t)stringList);
    return LIBRARY_NO_ERROR;
}


DLLEXPORT int duckDbGetNumericColumn(WolframLibraryData libData, mint Argc, MArgument *Args, MArgument Res)
{
    if (Argc != 2) return LIBRARY_FUNCTION_ERROR;

    DuckDBResult res = (DuckDBResult)MArgument_getInteger(Args[0]);
    if (!res->alive) return LIBRARY_FUNCTION_ERROR;

    duckdb_result *result = res->result;
    idx_t col_idx = (idx_t)MArgument_getInteger(Args[1]);

    if (!result) return LIBRARY_FUNCTION_ERROR;

    duckdb_type col_type = duckdb_column_type(result, col_idx);
    idx_t row_count = duckdb_row_count(result);

    int numericType;
    switch(col_type) {
        case DUCKDB_TYPE_TINYINT:   numericType = MNumericArray_Type_Bit8; break;
        case DUCKDB_TYPE_SMALLINT:  numericType = MNumericArray_Type_Bit16; break;
        case DUCKDB_TYPE_INTEGER:   numericType = MNumericArray_Type_Bit32; break;
        case DUCKDB_TYPE_BIGINT:    numericType = MNumericArray_Type_Bit64; break;
        case DUCKDB_TYPE_UTINYINT:  numericType = MNumericArray_Type_UBit8; break;
        case DUCKDB_TYPE_USMALLINT: numericType = MNumericArray_Type_UBit16; break;
        case DUCKDB_TYPE_UINTEGER:  numericType = MNumericArray_Type_UBit32; break;
        case DUCKDB_TYPE_UBIGINT:   numericType = MNumericArray_Type_UBit64; break;
        case DUCKDB_TYPE_FLOAT:     numericType = MNumericArray_Type_Real32; break;
        case DUCKDB_TYPE_DOUBLE:    numericType = MNumericArray_Type_Real64; break;
        case DUCKDB_TYPE_DECIMAL:   numericType = MNumericArray_Type_Real64; break;
        default: return LIBRARY_FUNCTION_ERROR;
    }

    mint dims[1] = {row_count};
    MNumericArray numericArray;
    int err = libData->numericarrayLibraryFunctions->MNumericArray_new(numericType, 1, dims, &numericArray);
    if (err) return LIBRARY_FUNCTION_ERROR;

    if (row_count == 0) {
        MArgument_setMNumericArray(Res, numericArray);
        return LIBRARY_NO_ERROR;
    }

    void* dest = libData->numericarrayLibraryFunctions->MNumericArray_getData(numericArray);

    for (idx_t row = 0; row < row_count; row++) {
        if (duckdb_value_is_null(result, col_idx, row)) {
            switch(col_type) {
                case DUCKDB_TYPE_TINYINT:   ((int8_t*)dest)[row] = 0; break;
                case DUCKDB_TYPE_SMALLINT:  ((int16_t*)dest)[row] = 0; break;
                case DUCKDB_TYPE_INTEGER:   ((int32_t*)dest)[row] = 0; break;
                case DUCKDB_TYPE_BIGINT:    ((int64_t*)dest)[row] = 0; break;
                case DUCKDB_TYPE_UTINYINT:  ((uint8_t*)dest)[row] = 0; break;
                case DUCKDB_TYPE_USMALLINT: ((uint16_t*)dest)[row] = 0; break;
                case DUCKDB_TYPE_UINTEGER:  ((uint32_t*)dest)[row] = 0; break;
                case DUCKDB_TYPE_UBIGINT:   ((uint64_t*)dest)[row] = 0; break;
                case DUCKDB_TYPE_FLOAT:     ((float*)dest)[row] = 0.0f; break;
                case DUCKDB_TYPE_DOUBLE:    ((double*)dest)[row] = 0.0; break;
                case DUCKDB_TYPE_DECIMAL:   ((double*)dest)[row] = 0.0; break;
            }
        } else {
            switch(col_type) {
                case DUCKDB_TYPE_TINYINT:   ((int8_t*)dest)[row] = duckdb_value_int8(result, col_idx, row); break;
                case DUCKDB_TYPE_SMALLINT:  ((int16_t*)dest)[row] = duckdb_value_int16(result, col_idx, row); break;
                case DUCKDB_TYPE_INTEGER:   ((int32_t*)dest)[row] = duckdb_value_int32(result, col_idx, row); break;
                case DUCKDB_TYPE_BIGINT:    ((int64_t*)dest)[row] = duckdb_value_int64(result, col_idx, row); break;
                case DUCKDB_TYPE_UTINYINT:  ((uint8_t*)dest)[row] = duckdb_value_uint8(result, col_idx, row); break;
                case DUCKDB_TYPE_USMALLINT: ((uint16_t*)dest)[row] = duckdb_value_uint16(result, col_idx, row); break;
                case DUCKDB_TYPE_UINTEGER:  ((uint32_t*)dest)[row] = duckdb_value_uint32(result, col_idx, row); break;
                case DUCKDB_TYPE_UBIGINT:   ((uint64_t*)dest)[row] = duckdb_value_uint64(result, col_idx, row); break;
                case DUCKDB_TYPE_FLOAT:     ((float*)dest)[row] = duckdb_value_float(result, col_idx, row); break;
                case DUCKDB_TYPE_DOUBLE:    ((double*)dest)[row] = duckdb_value_double(result, col_idx, row); break;
                case DUCKDB_TYPE_DECIMAL:   ((double*)dest)[row] = duckdb_value_double(result, col_idx, row); break;
            }
        }
    }

    MArgument_setMNumericArray(Res, numericArray);
    return LIBRARY_NO_ERROR;
}
