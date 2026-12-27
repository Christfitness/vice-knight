// vice_knight_files.dll - part of Vice Knight by Christfitness.
//
// LMB lets the game open its big files in two ways: with the game's own file calls, and with DirectStorage. The suit
// importer's loader (vicerpf_mods.dll) only sees the first way, so the game reads the list of files from the rebuilt
// archive and the files themselves from the original one, and stops. This loader looks at every open in the game's
// process: where a rebuilt copy of a game file lies in mods\rpf, that copy is opened, whichever way is used.
//
// It changes no file and nothing of the game. It only reads names. Without files in mods\rpf it does nothing, and with
// Leonida Outfitters' own loader beside it (WardrobeStudioArchives.dll does the same job) it stands aside.
// What it did is in vice_knight_files.log beside it.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stdarg.h>
#include <stdio.h>
#include <wchar.h>
#include "MinHook.h"

#define MAX_FILES 64
#define LONG_PATH 1024

static wchar_t g_mods[LONG_PATH];                 // ...\mods\ of this DLL
static wchar_t g_rpf[LONG_PATH];                  // ...\mods\rpf\ in small letters
static wchar_t g_rel[MAX_FILES][260];             // the rebuilt files, below it, in small letters
static size_t g_relLen[MAX_FILES];
static volatile LONG g_told[MAX_FILES];
static int g_count;
static wchar_t g_root[LONG_PATH];                 // the game folder, once seen
static SRWLOCK g_lock = SRWLOCK_INIT;

typedef HANDLE(WINAPI *CreateFileW_t)(LPCWSTR, DWORD, DWORD, LPSECURITY_ATTRIBUTES, DWORD, DWORD, HANDLE);
typedef HANDLE(WINAPI *CreateFile2_t)(LPCWSTR, DWORD, DWORD, DWORD, LPCREATEFILE2_EXTENDED_PARAMETERS);
static CreateFileW_t g_createW;
static CreateFile2_t g_create2;

static void note(const wchar_t *format, ...) {
    wchar_t line[LONG_PATH + 256], path[LONG_PATH + 32];
    char out[(LONG_PATH + 256) * 3];
    va_list args;
    va_start(args, format);
    int n = _vsnwprintf(line, LONG_PATH + 250, format, args);
    va_end(args);
    if (n < 0) n = LONG_PATH + 249;
    line[n++] = L'\r'; line[n++] = L'\n';
    int bytes = WideCharToMultiByte(CP_UTF8, 0, line, n, out, sizeof out, NULL, NULL);
    _snwprintf(path, LONG_PATH + 31, L"%lsvice_knight_files.log", g_mods);
    CreateFileW_t open = g_createW ? g_createW : CreateFileW;
    HANDLE f = open(path, FILE_APPEND_DATA, FILE_SHARE_READ, NULL, OPEN_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    DWORD wrote;
    if (f != INVALID_HANDLE_VALUE) { WriteFile(f, out, (DWORD)bytes, &wrote, NULL); CloseHandle(f); }
}

static void find(const wchar_t *below) {           // every file in mods\rpf, folders too
    wchar_t mask[LONG_PATH];
    WIN32_FIND_DATAW d;
    if (_snwprintf(mask, LONG_PATH - 1, L"%ls%ls*", g_rpf, below) < 0) return;
    mask[LONG_PATH - 1] = 0;
    HANDLE h = FindFirstFileW(mask, &d);
    if (h == INVALID_HANDLE_VALUE) return;
    do {
        wchar_t rel[260];
        if (d.cFileName[0] == L'.' || _snwprintf(rel, 258, L"%ls%ls", below, d.cFileName) < 0) continue;
        rel[258] = 0;
        if (d.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) {
            size_t n = wcslen(rel);
            rel[n] = L'\\'; rel[n + 1] = 0;
            find(rel);
        } else if (g_count < MAX_FILES && (d.nFileSizeLow || d.nFileSizeHigh)) {
            const wchar_t *dot = wcsrchr(rel, L'.');
            if (!dot || (_wcsicmp(dot, L".rpf") && _wcsicmp(dot, L".ttpf"))) continue;   // a half-written .new isn't one
            wcscpy(g_rel[g_count], rel);
            CharLowerW(g_rel[g_count]);
            g_relLen[g_count] = wcslen(rel);
            g_count++;
        }
    } while (FindNextFileW(h, &d));
    FindClose(h);
}

static BOOL there(const wchar_t *root, const wchar_t *name) {
    wchar_t p[LONG_PATH + 32];
    if (_snwprintf(p, LONG_PATH + 31, L"%ls%ls", root, name) < 0) return FALSE;
    p[LONG_PATH + 31] = 0;
    return GetFileAttributesW(p) != INVALID_FILE_ATTRIBUTES;
}

// The rebuilt file for PATH in OUT, or -1. PATH counts when it is <game folder>\<a rebuilt file's place>.
static int rebuilt(const wchar_t *path, wchar_t *out) {
    wchar_t low[LONG_PATH];
    size_t n = 0;
    if (!path) return -1;
    if (!wcsncmp(path, L"\\\\?\\", 4) || !wcsncmp(path, L"\\??\\", 4)) path += 4;
    for (; path[n]; n++) {
        if (n >= LONG_PATH - 1) return -1;
        low[n] = path[n] == L'/' ? L'\\' : path[n];
    }
    low[n] = 0;
    if (n < 8) return -1;
    CharLowerBuffW(low, (DWORD)n);
    for (int i = 0; i < g_count; i++) {
        size_t k = g_relLen[i];
        if (n <= k || low[n - k - 1] != L'\\' || wmemcmp(low + n - k, g_rel[i], k)) continue;
        if (!wcsncmp(low, g_rpf, wcslen(g_rpf))) return -1;                                // already ours
        low[n - k] = 0;                                                                     // now the folder
        AcquireSRWLockShared(&g_lock);
        BOOL known = g_root[0] && !wcscmp(g_root, low);
        ReleaseSRWLockShared(&g_lock);
        if (!known) {
            if (!there(low, L"packs.rpf") || !there(low, L"common.rpf") || !there(low, L"appdata0.rpf")) return -1;
            AcquireSRWLockExclusive(&g_lock);
            wcscpy(g_root, low);
            ReleaseSRWLockExclusive(&g_lock);
        }
        if (_snwprintf(out, LONG_PATH - 1, L"%ls%ls", g_rpf, g_rel[i]) < 0) return -1;
        out[LONG_PATH - 1] = 0;
        return i;
    }
    return -1;
}

static void tell(int i, const wchar_t *how) {
    if (!InterlockedExchange(&g_told[i], 1)) note(L"%ls: the rebuilt copy is used (%ls)", g_rel[i], how);
}

static BOOL reads(DWORD access) { return !(access & (GENERIC_WRITE | GENERIC_ALL | FILE_WRITE_DATA | FILE_APPEND_DATA | DELETE)); }

static HANDLE WINAPI onCreateW(LPCWSTR path, DWORD access, DWORD share, LPSECURITY_ATTRIBUTES sa, DWORD disp, DWORD flags, HANDLE tmpl) {
    wchar_t mod[LONG_PATH];
    DWORD before = GetLastError();
    int i = disp == OPEN_EXISTING && reads(access) ? rebuilt(path, mod) : -1;
    SetLastError(before);
    if (i >= 0) {
        HANDLE h = g_createW(mod, access, share | FILE_SHARE_READ, sa, disp, flags, tmpl);
        if (h != INVALID_HANDLE_VALUE) { DWORD e = GetLastError(); tell(i, L"CreateFileW"); SetLastError(e); return h; }
    }
    return g_createW(path, access, share, sa, disp, flags, tmpl);
}

static HANDLE WINAPI onCreate2(LPCWSTR path, DWORD access, DWORD share, DWORD disp, LPCREATEFILE2_EXTENDED_PARAMETERS more) {
    wchar_t mod[LONG_PATH];
    DWORD before = GetLastError();
    int i = disp == OPEN_EXISTING && reads(access) ? rebuilt(path, mod) : -1;
    SetLastError(before);
    if (i >= 0) {
        HANDLE h = g_create2(mod, access, share | FILE_SHARE_READ, disp, more);
        if (h != INVALID_HANDLE_VALUE) { DWORD e = GetLastError(); tell(i, L"CreateFile2"); SetLastError(e); return h; }
    }
    return g_create2(path, access, share, disp, more);
}

static void start(HMODULE me) {
    wchar_t *cut, log[LONG_PATH + 32];
    DWORD n = GetModuleFileNameW(me, g_mods, LONG_PATH - 40);
    if (!n || n >= LONG_PATH - 40 || !(cut = wcsrchr(g_mods, L'\\'))) return;
    cut[1] = 0;
    _snwprintf(log, LONG_PATH + 31, L"%lsvice_knight_files.log", g_mods);
    DeleteFileW(log);
    _snwprintf(g_rpf, LONG_PATH - 1, L"%lsrpf\\", g_mods);
    CharLowerW(g_rpf);
    note(L"Vice Knight file loader 1.0, by Christfitness");
    find(L"");
    if (!g_count) { note(L"no rebuilt files in mods\\rpf: nothing to do"); return; }
    for (int i = 0; i < g_count; i++) note(L"  rebuilt: %ls", g_rel[i]);
    if (there(g_mods, L"WardrobeStudioArchives.dll")) { note(L"Leonida Outfitters' loader is here and does this already: standing aside"); return; }
    HMODULE base = GetModuleHandleW(L"kernelbase.dll");
    void *w = base ? (void *)GetProcAddress(base, "CreateFileW") : NULL, *two = base ? (void *)GetProcAddress(base, "CreateFile2") : NULL;
    MH_STATUS st = MH_Initialize();
    if (st == MH_OK && w) st = MH_CreateHook(w, (void *)onCreateW, (void **)&g_createW);
    if (st == MH_OK && two) st = MH_CreateHook(two, (void *)onCreate2, (void **)&g_create2);
    if (st == MH_OK && w) st = MH_EnableHook(MH_ALL_HOOKS);
    note(st == MH_OK && w ? L"watching: ready" : L"NOT watching: %hs", MH_StatusToString(st));
}

BOOL WINAPI DllMain(HINSTANCE me, DWORD why, LPVOID reserved) {
    (void)reserved;
    if (why == DLL_PROCESS_ATTACH) { DisableThreadLibraryCalls(me); start(me); }
    return TRUE;
}
