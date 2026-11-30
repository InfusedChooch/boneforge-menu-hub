#pragma once

#if defined(BONEFORGE_DRG_BUILD)
#define BONEFORGE_DRG_API __declspec(dllexport)
#else
#define BONEFORGE_DRG_API __declspec(dllimport)
#endif

// Call once, on the main thread of a standalone Windows host.
// Owns the host window and message loop until it closes.
// profilePath may be null. Returns 0 on normal exit, 1 on startup failure.
extern "C" BONEFORGE_DRG_API int BoneforgeDRG_RunPreview(const wchar_t* profilePath);
extern "C" BONEFORGE_DRG_API int BoneforgeDRG_RunCrosshair(const wchar_t* profilePath);
extern "C" BONEFORGE_DRG_API int BoneforgeDRG_RunHud(const wchar_t* profilePath);
