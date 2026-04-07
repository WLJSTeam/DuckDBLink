#include "duckdblink.h"
#include "stringlist.h"

DLLEXPORT int getStringListData(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res) {
    if (Argc != 1) return LIBRARY_FUNCTION_ERROR;

    StringList stringList = (StringList)MArgument_getInteger(Args[0]);
    if (!stringList) {
        return LIBRARY_FUNCTION_ERROR;
    }

    MArgument_setUTF8String(Res, stringList->data);
    return LIBRARY_NO_ERROR;
}

DLLEXPORT int getStringListOffsets(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res) {
    if (Argc != 1) return LIBRARY_FUNCTION_ERROR;

    StringList stringList = (StringList)MArgument_getInteger(Args[0]);
    if (!stringList) {
        return LIBRARY_FUNCTION_ERROR;
    }

    mint len = stringList->count;
    mint dims[2] = {len, 2};

    MTensor offsets;
    libData->MTensor_new(MType_Integer, 2, dims, &offsets);

    mint *offsetsDst = libData->MTensor_getIntegerData(offsets);
    mint *offsetsSrc = stringList->offsets;
    memcpy(offsetsDst, offsetsSrc, sizeof(mint) * len * 2);

    MArgument_setMTensor(Res, offsets);
    return LIBRARY_NO_ERROR;
}

DLLEXPORT int freeStringList(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res) {
    if (Argc != 1) return LIBRARY_FUNCTION_ERROR;

    StringList stringList = (StringList)MArgument_getInteger(Args[0]);
    if (!stringList) {
        return LIBRARY_FUNCTION_ERROR;
    }

    free(stringList->data);
    free(stringList->offsets);
    free(stringList);

    return LIBRARY_NO_ERROR;
}
