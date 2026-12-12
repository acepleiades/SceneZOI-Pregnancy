"""Run Pregnancy's Lua tests with the installed inZOI ModKit runtime."""

import argparse
import ctypes
import json
from pathlib import Path
import subprocess
import sys


ROOT = Path(__file__).resolve().parents[1]
WORKSPACE = ROOT / "workspace" / "lua"
NATIVE_CULTURES = {"en", "ko", "de-DE", "es-ES", "fr-FR", "it-IT", "ja-JP", "nl-NL", "pl-PL",
                   "pt-BR", "pt-PT", "ru-RU", "tr-TR", "zh-CN", "zh-TW"}


def check_localization():
    directory = ROOT / "workspace" / "Content" / "StringTableExport"
    for name in ("Buff", "ChoiceCard", "InteractionBag", "RelationshipRecord", "SpeechBubble"):
        path = directory / f"RuntimeText_{name}.json"
        table = json.loads(path.read_text(encoding="utf-8"))
        entries, translations = table["Entries"], table["Texts"]
        if not entries or entries.keys() != translations.keys():
            raise ValueError(f"{path.name}: translated rows and source rows differ")
        for key, english in entries.items():
            localized = translations[key]
            if localized.keys() != NATIVE_CULTURES or localized["en"] != english:
                raise ValueError(f"{path.name}: missing cultures or different English source for {key}")
            for culture, text in localized.items():
                if not isinstance(text, str) or not text.strip() or (culture != "en" and text == english):
                    raise ValueError(f"{path.name}: missing translation for {key} in {culture}")
        print(f"PASS {path.name} ({len(entries)} rows in {len(NATIVE_CULTURES)} languages)", flush=True)


def check_choice_cards():
    directory = ROOT / "workspace" / "Content"

    def table(name):
        path = directory / "StringTableExport" / f"RuntimeText_{name}.json"
        return json.loads(path.read_text(encoding="utf-8"))["Texts"]

    def rows(name):
        path = directory / "JsonPatch" / f"{name}_patch.json"
        patch = json.loads(path.read_text(encoding="utf-8"))
        return {entry["Value"]["Id"]: entry["Value"] for entry in patch["PatchList"]}

    speech_prefix = "mod_SpeechBubble_SceneZOIPregnancy_"
    card_prefix = "SceneZOIPregnancy_Protection_"
    text_prefix = "mod_ChoiceCard_SceneZOIPregnancy_"
    questions = {key.removeprefix(speech_prefix): line for key, line in table("SpeechBubble").items()
                 if key.startswith(speech_prefix + "Ask")}
    texts = table("ChoiceCard")
    cards = rows("ChoiceCard")
    scripts = rows("Script_ChoiceCard")
    if cards.keys() != {card_prefix + question for question in questions}:
        raise ValueError("Native ChoiceCards must cover all protection questions")
    for question, translations in questions.items():
        card = cards[card_prefix + question]
        if card["DefaultSelect"] != "Negative" or card["ChoiceCardType"] != "Common":
            raise ValueError(f"{question}: timeout must choose to keep protection")
        if card["MessageStrId"] != text_prefix + question or texts[card["MessageStrId"]] != translations:
            raise ValueError(f"{question}: the speech bubble and native card must match in every language")
        for side, suffix in (("Positive", "Accepted"), ("Negative", "Declined")):
            answer, = card[f"{side}ChoiceCardAnswers"]
            tag = "SceneZOIPregnancy_Prompt" + suffix
            if answer["FinishScriptIds"] != [tag] or any(
                answer[field] for field in ("TitleStrId", "ResultStrId", "AnswerStrId")
            ):
                raise ValueError(f"{question}: {side.lower()} must resolve directly with its own receipt")
            receipt, = scripts[tag]["Scripts"][0]["Executes"]
            if receipt["BaseObject"] != "Self" or receipt["Command"] != "AddEntityTag" or receipt["S1"] != tag:
                raise ValueError(f"{tag}: must only stamp the recipient")
    print(f"PASS {len(cards)} native protection ChoiceCards and response scripts", flush=True)


def bind(lua):
    lua.luaL_newstate.restype = ctypes.c_void_p
    lua.luaL_openlibs.argtypes = [ctypes.c_void_p]
    lua.luaL_loadstring.argtypes = [ctypes.c_void_p, ctypes.c_char_p]
    lua.lua_pcallk.argtypes = [
        ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.c_int,
        ctypes.c_longlong, ctypes.c_void_p,
    ]
    lua.lua_tolstring.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_void_p]
    lua.lua_tolstring.restype = ctypes.c_char_p
    lua.lua_close.argtypes = [ctypes.c_void_p]


def run_test(lua, path):
    source_pattern = json.dumps((WORKSPACE / "B2" / "?.lua").as_posix(), ensure_ascii=False)
    script_path = json.dumps(path.as_posix(), ensure_ascii=False)
    client_pattern = json.dumps((WORKSPACE / "B1" / "?.lua").as_posix(), ensure_ascii=False)
    code = f"package.path = {source_pattern} .. ';' .. {client_pattern} .. ';' .. package.path\ndofile({script_path})"
    state = lua.luaL_newstate()
    if not state:
        raise RuntimeError("Could not create a Lua state")
    try:
        lua.luaL_openlibs(state)
        status = lua.luaL_loadstring(state, code.encode("utf-8"))
        if status == 0:
            status = lua.lua_pcallk(state, 0, 0, 0, 0, None)
        if status:
            error = lua.lua_tolstring(state, -1, None)
            raise RuntimeError(f"{path.name}: {(error or b'Lua test failed').decode('utf-8')}")
    finally:
        lua.lua_close(state)
    print(f"PASS {path.relative_to(ROOT).as_posix()}", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--modkit-root", type=Path, required=True)
    options = parser.parse_args()
    check_localization()
    check_choice_cards()
    subprocess.run([sys.executable, str(ROOT / "tools/sync_speech_timing.py"), "--check"], check=True)
    dll = options.modkit_root.resolve() / "inZOIModKit" / "Binaries" / "Win64" / "Lua.dll"
    if not dll.is_file():
        parser.error(f"ModKit Lua runtime does not exist at {dll}")
    lua = ctypes.CDLL(str(dll))
    bind(lua)
    for path in sorted((ROOT / "tests").glob("*.lua")):
        run_test(lua, path)


if __name__ == "__main__":
    main()
