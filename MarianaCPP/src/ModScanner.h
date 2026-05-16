// ============================================================
//  MarianaCPP — ModScanner.h
//
//  Native directory enumeration for the in-game mod manager.
//  Exposes a Lua-callable function that lists every mod folder
//  under <Win64>/Mods/, returning each entry's name plus the
//  absolute path to its manifest.json if present.
// ============================================================

#pragma once

void RegisterModScanner();
