#Requires AutoHotkey v2.0
#SingleInstance Force
Persistent
DetectHiddenWindows true

; ======================================================================
;  Nexus  -  AOTR ODM Macro hub
;
;  Show / hide Nexus : Right Shift (change it in Settings > Window)
;  ODM hook          : F by default (change it in the ODM Hook tab).
;                      Left hook = Q, right hook = E, double hook = Q + E.
;                      If you rebound the hooks in game, set the same keys
;                      under "Game hook keys" (ODM Hook tab).
;  Quick switch      : optional key that cycles Left > Right > Double.
;  Key remap         : one key in, one key out (Remap tab).
;  Chord binds       : one key holds several game keys together while you
;                      hold it (Remap tab). No timing, no repeats.
;  Held keys         : the status overlay can list the game keys Nexus is
;                      holding right now (Settings > Macro).
;  Profiles          : save / load your macro setup (Profiles tab). Code
;                      copies a profile as a share code; a friend pastes it
;                      into Import code (it's checked like a typed-in setup).
;  Missions         : reads the reward screen after missions, raids and
;                      waves (it never clicks) and shows what you got in the
;                      Mission Overlay. Session totals are on Home. Perk names
;                      come from the game's tooltips: Nexus briefly moves the
;                      mouse over each perk and back ("Auto-read perk names",
;                      can be turned off), or you rest the mouse on a perk.
;                      Names OCR cuts short or misreads are matched to the
;                      game's perk list ("MIGH" -> "Mighty"; see GamePerks).
;                      Raid chests (Raider's Chest, Emperor's Trove) and Gems
;                      are learned from their tooltip once (see GameItems);
;                      after that the icon alone is enough. The flat blue bar
;                      reward (60 a mission) counts as Battle Pass XP, apart
;                      from EXP.
;                      Learned items and icons are in the "Nexus Rewards" folder.
;                      Home shows rates per hour and a breakdown by the reward
;                      screen's title. Each round is added to
;                      "Nexus Rewards\history.csv". Legendary / mythic drops
;                      play their own sound.
;  Round times       : time from one reward screen to the next, per result,
;                      with gold per hour (Home > By result).
;  Battle pass       : type in your tier and the XP numbers from the game's
;                      battle pass screen once (Home); Nexus adds the Battle
;                      Pass XP it reads after each round.
;  Perks             : every perk in the game, ticked off as you get them
;                      ("Nexus Rewards\perks.ini"). Click one to wishlist it:
;                      a sound plays when it drops (once its name is read).
;  History           : history.csv by day, result or item, with daily totals.
;  Updates           : when this file is saved with a higher NexusVersion,
;                      the running Nexus asks "New update would you like to
;                      download now?" Yes / No / Remind me later (30 min).
;                      Yes restarts it with the new file and keeps your
;                      settings, macro state and session. A file with an
;                      error is never loaded. (Settings > Window > Update alerts)
;                      Nexus also asks GitHub (NexusRepo) for its newest
;                      release at start and every 6 hours. A newer one is
;                      downloaded, checked for errors and offered the same
;                      way; Yes keeps the old file in "Nexus Backups".
;                      (Settings > Window > GitHub updates)
;  Panic exit        : F12
;
;  Macro keys only work after Start Macro, and (with "Roblox only" on)
;  while Roblox is the active window. They pause while Roblox chat is
;  open (opened with /, closed with Enter or Esc).
;
;  Settings are saved in "Nexus Settings.ini" next to this script.
;  The interface is HTML/CSS/JS shown in the Windows web control, in
;  NexusCSS / NexusBody / NexusJS at the bottom of this file.
; ======================================================================

; Raise this when the file changes: a running Nexus with "Update alerts" on
; sees the new number, checks the file and asks to reload itself.
NexusVersion := "1.5"

; GitHub repository (owner/name) whose releases Nexus checks for updates
NexusRepo := "notfunyda/aotr-nexus"

App := Nexus()

A_TrayMenu.Insert("1&", "Show / Hide Nexus", (*) => App.ToggleVisible())
A_TrayMenu.Insert("2&")
A_TrayMenu.Default := "Show / Hide Nexus"

F12::ExitApp

class Nexus {
    __New() {
        this.ini := A_ScriptDir "\Nexus Settings.ini"
        this.visible := false
        this.shown := false
        this.busy := false
        this.showing := false
        this.macroOn := false
        this.capturing := false
        this.opacity := NumOr(this.Load("opacity", 100), 100)
        this.toggleKey := this.Load("toggleKey", "RShift")
        this.toggleFn := ObjBindMethod(this, "ToggleVisible")
        this.accent := "8B5CF6"

        ; Macro keys share one condition: macro started, not binding a
        ; key, chat closed, and Roblox active (if "Roblox only" is on).
        this.gameCond := ObjBindMethod(this, "GameAllowed")
        this.robloxOnly := NumOr(this.Load("robloxOnly", 1), 1)

        ; ODM hook: Q = left hook, E = right hook, Q + E = double hook
        ; (the game keys it sends can be changed, for rebound hooks in game)
        this.hookKey := this.Load("hookKey", "F")
        this.hookSide := this.Load("hookSide", "both")
        this.hookMode := this.Load("hookMode", "hold")
        this.hookLeft := HookGameKey(this.Load("hookLeftKey", "q"), "q")
        this.hookRight := HookGameKey(this.Load("hookRightKey", "e"), "e")
        if (this.hookLeft = this.hookRight)
            this.hookLeft := "q", this.hookRight := "e"
        this.hookBound := ""
        this.hooked := false
        this.keyHeld := false
        this.hookSent := []
        this.hookDownFn := ObjBindMethod(this, "HookDown")
        this.hookUpFn := ObjBindMethod(this, "HookUp")

        ; Quick switch key (empty = not set)
        this.switchKey := this.Load("switchKey", "")
        this.switchBound := ""
        this.switchHeld := false
        this.switchFn := ObjBindMethod(this, "SwitchDown")
        this.switchUpFn := ObjBindMethod(this, "SwitchUp")

        ; Key remaps: "from>to|from>to"
        this.remaps := ""
        this.remapList := []
        this.remapHeld := Map()
        this.remapHeld.CaseSense := false

        ; Chord binds: "from>k1+k2|from>k1+k2+k3"
        this.chords := ""
        this.chordList := []
        this.chordHeld := Map()
        this.chordHeld.CaseSense := false

        ; Game keys Nexus is holding down right now, with how many of the
        ; hook / remaps / chords hold each one
        this.gameHeld := Map()
        this.gameHeld.CaseSense := false

        ; Pause while chatting
        this.chatPause := NumOr(this.Load("chatPause", 1), 1)
        this.chatting := false
        this.chatCond := ObjBindMethod(this, "ChatAllowed")

        ; Overlay and sound cues
        this.overlayOn := NumOr(this.Load("overlay", 1), 1)
        this.overlayPos := this.Load("overlayPos", "tr")
        this.ovKeysOn := NumOr(this.Load("overlayKeys", 1), 1)
        this.ovPreview := 0
        this.sounds := NumOr(this.Load("sounds", 1), 1)
        this.volume := NumOr(this.Load("volume", 60), 60)
        this.MakeSounds()

        ; Mission rewards: reads the reward screen at the end of a round
        this.missionTrack := NumOr(this.Load("missionTrack", 1), 1)
        this.missionOverlay := NumOr(this.Load("missionOverlay", 1), 1)
        this.missionPos := this.Load("missionPos", "br")
        this.rarShow := this.Load("rarShow", "common,uncommon,rare,epic,legendary,mythic")
        this.autoHover := NumOr(this.Load("autoHover", 1), 1)
        this.rareAlert := NumOr(this.Load("rareAlert", 1), 1)
        this.csvLog := NumOr(this.Load("csvLog", 1), 1)
        this.roundLog := []                ; this session's rounds: {time, title, rewards, logged}
        this.rwDir := A_ScriptDir "\Nexus Rewards"
        this.rwScreen := false
        this.rwMiss := 0
        this.rwBusy := false
        this.rwTitle := "Round Complete"
        this.rwGone := 0
        this.rwRound := 0
        this.rwWords := []
        this.gameRect := [0, 0, 0, 0]
        this.session := Map()
        this.rounds := 0
        this.b64 := Map()
        this.mov := 0
        this.movGen := 0
        this.LoadItems()

        ; Perk collection ("Nexus Rewards\perks.ini") and wishlist
        this.wishAlert := NumOr(this.Load("wishAlert", 1), 1)
        this.wishlist := Map(), this.wishlist.CaseSense := false
        for n in StrSplit(this.Load("wishlist", ""), "|")
            if ((n := GamePerkName(n)) != "")
                this.wishlist[n] := 1
        this.LoadPerks()

        ; Battle pass progress you typed in; Battle Pass XP read after rounds adds to it
        this.bpTier := NumOr(this.Load("bpTier", 0), 0)
        this.bpXp := NumOr(this.Load("bpXp", 0), 0)
        this.bpMax := NumOr(this.Load("bpMax", 0), 0)

        ; Auto-update: reload when this file gets a new NexusVersion
        this.autoUpdate := NumOr(this.Load("autoUpdate", 1), 1)
        this.selfPath := A_ScriptFullPath
        this.selfStamp := FileStamp(this.selfPath)
        this.pendStamp := ""
        this.badStamp := ""
        this.sessionStart := EpochMs()
        this.trackStart := this.sessionStart    ; start of the reward totals (Reset moves it)
        this.ovNote := "", this.ovNoteUntil := 0
        this.upGui := 0, this.upGen := 0, this.upVer := "", this.upStamp := ""
        this.upSkip := "", this.upSnooze := 0, this.upSrc := "file"
        ; GitHub release check (state = the last result, shown in Settings > Window)
        this.ghUpdate := NumOr(this.Load("ghUpdate", 1), 1)
        this.gh := {busy: false, manual: false, state: "Not checked yet", ver: "", tag: "", file: ""}
        this.resumed := this.Resume()     ; state handed over by the copy that reloaded

        OnExit(ObjBindMethod(this, "OnQuit"))

        Nexus.UseModernIE()

        this.gui := Gui("-Caption +MinimizeBox", "Nexus")
        this.gui.BackColor := "0C0A18"
        this.gui.MarginX := 0
        this.gui.MarginY := 0
        this.gui.OnEvent("Close", (*) => ExitApp())
        this.gui.OnEvent("Size", ObjBindMethod(this, "OnSize"))

        ; Hotkeys (each falls back to a safe value if the saved key is bad)
        if !this.Rebind(this.toggleKey)
            this.Rebind("RShift")
        if !this.RebindHook(this.hookKey)
            this.RebindHook("F")
        if !this.RebindSwitch(this.switchKey)
            this.RebindSwitch("")
        this.ApplyRemaps(this.Load("remaps", ""))
        this.ApplyChords(this.Load("chords", ""))
        HotIf(this.chatCond)
        Hotkey("~/", ObjBindMethod(this, "ChatOpen"))
        for k in ["Enter", "NumpadEnter", "Escape"]
            Hotkey("~" k, ObjBindMethod(this, "ChatClose"))
        HotIf()

        if (this.Load("ontop", 0) = 1)
            this.gui.Opt("+AlwaysOnTop")
        ; Windows 11 rounded corners
        DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", this.gui.Hwnd, "UInt", 33, "Int*", 2, "UInt", 4)

        ; Web control that draws the interface
        this.wb := this.gui.Add("ActiveX", "x0 y0 w860 h540", "Shell.Explorer").Value
        ; Size and center the window now, while it is still hidden
        this.gui.Show("w860 h540 Center Hide")
        this.wb.Silent := true
        this.wb.Navigate("about:blank")
        while (this.wb.ReadyState != 4)
            Sleep(10)
        doc := this.wb.Document
        doc.open()
        doc.write(NexusPage())
        doc.close()
        start := A_TickCount
        while (doc.readyState != "complete" && A_TickCount - start < 5000)
            Sleep(10)
        this.wnd := doc.parentWindow
        try {
            this.wnd.boot(NexusBridge(this))
        } catch as err {
            MsgBox("Nexus couldn't start its interface.`n`n" err.Message, "Nexus", "Icon!")
        }

        this.OverlayInit()
        if IsObject(this.resumed) {
            ; after an update: same macro state and window state as before
            if this.resumed.macro {
                this.macroOn := true
                try this.wnd.setMacroUI(true)
            }
            if this.resumed.chat {               ; chat was open: stay paused
                this.chatting := true
                try this.wnd.onChat(1)
            }
            if this.resumed.visible
                this.ShowUI(!RobloxActive())      ; don't take focus from the game
            this.ovNote := "Updated to v" NexusVersion, this.ovNoteUntil := A_TickCount + 5000
            try this.wnd.toast("Nexus updated to v" NexusVersion)
        } else {
            this.ShowUI()
        }
        SetTimer(ObjBindMethod(this, "Tick"), 100)
        SetTimer(ObjBindMethod(this, "MissionTick"), 1000)
        SetTimer(ObjBindMethod(this, "UpdateTick"), 3000)
        SetTimer(ObjBindMethod(this, "GhAuto"), -20000)
    }

    ; The web control runs in old IE7 mode unless told otherwise.
    ; This sets IE11 mode for AutoHotkey only (current user, no admin needed).
    static UseModernIE() {
        SplitPath(A_IsCompiled ? A_ScriptFullPath : A_AhkPath, &exe)
        key := "HKCU\Software\Microsoft\Internet Explorer\Main\FeatureControl\FEATURE_BROWSER_EMULATION"
        try RegWrite(11001, "REG_DWORD", key, exe)
    }

    Load(key, def) => IniRead(this.ini, "Nexus", key, def)

    Save(key, value) {
        if (key = "toggleKey")
            return this.Rebind(value) ? 1 : 0
        if (key = "hookKey")
            return this.RebindHook(value) ? 1 : 0
        IniWrite(value, this.ini, "Nexus", key)
        if (key = "hookSide" || key = "hookMode") {
            this.HookRelease()
            this.keyHeld := false
            this.%key% := value
        } else if (key = "robloxOnly") {
            this.robloxOnly := NumOr(value, 1)
        } else if (key = "chatPause") {
            this.chatPause := NumOr(value, 1)
            if (!this.chatPause && this.chatting)
                this.ChatClose()
        } else if (key = "overlay") {
            this.overlayOn := NumOr(value, 1)
            this.ovPreview := A_TickCount + 3000
        } else if (key = "overlayPos") {
            this.overlayPos := value
            this.ovPreview := A_TickCount + 3000
        } else if (key = "overlayKeys") {
            this.ovKeysOn := NumOr(value, 1)
            this.ovPreview := A_TickCount + 3000
        } else if (key = "rareAlert") {
            this.rareAlert := NumOr(value, 1)
            if this.rareAlert
                this.Cue("rare", true)
        } else if (key = "csvLog") {
            this.csvLog := NumOr(value, 1)
        } else if (key = "wishAlert") {
            this.wishAlert := NumOr(value, 1)
            if this.wishAlert
                this.Cue("wish", true)
        } else if (key = "ghUpdate") {
            this.ghUpdate := NumOr(value, 1)
        } else if (key = "sounds") {
            this.sounds := NumOr(value, 1)
            this.Cue("on")
        } else if (key = "volume") {
            this.volume := NumOr(value, 60)
            this.MakeSounds()
            this.Cue("on")
        } else if (key = "missionTrack") {
            this.missionTrack := NumOr(value, 1)
            this.rwScreen := false
        } else if (key = "missionOverlay") {
            this.missionOverlay := NumOr(value, 1)
        } else if (key = "missionPos") {
            this.missionPos := value
        } else if (key = "rarShow") {
            this.rarShow := value
        } else if (key = "autoHover") {
            this.autoHover := NumOr(value, 1)
        } else if (key = "autoUpdate") {
            this.autoUpdate := NumOr(value, 1)
            this.badStamp := ""
        } else if (key = "opacity") {
            this.opacity := NumOr(value, 100)
            this.ApplyOpacity()
        } else if (key = "ontop") {
            WinSetAlwaysOnTop(value = 1 ? 1 : 0, "ahk_id " this.gui.Hwnd)
        }
        return 1
    }

    ; True if Nexus already uses the key for something other than role
    ; (role = toggle, hook, switch, remap or chord)
    KeyInUse(key, role) {
        if (key = "F12" || key = "Escape")
            return true
        if (role != "toggle" && key = this.toggleKey)
            return true
        if (role != "hook" && key = this.hookKey)
            return true
        if (role != "switch" && this.switchKey != "" && key = this.switchKey)
            return true
        if (role != "remap") {
            for r in this.remapList
                if (key = r.from)
                    return true
        }
        if (role != "chord") {
            for c in this.chordList
                if (key = c.from)
                    return true
        }
        return false
    }

    Rebind(key) {
        key := Trim(key)
        if (key = "" || this.KeyInUse(key, "toggle"))
            return false
        try Hotkey("~" this.toggleKey, "Off")
        try {
            Hotkey("~" key, this.toggleFn, "On")
        } catch {
            try Hotkey("~" this.toggleKey, this.toggleFn, "On")
            return false
        }
        this.toggleKey := key
        IniWrite(key, this.ini, "Nexus", "toggleKey")
        return true
    }

    ; Binds the ODM hook key. "*" = works with Shift/Ctrl held too.
    ; The key is blocked from the game; only the game hook keys are sent.
    RebindHook(key) {
        key := Trim(key)
        if (key = "" || this.KeyInUse(key, "hook"))
            return false
        old := this.hookBound
        HotIf(this.gameCond)
        if (old != "") {
            try Hotkey("*" old, "Off")
            try Hotkey("*" old " up", "Off")
        }
        ok := true
        try {
            Hotkey("*" key, this.hookDownFn, "On")
            Hotkey("*" key " up", this.hookUpFn, "On")
        } catch {
            ok := false
            try Hotkey("*" key, "Off")
            if (old != "") {
                try Hotkey("*" old, this.hookDownFn, "On")
                try Hotkey("*" old " up", this.hookUpFn, "On")
            }
        }
        HotIf()
        if !ok
            return false
        this.HookRelease()
        this.keyHeld := false
        this.hookKey := key
        this.hookBound := key
        IniWrite(key, this.ini, "Nexus", "hookKey")
        return true
    }

    ; Binds the quick switch key ("" = no key)
    RebindSwitch(key) {
        key := Trim(key)
        if (key != "" && this.KeyInUse(key, "switch"))
            return false
        old := this.switchBound
        HotIf(this.gameCond)
        if (old != "") {
            try Hotkey("*" old, "Off")
            try Hotkey("*" old " up", "Off")
        }
        ok := true
        if (key != "") {
            try {
                Hotkey("*" key, this.switchFn, "On")
                Hotkey("*" key " up", this.switchUpFn, "On")
            } catch {
                ok := false
                try Hotkey("*" key, "Off")
                if (old != "") {
                    try Hotkey("*" old, this.switchFn, "On")
                    try Hotkey("*" old " up", this.switchUpFn, "On")
                }
            }
        }
        HotIf()
        if !ok
            return false
        this.switchKey := key
        this.switchBound := key
        this.switchHeld := false
        IniWrite(key, this.ini, "Nexus", "switchKey")
        return true
    }

    ; The game key the hook sends for one side (left / right). 1 = set,
    ; 2 = not allowed (not a key, F12 / Esc, or the other side's key).
    SetHookGameKey(side, key) {
        key := HookGameKey(key, "")
        if (key = "" || key = ((side = "left") ? this.hookRight : this.hookLeft))
            return 2
        this.HookRelease()
        this.keyHeld := false
        if (side = "left")
            this.hookLeft := key
        else
            this.hookRight := key
        IniWrite(key, this.ini, "Nexus", (side = "left") ? "hookLeftKey" : "hookRightKey")
        return 1
    }

    ; Sets up the remaps from "from>to|from>to" (max 8). Skips any that
    ; clash with another Nexus key. Returns the remaps actually applied.
    ApplyRemaps(str) {
        this.ReleaseRemaps()
        HotIf(this.gameCond)
        for r in this.remapList {
            try Hotkey("*" r.from, "Off")
            try Hotkey("*" r.from " up", "Off")
        }
        this.remapList := []
        seen := Map()
        seen.CaseSense := false
        out := ""
        for part in StrSplit(str, "|") {
            p := StrSplit(part, ">")
            if (p.Length != 2)
                continue
            from := Trim(p[1])
            to := Trim(p[2])
            if (from = "" || to = "" || seen.Has(from) || this.remapList.Length >= 8)
                continue
            if (from = "LButton" || from = "RButton" || to = "F12" || this.KeyInUse(from, "remap"))
                continue
            if !(GetKeyVK(to) || GetKeySC(to))
                continue
            try {
                Hotkey("*" from, ObjBindMethod(this, "RemapDown", from, to), "On")
                Hotkey("*" from " up", ObjBindMethod(this, "RemapUp", from, to), "On")
            } catch {
                try Hotkey("*" from, "Off")
                continue
            }
            seen[from] := 1
            this.remapList.Push({from: from, to: to})
            out .= (out = "" ? "" : "|") from ">" to
        }
        HotIf()
        this.remaps := out
        IniWrite(out, this.ini, "Nexus", "remaps")
        return out
    }

    ; Waits for the next key (or middle / side mouse button; right click too
    ; for the hook and quick switch keys).
    ; which = toggle | hook | switch : binds it right away
    ;         hl | hr                : sets the game key for the left / right hook
    ;         rfrom | rto            : just reports it (the page adds the remap)
    ;         cfrom | cto            : just reports it (the page edits the chord)
    CaptureKey(which := "toggle") {
        this.capturing := true
        this.ReleaseAll()
        try Hotkey("~" this.toggleKey, "Off")
        grab := {key: ""}
        GrabMouse(hk) {
            grab.key := LTrim(hk, "*")
            ih.Stop()
        }
        ih := InputHook("L0 T10")
        ih.KeyOpt("{All}", "ES")
        btns := ["MButton", "XButton1", "XButton2"]
        if (which = "hook" || which = "switch" || which = "hl" || which = "hr")
            btns.Push("RButton")
        for b in btns
            try Hotkey("*" b, GrabMouse, "On")
        ih.Start()
        ih.Wait()
        for b in btns
            try Hotkey("*" b, "Off")
        key := (grab.key != "") ? grab.key : (ih.EndReason = "EndKey") ? ih.EndKey : ""
        status := 0                    ; 0 = not changed, 1 = ok, 2 = key in use
        result := ""
        if (key != "" && key != "Escape") {
            if (which = "rto") {
                status := (key = "F12") ? 2 : 1
                result := key
            } else if (which = "rfrom") {
                status := this.KeyInUse(key, "remap") ? 2 : 1
                result := key
            } else if (which = "cto") {
                status := (key = "F12") ? 2 : 1
                result := key
            } else if (which = "cfrom") {
                status := this.KeyInUse(key, "chord") ? 2 : 1
                result := key
            } else if (which = "switch" && key = "Backspace") {
                status := this.RebindSwitch("") ? 1 : 0
            } else if (which = "hl" || which = "hr") {
                status := this.SetHookGameKey((which = "hl") ? "left" : "right", key)
            } else if this.KeyInUse(key, which) {
                status := 2
            } else if (which = "hook") {
                status := this.RebindHook(key) ? 1 : 0
            } else if (which = "switch") {
                status := this.RebindSwitch(key) ? 1 : 0
            } else {
                status := this.Rebind(key) ? 1 : 0
            }
        }
        if (which = "hook")
            result := this.hookKey
        else if (which = "switch")
            result := this.switchKey
        else if (which = "toggle")
            result := this.toggleKey
        else if (which = "hl")
            result := this.hookLeft
        else if (which = "hr")
            result := this.hookRight
        try Hotkey("~" this.toggleKey, this.toggleFn, "On")
        this.capturing := false
        try this.wnd.onKeyBound(which, result, status)
    }

    GameAllowed(*) {
        return this.macroOn && !this.capturing && !this.chatting && (!this.robloxOnly || RobloxActive())
    }

    ; ----- Pause while chatting -----
    ChatAllowed(*) => this.macroOn && this.chatPause && RobloxActive()

    ChatOpen(*) {
        if this.chatting
            return
        this.chatting := true
        this.ReleaseAll()
        this.Cue("chat")
        try this.wnd.onChat(1)
    }

    ChatClose(*) {
        if !this.chatting
            return
        this.chatting := false
        try this.wnd.onChat(0)
    }

    ; ----- ODM hook -----
    HookDown(*) {
        if this.keyHeld                  ; ignore key auto-repeat
            return
        this.keyHeld := true
        if (this.hookMode = "toggle" && this.hooked)
            this.HookRelease()
        else
            this.HookFire()
    }

    HookUp(*) {
        this.keyHeld := false
        if (this.hookMode != "toggle")
            this.HookRelease()
    }

    HookFire() {
        if this.hooked
            return
        keys := (this.hookSide = "left") ? [this.hookLeft] : (this.hookSide = "right") ? [this.hookRight] : [this.hookLeft, this.hookRight]
        this.GameDown(keys)
        this.hookSent := keys
        this.hooked := true
        try this.wnd.onHook(1)
    }

    HookRelease(*) {
        if !this.hooked
            return
        this.GameUp(this.hookSent)
        this.hookSent := []
        this.hooked := false
        try this.wnd.onHook(0)
    }

    ; ----- Quick switch: Left > Right > Double -----
    SwitchDown(*) {
        if this.switchHeld               ; ignore key auto-repeat
            return
        this.switchHeld := true
        next := (this.hookSide = "left") ? "right" : (this.hookSide = "right") ? "both" : "left"
        this.hookSide := next
        IniWrite(next, this.ini, "Nexus", "hookSide")
        if this.hooked {                 ; hooks out: swap to the new side
            this.HookRelease()
            this.HookFire()
        }
        this.Cue("tick")
        try this.wnd.onSide(next)
    }

    SwitchUp(*) {
        this.switchHeld := false
    }

    ; ----- Key remap: holds the target key while the key is held -----
    RemapDown(from, to, *) {
        if this.remapHeld.Has(from)      ; ignore key auto-repeat
            return
        this.remapHeld[from] := to
        this.GameDown([to])
    }

    RemapUp(from, to, *) {
        if !this.remapHeld.Has(from)
            return
        this.remapHeld.Delete(from)
        this.GameUp([to])
    }

    ReleaseRemaps() {
        held := []
        for from, to in this.remapHeld
            held.Push(to)
        this.remapHeld.Clear()
        if held.Length
            this.GameUp(held)
    }

    ; ----- Chord binds: holds every key of the chord while the key is held -----
    ; Sets up the chords from "from>k1+k2|from>k1+k2+k3" (max 6, 4 game keys
    ; each). Skips any that clash with another Nexus key. Returns the chords
    ; actually applied.
    ApplyChords(str) {
        this.ReleaseChords()
        HotIf(this.gameCond)
        for c in this.chordList {
            try Hotkey("*" c.from, "Off")
            try Hotkey("*" c.from " up", "Off")
        }
        this.chordList := []
        seen := Map()
        seen.CaseSense := false
        out := ""
        for part in StrSplit(str, "|") {
            p := StrSplit(part, ">")
            if (p.Length != 2 || this.chordList.Length >= 6)
                continue
            from := Trim(p[1])
            if (from = "" || seen.Has(from) || from = "LButton" || from = "RButton" || this.KeyInUse(from, "chord"))
                continue
            keys := [], have := Map()
            have.CaseSense := false
            for k in StrSplit(p[2], "+") {
                k := Trim(k)
                if (k = "" || k = "F12" || have.Has(k) || keys.Length >= 4)
                    continue
                if !(GetKeyVK(k) || GetKeySC(k))
                    continue
                have[k] := 1
                keys.Push(k)
            }
            if !keys.Length
                continue
            try {
                Hotkey("*" from, ObjBindMethod(this, "ChordDown", from, keys), "On")
                Hotkey("*" from " up", ObjBindMethod(this, "ChordUp", from, keys), "On")
            } catch {
                try Hotkey("*" from, "Off")
                continue
            }
            seen[from] := 1
            this.chordList.Push({from: from, keys: keys})
            out .= (out = "" ? "" : "|") from ">" JoinList(keys, "+")
        }
        HotIf()
        this.chords := out
        IniWrite(out, this.ini, "Nexus", "chords")
        return out
    }

    ChordDown(from, keys, *) {
        if this.chordHeld.Has(from)      ; ignore key auto-repeat
            return
        this.chordHeld[from] := keys
        this.GameDown(keys)
    }

    ChordUp(from, keys, *) {
        if !this.chordHeld.Has(from)
            return
        this.chordHeld.Delete(from)
        this.GameUp(keys)
    }

    ReleaseChords() {
        held := []
        for from, keys in this.chordHeld
            held.Push(keys)
        this.chordHeld.Clear()
        for keys in held
            this.GameUp(keys)
    }

    ; ----- Game keys: one count per holder (hook, a remap, a chord) -----
    ; A key goes down when its first holder takes it and up when its last
    ; holder lets go, so letting go of a chord doesn't drop the hooks that
    ; the hook key still holds.
    GameDown(keys) {
        s := ""
        for k in keys {
            n := this.gameHeld.Has(k) ? this.gameHeld[k] : 0
            this.gameHeld[k] := n + 1
            if !n
                s .= "{" k " down}"
        }
        if (s != "")
            SendInput("{Blind}" s)
    }

    GameUp(keys) {
        s := ""
        for k in keys {
            if !this.gameHeld.Has(k)
                continue
            n := this.gameHeld[k] - 1
            if (n > 0) {
                this.gameHeld[k] := n
                continue
            }
            this.gameHeld.Delete(k)
            s .= "{" k " up}"
        }
        if (s != "")
            SendInput("{Blind}" s)
    }

    ; Safety net after everything let go: lifts any key still counted as held
    ReleaseGame() {
        s := ""
        for k in this.gameHeld
            s .= "{" k " up}"
        this.gameHeld.Clear()
        if (s != "")
            SendInput("{Blind}" s)
    }

    ReleaseAll(*) {
        this.keyHeld := false
        this.HookRelease()
        this.ReleaseRemaps()
        this.ReleaseChords()
        this.ReleaseGame()
    }

    ; On exit or reload: nothing stays held, finished rounds are saved
    OnQuit(*) {
        this.ReleaseAll()
        try this.LogPending()
        return 0
    }

    ; Runs every 100 ms: lets go of held keys if Roblox loses focus or the
    ; macro stops (so nothing gets stuck down) and updates the overlay.
    Tick() {
        active := RobloxActive()
        if (this.chatting && !active)
            this.ChatClose()
        if ((this.hooked || this.remapHeld.Count || this.chordHeld.Count) && (!this.macroOn || (this.robloxOnly && !active)))
            this.ReleaseAll()
        this.OverlayUpdate(active)
    }

    ; ----- Profiles: [Profile <name>] sections in the ini -----
    ProfileNames() {
        out := []
        for n in StrSplit(this.Load("profiles", ""), "|")
            if (n != "")
                out.Push(n)
        return out
    }

    ProfileSave(name) {
        name := CleanName(name)
        if (name = "")
            return 0
        sec := "Profile " name
        IniWrite(this.hookKey, this.ini, sec, "hookKey")
        IniWrite(this.hookSide, this.ini, sec, "hookSide")
        IniWrite(this.hookMode, this.ini, sec, "hookMode")
        IniWrite(this.switchKey, this.ini, sec, "switchKey")
        IniWrite(this.remaps, this.ini, sec, "remaps")
        IniWrite(this.chords, this.ini, sec, "chords")
        IniWrite(this.hookLeft, this.ini, sec, "hookLeftKey")
        IniWrite(this.hookRight, this.ini, sec, "hookRightKey")
        names := this.ProfileNames()
        found := false
        for n in names
            if (n = name)
                found := true
        if !found {
            names.Push(name)
            IniWrite(JoinList(names), this.ini, "Nexus", "profiles")
        }
        IniWrite(name, this.ini, "Nexus", "profile")
        return 1
    }

    ProfileLoad(name) {
        name := CleanName(name)
        sec := "Profile " name
        hk := IniRead(this.ini, sec, "hookKey", "")
        if (name = "" || hk = "")
            return 0
        side := IniRead(this.ini, sec, "hookSide", "both")
        mode := IniRead(this.ini, sec, "hookMode", "hold")
        sw := IniRead(this.ini, sec, "switchKey", "")
        rm := IniRead(this.ini, sec, "remaps", "")
        ch := IniRead(this.ini, sec, "chords", "")
        if !(side = "left" || side = "right" || side = "both")
            side := "both"
        if (mode != "toggle")
            mode := "hold"
        ; profiles from before 1.5 have no game hook keys: keep the current ones
        hl := HookGameKey(IniRead(this.ini, sec, "hookLeftKey", ""), this.hookLeft)
        hr := HookGameKey(IniRead(this.ini, sec, "hookRightKey", ""), this.hookRight)
        if (hl = hr)
            hl := this.hookLeft, hr := this.hookRight
        this.ReleaseAll()
        this.ApplyRemaps("")             ; free the keys first so the
        this.ApplyChords("")             ; profile's keys can be bound
        this.RebindSwitch("")
        this.hookSide := side
        this.hookMode := mode
        this.hookLeft := hl, this.hookRight := hr
        IniWrite(side, this.ini, "Nexus", "hookSide")
        IniWrite(mode, this.ini, "Nexus", "hookMode")
        IniWrite(hl, this.ini, "Nexus", "hookLeftKey")
        IniWrite(hr, this.ini, "Nexus", "hookRightKey")
        this.RebindHook(hk)
        this.RebindSwitch(sw)
        this.ApplyRemaps(rm)
        this.ApplyChords(ch)
        IniWrite(name, this.ini, "Nexus", "profile")
        this.Cue("tick")
        return 1
    }

    ProfileDelete(name) {
        name := CleanName(name)
        try IniDelete(this.ini, "Profile " name)
        keep := []
        for n in this.ProfileNames()
            if (n != name)
                keep.Push(n)
        IniWrite(JoinList(keep), this.ini, "Nexus", "profiles")
        if (this.Load("profile", "") = name)
            IniWrite("", this.ini, "Nexus", "profile")
        return 1
    }

    ; A profile as a share code ("NEXUS1-" + its settings as base64 text),
    ; also put on the clipboard. "" if there's no such profile.
    ProfileCode(name) {
        name := CleanName(name)
        sec := "Profile " name
        if (name = "" || IniRead(this.ini, sec, "hookKey", "") = "")
            return ""
        s := "name=" name
        for k in ProfileKeys()
            s .= "`n" k "=" IniRead(this.ini, sec, k, "")
        code := "NEXUS1-" B64Url(s)
        A_Clipboard := code
        return code
    }

    ; Adds the profile in a share code (from the clipboard if code is empty)
    ; under a free name. It isn't loaded: Load uses it like any profile.
    ; Returns the new profile's name, or "" if the code isn't valid.
    ProfileImport(code) {
        if (Trim(code) = "")
            code := A_Clipboard
        p := ParseShareCode(code)
        if !IsObject(p)
            return ""
        names := this.ProfileNames()
        base := p["name"], name := base, n := 1
        while ListHas(names, name)
            n += 1, name := Trim(SubStr(base, 1, 17)) " " n
        sec := "Profile " name
        for k in ProfileKeys()
            IniWrite(p[k], this.ini, sec, k)
        names.Push(name)
        IniWrite(JoinList(names), this.ini, "Nexus", "profiles")
        return name
    }

    ; ----- Sound cues: short tones made once into the temp folder -----
    MakeSounds() {
        dir := A_Temp "\Nexus Sounds"
        try DirCreate(dir)
        try SoundPlay("NonexistentNexusSound.wav")     ; frees the last file
        v := Max(0, Min(100, this.volume)) / 100
        try {
            WriteTone(dir "\on.wav", [[660, 70], [990, 120]], v)
            WriteTone(dir "\off.wav", [[880, 70], [587, 130]], v)
            WriteTone(dir "\tick.wav", [[1320, 45]], v * 0.8)
            WriteTone(dir "\chat.wav", [[523, 70]], v * 0.7)
            WriteTone(dir "\reward.wav", [[784, 60], [988, 60], [1319, 150]], v * 0.8)
            WriteTone(dir "\update.wav", [[660, 70], [880, 70], [660, 120]], v * 0.8)
            WriteTone(dir "\rare.wav", [[988, 70], [1319, 70], [1568, 80], [1976, 240]], v * 0.85)
            WriteTone(dir "\wish.wav", [[1047, 80], [1568, 80], [2093, 140], [1568, 70], [2093, 260]], v * 0.85)
        }
        this.sndDir := dir
    }

    ; force = play even with Sound cues off (the rare drop sound has its own switch)
    Cue(name, force := false) {
        if (this.sounds || force)
            try SoundPlay(this.sndDir "\" name ".wav")
    }

    ; ----- Status overlay: small click-through label over the game -----
    OverlayInit() {
        s := A_ScreenDPI / 96
        P(n) => Round(n * s)
        ov := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000020", "Nexus Overlay")
        ov.BackColor := "15131F"
        ov.MarginX := 0
        ov.MarginY := 0
        ov.SetFont("s7 bold c" this.accent, "Segoe UI")
        this.ovTitle := ov.Add("Text", "x" P(12) " y" P(7) " w" P(190), "NEXUS  ·  ODM")
        ov.SetFont("s11 bold c6B7280", "Segoe UI")
        this.ovDot := ov.Add("Text", "x" P(11) " y" P(20) " w" P(18), "●")
        ov.SetFont("s10 bold cF2F0FF", "Segoe UI")
        this.ovState := ov.Add("Text", "x" P(29) " y" P(22) " w" P(170), "Macro off")
        ov.SetFont("s8 norm cA09CB8", "Segoe UI")
        this.ovInfo := ov.Add("Text", "x" P(12) " y" P(43) " w" P(190), "")
        ; held game keys (only inside the window while "Held keys on overlay" is on)
        ov.SetFont("s8 bold c6B7280", "Segoe UI")
        this.ovKeys := ov.Add("Text", "x" P(12) " y" P(61) " w" P(190), "")
        this.ovH := this.ovKeysOn ? 82 : 64
        ov.Show("Hide w" P(206) " h" P(this.ovH))
        DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", ov.Hwnd, "UInt", 33, "Int*", 2, "UInt", 4)
        WinSetTransparent(235, ov)
        this.ov := ov
        this.ovShown := false
        this.ovKey := ""
        this.ovPos := ""
    }

    OverlayUpdate(robloxActive) {
        if !this.HasOwnProp("ov")
            return
        if !(this.overlayOn && (robloxActive || A_TickCount < this.ovPreview)) {
            if this.ovShown {
                this.ov.Hide()
                this.ovShown := false
            }
            return
        }
        if this.chatting
            state := "Paused  ·  chat open", color := "F59E0B"
        else if !this.macroOn
            state := "Macro off", color := "6B7280"
        else if this.hooked
            state := "Hooking", color := this.accent
        else
            state := "Ready", color := "22C55E"
        info := HookName(this.hookSide) "  ·  " (this.hookMode = "toggle" ? "Toggle" : "Hold") "  ·  " KeyLabel(this.hookKey)
        if (this.switchKey != "")
            info .= "  ·  switch " KeyLabel(this.switchKey)
        if (A_TickCount < this.ovNoteUntil)      ; e.g. "Updated to v1.2"
            info := this.ovNote
        held := ""
        for k in this.gameHeld
            held .= (held = "" ? "" : "  ") KeyShort(k)
        keys := (held = "") ? "Holding  ·  nothing" : "Holding  ·  " held
        kcol := (held = "") ? "6B7280" : this.accent
        key := state "|" color "|" info "|" this.accent "|" keys
        if (key != this.ovKey) {
            this.ovState.Value := state
            this.ovInfo.Value := info
            this.ovDot.SetFont("c" color)
            this.ovTitle.SetFont("c" this.accent)
            this.ovKeys.Value := keys
            this.ovKeys.SetFont("c" kcol)
            this.ovKey := key
        }
        want := this.ovKeysOn ? 82 : 64
        if (want != this.ovH) {                  ; held keys line turned on / off
            this.ovH := want
            s := A_ScreenDPI / 96
            this.ov.Move(, , Round(206 * s), Round(want * s))
            this.ovPos := ""                     ; bottom corners move with the height
        }
        pos := this.OverlayXY(robloxActive)
        if (!this.ovShown || pos != this.ovPos) {
            xy := StrSplit(pos, ",")
            this.ov.Show("NoActivate x" xy[1] " y" xy[2])
            this.ovShown := true
            this.ovPos := pos
        }
    }

    OverlayXY(robloxActive) {
        WinGetPos(, , &ow, &oh, this.ov)
        xy := this.CornerXY(this.overlayPos, ow, oh, robloxActive)
        return xy[1] "," xy[2]
    }

    ; Corner of the Roblox window (or of the screen while previewing).
    ; shift moves it away from the corner (to stack two overlays).
    CornerXY(pos, ow, oh, robloxActive, shift := 0) {
        if robloxActive {
            WinGetClientPos(&x, &y, &w, &h, "A")
            top := Round(54 * A_ScreenDPI / 96)        ; below Roblox's top bar
        } else {
            MonitorGetWorkArea(MonitorGetPrimary(), &l, &t, &r, &b)
            x := l, y := t, w := r - l, h := b - t
            top := 14
        }
        m := 14
        ox := (SubStr(pos, 2, 1) = "l") ? x + m : x + w - ow - m
        oy := (SubStr(pos, 1, 1) = "b") ? y + h - oh - m - shift : y + top + shift
        return [ox, oy]
    }

    ; ----- Mission rewards -----
    ; Every second while Roblox is active: a cheap check for the gold reward
    ; UI, then OCR for the "OBTAINED" heading. Each reward screen is read once.
    MissionTick() {
        if this.rwBusy
            return
        if !(this.missionTrack && RobloxActive())
            return              ; (alt-tabbing away keeps rwScreen, so a screen is never counted twice)
        this.rwBusy := true
        try this.MissionScan()
        this.rwBusy := false
    }

    ; The middle 70% of the game window (where the reward screen is).
    ; Small copy for the every-second check, full size for reading.
    GrabGame(full := false) {
        WinGetClientPos(&cx, &cy, &cw, &ch, "A")
        if (cw < 300 || ch < 200)
            return 0
        this.gameRect := [cx, cy, cw, ch]
        x := cx + Round(cw * 0.15), w := Round(cw * 0.7)
        k := full ? 1 : Min(1, 900 / w)
        d := DibFromScreen(x, cy, w, ch, Round(w * k), Round(ch * k))
        d.ox := x, d.oy := cy               ; where it is on screen (full size only)
        return d
    }

    ; (separate so the test harness can stand in for the screen and mouse)
    GrabRect(x, y, w, h) => DibFromScreen(x, y, w, h)
    GameActive() => RobloxActive()
    CursorPos() {
        CoordMode("Mouse", "Screen")
        MouseGetPos(&mx, &my)
        return [mx, my]
    }
    MoveCursor(x, y) {
        CoordMode("Mouse", "Screen")
        MouseMove(x, y, 0)
    }
    ; Stops your physical mouse from moving the cursor (Nexus's own moves still work)
    LockMouse(on) => BlockInput(on ? "MouseMove" : "MouseMoveOff")

    ; Screen rectangles of Nexus's own visible windows (their text is not a tooltip)
    OwnRects() {
        out := []
        for g in [this.HasOwnProp("mov") ? this.mov : 0, this.HasOwnProp("ov") ? this.ov : 0, this.HasOwnProp("gui") ? this.gui : 0] {
            if !IsObject(g)
                continue
            try {
                if DllCall("IsWindowVisible", "Ptr", g.Hwnd) {
                    WinGetPos(&x, &y, &w, &h, g)
                    out.Push([x, y, w, h])
                }
            }
        }
        return out
    }

    MissionScan() {
        if !(d := this.GrabGame())
            return
        if (GoldShare(d) < 6) {
            this.RewardMissed()
            return
        }
        words := WinOCR.Read(d)
        if !FindWord(words, "OBTAIN") {
            this.RewardMissed()
            return
        }
        this.rwMiss := 0
        if this.rwScreen                  ; this screen was already read
            return
        this.rwScreen := true
        this.rwTitle := RoundTitle(words)
        SetTimer(ObjBindMethod(this, "MissionRead", 0), -1200)   ; let the slots appear
    }

    ; 3 checks in a row without the reward screen = it's gone
    ; (a tooltip covering "OBTAINED" for a moment doesn't end it)
    RewardMissed() {
        this.rwMiss += 1
        if (this.rwMiss >= 3 && this.rwScreen) {
            this.rwScreen := false
            this.rwGone := A_TickCount
            this.LogPending()             ; names read on that screen are in by now
        }
    }

    MissionRead(tries) {
        if !this.GameActive()
            return
        this.rwBusy := true
        rewards := []
        try rewards := this.ReadRewardScreen()
        this.rwBusy := false
        if !rewards.Length {
            if (tries < 2)
                SetTimer(ObjBindMethod(this, "MissionRead", tries + 1), -1000)
            return
        }
        sig := ""
        for r in rewards
            sig .= r.id ":" r.rarity ":" r.count "|"
        rd := this.rwRound
        if (IsObject(rd) && sig = rd.sig && A_TickCount - this.rwGone < 90000) {
            ; the same screen came back after being covered: don't count it twice
            Loop Min(rewards.Length, rd.rewards.Length) {
                r := rd.rewards[A_Index], n := rewards[A_Index]
                r.sx := n.sx, r.sy := n.sy, r.ss := n.ss
            }
            rd.words := this.rwWords
            this.HoverOn()
            return
        }
        rd := {sig: sig, title: this.rwTitle, rewards: rewards, words: this.rwWords, plain: []}
        this.rwRound := rd
        if this.autoHover {
            ; read the perk names first, then show the overlay with them
            this.AddRound(rewards, false)
            this.HoverPerks()
            if this.missionOverlay
                this.ShowMissionOverlay(rd.title, rd.rewards)
        } else {
            rd.plain := this.ReadBase(rd)
            this.AddRound(rewards)
        }
        this.HoverOn()
    }

    ; Perks (and other items) still without a name in this round
    Unnamed(rd) {
        out := []
        for i, r in rd.rewards
            if (r.name = "" && !this.KnownIcon(r.id))
                out.Push(i)
        return out
    }

    ; Area around a slot where its tooltip can appear (screen pixels, clipped to the game)
    TipRect(r, mx, my) {
        s := r.ss, g := this.gameRect
        x1 := Max(g[1], mx - s * 6), y1 := Max(g[2], my - s * 4.5)
        x2 := Min(g[1] + g[3], mx + s * 6), y2 := Min(g[2] + g[4], my + s * 4.5)
        return [Round(x1), Round(y1), Round(x2 - x1), Round(y2 - y1)]
    }

    ; OCR of a screen rectangle, in screen pixels, without Nexus's own windows
    ReadArea(rc) {
        if (rc[3] < 60 || rc[4] < 40)
            return []
        own := this.OwnRects(), out := []
        for wd in WinOCR.Read(this.GrabRect(rc[1], rc[2], rc[3], rc[4])) {
            x := wd.x + rc[1], y := wd.y + rc[2], cx := x + wd.w / 2, cy := y + wd.h / 2
            mine := false
            for o in own
                if (cx >= o[1] && cx < o[1] + o[3] && cy >= o[2] && cy < o[2] + o[4])
                    mine := true
            if !mine
                out.Push({text: wd.text, line: wd.line, x: x, y: y, w: wd.w, h: wd.h})
        }
        return out
    }

    ; The text around the perks with no tooltip showing (to compare tooltips against)
    ReadBase(rd) {
        todo := this.Unnamed(rd)
        if !todo.Length
            return []
        x1 := 99999, y1 := 99999, x2 := -99999, y2 := -99999
        for i in todo {
            r := rd.rewards[i]
            rc := this.TipRect(r, r.sx + r.ss / 2, r.sy + r.ss / 2)
            x1 := Min(x1, rc[1]), y1 := Min(y1, rc[2]), x2 := Max(x2, rc[1] + rc[3]), y2 := Max(y2, rc[2] + rc[4])
        }
        return this.ReadArea([x1, y1, x2 - x1, y2 - y1])
    }

    ; Auto-read perk names: moves the mouse over each perk so the game shows
    ; its tooltip, reads the name, then puts the mouse back where it was.
    ; Your own mouse movement is blocked until it's back (about 0.5 s a perk).
    HoverPerks() {
        rd := this.rwRound
        if (!IsObject(rd) || !this.GameActive())
            return
        todo := this.Unnamed(rd)
        if !todo.Length
            return
        if (todo.Length > 6)
            todo.Length := 6
        home := this.CursorPos()
        names := Map()
        this.rwBusy := true
        this.LockMouse(true)
        try {
            ; a spot beside the slots where no tooltip shows, to see the screen without one
            f := rd.rewards[1], g := this.gameRect
            this.MoveCursor(Max(g[1] + 2, Round(f.sx - f.ss * 1.5)), Round(f.sy + f.ss / 2))
            Sleep(150)
            rd.plain := this.ReadBase(rd)
            for i in todo {
                if !this.GameActive()
                    break
                r := rd.rewards[i]
                cx := Round(r.sx + r.ss / 2), cy := Round(r.sy + r.ss / 2)
                this.MoveCursor(cx - 8, cy - 8)       ; two small moves so the game notices the hover
                Sleep(30)
                this.MoveCursor(cx, cy)
                Loop 3 {
                    Sleep(A_Index = 1 ? 280 : 180)
                    name := this.ReadTooltip(rd, r, cx, cy)
                    if (name != "") {
                        names[i] := name
                        break
                    }
                }
            }
        } finally {
            this.MoveCursor(home[1], home[2])
            this.LockMouse(false)
            this.rwBusy := false
        }
        for i, name in names
            this.NameReward(i, name, false)
        if names.Count
            try this.wnd.onRewards()
    }

    ; ----- Perk names from tooltips -----
    ; While the reward screen is up: when you rest the mouse on a perk (or
    ; another item) the game shows its tooltip, and Nexus reads the name from
    ; it. Nexus itself never moves the mouse or clicks.
    HoverOn() {
        if !this.HasOwnProp("hoverFn")
            this.hoverFn := ObjBindMethod(this, "HoverTick")
        this.hoverSlot := 0, this.hoverSince := 0, this.hoverTries := 0
        SetTimer(this.hoverFn, 150)
    }

    HoverTick() {
        rd := this.rwRound
        if (!this.rwScreen || !IsObject(rd)) {
            SetTimer(this.hoverFn, 0)
            return
        }
        if (this.rwBusy || !this.GameActive())
            return
        m := this.CursorPos()
        hit := 0
        for i, r in rd.rewards {
            if (r.name = "" && !this.KnownIcon(r.id) && m[1] >= r.sx && m[1] < r.sx + r.ss && m[2] >= r.sy && m[2] < r.sy + r.ss) {
                hit := i
                break
            }
        }
        if (hit != this.hoverSlot) {
            this.hoverSlot := hit, this.hoverSince := A_TickCount, this.hoverTries := 0
            return
        }
        if (!hit || A_TickCount - this.hoverSince < 250 || this.hoverTries >= 3)
            return
        this.hoverTries += 1
        this.rwBusy := true
        name := ""
        try name := this.ReadTooltip(rd, rd.rewards[hit], m[1], m[2])
        this.rwBusy := false
        if (name != "")
            this.NameReward(hit, name)
    }

    IsCur(id) => this.items.Has(id) && IsCurrency(this.items[id].type)

    ; The icon alone says what it is (gold, gems, EXP, a chest): no tooltip to read
    KnownIcon(id) => this.items.Has(id) && (IsCurrency(this.items[id].type) || this.items[id].type = "chest")

    ; A tooltip naming a known game item (a chest, Gems) teaches Nexus that icon:
    ; the item takes the game's name and type, so next time the icon is enough.
    ; Returns the game's name, or "" if the name isn't one of GameItems.
    LearnItem(id, name) {
        if (name = "" || !this.items.Has(id))
            return ""
        it := this.items[id]
        if (it.type = "perk" || IsCurrency(it.type))
            return ""
        if !(m := NameMatch(name, GameItems()))
            return ""
        if (it.name != m[1] || it.type != m[2]) {
            it.name := m[1], it.type := m[2]
            this.SaveItem(it)
        }
        return m[1]
    }

    ; A name read from a tooltip, in the game's own spelling. Perks only:
    ; other items keep the text as OCR read it.
    CanonName(id, rarity, name) {
        if (name = "" || !this.items.Has(id) || this.items[id].type != "perk")
            return name
        return PerkName(name, rarity)
    }

    ; Reads the area around the mouse and picks out the tooltip's title
    ReadTooltip(rd, r, mx, my) {
        words := this.ReadArea(this.TipRect(r, mx, my))
        if !words.Length
            return ""
        base := []
        for wd in rd.words
            base.Push(wd)
        for wd in rd.plain
            base.Push(wd)
        return TooltipName(words, base)
    }

    ; Gives a slot of the current round its name (overlay + session totals)
    NameReward(i, name, show := true) {
        rd := this.rwRound
        r := rd.rewards[i]
        name := this.CanonName(r.id, r.rarity, name)    ; "MIGH" -> "Mighty"
        if ((known := this.LearnItem(r.id, name)) != "")   ; "RAIDERS CHEST" -> Raider's Chest
            name := known
        r.name := name
        this.PerkGot(r)
        old := r.id "|" r.rarity "|"
        if this.session.Has(old) {
            this.session[old].count -= r.count
            if (this.session[old].count <= 0)
                this.session.Delete(old)
            key := old name
            if this.session.Has(key)
                this.session[key].count += r.count
            else
                this.session[key] := {id: r.id, rarity: r.rarity, count: r.count, name: name}
        }
        if !show
            return
        if this.missionOverlay
            this.ShowMissionOverlay(rd.title, rd.rewards, false, true)
        try this.wnd.onRewards()
    }

    ; Full-resolution read: finds the slots under OBTAINED, then each slot's
    ; item (by icon), rarity (bar color) and count (OCR)
    ReadRewardScreen() {
        d := this.GrabGame(true)
        return d ? this.ParseRewards(d) : []
    }

    ParseRewards(d) {
        words := WinOCR.Read(d)
        ob := FindWord(words, "OBTAIN")
        if !ob
            return []
        ; screen positions of the words (to tell tooltip text from the screen's own)
        this.rwWords := []
        for wd in words
            this.rwWords.Push({text: wd.text, line: wd.line, x: wd.x + d.ox, y: wd.y + d.oy, w: wd.w, h: wd.h})
        out := []
        for sl in FindSlots(d, ob) {
            rarity := RarityOf(SlotBar(d, sl))
            sig := IconSig(d, sl)
            it := this.MatchItem(sig)
            if !it
                it := this.NewItem(sig)
            if !FileExist(this.IconPath(it.id)) {          ; the picture only, without the count
                isz := Round(sl.s * 0.64)
                DibSavePng(d, Round(sl.x + sl.s * 0.18), Round(sl.y + sl.s * 0.06), isz, isz, this.IconPath(it.id))
                if this.b64.Has(it.id)
                    this.b64.Delete(it.id)
            }
            out.Push({id: it.id, rarity: rarity, count: SlotCount(d, sl, words), name: ""
                , sx: d.ox + sl.x, sy: d.oy + sl.y, ss: sl.s})
        }
        return out
    }

    ; Session totals are kept per item + rarity + name ("4|rare|Swift Blades")
    AddRound(rewards, show := true) {
        this.LogPending()                 ; an earlier round whose screen end was missed
        this.rounds += 1
        ; round time: from the previous reward screen to this one, if they are
        ; 20 s to 30 min apart (longer = a break, not a round)
        tick := A_TickCount, dur := 0
        if this.roundLog.Length {
            prev := this.roundLog[this.roundLog.Length]
            gap := (prev.HasOwnProp("tick") && prev.tick) ? tick - prev.tick : 0
            if (gap >= 20000 && gap <= 1800000)
                dur := gap
        }
        ; same reward objects as the round itself, so perk names read later show up here too
        this.roundLog.Push({time: FormatTime(, "yyyy-MM-dd HH:mm:ss"), title: this.rwTitle, rewards: rewards, logged: false
            , tick: tick, dur: dur})
        rare := false, bp := 0
        for r in rewards {
            if (this.items.Has(r.id) && this.items[r.id].type = "bpxp")
                bp += r.count
            name := r.HasOwnProp("name") ? r.name : ""
            key := r.id "|" r.rarity "|" name
            if this.session.Has(key)
                this.session[key].count += r.count
            else
                this.session[key] := {id: r.id, rarity: r.rarity, count: r.count, name: name}
            if ((r.rarity = "legendary" || r.rarity = "mythic") && !this.IsCur(r.id))
                rare := true
        }
        if bp
            this.BpAdd(bp)
        if (rare && this.rareAlert)
            this.Cue("rare", true)
        else
            this.Cue("reward")
        if (show && this.missionOverlay)
            this.ShowMissionOverlay(this.rwTitle, rewards)
        try this.wnd.onRewards()
    }

    ; ----- Reward item library ("Nexus Rewards\items.ini") -----
    LoadItems() {
        this.items := Map()
        try DirCreate(this.rwDir "\icons")
        f := this.rwDir "\items.ini"
        secs := ""
        if FileExist(f)
            try secs := IniRead(f)
        for sec in StrSplit(secs, "`n") {
            if !RegExMatch(sec, "^item (\d+)$", &m)
                continue
            id := Integer(m[1])
            this.items[id] := {id: id, name: IniRead(f, sec, "name", "New item")
                , type: IniRead(f, sec, "type", "other"), sig: SigFromStr(IniRead(f, sec, "sig", ""))}
        }
        ; Starting items are added when missing (also to an older items.ini).
        ; An item that turns out to be one of them takes its name and type if it
        ; still has no type ("other") and is unnamed or already carries that name,
        ; or if it still has the seed's old name ("was") from an earlier version.
        for seed in RewardSeeds() {
            found := 0, bd := 999
            for id, it in this.items {           ; the closest icon, not just the first close one
                dd := SigDist(seed.sig, it.sig)
                if (dd <= 18 && dd < bd)
                    found := it, bd := dd
            }
            if !found {
                id := this.items.Has(seed.id) ? this.NextItemId() : seed.id
                this.items[id] := {id: id, name: seed.name, type: seed.type, sig: seed.sig}
                this.SaveItem(this.items[id])
            } else if ((found.type = "other" && (RegExMatch(found.name, "^New item \d+$") || found.name = seed.name))
                || (seed.HasOwnProp("was") && found.name = seed.was && found.type != seed.type)) {
                found.name := seed.name, found.type := seed.type
                this.SaveItem(found)
            }
        }
    }

    NextItemId() {
        id := 1
        for k in this.items
            id := Max(id, k + 1)
        return id
    }

    SaveItem(it) {
        f := this.rwDir "\items.ini", sec := "item " it.id
        IniWrite(it.name, f, sec, "name")
        IniWrite(it.type, f, sec, "type")
        IniWrite(SigToStr(it.sig), f, sec, "sig")
    }

    IconPath(id) => this.rwDir "\icons\" id ".png"

    MatchItem(sig) {
        best := 0, bd := 999
        for id, it in this.items {
            dd := SigDist(sig, it.sig)
            if (dd < bd)
                bd := dd, best := it
        }
        return (bd <= 18) ? best : 0
    }

    NewItem(sig) {
        id := this.NextItemId()
        it := {id: id, name: "New item " id, type: "other", sig: sig}
        this.items[id] := it
        this.SaveItem(it)
        return it
    }

    SetItem(id, name, type) {
        id := Integer(id)
        if !this.items.Has(id)
            return 0
        name := SubStr(Trim(RegExReplace(name, "[\t\r\n|]")), 1, 24)
        if (name != "")
            this.items[id].name := name
        if RegExMatch(type, "^(gold|gems|exp|bpxp|perk|chest|artifact|serum|other)$")
            this.items[id].type := type
        this.SaveItem(this.items[id])
        return 1
    }

    ; How a reward is shown: label, color, amount and icon file
    ; name = the perk's own name from its tooltip ("" until it's read)
    ItemView(id, rarity, count, name := "") {
        it := this.items.Has(id) ? this.items[id] : {name: "Item", type: "other"}
        cur := IsCurrency(it.type), chest := (it.type = "chest")
        if (cur || chest)                ; a chest is the same chest whatever its bar color
            label := it.name
        else if (name != "")
            label := name "  ·  " StrTitle(rarity)
        else    ; "Rare Perk" already says its rarity
            label := RegExMatch(it.name, "i)\b" rarity "\b") ? it.name : it.name "  ·  " StrTitle(rarity)
        return {cur: cur, named: (name != "" || chest), color: TypeColor(it.type, rarity), icon: this.IconPath(id)
            , label: label, amount: cur ? NumFmt(count) : "×" count}
    }

    IconData(id) {
        if this.b64.Has(id)
            return this.b64[id]
        p := this.IconPath(id)
        if !FileExist(p)
            return ""
        s := "data:image/png;base64," B64File(p)
        this.b64[id] := s
        return s
    }

    ; Session totals for the Home page, one line per entry:
    ; label <tab> color <tab> amount <tab> icon. Currencies are added up per item.
    SessionList() {
        groups := Map()
        for key, e in this.session {
            it := this.items.Has(e.id) ? this.items[e.id] : {type: "other"}
            g := (IsCurrency(it.type) || it.type = "chest") ? "c" e.id : key
            if groups.Has(g)
                groups[g].count += e.count
            else
                groups[g] := {id: e.id, rarity: e.rarity, count: e.count, name: e.name}
        }
        lines := ""
        for g, e in groups {
            it := this.items.Has(e.id) ? this.items[e.id] : {type: "other"}
            v := this.ItemView(e.id, e.rarity, e.count, e.name)
            rank := (it.type = "gold") ? 0 : (it.type = "gems") ? 1 : (it.type = "exp") ? 2 : (it.type = "bpxp") ? 3 : (it.type = "chest") ? 4 : 10 - RarityRank(e.rarity)
            lines .= Format("{:02}", rank) v.label "`t" v.label "`t" v.color "`t" v.amount "`t" this.IconData(e.id)
                . "`t" e.count "`t" (v.cur ? 1 : 0) "`n"
        }
        out := ""
        if (lines != "") {
            for ln in StrSplit(Sort(RTrim(lines, "`n")), "`n")
                out .= SubStr(ln, InStr(ln, "`t") + 1) "`n"
        }
        return RTrim(out, "`n")
    }

    ; This session's rounds grouped by the reward screen's title ("Mission Completed"):
    ; title <tab> rounds <tab> gold <tab> exp <tab> gems <tab> legendary + mythic items <tab> battle pass XP
    ;       <tab> timed rounds <tab> their total ms <tab> fastest ms <tab> gold in the timed rounds
    TitleList() {
        t := Map(), order := []
        for rd in this.roundLog {
            if !t.Has(rd.title)
                t[rd.title] := {rounds: 0, gold: 0, exp: 0, gems: 0, bpxp: 0, rare: 0, timed: 0, ms: 0, best: 0, tgold: 0}, order.Push(rd.title)
            e := t[rd.title]
            e.rounds += 1
            d := rd.HasOwnProp("dur") ? rd.dur : 0
            if d {
                e.timed += 1, e.ms += d
                e.best := e.best ? Min(e.best, d) : d
            }
            for r in rd.rewards {
                type := this.items.Has(r.id) ? this.items[r.id].type : "other"
                if IsCurrency(type)
                    e.%type% += r.count
                else if (r.rarity = "legendary" || r.rarity = "mythic")
                    e.rare += r.count
                if (d && type = "gold")
                    e.tgold += r.count
            }
        }
        out := ""
        for title in order {
            e := t[title]
            out .= title "`t" e.rounds "`t" e.gold "`t" e.exp "`t" e.gems "`t" e.rare "`t" e.bpxp
                . "`t" e.timed "`t" e.ms "`t" e.best "`t" e.tgold "`n"
        }
        return RTrim(out, "`n")
    }

    ; Adds finished rounds to "Nexus Rewards\history.csv". If a program holds
    ; the file locked (Excel does while it's open), the rows wait in memory
    ; and are written at the next chance (next round, Reset, exit).
    LogPending() {
        pend := []
        for rd in this.roundLog
            if !rd.logged
                pend.Push(rd)
        if !pend.Length
            return true
        if !this.csvLog {                 ; off: these rounds are simply not saved
            for rd in pend
                rd.logged := true
            return true
        }
        f := this.rwDir "\history.csv"
        s := FileExist(f) ? "" : CsvRow(["Time", "Result", "Item", "Type", "Rarity", "Count"])
        for rd in pend {
            for r in rd.rewards {
                it := this.items.Has(r.id) ? this.items[r.id] : {name: "Item", type: "other"}
                cur := IsCurrency(it.type)
                name := (!cur && r.HasOwnProp("name") && r.name != "") ? r.name : it.name
                s .= CsvRow([rd.time, rd.title, name, it.type, (cur || it.type = "chest") ? "" : r.rarity, r.count])
            }
        }
        try {
            FileAppend(s, f, "UTF-8")
        } catch {
            this.ovNote := "history.csv is in use · saved later", this.ovNoteUntil := A_TickCount + 5000
            return false
        }
        for rd in pend
            rd.logged := true
        return true
    }

    ; Opens history.csv in its default program (1), or 0 if there's none yet
    OpenHistory() {
        this.LogPending()
        f := this.rwDir "\history.csv"
        if !FileExist(f)
            return 0
        SetTimer(ObjBindMethod(this, "OpenFile", f), -1)
        return 1
    }

    OpenFile(f) {
        try Run('"' f '"')
    }

    ; history.csv for the History page, oldest first (the last 10,000 rows):
    ; time <tab> result <tab> item <tab> type <tab> rarity <tab> count
    HistoryRows() {
        this.LogPending()
        f := this.rwDir "\history.csv"
        if !FileExist(f)
            return ""
        out := ""
        for row in CsvRead(f, 10000) {
            if (row.Length < 6 || row[1] = "Time" || !IsInteger(row[6]))
                continue
            Loop 5
                row[A_Index] := RegExReplace(row[A_Index], "[\t\r\n]", " ")
            out .= row[1] "`t" row[2] "`t" row[3] "`t" row[4] "`t" row[5] "`t" Integer(row[6]) "`n"
        }
        return RTrim(out, "`n")
    }

    ; ----- Perk collection and wishlist -----
    ; perks.ini [perks]: game perk name = times got | first time. The first
    ; start without the file fills it from history.csv.
    LoadPerks() {
        this.perks := Map(), this.perks.CaseSense := false
        f := this.rwDir "\perks.ini"
        if FileExist(f) {
            for p in GamePerks() {
                v := IniRead(f, "perks", p[1], "")
                if (RegExMatch(v, "^(\d+)\|(.*)$", &m) && m[1] > 0)
                    this.perks[p[1]] := {count: Integer(m[1]), first: m[2]}
            }
            return
        }
        h := this.rwDir "\history.csv"
        if FileExist(h) {
            for row in CsvRead(h) {
                if (row.Length < 6 || row[4] != "perk" || !IsInteger(row[6]))
                    continue
                name := GamePerkName(PerkName(row[3], row[5]))
                if (name = "")
                    continue
                if !this.perks.Has(name)
                    this.perks[name] := {count: 0, first: row[1]}
                e := this.perks[name]
                e.count += Integer(row[6])
                if (StrCompare(row[1], e.first) < 0)
                    e.first := row[1]
            }
        }
        try {
            DirCreate(this.rwDir)
            IniWrite(NexusVersion, f, "meta", "made")       ; the import runs once
            for name, e in this.perks
                IniWrite(e.count "|" e.first, f, "perks", name)
        }
    }

    ; A perk's name was read: count it, and alert if it's on the wishlist.
    ; Each reward counts once (r.got), names that aren't a game perk don't count.
    PerkGot(r) {
        if (r.HasOwnProp("got") || !this.items.Has(r.id) || this.items[r.id].type != "perk")
            return
        name := GamePerkName(r.name)
        if (name = "")
            return
        r.got := true
        isNew := !this.perks.Has(name)
        if isNew
            this.perks[name] := {count: 0, first: FormatTime(, "yyyy-MM-dd HH:mm:ss")}
        e := this.perks[name]
        e.count += r.count
        try IniWrite(e.count "|" e.first, this.rwDir "\perks.ini", "perks", name)
        if this.wishlist.Has(name) {
            if this.wishAlert
                this.Cue("wish", true)
            this.ovNote := "Wishlist drop  ·  " name, this.ovNoteUntil := A_TickCount + 8000
            try this.wnd.toast("Wishlist drop · " name)
        } else if isNew {
            this.ovNote := "New perk  ·  " name, this.ovNoteUntil := A_TickCount + 6000
        }
        try this.wnd.onPerks()
    }

    ; Every game perk for the Perks page: name <tab> rarity <tab> times got <tab> first time <tab> wishlisted
    PerkList() {
        out := ""
        for p in GamePerks() {
            e := this.perks.Has(p[1]) ? this.perks[p[1]] : {count: 0, first: ""}
            out .= p[1] "`t" p[2] "`t" e.count "`t" e.first "`t" (this.wishlist.Has(p[1]) ? 1 : 0) "`n"
        }
        return RTrim(out, "`n")
    }

    ; Puts a perk on the wishlist (on = 1) or takes it off. 1 = done, 0 = not a game perk.
    SetWish(name, on) {
        if ((name := GamePerkName(name)) = "")
            return 0
        if on
            this.wishlist[name] := 1
        else if this.wishlist.Has(name)
            this.wishlist.Delete(name)
        names := []
        for n in this.wishlist
            names.Push(n)
        IniWrite(JoinList(names), this.ini, "Nexus", "wishlist")
        return 1
    }

    ; ----- Battle pass -----
    ; Adds Battle Pass XP read from a round; a full tier moves to the next one
    ; (the XP for a tier is assumed to stay the same until you type a new one).
    BpAdd(n) {
        if (this.bpMax <= 0 || n <= 0)
            return
        this.bpXp += n, ups := 0
        while (this.bpXp >= this.bpMax && ups < 100)
            this.bpXp -= this.bpMax, this.bpTier += 1, ups += 1
        IniWrite(this.bpTier, this.ini, "Nexus", "bpTier")
        IniWrite(this.bpXp, this.ini, "Nexus", "bpXp")
        if ups
            this.ovNote := "Battle pass  ·  tier " this.bpTier, this.ovNoteUntil := A_TickCount + 6000
    }

    ; From the game's battle pass screen: tier and "current / max" XP. 1 = saved, 0 = not valid.
    BpSet(tier, xp, need) {
        tier := Trim(tier), xp := Trim(xp), need := Trim(need)
        if !(IsInteger(tier) && IsInteger(xp) && IsInteger(need))
            return 0
        tier := Integer(tier), xp := Integer(xp), need := Integer(need)
        if (tier < 0 || tier > 9999 || need < 1 || need > 100000000 || xp < 0 || xp >= need)
            return 0
        this.bpTier := tier, this.bpXp := xp, this.bpMax := need
        IniWrite(tier, this.ini, "Nexus", "bpTier")
        IniWrite(xp, this.ini, "Nexus", "bpXp")
        IniWrite(need, this.ini, "Nexus", "bpMax")
        return 1
    }

    ; tier <tab> xp <tab> max (0 = not set) <tab> Battle Pass XP this session <tab> rounds this session
    BpInfo() {
        got := 0
        for rd in this.roundLog
            for r in rd.rewards
                if (this.items.Has(r.id) && this.items[r.id].type = "bpxp")
                    got += r.count
        return this.bpTier "`t" this.bpXp "`t" this.bpMax "`t" got "`t" this.roundLog.Length
    }

    ; Learned items for the Missions page: id <tab> name <tab> type <tab> icon
    ItemList() {
        out := ""
        for id, it in this.items
            out .= id "`t" it.name "`t" it.type "`t" this.IconData(id) "`n"
        return RTrim(out, "`n")
    }

    ResetSession() {
        this.LogPending()
        this.session := Map()
        this.rounds := 0
        this.roundLog := []
        this.trackStart := EpochMs()
        return 1
    }

    ; Sample overlay: gold, EXP, gems, battle pass XP if known, and two perks
    PreviewMission() {
        sample := [], perks := 0
        for id, it in this.items {
            if IsCurrency(it.type)
                sample.Push({id: id, rarity: "common", count: (it.type = "gold") ? 49694 : (it.type = "exp") ? 11664 : (it.type = "bpxp") ? 60 : 25})
            else if (it.type = "perk" && perks < 2 && RegExMatch(it.name, "i)(common|uncommon|rare|epic|legendary|mythic)", &m) && m[1] != "common")
                sample.Push({id: id, rarity: StrLower(m[1]), count: 1, name: perks++ ? "" : "Example Perk"})
            if (sample.Length >= 5)
                break
        }
        if !sample.Length
            sample.Push({id: 0, rarity: "rare", count: 1})
        this.ShowMissionOverlay("Preview", sample, true)
    }

    ; Mission Overlay: what you got, colored by type / rarity, for 8 seconds.
    ; refresh = update it (a perk name was just read) without fading in again.
    ShowMissionOverlay(title, rewards, preview := false, refresh := false) {
        merged := Map(), order := []                       ; the same item twice -> one row
        for r in rewards {
            name := r.HasOwnProp("name") ? r.name : ""
            k := r.id "|" r.rarity "|" name
            if merged.Has(k)
                merged[k].count += r.count
            else
                merged[k] := {id: r.id, rarity: r.rarity, count: r.count, name: name}, order.Push(k)
        }
        rows := [], unnamed := false
        for k in order {
            r := merged[k]
            v := this.ItemView(r.id, r.rarity, r.count, r.name)
            if (!v.cur && !InStr("," this.rarShow ",", "," r.rarity ","))
                continue                                   ; rarity filtered out
            if (!v.cur && !v.named)
                unnamed := true
            rows.Push(v)
        }
        if !rows.Length
            return
        fade := !(refresh && this.mov)
        this.movGen += 1
        if this.mov
            try this.mov.Destroy()
        s := A_ScreenDPI / 96
        P(n) => Round(n * s)
        g := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000020", "Nexus Mission Overlay")
        g.BackColor := "15131F"
        g.MarginX := 0
        g.MarginY := 0
        g.SetFont("s7 bold c" this.accent, "Segoe UI")
        g.Add("Text", "x" P(14) " y" P(9) " w" P(272), "NEXUS  ·  " StrUpper(title))
        y := 30
        for v in rows {
            if FileExist(v.icon)
                g.Add("Picture", "x" P(12) " y" P(y) " w" P(28) " h" P(28), v.icon)
            g.SetFont("s9 bold c" v.color, "Segoe UI")
            g.Add("Text", "x" P(48) " y" P(y + 5) " w" P(186), v.label)
            g.SetFont("s9 bold cF2F0FF", "Segoe UI")
            g.Add("Text", "x" P(234) " y" P(y + 5) " w" P(52) " Right", v.amount)
            y += 34
        }
        if unnamed {
            g.SetFont("s8 norm cA09CB8", "Segoe UI")
            g.Add("Text", "x" P(14) " y" P(y + 1) " w" P(272), "Rest your mouse on a perk to see its name")
            y += 20
        }
        g.Show("Hide w" P(298) " h" P(y + 6))
        DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", g.Hwnd, "UInt", 33, "Int*", 2, "UInt", 4)
        WinSetTransparent(fade ? 0 : 240, g)
        this.mov := g
        WinGetPos(, , &ow, &oh, g)
        shift := 0
        if (this.missionPos = this.overlayPos && this.ovShown) {
            WinGetPos(, , , &sh, this.ov)
            shift := sh + 8                                 ; stack under the status overlay
        }
        xy := this.CornerXY(this.missionPos, ow, oh, RobloxActive(), shift)
        g.Show("NoActivate x" xy[1] " y" xy[2])
        if fade {
            Loop 8 {
                WinSetTransparent(Round(240 * A_Index / 8), g)
                Sleep(20)
            }
        }
        SetTimer(ObjBindMethod(this, "MissionHide", this.movGen), preview ? -5000 : -8000)
    }

    MissionHide(gen) {
        if (gen != this.movGen || !this.mov)
            return
        g := this.mov
        Loop 8 {
            try WinSetTransparent(Round(240 * (8 - A_Index) / 8), g)
            Sleep(25)
        }
        if (gen = this.movGen) {
            try g.Destroy()
            this.mov := 0
        }
    }

    ; ----- Updates -----
    ; Every 3 s: was this file saved with a new NexusVersion? Then it is
    ; checked for errors and you're asked: Yes / No / Remind me later.
    UpdateTick() {
        if (!this.autoUpdate || A_IsCompiled || this.upGui || A_TickCount < this.upSnooze)
            return
        st := FileStamp(this.selfPath)
        if (st = "" || st = this.selfStamp)
            return
        if (st != this.pendStamp) {          ; maybe still being saved: look again next time
            this.pendStamp := st
            return
        }
        if (st = this.badStamp)
            return
        ver := FileVersion(this.selfPath)
        newer := false
        try newer := VerCompare(ver, NexusVersion) > 0
        if (!newer || ver = this.upSkip) {
            this.selfStamp := st             ; nothing new to offer
            return
        }
        if this.UpdateBusy()
            return
        if (ValidateScript(this.selfPath) != "") {
            this.badStamp := st              ; has an error: wait for the next save
            return
        }
        this.AskUpdate(ver, st)
    }

    ; In the middle of something that a reload would cut off
    UpdateBusy() => this.hooked || this.keyHeld || this.switchHeld || this.remapHeld.Count > 0
        || this.chordHeld.Count > 0 || this.capturing || this.rwBusy || this.busy || this.showing

    ; The update alert. It never takes focus from the game, even when clicked.
    ; src = file (this file was saved with a new version) or github (downloaded)
    AskUpdate(ver, st, src := "file") {
        this.upVer := ver, this.upStamp := st, this.upSrc := src
        this.upGen += 1
        s := A_ScreenDPI / 96
        P(n) => Round(n * s)
        g := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000000", "Nexus Update")
        g.BackColor := "15131F"
        g.MarginX := 0
        g.MarginY := 0
        g.SetFont("s7 bold c" this.accent, "Segoe UI")
        g.Add("Text", "x" P(18) " y" P(14) " w" P(364), "NEXUS  ·  UPDATE")
        g.SetFont("s11 bold cF2F0FF", "Segoe UI")
        g.Add("Text", "x" P(18) " y" P(31) " w" P(364), "New update would you like to download now?")
        g.SetFont("s8 norm cA09CB8", "Segoe UI")
        g.Add("Text", "x" P(18) " y" P(57) " w" P(364), "v" NexusVersion "  →  v" ver (src = "github" ? "  from GitHub" : "")
            . "   ·   your settings and session carry over")
        rgb := Integer("0x" this.accent)
        light := (((rgb >> 16) & 255) * 0.3 + ((rgb >> 8) & 255) * 0.59 + (rgb & 255) * 0.11) > 165
        Btn(x, w, label, bg, fg, answer) {
            g.SetFont("s9 bold c" fg, "Segoe UI")
            b := g.Add("Text", "x" P(x) " y" P(84) " w" P(w) " h" P(32) " Center 0x200 Background" bg, label)
            ; closes once the button is let go, so the release doesn't land in the game
            b.OnEvent("Click", (*) => (KeyWait("LButton", "T2"), this.UpdateAnswer(answer)))
        }
        Btn(18, 92, "Yes", this.accent, light ? "15131F" : "FFFFFF", "yes")
        Btn(118, 92, "No", "2A2740", "F2F0FF", "no")
        Btn(218, 164, "Remind me later", "2A2740", "F2F0FF", "later")
        g.Show("Hide w" P(400) " h" P(134))
        DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", g.Hwnd, "UInt", 33, "Int*", 2, "UInt", 4)
        WinSetTransparent(0, g)
        this.upGui := g
        xy := this.UpdateXY(P(400))
        g.Show("NoActivate x" xy[1] " y" xy[2])
        Loop 8 {
            WinSetTransparent(Round(250 * A_Index / 8), g)
            Sleep(20)
        }
        this.Cue("update")
        SetTimer(ObjBindMethod(this, "UpdateTimeout", this.upGen), -120000)
    }

    ; Top middle of the game window (or of the screen)
    UpdateXY(w) {
        if RobloxActive() {
            WinGetClientPos(&x, &y, &cw, &ch, "A")
            return [x + (cw - w) // 2, y + Round(70 * A_ScreenDPI / 96)]
        }
        MonitorGetWorkArea(MonitorGetPrimary(), &l, &t, &r, &b)
        return [l + (r - l - w) // 2, t + 40]
    }

    ; Not answered in 2 minutes: same as Remind me later
    UpdateTimeout(gen) {
        if (gen = this.upGen && this.upGui)
            this.UpdateAnswer("later")
    }

    UpdateAnswer(answer) {
        if !this.upGui
            return
        g := this.upGui
        this.upGui := 0
        try g.Destroy()
        if (answer = "yes") {
            this.ovNote := "Updating to v" this.upVer, this.ovNoteUntil := A_TickCount + 8000
            if (this.upSrc = "github")
                this.GhInstall()
            else
                this.ApplyUpdate()
        } else if (answer = "no") {
            this.upSkip := this.upVer            ; don't ask again for this version
            if (this.upSrc = "file")
                this.selfStamp := this.upStamp
        } else {
            this.upSnooze := A_TickCount + 30 * 60000
        }
    }

    ; Reloads with the new file once nothing is going on (the reward screen
    ; is finished, no keys held), keeping macro, window, chat and session state
    ApplyUpdate() {
        if (this.rwScreen || this.UpdateBusy()) {
            SetTimer(ObjBindMethod(this, "ApplyUpdate"), -1000)
            return
        }
        if (ValidateScript(this.selfPath) != "") {   ; changed again and now broken
            this.ovNote := "Update has an error, not installed", this.ovNoteUntil := A_TickCount + 6000
            this.badStamp := FileStamp(this.selfPath)
            return
        }
        this.SaveResume()
        this.Restart()
    }

    Restart() => Reload()

    ; ----- Updates from GitHub -----
    ; 20 s after start, then every 6 hours (and when you click Check now):
    ; asks GitHub for NexusRepo's newest release. A newer version is
    ; downloaded to the temp folder, must be a Nexus file of that version
    ; without errors, and is then offered with the update alert.
    GhAuto() {
        SetTimer(ObjBindMethod(this, "GhAuto"), -6 * 3600000)
        if this.ghUpdate
            this.GhCheck(false)
    }

    ; 1 = started, 0 = already checking (or a compiled copy, which can't update itself)
    GhCheck(manual := false) {
        if (A_IsCompiled || this.gh.busy)
            return 0
        this.gh.busy := true, this.gh.manual := manual
        this.GhState("Checking GitHub...")
        NexusHttp("https://api.github.com/repos/" NexusRepo "/releases/latest", "", ObjBindMethod(this, "GhRelease"))
        return 1
    }

    GhRelease(status, body) {
        if (status != 200) {
            this.GhDone((status = 404) ? "No release on GitHub yet" : "Couldn't reach GitHub" (status ? " (" status ")" : ""))
            return
        }
        if !RegExMatch(body, '"tag_name"\s*:\s*"([A-Za-z0-9._\-]+)"', &m) {
            this.GhDone("GitHub's answer has no usable release")
            return
        }
        tag := m[1], ver := RegExReplace(tag, "^[vV]")
        if !RegExMatch(ver, "^\d+(\.\d+){0,3}$") {
            this.GhDone("The newest release (" tag ") has no version number")
            return
        }
        newer := false
        try newer := VerCompare(ver, NexusVersion) > 0
        if !newer {
            this.GhDone("Up to date  ·  v" NexusVersion " is the newest")
            return
        }
        if (!this.gh.manual && (ver = this.upSkip || A_TickCount < this.upSnooze || this.upGui)) {
            this.GhDone("v" ver " is on GitHub (Check now to get it)")
            return
        }
        dir := A_Temp "\Nexus Update"
        try DirCreate(dir)
        file := dir "\AOTR ODM Macro v" ver ".ahk"
        try FileDelete(file)
        this.gh.ver := ver, this.gh.tag := tag, this.gh.file := file
        this.GhState("Downloading v" ver "...")
        NexusHttp("https://raw.githubusercontent.com/" NexusRepo "/" tag "/AOTR%20ODM%20Macro.ahk", file, ObjBindMethod(this, "GhFile"))
    }

    GhFile(status, *) {
        f := this.gh.file, ver := this.gh.ver
        if (status != 200 || !FileExist(f)) {
            this.GhDone("Download of v" ver " failed" (status ? " (" status ")" : ""))
            return
        }
        txt := ""
        try txt := FileRead(f, "UTF-8")
        if (StrLen(txt) < 50000 || FileVersion(f) != ver || !InStr(txt, "`nclass Nexus {")) {
            this.GhDone("The download isn't a Nexus v" ver " file, not offered")
            return
        }
        if (ValidateScript(f) != "") {
            this.GhDone("v" ver " from GitHub has an error, not offered")
            return
        }
        if this.upGui {                           ; another update alert is open
            this.GhDone("v" ver " is ready (answer the open update alert first)")
            return
        }
        this.GhDone("v" ver " is ready to install")
        this.AskUpdate(ver, "", "github")
    }

    ; Yes on a GitHub update: the current file goes to "Nexus Backups", the
    ; download takes its place, and Nexus restarts into it.
    GhInstall() {
        f := this.gh.file
        if (!FileExist(f) || FileVersion(f) != this.upVer) {
            this.ovNote := "Update file is gone  ·  check again", this.ovNoteUntil := A_TickCount + 6000
            return
        }
        SplitPath(this.selfPath, , , , &stem)
        try {
            DirCreate(A_ScriptDir "\Nexus Backups")
            FileCopy(this.selfPath, A_ScriptDir "\Nexus Backups\" stem " v" NexusVersion ".ahk", true)
            FileCopy(f, this.selfPath, true)
        } catch as err {
            this.ovNote := "Couldn't install the update: " err.Message, this.ovNoteUntil := A_TickCount + 8000
            return
        }
        this.selfStamp := FileStamp(this.selfPath)   ; not offered again as a file update
        this.ApplyUpdate()
    }

    GhState(msg) {
        this.gh.state := msg
        try this.wnd.onGh(msg, this.gh.manual ? 1 : 0)
    }

    GhDone(msg) {
        this.gh.busy := false
        this.GhState(msg)
    }

    ; Line 1: state. Then session totals (id <tab> rarity <tab> count <tab> name),
    ; then the round log: "R" lines (time, title, tick, round ms), each followed
    ; by its "W" rewards. (Older copies of Nexus skip the R / W lines.)
    SaveResume() {
        this.LogPending()
        s := A_TickCount "|" (this.macroOn ? 1 : 0) "|" (this.visible ? 1 : 0) "|" this.rounds "|" this.sessionStart "|" (this.chatting ? 1 : 0) "|" this.trackStart
        for key, e in this.session
            s .= "`n" e.id "`t" e.rarity "`t" e.count "`t" e.name
        for rd in this.roundLog {
            s .= "`nR`t" rd.time "`t" rd.title "`t" (rd.HasOwnProp("tick") ? rd.tick : 0) "`t" (rd.HasOwnProp("dur") ? rd.dur : 0)
            for r in rd.rewards
                s .= "`nW`t" r.id "`t" r.rarity "`t" r.count "`t" (r.HasOwnProp("name") ? r.name : "")
        }
        f := this.rwDir "\resume.tmp"
        try FileDelete(f)
        FileAppend(s, f, "UTF-8")
    }

    ; Reads (and removes) what the previous copy saved just before reloading.
    ; Returns {macro, visible, chat} or 0 if this is a normal start.
    Resume() {
        f := this.rwDir "\resume.tmp"
        if !FileExist(f)
            return 0
        txt := ""
        try txt := FileRead(f, "UTF-8")
        try FileDelete(f)
        lines := StrSplit(txt, "`n", "`r")
        h := StrSplit(lines[1], "|")
        if (h.Length < 6 || !IsInteger(h[1]) || A_TickCount < h[1] || A_TickCount - h[1] > 60000)
            return 0
        this.rounds := Integer(h[4])
        if IsInteger(h[5])
            this.sessionStart := Integer(h[5])
        this.trackStart := this.sessionStart
        if (h.Length >= 7 && IsInteger(h[7]))
            this.trackStart := Integer(h[7])
        rd := 0
        Loop lines.Length - 1 {
            p := StrSplit(lines[A_Index + 1], "`t")
            if (p.Length >= 3 && p[1] == "R") {
                ; logged: it was saved before the reload
                rd := {time: p[2], title: p[3], rewards: [], logged: true
                    , tick: (p.Length >= 4 && IsInteger(p[4])) ? Integer(p[4]) : 0
                    , dur: (p.Length >= 5 && IsInteger(p[5])) ? Integer(p[5]) : 0}
                this.roundLog.Push(rd)
                continue
            }
            if (p.Length >= 5 && p[1] == "W") {
                if (IsObject(rd) && IsInteger(p[2]) && IsInteger(p[4]))
                    rd.rewards.Push({id: Integer(p[2]), rarity: p[3], count: Integer(p[4])
                        , name: this.CanonName(Integer(p[2]), p[3], p[5])})
                continue
            }
            if (p.Length < 4 || !IsInteger(p[1]) || !IsInteger(p[3]))
                continue
            ; names read by an older copy get the game's spelling; two spellings of one perk add up
            name := this.CanonName(Integer(p[1]), p[2], p[4])
            key := p[1] "|" p[2] "|" name
            if this.session.Has(key)
                this.session[key].count += Integer(p[3])
            else
                this.session[key] := {id: Integer(p[1]), rarity: p[2], count: Integer(p[3]), name: name}
        }
        return {macro: h[2] = 1, visible: h[3] = 1, chat: h[6] = 1}
    }

    ToggleVisible(*) {
        if this.busy
            return
        this.busy := true
        try {
            if this.visible
                this.HideUI()
            else
                this.ShowUI()
        }
        this.busy := false
    }

    ; activate = false: show it without taking focus (after an update, in game)
    ShowUI(activate := true) {
        id := "ahk_id " this.gui.Hwnd
        WinSetTransparent(0, id)
        ; The weather animation must be stopped while the window is being
        ; shown: the IE engine freezes otherwise (it is restarted below).
        this.showing := true
        try this.wnd.fxStop()
        if (WinGetMinMax(id) = -1)
            DllCall("ShowWindow", "Ptr", this.gui.Hwnd, "Int", activate ? 9 : 4)   ; SW_RESTORE / SW_SHOWNOACTIVATE
        else
            DllCall("ShowWindow", "Ptr", this.gui.Hwnd, "Int", activate ? 5 : 8)   ; SW_SHOW / SW_SHOWNA
        if activate
            try WinActivate(id)
        if !this.shown {
            this.shown := true
            try this.wnd.fit()
        }
        try this.wnd.fxStart()
        this.showing := false
        this.visible := true
        this.Fade(0, this.Alpha())
    }

    HideUI() {
        this.Fade(this.Alpha(), 0)
        try this.wnd.fxStop()
        this.gui.Hide()
        this.visible := false
    }

    MinimizeUI() {
        try this.wnd.fxStop()
        this.gui.Minimize()
    }

    ; Restarts the weather when the window comes back from the taskbar
    OnSize(guiObj, minMax, *) {
        if (minMax != -1 && this.visible && !this.showing)
            try this.wnd.fxStart()
    }

    Fade(from, to, ms := 170) {
        id := "ahk_id " this.gui.Hwnd
        steps := 10
        Loop steps {
            t := 1 - (1 - A_Index / steps) ** 3
            WinSetTransparent(Round(from + (to - from) * t), id)
            Sleep(ms // steps)
        }
        if (to >= 255)
            WinSetTransparent("Off", id)
    }

    Alpha() => Round(Max(50, Min(100, this.opacity)) * 2.55)

    ApplyOpacity() {
        if !this.visible
            return
        a := this.Alpha()
        WinSetTransparent(a >= 255 ? "Off" : a, "ahk_id " this.gui.Hwnd)
    }

    ; Tints the Windows 11 window border (and the overlay) with the theme's accent
    SetAccent(hex) {
        hex := LTrim(hex, "#")
        if !RegExMatch(hex, "^[0-9a-fA-F]{6}$")
            return
        this.accent := hex
        rgb := Integer("0x" hex)
        bgr := ((rgb & 0xFF) << 16) | (rgb & 0xFF00) | ((rgb >> 16) & 0xFF)
        DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", this.gui.Hwnd, "UInt", 34, "UInt*", bgr, "UInt", 4)
    }

    ToggleMacro() {
        this.macroOn := !this.macroOn
        if !this.macroOn {
            this.ReleaseAll()
            if this.chatting
                this.ChatClose()
        }
        this.Cue(this.macroOn ? "on" : "off")
        return this.macroOn ? 1 : 0
    }

    Quit() {
        if this.visible
            this.Fade(this.Alpha(), 0)
        ExitApp()
    }
}

; Downloads a URL without blocking Nexus: the request runs in the background
; and is looked at every 200 ms (given up after 30 s). Then done(status, text)
; runs: status 0 = failed. With saveTo, the bytes go to that file (text "").
class NexusHttp {
    __New(url, saveTo, done) {
        this.saveTo := saveTo, this.done := done, this.start := A_TickCount
        this.fn := ObjBindMethod(this, "Poll")
        try {
            this.req := ComObject("WinHttp.WinHttpRequest.5.1")
            this.req.Open("GET", url, true)
            this.req.SetRequestHeader("User-Agent", "Nexus-macro")
            if InStr(url, "//api.github.com/")
                this.req.SetRequestHeader("Accept", "application/vnd.github+json")
            this.req.Send()
        } catch {
            this.req := 0, this.fn := 0
            SetTimer(() => done(0, ""), -1)
            return
        }
        SetTimer(this.fn, 200)
    }

    Poll() {
        fin := false
        try fin := this.req.WaitForResponse(0)
        catch {
            this.Finish(0, "")
            return
        }
        if !fin {
            if (A_TickCount - this.start > 30000) {
                try this.req.Abort()
                this.Finish(0, "")
            }
            return
        }
        status := 0, body := ""
        try status := this.req.Status
        if (status = 200) {
            if (this.saveTo != "") {
                try {
                    st := ComObject("ADODB.Stream")
                    st.Type := 1                       ; binary: the file's exact bytes
                    st.Open()
                    st.Write(this.req.ResponseBody)
                    st.SaveToFile(this.saveTo, 2)      ; 2 = overwrite
                    st.Close()
                } catch {
                    status := 0
                }
            } else {
                try body := this.req.ResponseText
                catch
                    status := 0
            }
        }
        this.Finish(status, body)
    }

    Finish(status, body) {
        SetTimer(this.fn, 0)
        this.fn := 0, this.req := 0            ; ends the self-reference so it can be freed
        done := this.done
        done(status, body)
    }
}

; Methods the page's JavaScript can call, as ahk.Name(...)
class NexusBridge {
    __New(app) {
        this.app := app
    }
    LoadSetting(key, def) => this.app.Load(key, def)
    SaveSetting(key, value) => this.app.Save(key, value)
    SetOpacity(value) {
        this.app.opacity := NumOr(value, 100)
        this.app.ApplyOpacity()
        return 1
    }
    SetAccent(hex) => this.app.SetAccent(hex)
    Drag() {
        DllCall("ReleaseCapture")
        PostMessage(0xA1, 2, 0, , "ahk_id " this.app.gui.Hwnd)
        return 1
    }
    Minimize() => SetTimer(ObjBindMethod(this.app, "MinimizeUI"), -1)
    Close() => SetTimer(ObjBindMethod(this.app, "Quit"), -1)
    StartBind(which := "toggle") {
        app := this.app
        which := String(which)
        SetTimer(() => app.CaptureKey(which), -1)
        return 1
    }
    ToggleMacro() => this.app.ToggleMacro()
    SetRemaps(str) => this.app.ApplyRemaps(String(str))
    SetChords(str) => this.app.ApplyChords(String(str))
    ProfileList() => this.app.Load("profiles", "")
    ProfileGet(name, key) => IniRead(this.app.ini, "Profile " CleanName(String(name)), String(key), "")
    ProfileSave(name) => this.app.ProfileSave(String(name))
    ProfileLoad(name) => this.app.ProfileLoad(String(name))
    ProfileDelete(name) => this.app.ProfileDelete(String(name))
    SessionList() => this.app.SessionList()
    SessionRounds() => this.app.rounds
    TitleList() => this.app.TitleList()
    TrackStart() => String(this.app.trackStart)
    OpenHistory() => this.app.OpenHistory()
    ItemList() => this.app.ItemList()
    SetItem(id, name, type) => this.app.SetItem(String(id), String(name), String(type))
    ResetSession() => this.app.ResetSession()
    PreviewMission() => SetTimer(ObjBindMethod(this.app, "PreviewMission"), -1)
    Version() => NexusVersion
    SessionStart() => String(this.app.sessionStart)
    ProfileCode(name) => this.app.ProfileCode(String(name))
    ProfileImport(code) => this.app.ProfileImport(String(code))
    PerkList() => this.app.PerkList()
    SetWish(name, on) => this.app.SetWish(String(name), on = 1)
    HistoryRows() => this.app.HistoryRows()
    BpInfo() => this.app.BpInfo()
    BpSet(tier, xp, need) => this.app.BpSet(String(tier), String(xp), String(need))
    GhCheck() => this.app.GhCheck(true)
    GhState() => this.app.gh.state
    Repo() => NexusRepo
}

NumOr(v, def) => IsNumber(v) ? Integer(v) : def

; ----- Update helpers -----
; Changes whenever the file is saved (last write time to 0.1 µs, and size)
FileStamp(path) {
    fad := Buffer(36, 0)     ; WIN32_FILE_ATTRIBUTE_DATA
    if !DllCall("GetFileAttributesExW", "WStr", path, "Int", 0, "Ptr", fad)
        return ""
    return NumGet(fad, 20, "Int64") "|" NumGet(fad, 28, "UInt") "|" NumGet(fad, 32, "UInt")
}

; The NexusVersion written in a script file ("" if none)
FileVersion(path) {
    try txt := FileRead(path, "UTF-8")
    catch
        return ""
    return RegExMatch(txt, 'm)^NexusVersion := "([^"]+)"', &m) ? m[1] : ""
}

; Checks a script for errors without running it: "" if fine, else the error.
; Never shows a message box: errors are read from the checker's output,
; warnings are turned off, and a checker that hangs is stopped after 10 s.
ValidateScript(path) {
    wrap := A_Temp "\nexus_validate_" DllCall("GetCurrentProcessId") ".ahk"
    try FileDelete(wrap)
    try FileAppend("#Warn All, Off`n#Include " path "`n", wrap, "UTF-8")
    catch
        return "can't write " wrap
    try {
        ex := ComObject("WScript.Shell").Exec('"' A_AhkPath '" /ErrorStdOut /Validate "' wrap '"')
    } catch as err {
        try FileDelete(wrap)
        return "can't run the checker: " err.Message
    }
    start := A_TickCount
    while (ex.Status = 0 && A_TickCount - start < 10000)
        Sleep(50)
    if (ex.Status = 0) {
        try ex.Terminate()
        try FileDelete(wrap)
        return "the check took too long"
    }
    msg := ""
    try msg := Trim(ex.StdErr.ReadAll() ex.StdOut.ReadAll(), " `t`r`n")
    code := ex.ExitCode
    try FileDelete(wrap)
    return (code = 0) ? "" : (msg != "" ? msg : "error " code)
}

; Milliseconds since 1970 (UTC), the same clock JavaScript uses
EpochMs() => DateDiff(A_NowUTC, "19700101000000", "Seconds") * 1000 + A_MSec

; Roblox from roblox.com, or the Microsoft Store version
RobloxActive() => WinActive("ahk_exe RobloxPlayerBeta.exe") || WinActive("ahk_exe Windows10Universal.exe")

HookName(side) => (side = "left") ? "Left Hook" : (side = "right") ? "Right Hook" : "Double Hook"

; How a key is shown on the overlay ("RButton" -> "Right click")
KeyLabel(k) => (k = "RButton") ? "Right click" : (k = "MButton") ? "Middle click" : (k = "LButton") ? "Left click" : StrUpper(k)

; Short form for the held keys line ("LButton" -> "LMB", "q" -> "Q")
KeyShort(k) => (k = "LButton") ? "LMB" : (k = "RButton") ? "RMB" : (k = "MButton") ? "MMB" : (StrLen(k) = 1) ? StrUpper(k) : k

; Profile names: letters, numbers, spaces, _ and -, up to 20 characters
CleanName(s) => SubStr(Trim(RegExReplace(s, "[^A-Za-z0-9 _\-]")), 1, 20)

JoinList(arr, sep := "|") {
    s := ""
    for v in arr
        s .= (s = "" ? "" : sep) v
    return s
}

; One CSV line. Text a spreadsheet would run as a formula (= + - @ at the
; start, possible in OCR'd names) gets a leading ' so it stays plain text.
CsvRow(fields) {
    s := ""
    for v in fields {
        v := String(v)
        if RegExMatch(v, "^[=+\-@]")
            v := "'" v
        if RegExMatch(v, '[",\r\n]')
            v := '"' StrReplace(v, '"', '""') '"'
        s .= (A_Index = 1 ? "" : ",") v
    }
    return s "`r`n"
}

; The fields of a CSV file, row by row (only the last maxRows rows if maxRows
; is set). Undoes CsvRow: quotes, "" inside quotes, the ' before = + - @.
CsvRead(path, maxRows := 0) {
    txt := ""
    try txt := FileRead(path, "UTF-8")
    rows := StrSplit(RTrim(txt, "`r`n"), "`n", "`r")
    first := (maxRows && rows.Length > maxRows) ? rows.Length - maxRows + 1 : 1
    out := []
    Loop rows.Length - first + 1 {
        ln := rows[first + A_Index - 1]
        if (ln != "")
            out.Push(CsvFields(ln))
    }
    return out
}

CsvFields(ln) {
    out := []
    if !InStr(ln, '"') {                   ; most rows: nothing quoted
        for v in StrSplit(ln, ",")
            out.Push(CsvPlain(v))
        return out
    }
    f := "", q := false, i := 1, n := StrLen(ln)
    while (i <= n) {
        c := SubStr(ln, i, 1)
        if q {
            if (c = '"') {
                if (SubStr(ln, i + 1, 1) = '"')
                    f .= '"', i += 1
                else
                    q := false
            } else {
                f .= c
            }
        } else if (c = '"') {
            q := true
        } else if (c = ",") {
            out.Push(CsvPlain(f)), f := ""
        } else {
            f .= c
        }
        i += 1
    }
    out.Push(CsvPlain(f))
    return out
}

CsvPlain(v) => RegExMatch(v, "^'[=+\-@]") ? SubStr(v, 2) : v

; ----- Profile share codes -----
; The settings a profile (and its share code) holds
ProfileKeys() => ["hookKey", "hookSide", "hookMode", "switchKey", "remaps", "chords", "hookLeftKey", "hookRightKey"]

; A key name AutoHotkey knows ("q", "Space", "XButton2"), short, without the
; characters remap / chord lists use to separate keys
ValidKeyName(k) => (k != "" && StrLen(k) <= 20 && !RegExMatch(k, "[\s|>+]") && (GetKeyVK(k) || GetKeySC(k))) ? true : false

; A game key for the hook (lowercase if it's one letter), or def if k can't be one
HookGameKey(k, def) {
    k := Trim(k)
    if (StrLen(k) = 1)
        k := StrLower(k)
    return (ValidKeyName(k) && k != "F12" && k != "Escape") ? k : def
}

; Keeps the well-formed entries of a shared "from>k1+k2|..." list: real key
; names, at most maxN entries with maxKeys game keys each. (Loading the
; profile checks them again against the keys Nexus already uses.)
CleanBindList(s, maxN, maxKeys) {
    out := []
    for part in StrSplit(s, "|") {
        p := StrSplit(part, ">")
        if (p.Length != 2 || out.Length >= maxN || !ValidKeyName(Trim(p[1])))
            continue
        keys := []
        for k in StrSplit(p[2], "+") {
            k := Trim(k)
            if (ValidKeyName(k) && keys.Length < maxKeys)
                keys.Push(k)
        }
        if keys.Length
            out.Push(Trim(p[1]) ">" JoinList(keys, "+"))
    }
    return JoinList(out)
}

; A share code's profile as a Map (name + ProfileKeys), every value checked,
; or 0 if the code isn't a Nexus share code
ParseShareCode(code) {
    code := RegExReplace(code, "\s")
    if !RegExMatch(code, "i)^NEXUS1-([A-Za-z0-9_\-]{8,3000})$", &m)
        return 0
    txt := B64UrlDecode(m[1])
    if (txt = "")
        return 0
    p := Map(), p.CaseSense := false
    for ln in StrSplit(txt, "`n", "`r")
        if (i := InStr(ln, "="))
            p[SubStr(ln, 1, i - 1)] := SubStr(ln, i + 1)
    Get(k) => p.Has(k) ? Trim(p[k]) : ""
    if !ValidKeyName(Get("hookKey"))
        return 0
    out := Map(), out.CaseSense := false
    out["name"] := (n := CleanName(Get("name"))) != "" ? n : "Shared"
    out["hookKey"] := Get("hookKey")
    side := StrLower(Get("hookSide"))
    out["hookSide"] := (side = "left" || side = "right") ? side : "both"
    out["hookMode"] := (Get("hookMode") = "toggle") ? "toggle" : "hold"
    out["switchKey"] := ValidKeyName(Get("switchKey")) ? Get("switchKey") : ""
    out["remaps"] := CleanBindList(Get("remaps"), 8, 1)
    out["chords"] := CleanBindList(Get("chords"), 6, 4)
    out["hookLeftKey"] := HookGameKey(Get("hookLeftKey"), "q")
    out["hookRightKey"] := HookGameKey(Get("hookRightKey"), "e")
    if (out["hookLeftKey"] = out["hookRightKey"])
        out["hookLeftKey"] := "q", out["hookRightKey"] := "e"
    return out
}

; Text as URL-safe base64 of its UTF-8 bytes (A-Z a-z 0-9 - _, no padding)
B64Url(s) {
    size := StrPut(s, "UTF-8") - 1
    if (size <= 0)
        return ""
    buf := Buffer(size + 1)
    StrPut(s, buf, "UTF-8")
    n := 0
    DllCall("crypt32\CryptBinaryToStringW", "Ptr", buf, "UInt", size, "UInt", 0x40000001, "Ptr", 0, "UInt*", &n)
    out := Buffer(n * 2)
    DllCall("crypt32\CryptBinaryToStringW", "Ptr", buf, "UInt", size, "UInt", 0x40000001, "Ptr", out, "UInt*", &n)
    return RTrim(StrReplace(StrReplace(StrGet(out, "UTF-16"), "+", "-"), "/", "_"), "=")
}

; Back from B64Url: the text, or "" if t isn't valid base64
B64UrlDecode(t) {
    t := StrReplace(StrReplace(t, "-", "+"), "_", "/")
    while Mod(StrLen(t), 4)
        t .= "="
    n := 0
    if (!DllCall("crypt32\CryptStringToBinaryW", "Str", t, "UInt", 0, "UInt", 1, "Ptr", 0, "UInt*", &n, "Ptr", 0, "Ptr", 0) || !n)
        return ""
    buf := Buffer(n)
    if !DllCall("crypt32\CryptStringToBinaryW", "Str", t, "UInt", 0, "UInt", 1, "Ptr", buf, "UInt*", &n, "Ptr", 0, "Ptr", 0)
        return ""
    return StrGet(buf, n, "UTF-8")
}

; True if arr has v (any letter case)
ListHas(arr, v) {
    for x in arr
        if (x = v)
            return true
    return false
}

; Writes a short, soft tone (one or more notes) as a 16-bit mono WAV file
WriteTone(path, notes, vol) {
    rate := 22050
    total := 0
    for n in notes
        total += Round(rate * n[2] / 1000)
    buf := Buffer(44 + total * 2, 0)
    NumPut("UInt", 0x46464952, buf, 0)        ; "RIFF"
    NumPut("UInt", 36 + total * 2, buf, 4)
    NumPut("UInt", 0x45564157, buf, 8)        ; "WAVE"
    NumPut("UInt", 0x20746D66, buf, 12)       ; "fmt "
    NumPut("UInt", 16, buf, 16)
    NumPut("UShort", 1, buf, 20)              ; PCM
    NumPut("UShort", 1, buf, 22)              ; mono
    NumPut("UInt", rate, buf, 24)
    NumPut("UInt", rate * 2, buf, 28)
    NumPut("UShort", 2, buf, 32)
    NumPut("UShort", 16, buf, 34)
    NumPut("UInt", 0x61746164, buf, 36)       ; "data"
    NumPut("UInt", total * 2, buf, 40)
    off := 44
    amp := 0.32 * vol * 32767
    attack := rate * 0.004
    for n in notes {
        cnt := Round(rate * n[2] / 1000)
        w := 2 * 3.14159265 * n[1] / rate
        Loop cnt {
            i := A_Index - 1
            env := Min(1, i / attack) * Exp(-4.5 * i / cnt)
            NumPut("Short", Round((Sin(w * i) + 0.18 * Sin(2 * w * i)) * env * amp), buf, off)
            off += 2
        }
    }
    f := FileOpen(path, "w")
    f.RawWrite(buf)
    f.Close()
}

; ===================== REWARD READER (screen capture, OCR, slots) =====================
; Pixel buffers ("DIBs") are {p: pointer to 32-bit BGRA pixels, w, h} with rows top-down.

; Copies a screen rectangle into a new DIB, optionally scaled to dw x dh
DibFromScreen(x, y, w, h, dw := 0, dh := 0) {
    dw := dw || w, dh := dh || h
    sdc := DllCall("GetDC", "Ptr", 0, "Ptr")
    mdc := DllCall("CreateCompatibleDC", "Ptr", sdc, "Ptr")
    bi := Buffer(40, 0)
    NumPut("UInt", 40, bi, 0), NumPut("Int", dw, bi, 4), NumPut("Int", -dh, bi, 8)
    NumPut("UShort", 1, bi, 12), NumPut("UShort", 32, bi, 14)
    p := 0
    hbm := DllCall("CreateDIBSection", "Ptr", mdc, "Ptr", bi, "UInt", 0, "Ptr*", &p, "Ptr", 0, "UInt", 0, "Ptr")
    obm := DllCall("SelectObject", "Ptr", mdc, "Ptr", hbm, "Ptr")
    if (dw = w && dh = h) {
        DllCall("BitBlt", "Ptr", mdc, "Int", 0, "Int", 0, "Int", w, "Int", h, "Ptr", sdc, "Int", x, "Int", y, "UInt", 0x00CC0020)
    } else {
        DllCall("SetStretchBltMode", "Ptr", mdc, "Int", 4)
        DllCall("StretchBlt", "Ptr", mdc, "Int", 0, "Int", 0, "Int", dw, "Int", dh, "Ptr", sdc, "Int", x, "Int", y, "Int", w, "Int", h, "UInt", 0x00CC0020)
    }
    DllCall("SelectObject", "Ptr", mdc, "Ptr", obm)
    DllCall("DeleteDC", "Ptr", mdc)
    DllCall("ReleaseDC", "Ptr", 0, "Ptr", sdc)
    return Dib(p, dw, dh, hbm)
}

; A pixel buffer; its bitmap is freed when the last reference goes away
class Dib {
    __New(p, w, h, hbm) {
        this.p := p, this.w := w, this.h := h, this.hbm := hbm, this.ox := 0, this.oy := 0
    }
    __Delete() {
        if this.hbm
            DllCall("DeleteObject", "Ptr", this.hbm)
    }
}

; Scales part of a DIB into a new DIB (used to enlarge small numbers for OCR)
DibScale(src, x, y, w, h, dw, dh) {
    sdc := DllCall("CreateCompatibleDC", "Ptr", 0, "Ptr")
    osb := DllCall("SelectObject", "Ptr", sdc, "Ptr", src.hbm, "Ptr")
    mdc := DllCall("CreateCompatibleDC", "Ptr", 0, "Ptr")
    bi := Buffer(40, 0)
    NumPut("UInt", 40, bi, 0), NumPut("Int", dw, bi, 4), NumPut("Int", -dh, bi, 8)
    NumPut("UShort", 1, bi, 12), NumPut("UShort", 32, bi, 14)
    p := 0
    hbm := DllCall("CreateDIBSection", "Ptr", mdc, "Ptr", bi, "UInt", 0, "Ptr*", &p, "Ptr", 0, "UInt", 0, "Ptr")
    obm := DllCall("SelectObject", "Ptr", mdc, "Ptr", hbm, "Ptr")
    DllCall("SetStretchBltMode", "Ptr", mdc, "Int", 4)
    DllCall("StretchBlt", "Ptr", mdc, "Int", 0, "Int", 0, "Int", dw, "Int", dh, "Ptr", sdc, "Int", x, "Int", y, "Int", w, "Int", h, "UInt", 0x00CC0020)
    DllCall("SelectObject", "Ptr", mdc, "Ptr", obm)
    DllCall("SelectObject", "Ptr", sdc, "Ptr", osb)
    DllCall("DeleteDC", "Ptr", mdc)
    DllCall("DeleteDC", "Ptr", sdc)
    return Dib(p, dw, dh, hbm)
}

DibPx(d, x, y) => NumGet(d.p, (y * d.w + x) * 4, "UInt") & 0xFFFFFF

; Saves part of a DIB as a PNG file (GDI+)
DibSavePng(d, x, y, w, h, path) {
    static clsid := 0
    GdipStart()
    if !clsid {
        clsid := Buffer(16)
        DllCall("ole32\CLSIDFromString", "WStr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "Ptr", clsid)
    }
    pb := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", w, "Int", h, "Int", d.w * 4, "Int", 0x22009, "Ptr", d.p + (y * d.w + x) * 4, "Ptr*", &pb)
    r := DllCall("gdiplus\GdipSaveImageToFile", "Ptr", pb, "WStr", path, "Ptr", clsid, "Ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", pb)
    return r = 0
}

GdipStart() {
    static token := 0
    if token
        return
    DllCall("LoadLibrary", "Str", "gdiplus", "Ptr")
    si := Buffer(24, 0)
    NumPut("UInt", 1, si, 0)
    DllCall("gdiplus\GdiplusStartup", "Ptr*", &token, "Ptr", si, "Ptr", 0)
}

; ----- Windows' built-in OCR (Windows.Media.Ocr), called directly -----
class WinOCR {
    static engine := 0
    static Init() {
        if this.engine
            return true
        try {
            statics := WinOCR.Factory("Windows.Media.Ocr.OcrEngine", "{5BFFA85A-3384-3540-9940-699120D428A8}")
            eng := 0
            ComCall(10, statics, "Ptr*", &eng)          ; TryCreateFromUserProfileLanguages
            ObjRelease(statics)
            if !eng
                return false
            this.bmpFactory := WinOCR.Factory("Windows.Graphics.Imaging.SoftwareBitmap", "{C99FEB69-2D62-4D47-A6B3-4FDB6A07FDF8}")
            this.engine := eng
            return true
        } catch
            return false
    }
    static Factory(cls, iid) {
        hs := 0, f := 0
        DllCall("combase\WindowsCreateString", "WStr", cls, "UInt", StrLen(cls), "Ptr*", &hs)
        g := Buffer(16)
        DllCall("ole32\CLSIDFromString", "WStr", iid, "Ptr", g)
        hr := DllCall("combase\RoGetActivationFactory", "Ptr", hs, "Ptr", g, "Ptr*", &f, "Int")
        DllCall("combase\WindowsDeleteString", "Ptr", hs)
        if (hr != 0 || !f)
            throw Error("RoGetActivationFactory failed for " cls)
        return f
    }
    ; Returns an array of words: {text, x, y, w, h} in DIB pixels
    static Read(d) {
        words := []
        if !this.Init()
            return words
        sb := 0, buf := 0, ref := 0, p := 0, size := 0, op := 0, st := 0
        ComCall(7, this.bmpFactory, "Int", 87, "Int", d.w, "Int", d.h, "Int", 2, "Ptr*", &sb)   ; CreateWithAlpha(Bgra8, w, h, Ignore)
        ComCall(15, sb, "Int", 2, "Ptr*", &buf)                                                   ; LockBuffer(Write)
        mb := ComObjQuery(buf, "{FBC4DD2A-245B-11E4-AF98-689423260CF8}")                          ; IMemoryBuffer
        ComCall(6, mb, "Ptr*", &ref)                                                              ; CreateReference
        ba := ComObjQuery(ref, "{5B0D3235-4DBA-4D44-865E-8F1D0E4FD04D}")                          ; IMemoryBufferByteAccess
        ComCall(3, ba, "Ptr*", &p, "UInt*", &size)
        DllCall("RtlMoveMemory", "Ptr", p, "Ptr", d.p, "UPtr", Min(size, d.w * d.h * 4))
        ba := "", mb := ""
        try ComCall(6, ComObjQuery(ref, "{30D5A829-7FA4-4026-83BB-D75BAE4EA99E}"))               ; IClosable.Close
        ObjRelease(ref)
        try ComCall(6, ComObjQuery(buf, "{30D5A829-7FA4-4026-83BB-D75BAE4EA99E}"))
        ObjRelease(buf)
        ComCall(6, this.engine, "Ptr", sb, "Ptr*", &op)                                          ; RecognizeAsync
        info := ComObjQuery(op, "{00000036-0000-0000-C000-000000000046}")                         ; IAsyncInfo
        t0 := A_TickCount
        Loop {
            ComCall(7, info, "UInt*", &st)                                                        ; get_Status
            if (st != 0 || A_TickCount - t0 > 4000)
                break
            Sleep(5)
        }
        if (st = 1) {
            res := 0, lines := 0, nl := 0
            ComCall(8, op, "Ptr*", &res)                                                          ; GetResults
            ComCall(6, res, "Ptr*", &lines)                                                       ; get_Lines
            ComCall(7, lines, "UInt*", &nl)
            rect := Buffer(16)
            Loop nl {
                line := 0, wv := 0, nw := 0
                ComCall(6, lines, "UInt", A_Index - 1, "Ptr*", &line)
                ComCall(6, line, "Ptr*", &wv)                                                     ; get_Words
                ComCall(7, wv, "UInt*", &nw)
                ln := A_Index
                Loop nw {
                    wd := 0, hs := 0
                    ComCall(6, wv, "UInt", A_Index - 1, "Ptr*", &wd)
                    ComCall(6, wd, "Ptr", rect)                                                   ; get_BoundingRect
                    ComCall(7, wd, "Ptr*", &hs)                                                   ; get_Text
                    words.Push({text: HStr(hs), line: ln, x: NumGet(rect, 0, "Float"), y: NumGet(rect, 4, "Float")
                        , w: NumGet(rect, 8, "Float"), h: NumGet(rect, 12, "Float")})
                    ObjRelease(wd)
                }
                ObjRelease(wv), ObjRelease(line)
            }
            ObjRelease(lines), ObjRelease(res)
        }
        info := ""
        ObjRelease(op), ObjRelease(sb)
        return words
    }
}

HStr(hs) {
    len := 0
    p := DllCall("combase\WindowsGetStringRawBuffer", "Ptr", hs, "UInt*", &len, "Ptr")
    s := StrGet(p, len, "UTF-16")
    DllCall("combase\WindowsDeleteString", "Ptr", hs)
    return s
}

; ----- Reading the reward slots -----
; Gold of the slot borders / titles
IsUiGold(c) {
    r := (c >> 16) & 255, g := (c >> 8) & 255, b := c & 255
    return r > 200 && g > 130 && b < 175 && r - b > 80
}

; Rarity from the color of the bar under a slot
RarityOf(c) {
    r := ((c >> 16) & 255) / 255, g := ((c >> 8) & 255) / 255, b := (c & 255) / 255
    mx := Max(r, g, b), mn := Min(r, g, b), d := mx - mn
    if (mx < 0.2 || d < 0.12)
        return "common"
    if (mx = r)
        hue := Mod(60 * ((g - b) / d) + 360, 360)
    else if (mx = g)
        hue := 60 * ((b - r) / d) + 120
    else
        hue := 60 * ((r - g) / d) + 240
    if (hue >= 75 && hue < 165)
        return "uncommon"
    if (hue >= 165 && hue < 250)
        return "rare"
    if (hue >= 250 && hue < 320)
        return "epic"
    if (hue >= 22 && hue < 75)
        return "legendary"
    return "mythic"
}

; Finds the reward slots under the "OBTAINED" heading.
; ob = OCR word rect of OBTAINED (in d's pixels). Returns [{x, y, s}]
FindSlots(d, ob) {
    slots := []
    cx := Round(ob.x + ob.w / 2)
    x1 := Max(0, Round(cx - ob.w * 4)), x2 := Min(d.w - 1, Round(cx + ob.w * 4))
    y1 := Round(ob.y + ob.h), y2 := Min(d.h - 1, Round(ob.y + ob.h * 4))
    need := ob.h * 1.6
    borderY := -1
    y := y1
    while (y <= y2) {
        n := 0
        x := x1
        while (x <= x2) {
            if IsUiGold(DibPx(d, x, y))
                n++
            x++
        }
        if (n >= need) {
            borderY := y
            break
        }
        y++
    }
    if (borderY < 0)
        return slots
    ry := Min(d.h - 1, borderY + 1)
    runStart := -1
    x := x1
    while (x <= x2 + 1) {
        gold := (x <= x2) && IsUiGold(DibPx(d, x, ry))
        if (gold && runStart < 0)
            runStart := x
        else if (!gold && runStart >= 0) {
            len := x - runStart
            if (len >= ob.h * 1.5 && borderY + len < d.h)
                slots.Push({x: runStart, y: borderY, s: len})
            runStart := -1
        }
        x++
    }
    return slots
}

; Average-color grid of the icon part of a slot (used to recognise items)
; The first 3 values are the slot's background color, then 5 x 4 cells.
IconSig(d, sl) {
    s := sl.s, sig := []
    r := 0, g := 0, b := 0
    Loop 4 {
        c := DibPx(d, Round(sl.x + s * 0.07 + A_Index), Round(sl.y + s * 0.07 + A_Index))
        r += (c >> 16) & 255, g += (c >> 8) & 255, b += c & 255
    }
    sig.Push(Round(r / 4), Round(g / 4), Round(b / 4))
    gx := 5, gy := 4
    ax := sl.x + s * 0.18, ay := sl.y + s * 0.12, aw := s * 0.64, ah := s * 0.5
    Loop gy {
        cy := A_Index - 1
        Loop gx {
            cx := A_Index - 1
            r := 0, g := 0, b := 0, n := 0
            px0 := Round(ax + aw * cx / gx), px1 := Round(ax + aw * (cx + 1) / gx) - 1
            py0 := Round(ay + ah * cy / gy), py1 := Round(ay + ah * (cy + 1) / gy) - 1
            py := py0
            while (py <= py1) {
                px := px0
                while (px <= px1) {
                    c := DibPx(d, px, py)
                    r += (c >> 16) & 255, g += (c >> 8) & 255, b += c & 255, n++
                    px += 2
                }
                py += 2
            }
            n := Max(n, 1)
            sig.Push(Round(r / n), Round(g / n), Round(b / n))
        }
    }
    return sig
}

; How different two icons are (0 = same). Only cells where either icon
; differs from its background count, and hue differences weigh extra.
SigDist(a, b) {
    if (a.Length != b.Length || a.Length < 6)
        return 999
    tot := 0, cnt := 0
    i := 4
    while (i + 2 <= a.Length) {
        ar := a[i], ag := a[i + 1], ab := a[i + 2], br := b[i], bg := b[i + 1], bb := b[i + 2]
        devA := Max(Abs(ar - a[1]), Abs(ag - a[2]), Abs(ab - a[3]))
        devB := Max(Abs(br - b[1]), Abs(bg - b[2]), Abs(bb - b[3]))
        if (Max(devA, devB) > 10) {
            cnt++
            tot += (Abs(ar - br) + Abs(ag - bg) + Abs(ab - bb)) / 3
                + (Abs((ar - ag) - (br - bg)) + Abs((ab - ag) - (bb - bg))) / 2
        }
        i += 3
    }
    return cnt ? tot / cnt : 0
}

SigToStr(sig) {
    s := ""
    for v in sig
        s .= (s = "" ? "" : ",") v
    return s
}

SigFromStr(str) {
    out := []
    for v in StrSplit(str, ",")
        if IsInteger(v)
            out.Push(Integer(v))
    return out
}

; Bar color: average of a few pixels just above the slot's bottom border
SlotBar(d, sl) {
    y := Round(sl.y + sl.s - Max(4, sl.s * 0.065))
    r := 0, g := 0, b := 0
    Loop 5 {
        c := DibPx(d, Round(sl.x + sl.s * (0.3 + 0.1 * (A_Index - 1))), y)
        r += (c >> 16) & 255, g += (c >> 8) & 255, b += c & 255
    }
    return (Round(r / 5) << 16) | (Round(g / 5) << 8) | Round(b / 5)
}

; Turns OCR text of a count into a number ("II,664" -> 11664)
ParseCount(t) {
    t := StrReplace(StrReplace(StrReplace(t, "I", "1"), "l", "1"), "|", "1")
    t := StrReplace(StrReplace(StrReplace(t, "O", "0"), "o", "0"), "S", "5")
    t := RegExReplace(t, "[^0-9]")
    return (t = "") ? 0 : Integer(SubStr(t, 1, 9))
}

; A slot's count: OCR words in the slot's lower half (from the whole-screen
; read), else an enlarged read of that strip, else 1 (single items show "I").
SlotCount(d, sl, words) {
    txt := ""
    for wd in words {
        mx := wd.x + wd.w / 2, my := wd.y + wd.h / 2
        if (mx > sl.x && mx < sl.x + sl.s && my > sl.y + sl.s * 0.5 && my < sl.y + sl.s)
            txt .= wd.text
    }
    n := ParseCount(txt)
    if !n {
        x := Round(sl.x + sl.s * 0.08), y := Round(sl.y + sl.s * 0.58)
        w := Round(sl.s * 0.86), h := Round(sl.s * 0.36)
        big := DibScale(d, x, y, w, h, w * 3, h * 3)
        for wd in WinOCR.Read(big)
            txt .= wd.text
        n := ParseCount(txt)
    }
    return n ? n : 1
}

; First OCR word that starts with the given text (any case)
FindWord(words, start) {
    for wd in words
        if (InStr(wd.text, start) = 1)
            return wd
    return 0
}

; Heading for the overlay, from the screen's title ("Mission Completed")
RoundTitle(words) {
    lines := Map()
    for wd in words
        lines[wd.line] := (lines.Has(wd.line) ? lines[wd.line] " " : "") wd.text
    for ln, t in lines
        if RegExMatch(t, "i)COMPLET|CLEAR|FAIL|VICTOR|DEFEAT|SURVIV")
            return StrTitle(t)
    return "Round Complete"
}

; OCR words grouped into lines: [{text, words, x, y, h}]
OcrLines(words) {
    lines := Map(), order := []
    for wd in words {
        if !lines.Has(wd.line) {
            lines[wd.line] := {text: wd.text, words: [wd.text], x: wd.x, y: wd.y, h: wd.h}
            order.Push(wd.line)
        } else {
            l := lines[wd.line]
            l.text .= " " wd.text, l.words.Push(wd.text)
            l.y := Min(l.y, wd.y), l.h := Max(l.h, wd.h)
        }
    }
    out := []
    for n in order
        out.Push(lines[n])
    return out
}

NormWord(t) => StrUpper(RegExReplace(t, "[^A-Za-z0-9]"))

; The item name in a tooltip: a line that wasn't on the reward screen before
; (base = the screen's own words), in the biggest letters, that isn't a
; rarity, a number or a sentence. "" if there is none.
TooltipName(words, base) {
    seen := Map()
    for wd in base
        seen[NormWord(wd.text)] := 1
    best := "", bh := 0, by := 0
    for ln in OcrLines(words) {
        fresh := false
        for w in ln.words {
            n := NormWord(w)
            if (StrLen(n) >= 2 && !seen.Has(n))
                fresh := true
        }
        if !fresh
            continue
        t := Trim(RegExReplace(ln.text, "\s+", " "), " .,:;-·•|")
        t := Trim(RegExReplace(t, "i)\s*[\(\[]\s*(common|uncommon|rare|epic|legendary|mythic)(\s+perk)?\s*[\)\]]$"))
        if (StrLen(t) < 3 || StrLen(t) > 32 || RegExMatch(t, "\d") || !RegExMatch(t, "[A-Za-z]{3}"))
            continue
        if (ln.words.Length > 5)
            continue                    ; a description, not a name
        if RegExMatch(t, "i)^(common|uncommon|rare|epic|legendary|mythic|perks?|artifacts?|serums?|obtained|stats|equip|equipped|new)(\s+(perk|artifact|serum))?$")
            continue
        if (ln.h > bh * 1.1 || (ln.h >= bh * 0.9 && ln.y < by))
            best := t, bh := ln.h, by := ln.y
    }
    return best
}

; The game's name for a perk name read by OCR, which is often cut short or
; has a wrong letter ("MIGH" -> "Mighty", "ENDURINC" -> "Enduring").
; Returns the OCR text unchanged when nothing matches clearly.
PerkName(ocr, rarity := "") => (m := NameMatch(ocr, GamePerks(), rarity)) ? m[1] : ocr

; The game's spelling of a perk name ("mighty" -> "Mighty"), or "" if it isn't one
GamePerkName(n) {
    n := Trim(n)
    for p in GamePerks()
        if (p[1] = n)
            return p[1]
    return ""
}

; Finds which [name, group] entry of list an OCR'd name is, or 0.
; Compares letters only, against the whole name and against its start (for
; cut-off text); allows one wrong letter per 6. Entries whose group is
; prefer win; two equally good different names = unsure (0).
NameMatch(ocr, list, prefer := "") {
    o := NormWord(ocr), lo := StrLen(o)
    if (lo < 4)
        return 0
    allow := lo // 6
    best := Map()                         ; "same" (preferred group) / "any" -> {d, e, tie}
    for p in list {
        n := NormWord(p[1])
        d := EditDist(o, n)
        if (lo < StrLen(n))
            d := Min(d, EditDist(o, SubStr(n, 1, lo)))
        if (d > allow)
            continue
        for grp in (prefer != "" && p[2] = prefer) ? ["same", "any"] : ["any"] {
            if (!best.Has(grp) || d < best[grp].d)
                best[grp] := {d: d, e: p, tie: false}
            else if (d = best[grp].d && best[grp].e[1] != p[1])
                best[grp].tie := true
        }
    }
    for grp in ["same", "any"]
        if best.Has(grp)
            return best[grp].tie ? 0 : best[grp].e
    return 0
}

; Non-perk reward items Nexus learns from their tooltip: [name, type].
; Chest names as spelled in the game data (Rewards / Rates modules of the
; decompiled lobby, Dec 2026); "Gems" as its tooltip reads.
GameItems() {
    static list := [
        ["Raider's Chest", "chest"],
        ["Emperor's Trove", "chest"],
        ["Gems", "gems"]
    ]
    return list
}

; Edit distance: how many letters to add, remove or change to turn a into b
EditDist(a, b) {
    la := StrLen(a), lb := StrLen(b)
    if !la
        return lb
    if !lb
        return la
    prev := []
    Loop lb + 1
        prev.Push(A_Index - 1)
    Loop la {
        i := A_Index, ca := SubStr(a, i, 1)
        cur := [i]
        Loop lb {
            j := A_Index
            cur.Push(Min(prev[j + 1] + 1, cur[j] + 1, prev[j] + (ca == SubStr(b, j, 1) ? 0 : 1)))
        }
        prev := cur
    }
    return prev[lb + 1]
}

; Every perk in the game with its rarity, from the game's Perks module
; (ReplicatedStorage.Modules.Storage.Perks, decompiled lobby place
; 14916516914, Dec 2026). Perks added by a later game update must be added here.
GamePerks() {
    static list := [
        ["Enhanced Metabolism", "common"],
        ["Mighty", "common"],
        ["Cripple", "common"],
        ["Lucky", "common"],
        ["Hollow", "common"],
        ["Enduring", "common"],
        ["Fortitude", "common"],
        ["Gear Beginner", "common"],
        ["First Aid", "common"],
        ["Critical Hunter", "rare"],
        ["Forceful", "rare"],
        ["Mangle", "rare"],
        ["Blessed", "rare"],
        ["Lightweight", "rare"],
        ["Tough", "rare"],
        ["Unyielding", "rare"],
        ["Protection", "rare"],
        ["Heightened Vitality", "rare"],
        ["Gear Intermediate", "rare"],
        ["Fully Stocked", "rare"],
        ["Experimental Shells", "rare"],
        ["Solo", "epic"],
        ["Resilient", "epic"],
        ["Reckless Abandon", "epic"],
        ["Flawed Release", "epic"],
        ["Focus", "epic"],
        ["Peerless Strength", "epic"],
        ["Mutilate", "epic"],
        ["Luminous", "epic"],
        ["Speedy", "epic"],
        ["Butcher", "epic"],
        ["Warrior", "epic"],
        ["Hardy", "epic"],
        ["Unbreakable", "epic"],
        ["Safeguard", "epic"],
        ["Stalwart Durability", "epic"],
        ["Gear Expert", "epic"],
        ["Adrenaline", "epic"],
        ["Siphoning", "epic"],
        ["Trauma Battery", "epic"],
        ["Munitions Expert", "epic"],
        ["Tyrant's Stare", "legendary"],
        ["Flame Rhapsody", "legendary"],
        ["Wind Rhapsody", "legendary"],
        ["Perfect Form", "legendary"],
        ["Perfect Soul", "legendary"],
        ["Indefatigable", "legendary"],
        ["Unparalleled Strength", "legendary"],
        ["Eviscerate", "legendary"],
        ["Sanctified", "legendary"],
        ["Peerless Focus", "legendary"],
        ["Carnifex", "legendary"],
        ["Warchief", "legendary"],
        ["Bombardier", "legendary"],
        ["Peerless Constitution", "legendary"],
        ["Robust", "legendary"],
        ["Invincible", "legendary"],
        ["Aegis", "legendary"],
        ["Font of Vitality", "legendary"],
        ["Peerless Commander", "legendary"],
        ["Courage Catalyst", "legendary"],
        ["Gear Master", "legendary"],
        ["Exhumation", "legendary"],
        ["Sixth Sense", "legendary"],
        ["Munitions Master", "legendary"],
        ["Founder's Blessing", "mythic"],
        ["Heavenly Restriction", "mythic"],
        ["Maximum Firepower", "mythic"],
        ["Kengo", "mythic"],
        ["Black Flash", "mythic"],
        ["Art of War", "mythic"],
        ["Everlasting Flame", "mythic"],
        ["Blitzkrieg", "mythic"],
        ["Immortal", "mythic"],
        ["Adaptation", "mythic"],
        ["Tatsujin", "mythic"],
        ["Font of Inspiration", "mythic"],
        ["Soulfeed", "mythic"],
        ["Explosive Fortune", "mythic"],
        ["Unwavering Belief", "mythic"],
        ["Mankind's Strongest", "divine"],
        ["Sanguine Destroyer", "divine"],
        ["Avatar of Ymir", "divine"],
        ["Godforged", "divine"],
        ["Stormwrath", "divine"],
        ["Eternal", "divine"],
        ["Foresight", "divine"],
        ["Branching Paths", "divine"],
        ["Wings of Freedom", "divine"],
        ["15th Commander", "divine"]
    ]
    return list
}

; Share of gold UI pixels in a sample grid (cheap check before OCR)
GoldShare(d) {
    n := 0
    Loop 36 {
        y := Round((A_Index - 0.5) * d.h / 36)
        Loop 48 {
            if IsUiGold(DibPx(d, Round((A_Index - 0.5) * d.w / 48), y))
                n++
        }
    }
    return n
}

; Items Nexus knows from the start (icon fingerprints from a real reward screen).
; Everything else is learned the first time it shows up.
RewardSeeds() {
    return [
        {id: 1, name: "EXP", type: "exp", sig: SigFromStr("25,25,25,24,24,24,24,24,24,24,24,24,24,24,24,24,24,24,23,22,23,23,22,24,23,22,24,23,22,24,23,23,23,24,23,25,85,64,99,97,74,112,105,84,117,24,23,25,29,28,29,55,46,62,56,43,66,45,36,51,29,28,29")},
        ; blue/purple bar icon, a flat 60 every mission: battle pass XP. In the game data it
        ; shares its image with Regiment EXP (Items.luau), and 60 is Severe's Battlepass_XP_Gain
        ; (Values.luau); not yet confirmed by a tooltip read. Was "Blue EXP" (exp) before 1.4.
        {id: 2, name: "Battle Pass XP", type: "bpxp", was: "Blue EXP", sig: SigFromStr("25,25,25,24,24,24,24,24,24,24,24,24,24,24,24,24,24,24,22,22,22,22,23,24,22,23,24,22,23,24,22,22,22,22,26,23,65,81,99,75,92,113,86,100,119,22,28,27,25,35,24,39,53,48,36,52,51,30,44,38,25,35,24")},
        {id: 3, name: "Gold", type: "gold", sig: SigFromStr("25,25,25,24,24,24,35,35,35,68,67,66,36,36,34,24,24,24,33,32,31,148,145,138,154,149,136,150,143,119,42,38,27,71,68,51,134,123,90,122,111,75,130,106,48,73,58,26,40,41,24,75,49,13,127,102,37,86,59,19,39,37,20")},
        ; blue crystal; its tooltip reads "GEMS" (learned on a mission reward screen, Dec 2026)
        {id: 8, name: "Gems", type: "gems", sig: SigFromStr("24,24,24,23,23,23,23,23,23,23,23,24,45,49,51,23,23,23,21,21,21,24,24,28,73,94,131,84,120,145,28,29,30,23,21,24,54,93,113,103,152,174,73,115,160,31,31,35,29,24,34,94,134,170,96,145,172,50,75,134,34,28,41")},
        ; brown / red rolled icon learned on a reward screen (Dec 2026), named Raider's Chest by
        ; comparing it with a screenshot of the item (not yet confirmed by a tooltip read)
        {id: 9, name: "Raider's Chest", type: "chest", sig: SigFromStr("24,24,24,23,23,23,23,23,23,24,23,23,32,32,30,31,30,27,21,21,21,22,22,22,23,23,22,99,87,65,39,32,24,21,21,24,22,22,25,76,54,42,41,33,27,21,21,24,25,28,36,96,87,71,42,36,35,23,25,34,22,25,34")},
        ; perk icons (one per rarity); the perk's own name comes from its tooltip
        {id: 4, name: "Common Perk", type: "perk", sig: SigFromStr("24,24,24,23,23,23,23,23,23,22,22,22,23,23,23,23,23,23,21,21,21,21,21,21,55,55,55,21,21,21,21,21,21,22,22,22,63,63,63,120,120,121,80,81,81,22,22,22,33,33,33,93,93,94,82,82,83,87,87,88,36,36,36")},
        {id: 5, name: "Rare Perk", type: "perk", sig: SigFromStr("24,24,24,23,23,23,23,23,23,24,25,26,23,23,23,23,23,23,21,21,21,30,31,31,55,79,91,26,26,27,21,21,21,30,35,39,65,90,105,49,92,114,51,80,96,21,24,28,22,25,34,52,60,67,68,99,114,41,48,56,22,25,34")},
        {id: 6, name: "Epic Perk", type: "perk", sig: SigFromStr("24,24,24,23,23,23,23,23,23,27,26,27,23,23,23,23,23,23,21,21,21,33,33,34,72,62,87,26,26,26,21,21,21,27,23,33,64,42,96,72,35,119,55,36,82,25,23,27,29,24,34,64,46,97,61,38,110,49,37,69,29,23,33")},
        {id: 7, name: "Legendary Perk", type: "perk", sig: SigFromStr("24,24,24,23,23,23,25,25,25,32,31,29,26,25,25,23,23,23,22,22,22,76,71,58,133,126,85,96,89,75,25,24,24,42,40,36,128,101,57,168,136,50,145,113,48,54,50,44,36,31,22,89,58,30,153,73,12,112,67,25,41,34,23")}
    ]
}

IsCurrency(type) => (type = "gold" || type = "gems" || type = "exp" || type = "bpxp")

RarityRank(r) => (r = "mythic") ? 6 : (r = "legendary") ? 5 : (r = "epic") ? 4 : (r = "rare") ? 3 : (r = "uncommon") ? 2 : 1

RarityColor(r) => (r = "mythic") ? "FF4D6D" : (r = "legendary") ? "FFB020" : (r = "epic") ? "B061FF" : (r = "rare") ? "3B9BFF" : (r = "uncommon") ? "5EC54F" : "9CA3AF"

TypeColor(type, rarity) => (type = "gold") ? "F5C542" : (type = "gems") ? "7DD3FC" : (type = "exp") ? "C4B5FD" : (type = "bpxp") ? "60A5FA" : RarityColor(rarity)

NumFmt(n) => RegExReplace(n, "\G\d+?(?=(\d{3})+(?:\D|$))", "$0,")

; A file as base64 text (to show icons in the Nexus window)
B64File(path) {
    f := FileOpen(path, "r")
    size := f.Length
    buf := Buffer(size)
    f.RawRead(buf, size)
    f.Close()
    n := 0
    DllCall("crypt32\CryptBinaryToStringW", "Ptr", buf, "UInt", size, "UInt", 0x40000001, "Ptr", 0, "UInt*", &n)
    out := Buffer(n * 2)
    DllCall("crypt32\CryptBinaryToStringW", "Ptr", buf, "UInt", size, "UInt", 0x40000001, "Ptr", out, "UInt*", &n)
    return StrGet(out, "UTF-16")
}

NexusPage() {
    return "<!DOCTYPE html><html><head><meta http-equiv='X-UA-Compatible' content='IE=edge'><style>"
        . NexusCSS()
        . "</style></head><body scroll='no'>"
        . NexusBody()
        . "<script>" . NexusJS1() . "`n" . NexusJS2() . "</script></body></html>"
}

; ===================== INTERFACE: CSS =====================
NexusCSS() {
    return "
    (
*{box-sizing:border-box;margin:0;padding:0}
html,body{width:100%;height:100%;overflow:hidden;border:0}
body{font-family:'Segoe UI',Tahoma,sans-serif;font-size:13px;-ms-user-select:none;cursor:default}
#app{position:relative;width:860px;height:540px;overflow:hidden;transition:background-color .5s,color .5s}
#fx{position:absolute;left:0;top:0;width:860px;height:540px}
.ico{font-family:'Segoe Fluent Icons','Segoe MDL2 Assets';font-style:normal;font-weight:normal}
.sym{font-family:'Segoe UI Symbol'}
.titlebar{position:absolute;left:0;top:0;width:860px;height:46px;display:flex;align-items:center;padding-left:16px;transition:border-color .4s}
.brand{display:flex;align-items:center;flex:1;height:46px}
.logo{width:26px;height:26px;border-radius:8px;margin-right:11px;font-weight:700;font-size:13px;text-align:center;line-height:26px;transition:box-shadow .4s}
.brand b{font-size:14px;letter-spacing:4px;font-weight:700}
.tag{margin-left:12px;font-size:10px;font-weight:600;letter-spacing:1px;padding:3px 9px;border-radius:20px;transition:background-color .4s,color .4s}
.winbtn{width:46px;height:46px;line-height:46px;text-align:center;font-size:10px;transition:background-color .2s,color .2s}
.winbtn.close:hover{background:#e81123;color:#fff}
.side{position:absolute;left:0;top:46px;width:196px;bottom:0;padding:16px 12px;transition:background-color .4s,border-color .4s}
.navlist{position:relative}
.nav{position:relative;height:40px;line-height:40px;padding-left:14px;margin-bottom:6px;border-radius:10px;font-size:13px;font-weight:600;transition:background-color .25s,color .25s,padding-left .3s}
.nav .ico{display:inline-block;width:28px;font-size:15px;vertical-align:-2px;transition:color .25s}
.nav.active{padding-left:20px}
.indicator{position:absolute;left:-12px;top:11px;width:4px;height:18px;border-radius:0 4px 4px 0;transition:top .4s cubic-bezier(.2,.9,.2,1),background-color .4s}
.sidefoot{position:absolute;left:12px;right:12px;bottom:16px}
.pill{display:flex;align-items:center;padding:10px 12px;border-radius:10px;font-size:12px;font-weight:600;margin-bottom:10px}
.dot{width:8px;height:8px;border-radius:50%;margin-right:9px;background:#6b7280;transition:background-color .3s,box-shadow .3s}
.dot.on{background:#22c55e;box-shadow:0 0 10px #22c55e}
.ver{font-size:11px;padding-left:4px}
.main{position:absolute;left:196px;top:46px;right:0;bottom:0}
.page{position:absolute;left:0;top:0;right:0;bottom:0;padding:16px 22px 16px 20px;overflow-x:hidden;overflow-y:auto;-ms-overflow-style:-ms-autohiding-scrollbar;opacity:0;pointer-events:none;transform:translateY(12px);transition:opacity .32s ease,transform .32s cubic-bezier(.2,.9,.2,1)}
.page.show{opacity:1;pointer-events:auto;transform:translateY(0)}
.card{border-radius:14px;padding:16px 18px;margin-bottom:12px;transition:background-color .4s,border-color .4s,box-shadow .4s}
.page.show .card,.sub.show .tile,.page.show .htile{animation:rise .5s cubic-bezier(.2,.9,.2,1) backwards}
.page.show .card:nth-child(2),.sub.show .tile:nth-child(2),.page.show .htile:nth-child(2){animation-delay:.04s}
.page.show .card:nth-child(3),.sub.show .tile:nth-child(3),.page.show .htile:nth-child(3){animation-delay:.08s}
.page.show .card:nth-child(4),.sub.show .tile:nth-child(4){animation-delay:.12s}
.page.show .card:nth-child(5),.sub.show .tile:nth-child(5){animation-delay:.16s}
.sub.show .tile:nth-child(6){animation-delay:.2s}
.sub.show .tile:nth-child(7){animation-delay:.24s}
.sub.show .tile:nth-child(8){animation-delay:.28s}
@keyframes rise{from{opacity:0;transform:translateY(14px)}to{opacity:1;transform:translateY(0)}}
.hero{display:flex;align-items:center;padding:22px 24px}
.hero .txt{flex:1;padding-right:16px}
.eyebrow{font-size:11px;font-weight:700;letter-spacing:2px;transition:color .4s}
h1{font-size:30px;font-weight:700;margin:2px 0 6px}
h2{font-size:20px;font-weight:700}
.btn{display:inline-block;padding:0 18px;height:36px;line-height:36px;border-radius:10px;font-weight:600;font-size:13px;white-space:nowrap;transition:transform .15s,box-shadow .3s,background-color .3s,color .3s}
.btn:hover{transform:translateY(-1px)}
.btn:active{transform:translateY(1px)}
.btn .ico{margin-right:9px;font-size:12px;vertical-align:-1px}
.btn.big{height:46px;line-height:46px;padding:0 24px;font-size:14px;border-radius:12px}
.grid3{display:flex;margin:0 -6px}
.grid3 .card{flex:1;margin:0 6px 12px}
.label{font-size:10.5px;letter-spacing:1.5px;font-weight:700;text-transform:uppercase}
.value{font-size:19px;font-weight:700;margin-top:6px}
.title{font-size:13.5px;font-weight:600}
.desc{font-size:12px;margin-top:3px;line-height:1.45}
.row{display:flex;align-items:center;padding:11px 0}
.row .grow{flex:1;padding-right:12px}
.kbd{display:inline-block;padding:3px 11px;border-radius:7px;font-size:12.5px;font-weight:600;font-family:Consolas,monospace;transition:background-color .4s,border-color .4s}
.kbd.wait{animation:pulse 1s ease-in-out infinite}
@keyframes pulse{50%{opacity:.35}}
.bindbtn{margin-left:10px}
.valtag{font-size:12px;font-weight:700;width:58px;text-align:right;margin-right:12px}
input[type=range]{width:190px;height:24px;margin:0;padding:0;border:0;background:transparent}
input[type=range]:focus{outline:none}
input[type=range]::-ms-track{height:6px;background:transparent;border-color:transparent;border-width:9px 0;color:transparent}
input[type=range]::-ms-fill-lower{border-radius:3px}
input[type=range]::-ms-fill-upper{border-radius:3px}
input[type=range]::-ms-thumb{width:16px;height:16px;border-radius:50%;border:0;background:#fff;box-shadow:0 1px 5px rgba(0,0,0,.45)}
input[type=range]::-ms-tooltip{display:none}
.toggle{position:relative;width:44px;height:24px;border-radius:12px;transition:background-color .3s}
.toggle .knob{position:absolute;left:3px;top:3px;width:18px;height:18px;border-radius:50%;background:#fff;box-shadow:0 1px 4px rgba(0,0,0,.35);transition:left .3s cubic-bezier(.2,.9,.2,1)}
.toggle.on .knob{left:23px}
.pagehead{display:flex;align-items:center;margin-bottom:16px}
.pagehead h2{flex:1}
.seg{position:relative;display:flex;padding:3px;border-radius:12px}
.seg .opt,.seg .mopt,.seg .sopt{position:relative;width:92px;height:32px;line-height:32px;text-align:center;font-weight:600;font-size:12.5px;transition:color .3s}
.chip{display:flex;align-items:center;height:36px;padding:0 14px;border-radius:10px;font-size:12px;font-weight:600;margin-right:10px;white-space:nowrap;transition:background-color .4s,border-color .4s}
.dot.fire{animation:pulse .8s ease-in-out infinite}
.tile.htile{width:198px;padding:16px 16px 14px}
.hkeys{height:40px;margin-bottom:8px}
.kbd.big{font-size:17px;padding:6px 14px;margin-right:6px}
.htile.firing{transform:scale(1.03)}
.seg.sm .sopt,.seg.sm .glider{width:64px}
.btn.sm{height:30px;line-height:30px;padding:0 12px;font-size:12px;border-radius:8px;margin-left:8px}
.txtin{height:34px;border-radius:9px;padding:0 12px;width:190px;font-family:'Segoe UI',Tahoma,sans-serif;font-size:13px;outline:none}
.txtin::-ms-clear{display:none}
.rsel{height:32px;border-radius:8px;padding:0 6px;width:210px;font-family:'Segoe UI',Tahoma,sans-serif;font-size:12.5px;outline:none}
.rsel::-ms-expand{background:transparent;border:0}
.rrow .kbd{min-width:96px;text-align:center}
.arrow{margin:0 12px;font-size:15px;font-weight:700}
.ptag{display:inline-block;margin-left:8px;font-size:10px;font-weight:700;letter-spacing:1px;padding:2px 8px;border-radius:10px;vertical-align:1px}
.empty{padding:4px 0}
.glider{position:absolute;left:3px;top:3px;width:92px;height:32px;border-radius:9px;transition:left .4s cubic-bezier(.2,.9,.2,1),background-color .4s}
.sub{display:none}
.sub.show{display:block}
.tiles{display:flex;flex-wrap:wrap;margin:0 -5px 2px}
.tile{position:relative;width:145px;margin:0 5px 10px;border-radius:12px;padding:10px;transition:border-color .25s,box-shadow .25s,transform .2s,background-color .4s}
.tile:hover{transform:translateY(-2px)}
.prev{position:relative;height:50px;border-radius:8px;overflow:hidden;margin-bottom:9px}
.prev i{position:absolute;bottom:9px;width:12px;height:12px;border-radius:50%}
.nm{font-weight:600;font-size:12.5px}
.check{position:absolute;right:12px;bottom:12px;font-size:11px;opacity:0;transition:opacity .25s}
.tile.active .check{opacity:1}
.wtile{text-align:center;padding:14px 8px 12px}
.wtile .sym{display:block;font-size:24px;height:32px;line-height:32px;margin-bottom:6px;transition:transform .3s,color .3s}
.wtile:hover .sym{transform:scale(1.15)}
.toast{position:absolute;right:18px;bottom:18px;padding:10px 16px;border-radius:10px;font-size:12.5px;font-weight:600;opacity:0;transform:translateY(12px);transition:opacity .3s,transform .3s;pointer-events:none}
.toast.show{opacity:1;transform:translateY(0)}
.earnhead{display:flex;align-items:center;margin-bottom:12px}
.earnhead .grow{flex:1}
#earnList{min-height:20px}
.echip{display:inline-block;margin:0 8px 8px 0;padding:4px 12px 4px 4px;border-radius:10px;white-space:nowrap}
.echip img,.echip .noimg{width:28px;height:28px;border-radius:7px;vertical-align:middle;margin-right:8px}
.noimg{display:inline-block}
.echip .en{font-weight:700;font-size:12px;vertical-align:middle}
.echip .ea{font-weight:700;font-size:12.5px;margin-left:10px;vertical-align:middle}
#rarChips{padding-top:2px}
.rchip{display:inline-block;margin:12px 8px 0 0;padding:0 14px;height:30px;line-height:28px;border-radius:15px;font-weight:700;font-size:12px;border:1px solid transparent;transition:opacity .2s,background-color .2s,border-color .2s}
.rchip.off{opacity:.4;text-decoration:line-through}
#itemList{margin-top:8px}
.irow{display:flex;align-items:center;padding:8px 0}
.irow img,.irow .noimg{width:34px;height:34px;border-radius:8px;margin-right:12px}
.irow .txtin{width:200px;height:32px;margin-right:10px}
.irow .rsel{width:120px}
.itag{margin-left:12px;font-size:11.5px;font-weight:700}
.chead{display:flex;align-items:center;margin-bottom:6px}
.chead .grow{flex:1;padding-right:14px}
.ckeys{flex:1;display:flex;flex-wrap:wrap;align-items:center;padding-right:8px}
.crow .kchip{min-width:0;margin:2px 6px 2px 0;padding:3px 6px 3px 10px}
.kx{margin-left:6px;opacity:.5;font-family:'Segoe UI',Tahoma,sans-serif}
.kx:hover{opacity:1}
.rsel.csel{width:140px}
.echip .er{font-size:11px;font-weight:600;margin-left:8px;vertical-align:middle}
#titleList{margin-top:6px}
.bpbar{height:8px;border-radius:4px;margin:4px 0 2px;overflow:hidden}
.bpbar div{height:8px;border-radius:4px;width:0;transition:width .5s}
.bpin{width:64px;margin-left:8px;padding:0 8px}
.seg .popt{position:relative;width:64px;height:32px;line-height:32px;text-align:center;font-weight:600;font-size:12.5px;transition:color .3s}
.pchips{margin-top:10px}
.pchip{display:inline-block;margin:0 6px 7px 0;padding:0 11px;height:28px;line-height:26px;border-radius:14px;font-weight:600;font-size:12px;border:1px solid transparent;transition:opacity .2s,background-color .2s,border-color .2s}
.pchip:hover{opacity:.85}
.pchip .pc{margin-left:6px;font-size:11px;opacity:.8}
.hfilt{display:flex;align-items:center}
.hfilt .rsel{width:160px;margin-right:10px}
.hfilt .txtin{flex:1;width:auto}
.htab{margin-top:8px;font-size:12px}
.hrow{display:flex;padding:6px 0}
.hrow span{width:72px;text-align:right;white-space:nowrap;overflow:hidden}
.hrow span.hd{width:96px;text-align:left}
.hrow span.hr{width:128px;text-align:left;padding-left:8px;text-overflow:ellipsis}
.hrow span.hg{flex:1;width:auto;text-align:left;padding:0 8px;text-overflow:ellipsis}
.hhead{font-size:10px;letter-spacing:1px;font-weight:700;text-transform:uppercase}
.noanim *{transition:none!important;animation:none!important}
    )"
}

; ===================== INTERFACE: HTML =====================
NexusBody() {
    return "
    (
<div id='app'>
<canvas id='fx'></canvas>
<div class='titlebar'>
<div class='brand'><div class='logo'>N</div><b>NEXUS</b><span class='tag'>AOTR &#183; ODM</span></div>
<div class='winbtn ico' id='btnMin'>&#xE921;</div>
<div class='winbtn close ico' id='btnClose'>&#xE8BB;</div>
</div>
<div class='side'>
<div class='navlist'>
<div class='indicator' id='ind'></div>
<div class='nav active' data-page='home'><i class='ico'>&#xE80F;</i>Home</div>
<div class='nav' data-page='odm'><i class='ico'>&#xE71B;</i>ODM Hook</div>
<div class='nav' data-page='remap'><i class='ico'>&#xE765;</i>Key Remap</div>
<div class='nav' data-page='profiles'><i class='ico'>&#xE716;</i>Profiles</div>
<div class='nav' data-page='missions'><i class='ico'>&#xE7C1;</i>Missions</div>
<div class='nav' data-page='perks'><i class='ico'>&#xE734;</i>Perks</div>
<div class='nav' data-page='history'><i class='ico'>&#xE81C;</i>History</div>
<div class='nav' data-page='settings'><i class='ico'>&#xE713;</i>Settings</div>
</div>
<div class='sidefoot'>
<div class='pill'><span class='dot' id='sideDot'></span><span id='sideStatus'>Macro idle</span></div>
<div class='ver'><span id='verTxt'>Nexus</span> &#183; <span id='sideKey'>RShift</span> hides</div>
</div>
</div>
<div class='main'>
<div class='page show' id='page-home'>
<div class='card hero'>
<div class='txt'><div class='eyebrow'>WELCOME TO</div><h1>Nexus</h1><div class='desc'>Set up your hooks in ODM Hook. Themes and weather are in Settings.</div></div>
<div class='btn big macrobtn'><i class='ico mico'>&#xE768;</i><span class='mtxt'>Start Macro</span></div>
</div>
<div class='grid3'>
<div class='card'><div class='label'>Status</div><div class='value' id='statStatus'>Idle</div></div>
<div class='card'><div class='label'>Session</div><div class='value' id='statTime'>00:00</div></div>
<div class='card'><div class='label'>Weather</div><div class='value' id='statWeather'>Rain</div></div>
</div>
<div class='card'>
<div class='earnhead'><div class='label grow'>Earned during session</div><span class='desc' id='roundsTxt'>0 rounds</span><div class='btn ghost sm earnreset'>Reset</div></div>
<div id='earnList'></div>
</div>
<div class='card'>
<div class='title'>By result</div>
<div class='desc'>This session's rounds grouped by the title on the reward screen, with the average gold, EXP, gems and battle pass XP per round, and round times (from one reward screen to the next) with gold per hour. Per-hour rates show above once the session is 5 minutes old.</div>
<div id='titleList'></div>
</div>
<div class='card'>
<div class='row' style='padding-top:0'><div class='grow'><div class='title'>Battle pass</div><div class='desc' id='bpDesc'>Not set up yet</div></div><span class='kbd' id='bpTierLbl'>Not set</span></div>
<div class='bpbar'><div id='bpFill'></div></div>
<div class='row' style='padding-bottom:0'><div class='grow desc'>Copy these from the battle pass screen in game: your tier and the two XP numbers (current / max). Nexus then adds the Battle Pass XP it reads after each round.</div><input type='text' class='txtin bpin' id='bpTier' maxlength='4' placeholder='Tier'><input type='text' class='txtin bpin' id='bpXp' maxlength='9' placeholder='XP'><input type='text' class='txtin bpin' id='bpMax' maxlength='9' placeholder='Max'><div class='btn ghost sm bpset'>Set</div></div>
</div>
<div class='card'>
<div class='title'>Hotkeys</div>
<div class='row'><div class='grow desc'>Show / hide Nexus</div><span class='kbd' id='statKey'>RShift</span></div>
<div class='row'><div class='grow desc'>Panic exit (closes Nexus)</div><span class='kbd'>F12</span></div>
</div>
<div class='card'>
<div class='row' style='padding:0'><div class='grow'><div class='title'>ODM Hook</div><div class='desc' id='homeOdm'>Double Hook (Q + E) &#183; Hold mode</div></div><span class='kbd' id='homeHookKey'>F</span></div>
</div>
</div>
<div class='page' id='page-odm'>
<div class='pagehead'><h2>ODM Hook</h2>
<div class='chip'><span class='dot' id='hookDot'></span><span id='hookState'>Macro stopped</span></div>
<div class='btn macrobtn'><i class='ico mico'>&#xE768;</i><span class='mtxt'>Start Macro</span></div>
</div>
<div class='tiles' id='hookTiles'>
<div class='tile htile' data-hook='left'><div class='hkeys'><span class='kbd big' id='tkL'>Q</span></div><div class='nm'>Left Hook</div><div class='desc'>Fires only the left hook</div><span class='check ico'>&#xE73E;</span></div>
<div class='tile htile' data-hook='right'><div class='hkeys'><span class='kbd big' id='tkR'>E</span></div><div class='nm'>Right Hook</div><div class='desc'>Fires only the right hook</div><span class='check ico'>&#xE73E;</span></div>
<div class='tile htile' data-hook='both'><div class='hkeys'><span class='kbd big' id='tkBL'>Q</span><span class='kbd big' id='tkBR'>E</span></div><div class='nm'>Double Hook</div><div class='desc'>Fires both hooks together</div><span class='check ico'>&#xE73E;</span></div>
</div>
<div class='card'>
<div class='row'><div class='grow'><div class='title'>Hook key</div><div class='desc'>Click Change, then press a key, right click, or a middle / side mouse button. Esc cancels.</div></div><span class='kbd' id='hookKeyLbl'>F</span><div class='btn ghost bindbtn' data-bind='hook'>Change</div></div>
<div class='row'><div class='grow'><div class='title'>Game hook keys</div><div class='desc'>The keys the game uses for the left and right hook (AOTR default Q and E). Change them if you rebound the hooks in game.</div></div><span class='kbd' id='hlLbl'>Q</span><div class='btn ghost bindbtn' data-bind='hl'>Left</div><span class='kbd' id='hrLbl' style='margin-left:14px'>E</span><div class='btn ghost bindbtn' data-bind='hr'>Right</div></div>
<div class='row'><div class='grow'><div class='title'>Mode</div><div class='desc' id='modeDesc'>Hooks stay out while you hold the key</div></div><div class='seg' id='modeSeg'><div class='glider' id='mglider'></div><div class='mopt active' data-mode='hold'>Hold</div><div class='mopt' data-mode='toggle'>Toggle</div></div></div>
<div class='row'><div class='grow'><div class='title'>Quick switch key</div><div class='desc'>Cycles Left, Right, Double. Backspace removes the key.</div></div><span class='kbd' id='switchKeyLbl'>None</span><div class='btn ghost bindbtn' data-bind='switch'>Change</div></div>
</div>
</div>
<div class='page' id='page-remap'>
<div class='pagehead'><h2>Key Remap</h2><div class='btn addremap'><i class='ico'>&#xE710;</i><span id='addRemapTxt'>Add remap</span></div></div>
<div class='card'><div class='desc'>Press one key and the game gets another, held for as long as you hold yours. Remaps work like the hook key: only after Start Macro, and only in Roblox if Roblox only is on. Up to 8. The game keys listed are AOTR defaults; if you changed a bind in game, pick Other key.</div></div>
<div class='card'><div id='remapList'></div></div>
<div class='card'>
<div class='chead'><div class='grow'><div class='title'>Chord binds</div><div class='desc'>One key holds several game keys together for as long as you hold it, like both hooks plus Boost. They go down when you press and up when you let go: no timing, no repeats. Up to 6 chords with 4 game keys each.</div></div><div class='btn addchord'><i class='ico'>&#xE710;</i><span id='addChordTxt'>Add chord</span></div></div>
<div id='chordList'></div>
</div>
</div>
<div class='page' id='page-profiles'>
<div class='pagehead'><h2>Profiles</h2><div class='chip'><span id='profActive'>No profile loaded</span></div></div>
<div class='card'>
<div class='row' style='padding-top:0;padding-bottom:0'><div class='grow'><div class='title'>Save current setup</div><div class='desc'>Hook key, hook type, mode, quick switch key, game hook keys, remaps and chords</div></div><input type='text' class='txtin' id='profName' maxlength='20' placeholder='Profile name'><div class='btn profnew' style='margin-left:10px'>Save</div></div>
</div>
<div class='card'>
<div class='row' style='padding-top:0;padding-bottom:0'><div class='grow'><div class='title'>Import a share code</div><div class='desc'>Paste a friend's code here (Ctrl+V), or leave it empty to use your clipboard. It's added as a profile; Load uses it. Code on a profile copies its share code.</div></div><input type='text' class='txtin' id='shareIn' placeholder='NEXUS1-...'><div class='btn shareimp' style='margin-left:10px'>Import</div></div>
</div>
<div class='card'><div id='profList'></div></div>
</div>
<div class='page' id='page-missions'>
<div class='pagehead'><h2>Missions</h2>
<div class='chip'><span class='dot' id='mDot'></span><span id='missionState'>Watching for rewards</span></div>
<div class='btn mprev'><i class='ico'>&#xE7B3;</i>Preview</div>
</div>
<div class='card'>
<div class='row'><div class='grow'><div class='title'>Track rewards</div><div class='desc'>Reads the reward screen after missions, raids and waves. It never clicks or presses keys.</div></div><div class='toggle' data-key='missionTrack'><div class='knob'></div></div></div>
<div class='row'><div class='grow'><div class='title'>Auto-read perk names</div><div class='desc'>Moves your mouse over each perk to show its name, then puts it back. Your mouse is locked for about half a second per perk. Off: rest your mouse on a perk yourself.</div></div><div class='toggle' data-key='autoHover'><div class='knob'></div></div></div>
<div class='row'><div class='grow'><div class='title'>Mission overlay</div><div class='desc'>Shows what you got for 8 seconds. Clicks pass through it.</div></div><div class='toggle' data-key='missionOverlay'><div class='knob'></div></div></div>
<div class='row'><div class='grow'><div class='title'>Rare drop sound</div><div class='desc'>A brighter sound when a legendary or mythic item drops. Plays even with Sound cues off.</div></div><div class='toggle' data-key='rareAlert'><div class='knob'></div></div></div>
<div class='row'><div class='grow'><div class='title'>Save history (CSV)</div><div class='desc'>Adds each round to history.csv in the Nexus Rewards folder once its reward screen closes. Opens in Excel or Google Sheets.</div></div><div class='btn ghost sm openhist' style='margin:0 12px 0 0'>Open</div><div class='toggle' data-key='csvLog'><div class='knob'></div></div></div>
<div class='row'><div class='grow'><div class='title'>Overlay corner</div><div class='desc'>Sits under the status overlay if both use the same corner</div></div><div class='seg sm' data-key='missionPos' data-w='64'><div class='glider'></div><div class='sopt' data-val='tl'>Top L</div><div class='sopt' data-val='tr'>Top R</div><div class='sopt' data-val='bl'>Bot L</div><div class='sopt' data-val='br'>Bot R</div></div></div>
</div>
<div class='card'>
<div class='title'>Rarity filter</div>
<div class='desc'>Click a rarity to hide it from the overlay. Gold, gems, EXP and battle pass XP always show, and hidden items still count on Home.</div>
<div id='rarChips'></div>
</div>
<div class='card'>
<div class='title'>Reward items</div>
<div class='desc'>Nexus learns each item by its icon the first time it shows up. Name new items and pick a type so they get the right color.</div>
<div id='itemList'></div>
</div>
</div>
<div class='page' id='page-perks'>
<div class='pagehead'><h2>Perks</h2><div class='chip'><span id='perkCount'>0 / 0 collected</span></div><div class='seg sm' id='perkSeg'><div class='glider' id='pglider'></div><div class='popt active' data-f='all'>All</div><div class='popt' data-f='miss'>Missing</div><div class='popt' data-f='wish'>Wishlist</div></div></div>
<div class='card'><div class='row' style='padding:0'><div class='grow'><div class='title'>Wishlist alert</div><div class='desc'>Click a perk to put it on your wishlist (&#9733;) or take it off. When one drops, Nexus plays a sound and shows it on the status overlay as soon as its name is read on the reward screen.</div></div><div class='toggle' data-key='wishAlert'><div class='knob'></div></div></div></div>
<div id='perkGroups'></div>
</div>
<div class='page' id='page-history'>
<div class='pagehead'><h2>History</h2><div class='btn ghost sm histload'>Refresh</div><div class='btn ghost sm openhist'>Open CSV</div></div>
<div class='card'><div class='hfilt'><select class='rsel hsel' id='hDay'></select><select class='rsel hsel' id='hRes'></select><input type='text' class='txtin' id='hItem' maxlength='30' placeholder='Item name contains...'></div><div class='desc' id='hNote' style='margin-top:8px'></div></div>
<div class='card'><div class='title'>Daily totals</div><div class='htab' id='hDays'></div></div>
<div class='card'><div class='title' id='hRowsTitle'>Rows</div><div class='htab' id='hRows'></div></div>
</div>
<div class='page' id='page-settings'>
<div class='pagehead'><h2>Settings</h2>
<div class='seg' id='seg'><div class='glider' id='glider'></div><div class='opt active' data-sub='theme'>Themes</div><div class='opt' data-sub='weather'>Weather</div><div class='opt' data-sub='window'>Window</div><div class='opt' data-sub='macro'>Macro</div></div>
</div>
<div class='sub show' id='sub-theme'>
<div class='tiles' id='themeTiles'></div>
</div>
<div class='sub' id='sub-weather'>
<div class='tiles' id='weatherTiles'></div>
<div class='card'>
<div class='row'><div class='grow'><div class='title'>Intensity</div><div class='desc'>How much is falling at once</div></div><span class='valtag' id='rIntensityVal'></span><input type='range' id='rIntensity' min='10' max='100' step='5'></div>
<div class='row'><div class='grow'><div class='title'>Wind</div><div class='desc'>Push the weather left or right</div></div><span class='valtag' id='rWindVal'></span><input type='range' id='rWind' min='-50' max='50' step='5'></div>
<div class='row'><div class='grow'><div class='title'>Speed</div><div class='desc'>How fast everything moves</div></div><span class='valtag' id='rSpeedVal'></span><input type='range' id='rSpeed' min='40' max='200' step='10'></div>
</div>
</div>
<div class='sub' id='sub-macro'>
<div class='card'>
<div class='row'><div class='grow'><div class='title'>Roblox only</div><div class='desc'>Macro keys do nothing outside the Roblox window</div></div><div class='toggle' data-key='robloxOnly'><div class='knob'></div></div></div>
<div class='row'><div class='grow'><div class='title'>Pause while chatting</div><div class='desc'>Pauses macro keys after / until you press Enter or Esc</div></div><div class='toggle' data-key='chatPause'><div class='knob'></div></div></div>
</div>
<div class='card'>
<div class='row'><div class='grow'><div class='title'>Status overlay</div><div class='desc'>Small label over the game; clicks pass through it</div></div><div class='toggle' data-key='overlay'><div class='knob'></div></div></div>
<div class='row'><div class='grow'><div class='title'>Held keys on overlay</div><div class='desc'>Adds a line to the overlay with the game keys Nexus is holding right now</div></div><div class='toggle' data-key='overlayKeys'><div class='knob'></div></div></div>
<div class='row'><div class='grow'><div class='title'>Overlay corner</div><div class='desc'>Where it sits in the Roblox window</div></div><div class='seg sm' data-key='overlayPos' data-w='64'><div class='glider'></div><div class='sopt' data-val='tl'>Top L</div><div class='sopt' data-val='tr'>Top R</div><div class='sopt' data-val='bl'>Bot L</div><div class='sopt' data-val='br'>Bot R</div></div></div>
<div class='row'><div class='grow'><div class='title'>Sound cues</div><div class='desc'>Soft sounds for start, stop, switches and chat pause</div></div><div class='toggle' data-key='sounds'><div class='knob'></div></div></div>
<div class='row'><div class='grow'><div class='title'>Volume</div><div class='desc'>How loud the sound cues are</div></div><span class='valtag' id='rVolumeVal'></span><input type='range' id='rVolume' min='10' max='100' step='10'></div>
</div>
</div>
<div class='sub' id='sub-window'>
<div class='card'>
<div class='row'><div class='grow'><div class='title'>Window opacity</div><div class='desc'>See the game through Nexus</div></div><span class='valtag' id='rOpacityVal'></span><input type='range' id='rOpacity' min='50' max='100' step='5'></div>
<div class='row'><div class='grow'><div class='title'>Always on top</div><div class='desc'>Keep Nexus above the game window</div></div><div class='toggle' data-key='ontop'><div class='knob'></div></div></div>
<div class='row'><div class='grow'><div class='title'>Smooth animations</div><div class='desc'>Page slides, hover effects and fades</div></div><div class='toggle' data-key='anim'><div class='knob'></div></div></div>
<div class='row'><div class='grow'><div class='title'>Show / hide key</div><div class='desc'>Click Change, then press a key. Esc cancels.</div></div><span class='kbd' id='bindKey'>RShift</span><div class='btn ghost bindbtn' data-bind='toggle'>Change</div></div>
<div class='row'><div class='grow'><div class='title'>Update alerts</div><div class='desc'>When this Nexus file gets a new version, asks if you want it now. Yes restarts Nexus in a second and keeps your settings and session.</div></div><div class='toggle' data-key='autoUpdate'><div class='knob'></div></div></div>
<div class='row'><div class='grow'><div class='title'>GitHub updates</div><div class='desc'>Looks for a newer release on github.com/<span id='ghRepo'>?</span> at start and every 6 hours, and asks before installing it. The old file is kept in the Nexus Backups folder.</div></div><div class='toggle' data-key='ghUpdate'><div class='knob'></div></div></div>
<div class='row'><div class='grow'><div class='title'>Check for updates</div><div class='desc' id='ghState'>Not checked yet</div></div><div class='btn ghost ghcheck'>Check now</div></div>
</div>
<div class='card'>
<div class='row'><div class='grow'><div class='title'>Reset settings</div><div class='desc'>Go back to the default theme, weather and window options</div></div><div class='btn ghost resetbtn'>Reset</div></div>
</div>
</div>
</div>
</div>
<div class='toast' id='toast'></div>
</div>
    )"
}

; ===================== INTERFACE: JS (UI) =====================
NexusJS1() {
    return "
    (
window.onerror=function(m,u,l){try{toast('UI error: '+m+' (line '+l+')');}catch(x){}return true;};
var ahk=null,S={},T=null,FX='255,255,255',RAINC='185,205,255',binding=false,toastT=0;
var DEF={theme:'midnight',weather:'rain',intensity:60,wind:10,speed:100,opacity:100,ontop:0,anim:1,toggleKey:'RShift',hookSide:'both',hookMode:'hold',hookKey:'F',robloxOnly:1,switchKey:'',remaps:'',chatPause:1,overlay:1,overlayPos:'tr',sounds:1,volume:60,profile:'',missionTrack:1,missionOverlay:1,missionPos:'br',rarShow:'common,uncommon,rare,epic,legendary,mythic',autoHover:1,autoUpdate:1,chords:'',overlayKeys:1,rareAlert:1,csvLog:1,hookLeftKey:'q',hookRightKey:'e',ghUpdate:1,wishAlert:1};
var NORESET={toggleKey:1,hookKey:1,hookSide:1,hookMode:1,robloxOnly:1,switchKey:1,remaps:1,chatPause:1,overlay:1,overlayPos:1,sounds:1,volume:1,profile:1,missionTrack:1,missionOverlay:1,missionPos:1,rarShow:1,autoHover:1,autoUpdate:1,chords:1,overlayKeys:1,rareAlert:1,csvLog:1,hookLeftKey:1,hookRightKey:1,ghUpdate:1,wishAlert:1};
var RAR=[['common','Common','#9CA3AF'],['uncommon','Uncommon','#5EC54F'],['rare','Rare','#3B9BFF'],['epic','Epic','#B061FF'],['legendary','Legendary','#FFB020'],['mythic','Mythic','#FF4D6D']];
var ITYPES=[['gold','Gold'],['gems','Gems'],['exp','EXP'],['bpxp','BP XP'],['perk','Perk'],['chest','Chest'],['artifact','Artifact'],['serum','Serum'],['other','Other']];
var TCOL={gold:'#F5C542',gems:'#7DD3FC',exp:'#C4B5FD',bpxp:'#60A5FA'},lastItems=null;
var TARGETS=[['q','Q · Left hook'],['e','E · Right hook'],['Space','Space · Boost'],['r','R · Reload'],['LButton','Left click · Slash'],['RButton','Right click · Hold'],['f','F · Block'],['LShift','Shift · Run'],['c','C · Slide'],['LAlt','Alt · Climb'],['b','B · Hook break'],['w','W · Swerve forward'],['a','A · Swerve left'],['s','S · Swerve back'],['d','D · Swerve right'],['1','1 · Skill 1'],['2','2 · Skill 2'],['3','3 · Skill 3'],['4','4 · Skill 4'],['5','5 · Skill 5'],['Tab','Tab · Menu']];
var chatting=false,R=[],C=[],bindRow=-1;
var HOOKS={left:['Left Hook','Q'],right:['Right Hook','E'],both:['Double Hook','Q + E']};
var TOGGLES={ontop:'Always on top',anim:'Animations',robloxOnly:'Roblox only',chatPause:'Pause while chatting',overlay:'Status overlay',sounds:'Sound cues',missionTrack:'Track rewards',missionOverlay:'Mission overlay',autoHover:'Auto-read perk names',autoUpdate:'Update alerts',overlayKeys:'Held keys on overlay',rareAlert:'Rare drop sound',csvLog:'Save history',ghUpdate:'GitHub updates',wishAlert:'Wishlist alert'};
var PRAR=[['common','Common','#9CA3AF'],['rare','Rare','#3B9BFF'],['epic','Epic','#B061FF'],['legendary','Legendary','#FFB020'],['mythic','Mythic','#FF4D6D'],['divine','Divine','#F0ABFC']];
var curPage='home',PF='all',HIST=[],histT=0,ghAsk=false;
var macroOn=false,hooking=false;
var THEMES={
midnight:{name:'Midnight',bg:'#0c0a18',bg2:'#1a1530',accent:'#8b5cf6',accent2:'#22d3ee',text:'#eeeaff',muted:'#9893b8',on:'#ffffff',dark:1},
ocean:{name:'Ocean',bg:'#06121d',bg2:'#0d2236',accent:'#38bdf8',accent2:'#2dd4bf',text:'#e5f5ff',muted:'#8cadc2',on:'#04121c',dark:1},
crimson:{name:'Crimson',bg:'#14090c',bg2:'#2a121b',accent:'#f43f5e',accent2:'#fb923c',text:'#ffecef',muted:'#bb949c',on:'#ffffff',dark:1},
emerald:{name:'Emerald',bg:'#06140e',bg2:'#0e281d',accent:'#10b981',accent2:'#a3e635',text:'#e6fff3',muted:'#8db8a4',on:'#03140d',dark:1},
sunset:{name:'Sunset',bg:'#170c0a',bg2:'#2c1810',accent:'#f97316',accent2:'#ec4899',text:'#fff1e8',muted:'#c2a395',on:'#1a0b05',dark:1},
gold:{name:'Gold',bg:'#12100a',bg2:'#272010',accent:'#eab308',accent2:'#f97316',text:'#fff8e6',muted:'#bfae86',on:'#1a1403',dark:1},
mono:{name:'Mono',bg:'#0d0d0f',bg2:'#1c1c20',accent:'#e4e4e7',accent2:'#71717a',text:'#fafafa',muted:'#a1a1aa',on:'#0d0d0f',dark:1},
frost:{name:'Frost',bg:'#e9eef7',bg2:'#ffffff',accent:'#6366f1',accent2:'#06b6d4',text:'#1d2236',muted:'#69708c',on:'#ffffff',dark:0}
};
var WEATHER=[['none','Clear','☀'],['rain','Rain','☂'],['storm','Storm','⚡'],['snow','Snow','❄'],['petals','Petals','✿'],['embers','Embers','✹'],['stars','Stars','★'],['ash','Ash','☁']];
var RANGES={
rIntensity:['intensity',function(v){return v+'%';}],
rWind:['wind',function(v){return v===0?'Calm':(v>0?'→ ':'← ')+Math.abs(v);}],
rSpeed:['speed',function(v){return v+'%';}],
rOpacity:['opacity',function(v){return v+'%';}],
rVolume:['volume',function(v){return v+'%';}]
};
var PAGES=['home','odm','remap','profiles','missions','perks','history','settings'],SUBS=['theme','weather','window','macro'];
function $(id){return document.getElementById(id);}
function el(tag,cls,txt){var e=document.createElement(tag);if(cls)e.className=cls;if(txt)e.textContent=txt;return e;}
function rgba(h,a){var n=parseInt(h.slice(1),16);return 'rgba('+((n>>16)&255)+','+((n>>8)&255)+','+(n&255)+','+a+')';}
function up(n,c){while(n&&n.nodeType===1){if((' '+n.className+' ').indexOf(' '+c+' ')>-1)return n;n=n.parentNode;}return null;}
function setC(n,c,on){if(!n)return;if(on)n.classList.add(c);else n.classList.remove(c);}
function pad(n){return (n<10?'0':'')+n;}
function keyName(k){k=String(k||'');var m={RButton:'Right click',MButton:'Middle click',LButton:'Left click'};if(m[k])return m[k];return k.length===1?k.toUpperCase():k;}
function wName(k){for(var i=0;i<WEATHER.length;i++){if(WEATHER[i][0]===k)return WEATHER[i][1];}return '';}
function hkeys(side){var l=keyName(S.hookLeftKey||'q'),r=keyName(S.hookRightKey||'e');return side==='left'?l:(side==='right'?r:l+' + '+r);}
function save(k,v){S[k]=v;if(ahk){try{ahk.SaveSetting(k,String(v));}catch(x){}}}
function toast(m){var t=$('toast');if(!t)return;t.textContent=m;setC(t,'show',true);clearTimeout(toastT);toastT=setTimeout(function(){setC(t,'show',false);},1800);}
function themeCss(t){
var d=t.dark,a=t.accent,b=t.accent2;
var panel=d?'rgba(255,255,255,.045)':'rgba(255,255,255,.62)';
var line=d?'rgba(255,255,255,.08)':'rgba(30,40,80,.10)';
var hov=d?'rgba(255,255,255,.07)':'rgba(30,40,80,.06)';
var track=d?'rgba(255,255,255,.15)':'rgba(30,40,80,.15)';
var side=d?'rgba(0,0,0,.18)':'rgba(255,255,255,.4)';
return 'html,body{background:'+t.bg+'}'
+'#app{background-color:'+t.bg+';background-image:radial-gradient(circle at 8% 0%,'+rgba(a,d?.28:.2)+','+rgba(a,0)+' 55%),radial-gradient(circle at 100% 100%,'+rgba(b,d?.2:.16)+','+rgba(b,0)+' 50%);color:'+t.text+'}'
+'.desc,.label,.ver,.echip .er{color:'+t.muted+'}'
+'.eyebrow{color:'+a+'}'
+'.titlebar{border-bottom:1px solid '+line+'}'
+'.logo{background:'+a+';background-image:linear-gradient(135deg,'+a+','+b+');color:'+t.on+';box-shadow:0 4px 14px '+rgba(a,.45)+'}'
+'.tag{background:'+rgba(a,.15)+';color:'+a+'}'
+'.winbtn{color:'+t.muted+'}.winbtn:hover{background:'+hov+';color:'+t.text+'}'
+'.side{background:'+side+';border-right:1px solid '+line+'}'
+'.nav{color:'+t.muted+'}.nav:hover{background:'+hov+';color:'+t.text+'}.nav.active{background:'+rgba(a,.14)+';color:'+t.text+'}.nav.active .ico{color:'+a+'}'
+'.indicator{background:'+a+';box-shadow:0 0 12px '+a+'}'
+'.pill{background:'+panel+';border:1px solid '+line+'}'
+'.card,.tile{background:'+panel+';border:1px solid '+line+'}'
+'.hero{background-image:linear-gradient(120deg,'+rgba(a,.22)+','+rgba(b,.06)+');border-color:'+rgba(a,.32)+'}'
+'.tile:hover{border-color:'+rgba(a,.5)+'}'
+'.tile.active{border-color:'+a+';box-shadow:inset 0 0 0 1px '+a+',0 8px 22px '+rgba(a,.22)+'}'
+'.check,.tile.active .sym{color:'+a+'}'
+'.btn{background:'+a+';background-image:linear-gradient(135deg,'+a+','+b+');color:'+t.on+';box-shadow:0 6px 20px '+rgba(a,.35)+'}'
+'.btn.ghost{background:'+hov+';background-image:none;color:'+t.text+';border:1px solid '+line+';box-shadow:none}'
+'.btn.stop{background:#ef4444;background-image:none;color:#fff;box-shadow:0 6px 20px rgba(239,68,68,.35)}'
+'.seg{background:'+hov+';border:1px solid '+line+'}.seg .opt,.seg .mopt,.seg .sopt{color:'+t.muted+'}.seg .opt.active,.seg .mopt.active,.seg .sopt.active{color:'+t.on+'}'
+'.txtin,.rsel{background:'+hov+';border:1px solid '+line+';color:'+t.text+'}'
+'.rsel option{background:'+t.bg2+';color:'+t.text+'}.rsel::-ms-expand{color:'+t.muted+'}'
+'.arrow{color:'+a+'}.ptag{background:'+rgba(a,.15)+';color:'+a+'}'
+'.chip{background:'+panel+';border:1px solid '+line+'}'
+'.dot.fire{background:'+a+';box-shadow:0 0 12px '+a+'}'
+'.htile.firing{border-color:'+a+';box-shadow:inset 0 0 0 1px '+a+',0 0 30px '+rgba(a,.55)+'}'
+'.glider{background:'+a+';box-shadow:0 4px 14px '+rgba(a,.35)+'}'
+'.row+.row,.irow+.irow{border-top:1px solid '+line+'}'
+'.echip{background:'+hov+';border:1px solid '+line+'}.noimg{background:'+hov+'}'
+'.toggle{background:'+track+'}.toggle.on{background:'+a+'}'
+'.kbd{background:'+hov+';border:1px solid '+line+';color:'+t.text+'}'
+'.valtag{color:'+a+'}'
+'input[type=range]::-ms-fill-lower{background:'+a+'}input[type=range]::-ms-fill-upper{background:'+track+'}'
+'.toast{background:'+t.bg2+';border:1px solid '+line+';color:'+t.text+';box-shadow:0 10px 30px rgba(0,0,0,.35)}'
+'.seg .popt{color:'+t.muted+'}.seg .popt.active{color:'+t.on+'}'
+'.bpbar{background:'+track+'}.bpbar div{background:'+a+';background-image:linear-gradient(90deg,'+a+','+b+')}'
+'.pchip.miss{color:'+t.muted+';border-color:'+line+';background:'+hov+'}'
+'.hrow+.hrow{border-top:1px solid '+line+'}.hhead{color:'+t.muted+'}';
}
function applyTheme(name){
if(!THEMES[name])name='midnight';
T=THEMES[name];S.theme=name;
FX=T.dark?'255,255,255':'70,82,120';
RAINC=T.dark?'185,205,255':'70,90,140';
var old=$('themeCss');if(old)old.parentNode.removeChild(old);
var s=document.createElement('style');s.id='themeCss';s.type='text/css';
s.appendChild(document.createTextNode(themeCss(T)));
document.getElementsByTagName('head')[0].appendChild(s);
markActive('themeTiles','data-theme',name);
if(ahk){try{ahk.SetAccent(T.accent);}catch(x){}}
}
function markActive(id,attr,val){var c=$(id);if(!c)return;for(var i=0;i<c.children.length;i++){setC(c.children[i],'active',c.children[i].getAttribute(attr)===val);}}
function buildTiles(){
var box=$('themeTiles'),k,t,tile,pv,i,d,cols;
for(k in THEMES){
t=THEMES[k];tile=el('div','tile');tile.setAttribute('data-theme',k);
pv=el('div','prev');pv.style.backgroundColor=t.bg;pv.style.backgroundImage='linear-gradient(135deg,'+t.bg+' 25%,'+t.bg2+')';
cols=[t.accent,t.accent2,t.text];
for(i=0;i<3;i++){d=el('i');d.style.left=(10+i*18)+'px';d.style.backgroundColor=cols[i];if(i===2)d.style.opacity='.45';pv.appendChild(d);}
tile.appendChild(pv);tile.appendChild(el('div','nm',t.name));tile.appendChild(el('span','check ico',''));
box.appendChild(tile);
}
box=$('weatherTiles');
for(i=0;i<WEATHER.length;i++){
tile=el('div','tile wtile');tile.setAttribute('data-weather',WEATHER[i][0]);
tile.appendChild(el('span','sym',WEATHER[i][2]));tile.appendChild(el('div','nm',WEATHER[i][1]));tile.appendChild(el('span','check ico',''));
box.appendChild(tile);
}
}
function showPage(id){
var navs=document.querySelectorAll('.nav'),i,idx=0,on;
for(i=0;i<navs.length;i++){on=navs[i].getAttribute('data-page')===id;setC(navs[i],'active',on);if(on)idx=i;}
$('ind').style.top=(idx*46+11)+'px';
for(i=0;i<PAGES.length;i++)setC($('page-'+PAGES[i]),'show',PAGES[i]===id);
curPage=id;
if(id==='perks')renderPerks();else if(id==='history')loadHistory();
}
function showSub(id){
var opts=document.querySelectorAll('#seg .opt'),i,idx=0,on;
for(i=0;i<opts.length;i++){on=opts[i].getAttribute('data-sub')===id;setC(opts[i],'active',on);if(on)idx=i;}
$('glider').style.left=(3+idx*92)+'px';
for(i=0;i<SUBS.length;i++)setC($('sub-'+SUBS[i]),'show',SUBS[i]===id);
}
function setRange(id,v){var r=$(id);if(!r)return;r.value=v;$(id+'Val').textContent=RANGES[id][1](v);}
function hookRange(id){
var r=$(id),key=RANGES[id][0];
var h=function(){var v=parseInt(r.value,10);if(isNaN(v)||v===S[key])return;S[key]=v;$(id+'Val').textContent=RANGES[id][1](v);
if(key==='opacity'&&ahk){try{ahk.SetOpacity(v);}catch(x){}}
clearTimeout(r.tm);r.tm=setTimeout(function(){save(key,v);},300);};
r.addEventListener('input',h);r.addEventListener('change',h);
}
function bindRanges(){for(var id in RANGES){hookRange(id);}}
function syncWeatherUI(){markActive('weatherTiles','data-weather',S.weather);$('statWeather').textContent=wName(S.weather)||'Clear';}
function applyAnim(){setC($('app'),'noanim',!S.anim);}
function setKeyLabels(k){var n=keyName(k);$('bindKey').textContent=n;$('statKey').textContent=n;$('sideKey').textContent=n;}
function syncAll(){
applyTheme(S.theme);setWeather(S.weather);syncWeatherUI();
for(var id in RANGES){setRange(id,S[RANGES[id][0]]);}
var tg=document.querySelectorAll('.toggle');
for(var i=0;i<tg.length;i++){setC(tg[i],'on',!!S[tg[i].getAttribute('data-key')]);}
applyAnim();setKeyLabels(S.toggleKey);syncSegs();syncHookUI();renderRemaps();renderChords();renderProfiles();
syncMission();renderRarity();renderItems();renderEarned();renderTitles();renderBp();
}
function lines(s){var o=[],a=String(s||'').split('\n'),i;for(i=0;i<a.length;i++){if(a[i])o.push(a[i].split('\t'));}return o;}
function icon(src){var m;if(src){m=el('img');m.src=src;return m;}return el('span','noimg');}
function syncMission(){var on=!!S.missionTrack;setC($('mDot'),'on',on);$('missionState').textContent=on?'Watching for rewards':'Tracking off';}
function rarOn(r){return (','+S.rarShow+',').indexOf(','+r+',')>-1;}
function renderRarity(){
var box=$('rarChips'),i,c,on,col;
while(box.firstChild)box.removeChild(box.firstChild);
for(i=0;i<RAR.length;i++){
on=rarOn(RAR[i][0]);col=RAR[i][2];
c=el('span','rchip'+(on?'':' off'),RAR[i][1]);c.setAttribute('data-r',RAR[i][0]);
c.style.color=col;c.style.borderColor=on?rgba(col,.7):'transparent';c.style.backgroundColor=rgba(col,on?.14:.06);
box.appendChild(c);
}
}
function toggleRarity(r){
var a=[],i,on,name='';
for(i=0;i<RAR.length;i++){on=rarOn(RAR[i][0]);if(RAR[i][0]===r){on=!on;name=RAR[i][1]+(on?' shown':' hidden');}if(on)a.push(RAR[i][0]);}
save('rarShow',a.join(','));renderRarity();toast(name);
}
function setTag(tag,type){
var label=type,i;
for(i=0;i<ITYPES.length;i++){if(ITYPES[i][0]===type)label=ITYPES[i][1];}
if(TCOL[type]){tag.textContent=String.fromCharCode(0x25CF)+' '+label+' color';tag.style.color=TCOL[type];}
else{tag.textContent='Colored by rarity';tag.style.color='';}
}
function renderItems(){
var box=$('itemList'),s='',L,i,j,f,row,inp,sel,o,tag;
if(ahk){try{s=String(ahk.ItemList()||'');}catch(x){}}
if(s===lastItems)return;
lastItems=s;L=lines(s);
while(box.firstChild)box.removeChild(box.firstChild);
if(!L.length){box.appendChild(el('div','desc empty','No items yet.'));return;}
for(i=0;i<L.length;i++){
f=L[i];row=el('div','irow');
row.appendChild(icon(f[3]));
inp=el('input','txtin iname');inp.type='text';inp.maxLength=24;inp.value=f[1];inp.id='in'+f[0];inp.setAttribute('data-item',f[0]);row.appendChild(inp);
sel=el('select','rsel itype');sel.id='it'+f[0];sel.setAttribute('data-item',f[0]);
for(j=0;j<ITYPES.length;j++){o=el('option','',ITYPES[j][1]);o.value=ITYPES[j][0];sel.appendChild(o);}
row.appendChild(sel);sel.value=f[2];
tag=el('span','itag');tag.id='ig'+f[0];setTag(tag,f[2]);row.appendChild(tag);
box.appendChild(row);
}
}
function saveItem(id){
var n=$('in'+id),s=$('it'+id),ok=0;if(!n||!s||!ahk)return;
try{ok=ahk.SetItem(id,n.value,s.value);}catch(x){}
if(ok==1){setTag($('ig'+id),s.value);lastItems=null;toast('Saved · '+n.value);renderEarned();}
else toast('Could not save that item');
}
function cnum(n){n=+n||0;if(n>=1e6)return (n/1e6).toFixed(2)+'M';if(n>=1e4)return Math.round(n/1e3)+'k';if(n>=1e3)return (n/1e3).toFixed(1)+'k';return n<10&&n%1?n.toFixed(1):String(Math.round(n));}
function trackMs(){var t0=0,ms;if(ahk){try{t0=parseFloat(ahk.TrackStart());}catch(x){}}ms=new Date().getTime()-t0;return t0>0&&ms>0?ms:0;}
function perHour(n,ms){return cnum(n*3600000/ms)+'/h';}
function renderEarned(){
var box=$('earnList'),L=[],r=0,i,f,c,sp,ms=trackMs(),rated=ms>=300000;
if(ahk){try{L=lines(ahk.SessionList());r=parseInt(ahk.SessionRounds(),10)||0;}catch(x){}}
$('roundsTxt').textContent=r+(r===1?' round':' rounds')+(rated&&r?' · '+perHour(r,ms):'');
while(box.firstChild)box.removeChild(box.firstChild);
if(!L.length){box.appendChild(el('div','desc','Nothing yet. Rewards show up here after each mission, raid or wave while Track rewards is on.'));return;}
for(i=0;i<L.length;i++){
f=L[i];c=el('span','echip');c.appendChild(icon(f[3]));
sp=el('span','en',f[0]);sp.style.color='#'+f[1];c.appendChild(sp);
c.appendChild(el('span','ea',f[2]));
if(rated&&f[5]==='1')c.appendChild(el('span','er',perHour(parseFloat(f[4])||0,ms)));
box.appendChild(c);
}
}
function mmss(ms){var s=Math.round((+ms||0)/1000),m=Math.floor(s/60);return m+':'+pad(s%60);}
function renderTitles(){
var box=$('titleList'),L=[],i,f,n,parts,row,info,tm,tx;
if(ahk){try{L=lines(ahk.TitleList());}catch(x){}}
while(box.firstChild)box.removeChild(box.firstChild);
if(!L.length){box.appendChild(el('div','desc empty','Nothing yet.'));return;}
for(i=0;i<L.length;i++){
f=L[i];n=parseInt(f[1],10)||1;parts=[];
if(+f[2])parts.push(cnum(f[2]/n)+' gold');
if(+f[3])parts.push(cnum(f[3]/n)+' EXP');
if(+f[4])parts.push(cnum(f[4]/n)+' gems');
if(+f[6])parts.push(cnum(f[6]/n)+' BP XP');
row=el('div','row');info=el('div','grow');
info.appendChild(el('div','title',f[0]));
info.appendChild(el('div','desc',(parts.length?parts.join(' · ')+' per round':'No gold, EXP, gems or BP XP read')+(+f[5]?' · '+f[5]+' legendary / mythic':'')));
tm=parseInt(f[7],10)||0;
if(tm){
tx='Round time · avg '+mmss(f[8]/tm)+' · best '+mmss(f[9]);
if(+f[10]&&+f[8])tx+=' · '+cnum(f[10]*3600000/f[8])+' gold/h';
info.appendChild(el('div','desc',tx+' ('+tm+(tm===1?' timed round)':' timed rounds)')));
}
row.appendChild(info);
row.appendChild(el('span','kbd',n+(n===1?' round':' rounds')));
box.appendChild(row);
}
}
function onRewards(){renderEarned();renderItems();renderTitles();renderBp();if(curPage==='perks')renderPerks();return 1;}
function renderBp(){
var f=[],t,x,m,got,r,avg,left,d,k;
if(ahk){try{f=String(ahk.BpInfo()).split('\t');}catch(er){}}
t=parseInt(f[0],10)||0;x=parseInt(f[1],10)||0;m=parseInt(f[2],10)||0;got=parseInt(f[3],10)||0;r=parseInt(f[4],10)||0;
if(!m){$('bpTierLbl').textContent='Not set';$('bpFill').style.width='0';$('bpDesc').textContent='Type in your tier and XP below to start'+(got?' · '+cnum(got)+' BP XP read this session':'');return;}
$('bpTierLbl').textContent='Tier '+t;
$('bpFill').style.width=Math.min(100,Math.round(x*100/m))+'%';
left=m-x;avg=(r&&got)?got/r:0;
d=cnum(x)+' / '+cnum(m)+' XP · '+cnum(left)+' to tier '+(t+1);
if(avg){k=Math.ceil(left/avg);d+=' · about '+k+(k===1?' round':' rounds')+' at '+cnum(avg)+' per round (this session)';}
$('bpDesc').textContent=d;
}
function setBp(){
var ok=0;if(ahk){try{ok=ahk.BpSet($('bpTier').value,$('bpXp').value,$('bpMax').value);}catch(er){}}
if(ok==1){$('bpTier').value='';$('bpXp').value='';$('bpMax').value='';renderBp();toast('Battle pass set');}
else toast('Type whole numbers: tier, XP and Max (XP below Max)');
}
function setPF(f){
PF=f;var os=document.querySelectorAll('#perkSeg .popt'),i,idx=0,on;
for(i=0;i<os.length;i++){on=os[i].getAttribute('data-f')===f;setC(os[i],'active',on);if(on)idx=i;}
$('pglider').style.left=(3+idx*64)+'px';renderPerks();
}
function renderPerks(){
var box=$('perkGroups'),L=[],i,j,g,card,tt,chips,c,f,have,tot,got=0,list,on,col,msg;
if(ahk){try{L=lines(ahk.PerkList());}catch(er){}}
while(box.firstChild)box.removeChild(box.firstChild);
for(i=0;i<L.length;i++){if(+L[i][2])got++;}
$('perkCount').textContent=got+' / '+L.length+' collected';
for(g=0;g<PRAR.length;g++){
list=[];have=0;tot=0;
for(i=0;i<L.length;i++){
f=L[i];if(f[1]!==PRAR[g][0])continue;tot++;if(+f[2])have++;
if(PF==='miss'&&+f[2])continue;if(PF==='wish'&&f[4]!=='1')continue;list.push(f);
}
if(!list.length)continue;
col=PRAR[g][2];card=el('div','card');
tt=el('div','title',PRAR[g][1]+' · '+have+' / '+tot);tt.style.color=col;card.appendChild(tt);
chips=el('div','pchips');
for(j=0;j<list.length;j++){
f=list[j];on=+f[2]>0;
c=el('span','pchip'+(on?'':' miss'),(f[4]==='1'?String.fromCharCode(0x2605)+' ':'')+f[0]);
c.setAttribute('data-perk',f[0]);c.setAttribute('data-wish',f[4]);
if(on){c.style.color=col;c.style.borderColor=rgba(col,.6);c.style.backgroundColor=rgba(col,.12);c.appendChild(el('span','pc',String.fromCharCode(0x00D7)+f[2]));c.title='First got '+f[3];}
else c.title='Not got yet';
chips.appendChild(c);
}
card.appendChild(chips);box.appendChild(card);
}
if(!box.firstChild){
msg=!L.length?'The perk list could not be loaded.':(PF==='wish'?'Your wishlist is empty. Click a perk under All to add it.':'You have every perk.');
box.appendChild(el('div','card desc',msg));
}
}
function toggleWish(n){
var name=n.getAttribute('data-perk'),on=n.getAttribute('data-wish')==='1'?0:1,ok=0;
if(ahk){try{ok=ahk.SetWish(name,on);}catch(er){}}
if(ok==1){renderPerks();toast((on?'On your wishlist · ':'Off your wishlist · ')+name);}else toast('Could not change the wishlist');
}
function onPerks(){if(curPage==='perks')renderPerks();return 1;}
function loadHistory(){
var s='',days={},res={},i,d,ds=[],rs=[];
if(ahk){try{s=String(ahk.HistoryRows()||'');}catch(er){}}
HIST=lines(s);
for(i=0;i<HIST.length;i++){
d=HIST[i][0].slice(0,10);if(!days[d]){days[d]=1;ds.push(d);}
if(!res[HIST[i][1]]){res[HIST[i][1]]=1;rs.push(HIST[i][1]);}
}
ds.sort();ds.reverse();rs.sort();
fillSel('hDay','All days',ds);fillSel('hRes','All results',rs);
renderHistory();
}
function fillSel(id,first,vals){
var sel=$(id),cur=sel.value,i,o,has=false;
while(sel.firstChild)sel.removeChild(sel.firstChild);
o=el('option','',first);o.value='';sel.appendChild(o);
for(i=0;i<vals.length;i++){o=el('option','',vals[i]);o.value=vals[i];sel.appendChild(o);if(vals[i]===cur)has=true;}
sel.value=has?cur:'';
}
function hcell(row,txt,cls,color){var c=el('span',cls||'',String(txt));if(color)c.style.color=color;row.appendChild(c);return c;}
function rarCol(r){for(var i=0;i<RAR.length;i++){if(RAR[i][0]===r)return RAR[i][2];}return '';}
function renderHistory(){
var day=$('hDay').value,rs=$('hRes').value,q=String($('hItem').value||'').toLowerCase(),i,f,M=[],D={},dk=[],k,e,box,row,n,shown,col,typ,cur;
for(i=0;i<HIST.length;i++){
f=HIST[i];
if(day&&f[0].slice(0,10)!==day)continue;if(rs&&f[1]!==rs)continue;if(q&&f[2].toLowerCase().indexOf(q)<0)continue;
M.push(f);
}
for(i=0;i<M.length;i++){
f=M[i];k=f[0].slice(0,10);
if(!D[k]){D[k]={r:{},n:0,gold:0,exp:0,gems:0,bpxp:0,rare:0};dk.push(k);}
e=D[k];if(!e.r[f[0]+'|'+f[1]]){e.r[f[0]+'|'+f[1]]=1;e.n++;}
n=parseInt(f[5],10)||0;typ=f[3];cur=(typ==='gold'||typ==='exp'||typ==='gems'||typ==='bpxp');
if(cur)e[typ]+=n;else if(typ!=='chest'&&(f[4]==='legendary'||f[4]==='mythic'))e.rare+=n;
}
dk.sort();dk.reverse();
box=$('hDays');while(box.firstChild)box.removeChild(box.firstChild);
if(!dk.length){box.appendChild(el('div','desc empty',HIST.length?'Nothing matches these filters.':'No history yet. Rounds are saved to history.csv while Save history is on (Missions).'));}
else{
row=el('div','hrow hhead');hcell(row,'Day','hd');hcell(row,'Rounds');hcell(row,'Gold');hcell(row,'EXP');hcell(row,'Gems');hcell(row,'BP XP');hcell(row,'Leg / Myth');box.appendChild(row);
for(i=0;i<dk.length;i++){
e=D[dk[i]];row=el('div','hrow');
hcell(row,dk[i],'hd');hcell(row,e.n);hcell(row,cnum(e.gold),'',TCOL.gold);hcell(row,cnum(e.exp),'',TCOL.exp);hcell(row,cnum(e.gems),'',TCOL.gems);hcell(row,cnum(e.bpxp),'',TCOL.bpxp);hcell(row,e.rare,'',e.rare?'#FFB020':'');
box.appendChild(row);
}
}
box=$('hRows');while(box.firstChild)box.removeChild(box.firstChild);
shown=Math.min(M.length,150);
$('hRowsTitle').textContent=M.length?('Rows · newest '+shown+' of '+M.length):'Rows';
if(M.length){row=el('div','hrow hhead');hcell(row,'Time','hd');hcell(row,'Result','hr');hcell(row,'Item','hg');hcell(row,'Amount');box.appendChild(row);}
for(i=M.length-1;i>=M.length-shown;i--){
f=M[i];typ=f[3];col=TCOL[typ]||(typ==='chest'?'':rarCol(f[4]));
row=el('div','hrow');hcell(row,f[0].slice(5,16),'hd');hcell(row,f[1],'hr');
hcell(row,f[2]+(f[4]&&!TCOL[typ]&&typ!=='chest'?' · '+f[4]:''),'hg',col);
hcell(row,TCOL[typ]?cnum(f[5]):String.fromCharCode(0x00D7)+f[5]);
box.appendChild(row);
}
$('hNote').textContent=HIST.length?(HIST.length+' rows loaded from history.csv'+(HIST.length>=10000?' (the newest 10,000)':'')):'';
}
function onGh(msg,manual){$('ghState').textContent=String(msg);if(manual==1&&ghAsk)toast(String(msg));return 1;}
function ghCheck(){var ok=0;if(ahk){try{ok=ahk.GhCheck();}catch(er){}}if(ok==1){ghAsk=true;}else toast('Already checking');}
function resetEarned(btn){
if(btn.getAttribute('data-sure')!=='1'){btn.setAttribute('data-sure','1');btn.textContent='Sure?';setTimeout(function(){btn.setAttribute('data-sure','0');btn.textContent='Reset';},2500);return;}
btn.setAttribute('data-sure','0');btn.textContent='Reset';
try{ahk.ResetSession();}catch(x){}
renderEarned();renderTitles();renderBp();toast('Session rewards cleared');
}
function syncSegs(){
var sg=document.querySelectorAll('.seg[data-key]'),i,j,os,w,idx,on;
for(i=0;i<sg.length;i++){
os=sg[i].querySelectorAll('.sopt');w=parseInt(sg[i].getAttribute('data-w'),10)||92;idx=0;
for(j=0;j<os.length;j++){on=os[j].getAttribute('data-val')===String(S[sg[i].getAttribute('data-key')]);setC(os[j],'active',on);if(on)idx=j;}
sg[i].querySelector('.glider').style.left=(3+idx*w)+'px';
}
}
function syncHookUI(){
if(!HOOKS[S.hookSide])S.hookSide='both';
if(S.hookMode!=='toggle')S.hookMode='hold';
markActive('hookTiles','data-hook',S.hookSide);
var ms=document.querySelectorAll('#modeSeg .mopt'),i,idx=0,on;
for(i=0;i<ms.length;i++){on=ms[i].getAttribute('data-mode')===S.hookMode;setC(ms[i],'active',on);if(on)idx=i;}
$('mglider').style.left=(3+idx*92)+'px';
var tg=S.hookMode==='toggle';
$('modeDesc').textContent=tg?'Press the key once to fire, press it again to let go':'Hooks stay out while you hold the key';
var k=keyName(S.hookKey);$('hookKeyLbl').textContent=k;$('homeHookKey').textContent=k;
var kl=keyName(S.hookLeftKey||'q'),kr=keyName(S.hookRightKey||'e');
$('hlLbl').textContent=kl;$('hrLbl').textContent=kr;$('tkL').textContent=kl;$('tkR').textContent=kr;$('tkBL').textContent=kl;$('tkBR').textContent=kr;
$('homeOdm').textContent=HOOKS[S.hookSide][0]+' ('+hkeys(S.hookSide)+') · '+(tg?'Toggle':'Hold')+' mode'+(S.profile?' · '+S.profile:'');
$('switchKeyLbl').textContent=S.switchKey?keyName(S.switchKey):'None';
$('profActive').textContent=S.profile?'Active · '+S.profile:'No profile loaded';
hookChip();
}
function hookChip(){
var d=$('hookDot');setC(d,'on',macroOn&&!hooking&&!chatting);setC(d,'fire',hooking);
$('hookState').textContent=chatting?'Paused · chat open':(hooking?'Hooking · '+hkeys(S.hookSide):(macroOn?'Ready · press '+keyName(S.hookKey):'Macro stopped'));
}
function onChat(on){chatting=(on==1);hookChip();return 1;}
function onSide(s){S.hookSide=String(s);syncHookUI();onHook(hooking?1:0);return 1;}
function parseRemaps(s){var out=[],p=String(s||'').split('|'),i,q;for(i=0;i<p.length;i++){q=p[i].split('>');if(q.length===2&&q[0]&&q[1])out.push({f:q[0],t:q[1]});}return out;}
function tIndex(t){t=String(t).toLowerCase();for(var i=0;i<TARGETS.length;i++){if(TARGETS[i][0].toLowerCase()===t)return i;}return -1;}
function tName(t){var i=tIndex(t);return i>-1?TARGETS[i][1]:keyName(t)+' · other key';}
function remapUsed(k,skip){k=String(k).toLowerCase();for(var i=0;i<R.length;i++){if(i!==skip&&R[i].f.toLowerCase()===k)return true;}return false;}
function remapStr(){var a=[],i;for(i=0;i<R.length;i++)a.push(R[i].f+'>'+R[i].t);return a.join('|');}
function renderRemaps(){
R=parseRemaps(S.remaps);
var box=$('remapList'),i,j,row,sel,o,kb,b,ti;
while(box.firstChild)box.removeChild(box.firstChild);
if(!R.length)box.appendChild(el('div','desc empty','No remaps yet. Click Add remap, then press the key you want to use.'));
for(i=0;i<R.length;i++){
row=el('div','row rrow');
kb=el('span','kbd',keyName(R[i].f));kb.id='rk'+i;row.appendChild(kb);
row.appendChild(el('span','arrow',String.fromCharCode(0x2192)));
sel=el('select','rsel');sel.setAttribute('data-i',String(i));
for(j=0;j<TARGETS.length;j++){o=el('option','',TARGETS[j][1]);o.value=TARGETS[j][0];sel.appendChild(o);}
ti=tIndex(R[i].t);
if(ti<0){o=el('option','',tName(R[i].t));o.value=R[i].t;sel.appendChild(o);}
o=el('option','','Other key...');o.value='__other';sel.appendChild(o);
row.appendChild(sel);
sel.value=ti<0?R[i].t:TARGETS[ti][0];
row.appendChild(el('div','grow'));
b=el('div','btn ghost sm rbtn','Change');b.setAttribute('data-act','from');b.setAttribute('data-i',String(i));row.appendChild(b);
b=el('div','btn ghost sm rbtn','Remove');b.setAttribute('data-act','del');b.setAttribute('data-i',String(i));row.appendChild(b);
box.appendChild(row);
}
$('addRemapTxt').textContent=R.length>=8?'8 of 8 used':'Add remap';
}
function commitRemaps(msg){
var want=remapStr(),got=want;
if(ahk){try{got=String(ahk.SetRemaps(want));}catch(x){}}
S.remaps=got;renderRemaps();
if(got!==want)toast('That key is already used by Nexus');else if(msg)toast(msg);
}
function parseChords(s){
var out=[],p=String(s||'').split('|'),i,j,q,ks,t;
for(i=0;i<p.length;i++){q=p[i].split('>');if(q.length!==2||!q[0]||!q[1])continue;ks=q[1].split('+');t=[];for(j=0;j<ks.length;j++){if(ks[j])t.push(ks[j]);}if(t.length)out.push({f:q[0],t:t});}
return out;
}
function chordStr(){var a=[],i;for(i=0;i<C.length;i++)a.push(C[i].f+'>'+C[i].t.join('+'));return a.join('|');}
function chordUsed(k,skip){k=String(k).toLowerCase();for(var i=0;i<C.length;i++){if(i!==skip&&C[i].f.toLowerCase()===k)return true;}return false;}
function renderChords(){
C=parseChords(S.chords);
var box=$('chordList'),i,j,row,kb,keys,ch,x,sel,o,b;
while(box.firstChild)box.removeChild(box.firstChild);
if(!C.length)box.appendChild(el('div','desc empty','No chords yet. Click Add chord, then press the key you want to use.'));
for(i=0;i<C.length;i++){
row=el('div','row rrow crow');
kb=el('span','kbd',keyName(C[i].f));kb.id='ck'+i;row.appendChild(kb);
row.appendChild(el('span','arrow',String.fromCharCode(0x2192)));
keys=el('div','ckeys');
for(j=0;j<C[i].t.length;j++){
ch=el('span','kbd kchip',keyName(C[i].t[j]));ch.title=tName(C[i].t[j]);
x=el('span','kx',String.fromCharCode(0x00D7));x.setAttribute('data-i',String(i));x.setAttribute('data-j',String(j));ch.appendChild(x);
keys.appendChild(ch);
}
row.appendChild(keys);
if(C[i].t.length<4){
sel=el('select','rsel csel');sel.setAttribute('data-i',String(i));
o=el('option','','+ Add game key');o.value='';sel.appendChild(o);
for(j=0;j<TARGETS.length;j++){o=el('option','',TARGETS[j][1]);o.value=TARGETS[j][0];sel.appendChild(o);}
o=el('option','','Other key...');o.value='__other';sel.appendChild(o);
row.appendChild(sel);sel.value='';
}
b=el('div','btn ghost sm cbtn','Change');b.setAttribute('data-act','from');b.setAttribute('data-i',String(i));row.appendChild(b);
b=el('div','btn ghost sm cbtn','Remove');b.setAttribute('data-act','del');b.setAttribute('data-i',String(i));row.appendChild(b);
box.appendChild(row);
}
$('addChordTxt').textContent=C.length>=6?'6 of 6 used':'Add chord';
}
function commitChords(msg){
var want=chordStr(),got=want;
if(ahk){try{got=String(ahk.SetChords(want));}catch(x){}}
S.chords=got;renderChords();
if(got!==want)toast('That key is already used by Nexus or not allowed');else if(msg)toast(msg);
}
function addChordKey(i,k){
if(!C[i])return;k=String(k);
if(C[i].t.length>=4){toast('Up to 4 game keys per chord');renderChords();return;}
for(var j=0;j<C[i].t.length;j++){if(C[i].t[j].toLowerCase()===k.toLowerCase()){toast('Already in this chord');renderChords();return;}}
C[i].t.push(k);commitChords('Game key · '+tName(k));
}
function profNames(){var s='',a,o=[],i;if(ahk){try{s=String(ahk.ProfileList()||'');}catch(x){}}a=s.split('|');for(i=0;i<a.length;i++){if(a[i])o.push(a[i]);}return o;}
function pget(n,k){try{return String(ahk.ProfileGet(n,k)||'');}catch(x){return '';}}
function cleanName(s){return String(s||'').replace(/[^A-Za-z0-9 _\-]/g,'').replace(/^\s+|\s+$/g,'').slice(0,20);}
function renderProfiles(){
var box=$('profList'),names=profNames(),i,n,row,info,tt,side,rm,cnt,sw,b,cs,cc,hl,hr;
while(box.firstChild)box.removeChild(box.firstChild);
if(!names.length){box.appendChild(el('div','desc empty','No profiles yet. Type a name above and click Save.'));return;}
for(i=0;i<names.length;i++){
n=names[i];side=pget(n,'hookSide');rm=pget(n,'remaps');cnt=rm?rm.split('|').length:0;sw=pget(n,'switchKey');cs=pget(n,'chords');cc=cs?cs.split('|').length:0;
hl=pget(n,'hookLeftKey')||'q';hr=pget(n,'hookRightKey')||'e';
row=el('div','row');info=el('div','grow');
tt=el('div','title',n);if(n===S.profile)tt.appendChild(el('span','ptag','ACTIVE'));info.appendChild(tt);
info.appendChild(el('div','desc',(HOOKS[side]?HOOKS[side][0]:'Double Hook')+' · '+(pget(n,'hookMode')==='toggle'?'Toggle':'Hold')+' · key '+keyName(pget(n,'hookKey'))+(sw?' · switch '+keyName(sw):'')+' · '+cnt+(cnt===1?' remap':' remaps')+(cc?' · '+cc+(cc===1?' chord':' chords'):'')+(hl!=='q'||hr!=='e'?' · hooks '+keyName(hl)+' / '+keyName(hr):'')));
row.appendChild(info);
b=el('div','btn sm pbtn','Load');b.setAttribute('data-act','load');b.setAttribute('data-name',n);row.appendChild(b);
b=el('div','btn ghost sm pbtn','Update');b.setAttribute('data-act','update');b.setAttribute('data-name',n);row.appendChild(b);
b=el('div','btn ghost sm pbtn','Code');b.setAttribute('data-act','code');b.setAttribute('data-name',n);row.appendChild(b);
b=el('div','btn ghost sm pbtn','Delete');b.setAttribute('data-act','del');b.setAttribute('data-name',n);row.appendChild(b);
box.appendChild(row);
}
}
function reloadMacroKeys(){
var ks=['hookKey','hookSide','hookMode','switchKey','remaps','chords','profile','hookLeftKey','hookRightKey'],i;
for(i=0;i<ks.length;i++){try{S[ks[i]]=String(ahk.LoadSetting(ks[i],String(DEF[ks[i]])));}catch(x){}}
syncHookUI();renderRemaps();renderChords();renderProfiles();
}
function saveProfile(name,isNew){
name=cleanName(name);if(!name){toast('Type a profile name first');return;}
var ok=0;try{ok=ahk.ProfileSave(name);}catch(x){}
if(ok==1){S.profile=name;if(isNew)$('profName').value='';renderProfiles();syncHookUI();toast((isNew?'Saved · ':'Updated · ')+name);}
else toast('Could not save that profile');
}
function loadProfile(name){var ok=0;try{ok=ahk.ProfileLoad(name);}catch(x){}if(ok==1){reloadMacroKeys();toast('Loaded · '+name);}else toast('Could not load that profile');}
function shareCode(n){var c='';try{c=String(ahk.ProfileCode(n)||'');}catch(x){}toast(c?'Share code copied · paste it to a friend':'Could not make a code for that profile');}
function importCode(){
var v=$('shareIn').value,name='';try{name=String(ahk.ProfileImport(v)||'');}catch(x){}
if(name){$('shareIn').value='';renderProfiles();toast('Imported · '+name+' · click Load to use it');}
else toast(v?'That is not a Nexus share code':'No Nexus share code on the clipboard');
}
function deleteProfile(n,btn){
if(btn.getAttribute('data-sure')!=='1'){btn.setAttribute('data-sure','1');btn.textContent='Sure?';setTimeout(function(){btn.setAttribute('data-sure','0');btn.textContent='Delete';},2500);return;}
try{ahk.ProfileDelete(n);}catch(x){}
if(S.profile===n)S.profile='';
renderProfiles();syncHookUI();toast('Deleted · '+n);
}
function onHook(on){
hooking=(on==1);var c=$('hookTiles');
for(var i=0;i<c.children.length;i++){setC(c.children[i],'firing',hooking&&c.children[i].getAttribute('data-hook')===S.hookSide);}
hookChip();return 1;
}
function bindLbl(which){
if(which==='hook')return $('hookKeyLbl');if(which==='toggle')return $('bindKey');if(which==='switch')return $('switchKeyLbl');
if(which==='hl')return $('hlLbl');if(which==='hr')return $('hrLbl');
if(which==='rfrom')return bindRow<0?$('addRemapTxt'):$('rk'+bindRow);
if(which==='cfrom')return bindRow<0?$('addChordTxt'):$('ck'+bindRow);return null;
}
function startBind(which,row){
if(binding||!ahk)return;
if(which!=='hook'&&which!=='switch'&&which!=='rfrom'&&which!=='rto'&&which!=='cfrom'&&which!=='cto'&&which!=='hl'&&which!=='hr')which='toggle';
binding=which;bindRow=(typeof row==='number')?row:-1;
var b=bindLbl(which);if(b){b.textContent='Press a key';setC(b,'wait',true);}
if(which==='rto'||which==='cto')toast('Press the key the game should get. Esc cancels.');
else if((which==='rfrom'||which==='cfrom')&&bindRow<0)toast('Press the key you want to use. Esc cancels.');
try{ahk.StartBind(which);}catch(x){binding=false;if(b)setC(b,'wait',false);}
}
function onKeyBound(which,k,ok){
binding=false;ok=parseInt(ok,10)||0;k=String(k||'');
var b=bindLbl(which),used='That key is already used by Nexus',nm;
if(b)setC(b,'wait',false);
if(which==='rfrom'||which==='rto'){
if(ok===1&&which==='rfrom'&&remapUsed(k,bindRow))toast(used);
else if(ok===1&&which==='rfrom'){if(bindRow<0)R.push({f:k,t:'Space'});else R[bindRow].f=k;commitRemaps(bindRow<0?'Remap added · now pick the game key':'Remap key · '+keyName(k));return 1;}
else if(ok===1&&R[bindRow]){R[bindRow].t=k;commitRemaps('Game key · '+keyName(k));return 1;}
else toast(ok===2?used:'Key not changed');
renderRemaps();return 1;
}
if(which==='cfrom'||which==='cto'){
if(ok===1&&which==='cfrom'&&chordUsed(k,bindRow))toast(used);
else if(ok===1&&which==='cfrom'){if(bindRow<0)C.push({f:k,t:[S.hookLeftKey||'q',S.hookRightKey||'e']});else C[bindRow].f=k;commitChords(bindRow<0?'Chord added (both hooks) · add more game keys':'Chord key · '+keyName(k));return 1;}
else if(ok===1&&C[bindRow]){addChordKey(bindRow,k);return 1;}
else toast(ok===2?used:'Key not changed');
renderChords();return 1;
}
if(which==='hl'||which==='hr'){
if(k){if(which==='hl')S.hookLeftKey=k;else S.hookRightKey=k;}
syncHookUI();
toast(ok===1?(which==='hl'?'Left':'Right')+' hook game key · '+keyName(k):(ok===2?'Use a different key for each hook':'Key not changed'));
return 1;
}
if(which==='hook'){S.hookKey=k;syncHookUI();}
else if(which==='switch'){S.switchKey=k;syncHookUI();}
else{S.toggleKey=k;setKeyLabels(k);}
nm=which==='hook'?'Hook key':(which==='switch'?'Quick switch key':'Show / hide key');
toast(ok===1?(k?nm+' · '+keyName(k):nm+' removed'):(ok===2?used:'Key not changed'));
return 1;
}
function setMacroUI(on){
macroOn=on;
var bs=document.querySelectorAll('.macrobtn');
for(var i=0;i<bs.length;i++){
bs[i].querySelector('.mtxt').textContent=on?'Stop Macro':'Start Macro';
bs[i].querySelector('.mico').textContent=String.fromCharCode(on?0xE71A:0xE768);
setC(bs[i],'stop',on);
}
$('statStatus').textContent=on?'Running':'Idle';
$('sideStatus').textContent=on?'Macro running':'Macro idle';setC($('sideDot'),'on',on);
if(!on)onHook(0);else hookChip();
}
function toggleMacro(){var on=0;if(ahk){try{on=ahk.ToggleMacro();}catch(x){}}on=(on==1);setMacroUI(on);toast(on?'Macro started':'Macro stopped');}
function resetAll(){
for(var k in DEF){if(!NORESET[k])save(k,DEF[k]);}
if(ahk){try{ahk.SaveSetting('toggleKey',DEF.toggleKey);}catch(x){}}
S.toggleKey=DEF.toggleKey;syncAll();toast('Settings reset');
}
document.oncontextmenu=function(){return false;};
document.ondragstart=function(){return false;};
document.onselectstart=function(e){e=e||window.event;var t=e.target||e.srcElement;return !!(t&&t.tagName==='INPUT');};
document.onmousedown=function(e){
e=e||window.event;var t=e.target||e.srcElement;
if(up(t,'titlebar')&&!up(t,'winbtn')){if(ahk){try{ahk.Drag();}catch(x){}}return false;}
};
document.onclick=function(e){
e=e||window.event;var t=e.target||e.srcElement,n,k,v;
if((n=up(t,'winbtn'))){if(ahk){try{if(n.id==='btnClose'){ahk.Close();}else{ahk.Minimize();}}catch(x){}}return;}
if((n=up(t,'nav'))){showPage(n.getAttribute('data-page'));return;}
if((n=up(t,'opt'))){showSub(n.getAttribute('data-sub'));return;}
if((n=up(t,'sopt'))){k=n.parentNode.getAttribute('data-key');v=n.getAttribute('data-val');if(k&&v!==S[k]){save(k,v);syncSegs();toast((k==='missionPos'?'Mission overlay · ':'Overlay · ')+n.textContent);}return;}
if((n=up(t,'popt'))){setPF(n.getAttribute('data-f'));return;}
if((n=up(t,'pchip'))){toggleWish(n);return;}
if(up(t,'bpset')){setBp();return;}
if(up(t,'shareimp')){importCode();return;}
if(up(t,'ghcheck')){ghCheck();return;}
if(up(t,'histload')){loadHistory();toast('History reloaded');return;}
if((n=up(t,'rchip'))){toggleRarity(n.getAttribute('data-r'));return;}
if(up(t,'mprev')){if(ahk){try{ahk.PreviewMission();}catch(x){}}toast('Preview · look at the corner of your screen');return;}
if((n=up(t,'earnreset'))){resetEarned(n);return;}
if(up(t,'addremap')){if(R.length>=8){toast('You can have up to 8 remaps');return;}startBind('rfrom',-1);return;}
if((n=up(t,'rbtn'))){v=parseInt(n.getAttribute('data-i'),10);if(n.getAttribute('data-act')==='del'){R.splice(v,1);commitRemaps('Remap removed');}else{startBind('rfrom',v);}return;}
if(up(t,'addchord')){if(C.length>=6){toast('You can have up to 6 chords');return;}startBind('cfrom',-1);return;}
if((n=up(t,'kx'))){v=parseInt(n.getAttribute('data-i'),10);k=parseInt(n.getAttribute('data-j'),10);if(!C[v])return;if(C[v].t.length<2){toast('A chord needs a game key · Remove deletes the chord');return;}C[v].t.splice(k,1);commitChords('Game key removed');return;}
if((n=up(t,'cbtn'))){v=parseInt(n.getAttribute('data-i'),10);if(n.getAttribute('data-act')==='del'){C.splice(v,1);commitChords('Chord removed');}else{startBind('cfrom',v);}return;}
if(up(t,'openhist')){v=0;if(ahk){try{v=ahk.OpenHistory();}catch(x){}}toast(v==1?'Opening history.csv':'No rounds saved yet');return;}
if(up(t,'profnew')){saveProfile($('profName').value,true);return;}
if((n=up(t,'pbtn'))){k=n.getAttribute('data-name');v=n.getAttribute('data-act');if(v==='load')loadProfile(k);else if(v==='update')saveProfile(k,false);else if(v==='code')shareCode(k);else deleteProfile(k,n);return;}
if((n=up(t,'mopt'))){k=n.getAttribute('data-mode');if(k&&k!==S.hookMode){save('hookMode',k);syncHookUI();toast((k==='toggle'?'Toggle':'Hold')+' mode');}return;}
if((n=up(t,'htile'))){k=n.getAttribute('data-hook');if(HOOKS[k]&&k!==S.hookSide){save('hookSide',k);syncHookUI();toast(HOOKS[k][0]+' · '+hkeys(k));}return;}
if((n=up(t,'tile'))){
k=n.getAttribute('data-theme');
if(k){if(k!==S.theme){applyTheme(k);save('theme',k);toast('Theme · '+THEMES[k].name);}return;}
k=n.getAttribute('data-weather');
if(k&&k!==S.weather){save('weather',k);setWeather(k);syncWeatherUI();toast('Weather · '+wName(k));}
return;
}
if((n=up(t,'toggle'))){k=n.getAttribute('data-key');v=S[k]?0:1;setC(n,'on',v===1);save(k,v);if(k==='anim')applyAnim();if(k==='missionTrack')syncMission();toast((TOGGLES[k]||k)+(v?' on':' off'));return;}
if((n=up(t,'bindbtn'))){startBind(n.getAttribute('data-bind'));return;}
if(up(t,'resetbtn')){resetAll();return;}
if(up(t,'macrobtn')){toggleMacro();}
};
document.addEventListener('change',function(e){
var t=e.target;if(!t||!t.getAttribute)return;
if(t.id==='hDay'||t.id==='hRes'){renderHistory();return;}
if(t.getAttribute('data-item')){saveItem(t.getAttribute('data-item'));return;}
if((' '+t.className+' ').indexOf(' csel ')>-1){
var ci=parseInt(t.getAttribute('data-i'),10);if(!C[ci])return;
if(binding){renderChords();return;}
if(t.value==='')return;
if(t.value==='__other'){startBind('cto',ci);return;}
addChordKey(ci,t.value);return;
}
if((' '+t.className+' ').indexOf(' rsel ')<0)return;
var i=parseInt(t.getAttribute('data-i'),10);if(!R[i])return;
if(binding){renderRemaps();return;}
if(t.value==='__other'){startBind('rto',i);return;}
R[i].t=t.value;commitRemaps('Game key · '+tName(t.value));
},false);
document.addEventListener('keydown',function(e){
var t=e.target;if(!t||e.keyCode!==13)return;
if(t.id==='profName')saveProfile(t.value,true);
else if(t.id==='shareIn')importCode();
else if(t.id==='bpTier'||t.id==='bpXp'||t.id==='bpMax')setBp();
else if(t.getAttribute&&t.getAttribute('data-item'))t.blur();
},false);
document.addEventListener('keyup',function(e){var t=e.target;if(t&&t.id==='hItem'){clearTimeout(histT);histT=setTimeout(renderHistory,250);}},false);
window.onresize=function(){fit();};
    )"
}

; ===================== INTERFACE: JS (weather + startup) =====================
NexusJS2() {
    return "
    (
var cv=null,cx=null,W=860,H=540,Z=1,DPR=1,P=[],WT='none',last=0,flash=0,bolt=null,shoot=null;
var BASE={none:0,rain:240,storm:400,snow:170,petals:55,embers:90,stars:170,ash:140};
function rnd(a,b){return a+Math.random()*(b-a);}
function fit(){
var cw=document.documentElement.clientWidth;if(!cw||cw<100)cw=W;
Z=cw/W;if(!(Z>0.5&&Z<4))Z=1;
$('app').style.zoom=Math.abs(Z-1)<0.01?'':String(Z);
DPR=window.devicePixelRatio||1;sizeFx();
}
function sizeFx(){if(!cx)return;var b=Z*DPR;cv.width=Math.round(W*b);cv.height=Math.round(H*b);cx.setTransform(b,0,0,b,0,0);}
function target(){return Math.round((BASE[WT]||0)*(S.intensity||60)/100);}
function setWeather(w){WT=BASE.hasOwnProperty(w)?w:'none';P=[];flash=0;bolt=null;shoot=null;var n=target();for(var i=0;i<n;i++)P.push(make(true));}
function make(init){
var p={},r=Math.random(),h,s;
if(WT==='rain'||WT==='storm'){
h=WT==='storm';
p.x=rnd(-60,W+60);p.y=init?rnd(-40,H):rnd(-80,-10);
p.l=rnd(10,h?26:20);p.v=rnd(h?11:8,h?17:13);p.a=rnd(.12,h?.5:.38).toFixed(2);p.w=rnd(.7,1.4);
}else if(WT==='snow'||WT==='ash'){
s=WT==='snow';
p.x=rnd(-20,W+20);p.y=init?rnd(-10,H):rnd(-30,-5);
p.r=s?rnd(.8,3):rnd(.6,2);p.v=s?rnd(.35,1.2):rnd(.25,.75);p.a=(s?rnd(.35,.9):rnd(.25,.6)).toFixed(2);
p.ph=rnd(0,6.28);p.sw=rnd(.008,.025);p.c=s?null:(r<.14?'255,140,60':'150,150,158');
}else if(WT==='petals'){
p.x=rnd(-30,W+30);p.y=init?rnd(-20,H):rnd(-40,-10);p.s=rnd(4,8);p.v=rnd(.6,1.4);
p.rot=rnd(0,6.28);p.vr=rnd(-.03,.03);p.fl=rnd(0,6.28);p.vf=rnd(.02,.06);p.ph=rnd(0,6.28);
p.a=rnd(.55,.95).toFixed(2);p.c=r<.5?'255,183,197':'255,214,226';
}else if(WT==='embers'){
p.x=rnd(0,W);p.y=init?rnd(0,H):rnd(H+5,H+40);p.r=rnd(.8,2.4);p.v=rnd(.4,1.3);p.ph=rnd(0,6.28);p.a=rnd(.45,1);
p.c=r<.45?'255,140,50':(r<.8?'255,190,90':'255,90,40');
}else{
p.x=rnd(0,W);p.y=rnd(0,H);p.r=rnd(.4,1.6);p.ph=rnd(0,6.28);p.sp=rnd(.01,.045);p.a=rnd(.3,1);
}
return p;
}
function wrap(p,m){if(p.x<-m)p.x+=W+2*m;else if(p.x>W+m)p.x-=W+2*m;}
function dot(x,y,r,c){cx.fillStyle=c;cx.beginPath();cx.arc(x,y,r,0,6.2832);cx.fill();}
function makeBolt(){var pts=[],x=rnd(W*0.15,W*0.85),y=0,end=rnd(H*0.45,H*0.85);pts.push([x,y]);while(y<end){y+=rnd(18,40);x+=rnd(-28,28);pts.push([x,y]);}return pts;}
function strokeBolt(){cx.beginPath();cx.moveTo(bolt[0][0],bolt[0][1]);for(var i=1;i<bolt.length;i++)cx.lineTo(bolt[i][0],bolt[i][1]);cx.stroke();}
function drawRain(k,wind,dt){
if(WT==='storm'){
if(flash<=0&&Math.random()<0.006*dt){flash=1;bolt=makeBolt();}
if(flash>0){
cx.fillStyle='rgba(255,255,255,'+(flash*0.16).toFixed(3)+')';cx.fillRect(0,0,W,H);
if(bolt&&flash>0.4){cx.lineJoin='round';cx.lineCap='round';cx.strokeStyle='rgba(200,215,255,'+(flash*0.3).toFixed(3)+')';cx.lineWidth=7;strokeBolt();cx.strokeStyle='rgba(255,255,255,'+flash.toFixed(3)+')';cx.lineWidth=1.8;strokeBolt();}
flash-=0.03*dt;
}
}
var vx=wind*1.4,i,p;
cx.lineCap='round';
for(i=0;i<P.length;i++){
p=P[i];p.x+=vx*k;p.y+=p.v*k;
if(p.y-p.l>H){P[i]=make(false);continue;}
wrap(p,60);
cx.strokeStyle='rgba('+RAINC+','+p.a+')';cx.lineWidth=p.w;
cx.beginPath();cx.moveTo(p.x-vx/p.v*p.l,p.y-p.l);cx.lineTo(p.x,p.y);cx.stroke();
}
}
function drawSnow(k,wind){
for(var i=0;i<P.length;i++){
var p=P[i];p.ph+=p.sw*k;p.x+=(Math.sin(p.ph)*0.6+wind*0.35)*k;p.y+=p.v*k;
if(p.y>H+8){P[i]=make(false);continue;}
wrap(p,20);
dot(p.x,p.y,p.r,'rgba('+(p.c||FX)+','+p.a+')');
}
}
function drawPetals(k,wind){
for(var i=0;i<P.length;i++){
var p=P[i];p.ph+=0.015*k;p.rot+=p.vr*k;p.fl+=p.vf*k;
p.x+=(Math.sin(p.ph)*0.8+wind*0.4+0.25)*k;p.y+=p.v*k;
if(p.y>H+15){P[i]=make(false);continue;}
wrap(p,20);
cx.save();cx.translate(p.x,p.y);cx.rotate(p.rot);cx.scale(1,0.25+0.75*Math.abs(Math.cos(p.fl)));
cx.fillStyle='rgba('+p.c+','+p.a+')';
cx.beginPath();cx.moveTo(0,-p.s);cx.quadraticCurveTo(p.s*0.85,0,0,p.s);cx.quadraticCurveTo(-p.s*0.85,0,0,-p.s);cx.fill();
cx.restore();
}
}
function drawEmbers(k,wind){
cx.globalCompositeOperation='lighter';
for(var i=0;i<P.length;i++){
var p=P[i];p.ph+=0.04*k;p.x+=(Math.sin(p.ph)*0.5+wind*0.25)*k;p.y-=p.v*k;
if(p.y<-10){P[i]=make(false);continue;}
wrap(p,20);
var a=p.a*Math.min(1,p.y/(H*0.7))*(0.65+0.35*Math.sin(p.ph*3));
if(a<=0.01)continue;
dot(p.x,p.y,p.r*4,'rgba('+p.c+','+(a*0.18).toFixed(3)+')');
dot(p.x,p.y,p.r,'rgba('+p.c+','+a.toFixed(3)+')');
}
cx.globalCompositeOperation='source-over';
}
function drawStars(k,wind,dt){
for(var i=0;i<P.length;i++){
var p=P[i];p.ph+=p.sp*k;p.x+=wind*0.03*k;
wrap(p,5);
dot(p.x,p.y,p.r,'rgba('+FX+','+(p.a*(0.55+0.45*Math.sin(p.ph))).toFixed(3)+')');
}
if(!shoot&&Math.random()<0.004*dt)shoot={x:rnd(W*0.3,W+50),y:rnd(-20,H*0.35),vx:-rnd(9,13),vy:rnd(3.5,5.5),life:1};
if(shoot){
var s=shoot,tx=s.x-s.vx*9,ty=s.y-s.vy*9,g=cx.createLinearGradient(s.x,s.y,tx,ty);
g.addColorStop(0,'rgba('+FX+','+(0.9*s.life).toFixed(3)+')');g.addColorStop(1,'rgba('+FX+',0)');
cx.strokeStyle=g;cx.lineWidth=1.6;cx.lineCap='round';cx.beginPath();cx.moveTo(s.x,s.y);cx.lineTo(tx,ty);cx.stroke();
s.x+=s.vx*k;s.y+=s.vy*k;s.life-=0.012*k;
if(s.life<=0||s.x<-150||s.y>H+50)shoot=null;
}
}
var running=false,fxT=0;
function fxStart(){if(running)return 1;running=true;last=0;fxT=setTimeout(loop,16);return 1;}
function fxStop(){running=false;clearTimeout(fxT);return 1;}
function loop(ts){
if(!running)return;
fxT=setTimeout(loop,16);
if(!cx)return;
if(!ts)ts=new Date().getTime();
var dt=last?(ts-last)/16.667:1;last=ts;if(!(dt>0&&dt<4))dt=1;
cx.clearRect(0,0,W,H);
if(WT==='none')return;
var n=target();while(P.length<n)P.push(make(false));if(P.length>n)P.length=n;
var k=dt*(S.speed||100)/100,wind=(S.wind||0)/10;
if(WT==='rain'||WT==='storm')drawRain(k,wind,dt);
else if(WT==='snow'||WT==='ash')drawSnow(k,wind);
else if(WT==='petals')drawPetals(k,wind);
else if(WT==='embers')drawEmbers(k,wind);
else drawStars(k,wind,dt);
}
function startClock(){
var t0=new Date().getTime();
if(ahk){try{var s0=parseFloat(ahk.SessionStart());if(s0>0&&s0<=t0+5000)t0=s0;}catch(x){}}
var n=0;
setInterval(function(){var s=Math.floor((new Date().getTime()-t0)/1000),m=Math.floor(s/60),h=Math.floor(m/60);$('statTime').textContent=(h?h+':'+pad(m%60):pad(m))+':'+pad(s%60);
if(++n%30===0)renderEarned();},1000);
}
function boot(bridge){
ahk=bridge;
for(var k in DEF){
var v=DEF[k];try{v=ahk.LoadSetting(k,String(DEF[k]));}catch(x){}
if(typeof DEF[k]==='number'){var n=parseFloat(v);S[k]=isNaN(n)?DEF[k]:n;}else{S[k]=String(v);}
}
if(!THEMES[S.theme])S.theme=DEF.theme;
if(!BASE.hasOwnProperty(S.weather))S.weather=DEF.weather;
cv=$('fx');cx=cv.getContext('2d');
fit();buildTiles();bindRanges();syncAll();showPage('home');showSub('theme');startClock();
try{$('verTxt').textContent='Nexus v'+ahk.Version();}catch(x){}
try{$('ghRepo').textContent=ahk.Repo();$('ghState').textContent=ahk.GhState();}catch(x){}
return 1;
}
    )"
}
