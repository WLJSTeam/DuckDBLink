#ifndef STRINGLIST_H
#define STRINGLIST_H

#include "duckdblink.h"

DLLEXPORT int getStringListData(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res);

DLLEXPORT int getStringListOffsets(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res);

DLLEXPORT int freeStringList(WolframLibraryData libData, mint Argc, MArgument* Args, MArgument Res);

typedef struct StringList_st {
    char *data;
    mint *offsets;
    mint count;
} *StringList;

#endif
