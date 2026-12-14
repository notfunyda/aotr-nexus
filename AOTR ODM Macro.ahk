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
;                      Only names on the game's perk list count, matched
;                      within the slot's rarity: OCR slips ("AMANCLE" ->
;                      Mangle) and cut-off names ("MIGH" -> Mighty) are
;                      fixed, other text on the screen is never taken for a
;                      perk (see TooltipPerk, PerkMatch, GamePerks).
;                      Raid chests (Raider's Chest, Emperor's Trove), Memory
;                      Scrolls and Gems are learned from their tooltip once
;                      (see GameItems); after that the icon alone is enough.
;                      Every other game item is known by its picture too
;                      (GameIcons, from the game's Items.luau): a new icon
;                      that is clearly one of them gets its name and type at
;                      once, and counts as your item of that name if you
;                      have one already.
;                      The flat blue bar
;                      reward (60 a mission) counts as Battle Pass XP, apart
;                      from EXP.
;                      Learned items and icons are in the "Nexus Rewards" folder.
;                      An icon drawn a little differently (a letter over its
;                      corner) can be set "Same as" another item (SetSame).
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
;  History           : history.csv by day, result, map or item, with daily
;                      totals, a chart and a list of your sessions
;                      ("Nexus Rewards\sessions.csv", saved at Reset and exit).
;                      A perk row whose name wasn't read can be named there.
;  Map / difficulty  : pick where you play on Home (or with the map and
;                      difficulty keys, which only change Nexus's own
;                      setting); each round is saved with it.
;  Goals             : up to 3 targets (gold, rounds, a tier, a perk...) with
;                      progress on the overlay and a sound when reached.
;  Planner           : battle pass season, weekly quests and tier rewards,
;                      skill gold costs and drop chances, all from the game's
;                      own data (NexusData, made from the decompile). Drops
;                      also puts your history.csv drops for a map and
;                      difficulty next to the game's odds.
;  Discord           : webhook messages for the drops you pick (by rarity, a
;                      perk's own rarity once its name is read, or by name),
;                      wishlist drops, goals and sessions (Discord page).
;  Alerts            : screenshots of rare drops in
;                      "Nexus Rewards\Drops"; your own sounds in "Nexus Sounds"
;                      (a file named after a cue, e.g. rare.wav or wish.mp3).
;                      Hide from screen capture keeps Nexus out of recordings.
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
NexusVersion := "1.632"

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
        ; colors of the overlays and the update alert, from the theme (SetTheme)
        this.pal := {bg: "15131F", text: "F2F0FF", muted: "A09CB8", dim: "6B7280", btn: "2A2740", on: "FFFFFF", dark: 1}
        this.wbKeys := 0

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
        this.rareRars := RarList(this.Load("rareRars", "legendary,mythic,divine"))   ; rarities it plays for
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

        ; Where you're playing (Home, or the map / difficulty keys): saved with each round
        this.curMap := GameMapName(this.Load("curMap", ""))
        this.curDiff := GameDiffName(this.Load("curDiff", ""))
        this.mapKey := "", this.diffKey := "", this.mapBound := "", this.diffBound := ""
        this.mapHeld := false, this.diffHeld := false
        this.whereCond := ObjBindMethod(this, "WhereAllowed")

        ; Goals (up to 3), counted from when each was set
        this.goals := GoalsParse(this.Load("goals", ""))

        ; Alerts: your Discord webhook, screenshots of rare / wishlist drops
        this.dcUrl := WebhookOk(this.Load("dcUrl", "")) ? this.Load("dcUrl", "") : ""
        for k in ["dcWish", "dcGoal", "dcSession", "dcShot", "shotOn"]
            this.%k% := NumOr(this.Load(k, 1), 1)
        ; drops to post: these rarities (dcRars) or a word of dcNames in the name.
        ; From before 1.630: the Rare drops switch (dcRare) sets the first list.
        this.dcRars := RarList(this.Load("dcRars", NumOr(this.Load("dcRare", 1), 1) ? "legendary,mythic,divine" : ""))
        this.dcNames := WatchNames(this.Load("dcNames", ""))
        if (IniRead(this.ini, "Nexus", "dcRars", "-unset-") == "-unset-")
            try IniWrite(this.dcRars, this.ini, "Nexus", "dcRars")
        this.dcQueue := [], this.dcBusy := false, this.dcLast := ""
        ; Windows 10 2004+: Nexus's windows are left out of screen captures and streams
        this.hideCap := NumOr(this.Load("hideCap", 0), 0)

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
        for kind in ["map", "diff"]
            if !this.RebindWhere(kind, this.Load(kind "Key", ""))
                this.RebindWhere(kind, "")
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
        ; Ctrl+V, Ctrl+C, Delete... in the page's text boxes (see WebKey)
        try this.wbKeys := ComObjQuery(this.wb, "{00000117-0000-0000-C000-000000000046}")   ; IOleInPlaceActiveObject
        OnMessage(0x100, ObjBindMethod(this, "WebKey"))      ; WM_KEYDOWN
        OnMessage(0x101, ObjBindMethod(this, "WebKey"))      ; WM_KEYUP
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
        this.ApplyCapture()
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
        if (key = "curMap" || key = "curDiff")
            return (this.SetWhere((key = "curMap") ? "map" : "diff", value) = value) ? 1 : 0
        if (key = "dcUrl" || key = "goals" || key = "mapKey" || key = "diffKey")
            return 0                         ; set through SetWebhook / the goal list / a key bind
        if (key = "dcRars" || key = "rareRars")
            value := RarList(value)
        else if (key = "dcNames")
            value := WatchNames(value)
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
        } else if (key = "dcWish" || key = "dcGoal" || key = "dcSession" || key = "dcShot" || key = "shotOn") {
            this.%key% := NumOr(value, 1)
        } else if (key = "dcRars" || key = "rareRars" || key = "dcNames") {
            this.%key% := value
        } else if (key = "hideCap") {
            this.hideCap := NumOr(value, 0)
            this.ApplyCapture()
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
        if (role != "map" && this.mapKey != "" && key = this.mapKey)
            return true
        if (role != "diff" && this.diffKey != "" && key = this.diffKey)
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

    ; Binds the map or difficulty key (kind = map | diff, "" = no key). Each
    ; press moves Nexus's own setting to the next map / difficulty; the key
    ; still reaches the game (~) and nothing is sent to it.
    RebindWhere(kind, key) {
        key := Trim(key)
        if (key != "" && (!ValidKeyName(key) || this.KeyInUse(key, kind)))
            return false
        old := this.%kind%Bound
        HotIf(this.whereCond)
        if (old != "") {
            try Hotkey("~*" old, "Off")
            try Hotkey("~*" old " up", "Off")
        }
        ok := true
        if (key != "") {
            try {
                Hotkey("~*" key, ObjBindMethod(this, "WhereNext", kind), "On")
                Hotkey("~*" key " up", ObjBindMethod(this, "WhereUp", kind), "On")
            } catch {
                ok := false
                try Hotkey("~*" key, "Off")
                if (old != "") {
                    try Hotkey("~*" old, ObjBindMethod(this, "WhereNext", kind), "On")
                    try Hotkey("~*" old " up", ObjBindMethod(this, "WhereUp", kind), "On")
                }
            }
        }
        HotIf()
        if !ok
            return false
        this.%kind%Key := key, this.%kind%Bound := key, this.%kind%Held := false
        IniWrite(key, this.ini, "Nexus", kind "Key")
        return true
    }

    ; Map / difficulty keys work in Roblox, not while binding a key or chatting
    WhereAllowed(*) => !this.capturing && !this.chatting && RobloxActive()

    WhereNext(kind, *) {
        if this.%kind%Held                ; ignore key auto-repeat
            return
        this.%kind%Held := true
        list := (kind = "map") ? GameMaps() : GameDiffs()
        cur := (kind = "map") ? this.curMap : this.curDiff
        i := 0
        for n in list
            if (n = cur)
                i := A_Index
        this.SetWhere(kind, list[Mod(i, list.Length) + 1])
        this.Cue("tick")
    }

    WhereUp(kind, *) {
        this.%kind%Held := false
    }

    ; Sets the map or difficulty ("" = not set). An unknown name changes
    ; nothing. Returns the value now in use.
    SetWhere(kind, name) {
        n := (kind = "map") ? GameMapName(name) : GameDiffName(name)
        if (Trim(name) != "" && n = "")
            return (kind = "map") ? this.curMap : this.curDiff
        if (kind = "map")
            this.curMap := n
        else
            this.curDiff := n
        IniWrite(n, this.ini, "Nexus", (kind = "map") ? "curMap" : "curDiff")
        this.ovNote := "Playing  ·  " this.WhereText(), this.ovNoteUntil := A_TickCount + 3000
        try this.wnd.onWhere()
        return n
    }

    WhereText() => (this.curMap = "" && this.curDiff = "") ? "map not set" : Trim(this.curMap "  ·  " this.curDiff, " ·")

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
    ;         mapk | diffk           : binds the map / difficulty key (Backspace removes it)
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
            } else if (which = "mapk" || which = "diffk") {
                kind := (which = "mapk") ? "map" : "diff"
                if (key = "Backspace")
                    status := this.RebindWhere(kind, "") ? 1 : 0
                else
                    status := this.KeyInUse(key, kind) ? 2 : this.RebindWhere(kind, key) ? 1 : 0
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
        else if (which = "mapk")
            result := this.mapKey
        else if (which = "diffk")
            result := this.diffKey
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

    ; On exit or reload: nothing stays held, finished rounds are saved.
    ; A real exit (not the restart of an update) also ends the session: its
    ; summary goes to sessions.csv (and to Discord if that alert is on).
    OnQuit(reason := "", *) {
        this.ReleaseAll()
        try this.LogPending()
        if (reason != "Reload") {
            s := 0
            try s := this.SaveSessionSummary()
            if (IsObject(s) && this.dcUrl != "" && this.dcSession)
                try DiscordPostNow(this.dcUrl, SessionText(s))
        }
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
    ; Your own sound for a cue is a file named after it in "Nexus Sounds" next
    ; to this script (rare.wav, wish.mp3, ...); it plays instead of the tone.
    ; 16-bit WAVs follow the volume slider, other files play as they are.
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
            WriteTone(dir "\goal.wav", [[784, 90], [1047, 90], [1319, 90], [1568, 320]], v * 0.85)
        }
        this.sndDir := dir
        this.sndFile := Map()
        for c in SoundCues() {
            f := CustomSound(c[1])
            if (f = "")
                continue
            tmp := dir "\custom-" c[1] ".wav"
            this.sndFile[c[1]] := (SubStr(f, -4) = ".wav" && ScaleWav(f, tmp, v)) ? tmp : f
        }
    }

    ; force = play even with Sound cues off (the rare drop sound has its own switch)
    Cue(name, force := false) {
        if (this.sounds || force)
            try SoundPlay(this.sndFile.Has(name) ? this.sndFile[name] : this.sndDir "\" name ".wav")
    }

    ; Sound cues for Settings > Alerts: cue <tab> label <tab> your file name ("" = built-in tone)
    SoundList() {
        out := ""
        for c in SoundCues() {
            f := CustomSound(c[1])
            SplitPath(f, &fn)
            out .= c[1] "`t" c[2] "`t" (f = "" ? "" : fn) "`n"
        }
        return RTrim(out, "`n")
    }

    ; Lets you pick a WAV or MP3 for a cue; it's copied into "Nexus Sounds"
    SoundPick(cue) {
        label := ""
        for c in SoundCues()
            if (c[1] = cue)
                label := c[2]
        if (label = "")
            return
        this.gui.Opt("+OwnDialogs")
        f := FileSelect(1, , "Nexus · sound for " label, "Sounds (*.wav; *.mp3)")
        if (f = "")
            return
        SplitPath(f, , , &ext)
        ext := StrLower(ext)
        msg := ""
        if !(ext = "wav" || ext = "mp3")
            msg := "Pick a WAV or MP3 file"
        else if (FileGetSize(f) > 10 * 1024 * 1024)
            msg := "That file is over 10 MB"
        if (msg = "") {
            dir := A_ScriptDir "\Nexus Sounds"
            try {
                DirCreate(dir)
                SoundPlay("NonexistentNexusSound.wav")
            }
            tmp := dir "\" cue ".new"
            try {
                FileCopy(f, tmp, 1)                 ; first, so picking the file that is already there works too
                for e in ["wav", "mp3"]
                    try FileDelete(dir "\" cue "." e)
                FileMove(tmp, dir "\" cue "." ext, 1)
                msg := label " · your sound is set"
            } catch {
                try FileDelete(tmp)
                msg := "Couldn't copy that file"
            }
            this.MakeSounds()
            this.Cue(cue, true)
        }
        try this.wnd.onSounds(msg)
    }

    ; Back to the built-in tone (removes the file from "Nexus Sounds")
    SoundReset(cue) {
        known := false
        for c in SoundCues()
            known := known || (c[1] == cue)
        if !known
            return 0
        try SoundPlay("NonexistentNexusSound.wav")
        for e in ["wav", "mp3"]
            try FileDelete(A_ScriptDir "\Nexus Sounds\" cue "." e)
        this.MakeSounds()
        return 1
    }

    ; ----- Status overlay: small click-through label over the game -----
    OverlayInit() {
        s := A_ScreenDPI / 96
        P(n) => Round(n * s)
        ov := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000020", "Nexus Overlay")
        ov.BackColor := this.pal.bg
        ov.MarginX := 0
        ov.MarginY := 0
        ov.SetFont("s7 bold c" this.accent, "Segoe UI")
        this.ovTitle := ov.Add("Text", "x" P(12) " y" P(7) " w" P(190), "NEXUS  ·  ODM")
        ov.SetFont("s11 bold c" this.pal.dim, "Segoe UI")
        this.ovDot := ov.Add("Text", "x" P(11) " y" P(20) " w" P(18), "●")
        ov.SetFont("s10 bold c" this.pal.text, "Segoe UI")
        this.ovState := ov.Add("Text", "x" P(29) " y" P(22) " w" P(170), "Macro off")
        ov.SetFont("s8 norm c" this.pal.muted, "Segoe UI")
        this.ovInfo := ov.Add("Text", "x" P(12) " y" P(43) " w" P(190), "")
        ; held game keys (only inside the window while "Held keys on overlay" is on)
        ov.SetFont("s8 bold c" this.pal.dim, "Segoe UI")
        this.ovKeys := ov.Add("Text", "x" P(12) " y" P(61) " w" P(190), "")
        ; the first goal not reached yet (under the held keys line when that's on)
        this.ovGoal := ov.Add("Text", "x" P(12) " y" P(this.ovKeysOn ? 79 : 61) " w" P(190), "")
        this.ovGoalY := this.ovKeysOn ? 79 : 61
        this.ovKeys.Visible := this.ovKeysOn ? true : false
        this.ovH := this.OverlayHeight()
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
            state := "Paused  ·  chat open", color := this.Ink("F59E0B")
        else if !this.macroOn
            state := "Macro off", color := this.pal.dim
        else if this.hooked
            state := "Hooking", color := this.accent
        else
            state := "Ready", color := this.Ink("22C55E")
        info := HookName(this.hookSide) "  ·  " (this.hookMode = "toggle" ? "Toggle" : "Hold") "  ·  " KeyLabel(this.hookKey)
        if (this.switchKey != "")
            info .= "  ·  switch " KeyLabel(this.switchKey)
        if (A_TickCount < this.ovNoteUntil)      ; e.g. "Updated to v1.2"
            info := this.ovNote
        held := ""
        for k in this.gameHeld
            held .= (held = "" ? "" : "  ") KeyShort(k)
        keys := (held = "") ? "Holding  ·  nothing" : "Holding  ·  " held
        kcol := (held = "") ? this.pal.dim : this.accent
        title := "NEXUS  ·  " ((this.curMap = "" && this.curDiff = "") ? "ODM" : StrUpper(this.WhereText()))
        goal := this.GoalLine()
        key := state "|" color "|" info "|" this.accent "|" keys "|" title "|" goal "|" this.pal.bg this.pal.text this.pal.muted
        if (key != this.ovKey) {
            this.ovState.Value := state
            this.ovState.SetFont("c" this.pal.text)
            this.ovInfo.Value := info
            this.ovInfo.SetFont("c" this.pal.muted)
            this.ovDot.SetFont("c" color)
            this.ovTitle.Value := title
            this.ovTitle.SetFont("c" this.accent)
            this.ovKeys.Value := keys
            this.ovKeys.SetFont("c" kcol)
            this.ovGoal.Value := goal
            this.ovGoal.SetFont("c" this.pal.muted)
            this.ovKey := key
        }
        want := this.OverlayHeight()
        if (want != this.ovH) {                  ; held keys / goal line turned on or off
            this.ovH := want
            s := A_ScreenDPI / 96
            gy := this.ovKeysOn ? 79 : 61
            if (gy != this.ovGoalY)
                this.ovGoal.Move(, Round(gy * s)), this.ovGoalY := gy
            this.ovKeys.Visible := this.ovKeysOn ? true : false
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

    ; 64 px, plus a line for held keys and one for a goal
    OverlayHeight() => 64 + (this.ovKeysOn ? 18 : 0) + (this.GoalLine() != "" ? 18 : 0)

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
            try this.FinishRound(this.rwRound)
        }
    }

    ; The reward screen closed: names are read by now. A legendary, mythic,
    ; divine or wishlisted drop gets its screenshot saved; wishlist drops and
    ; the drops picked on the Discord page (a rarity, or a name) are posted.
    ; A named perk counts as its own rarity (DropRarity). Once per round.
    FinishRound(rd) {
        if (!IsObject(rd) || rd.HasOwnProp("finished"))
            return
        rd.finished := true
        rare := [], wish := [], post := []
        for r in rd.rewards {
            if !this.items.Has(r.id)
                continue                      ; deleted: not tracked
            it := this.items[r.id]
            if IsCurrency(it.type)
                continue
            nm := (r.HasOwnProp("name") && r.name != "") ? r.name : it.name
            rar := DropRarity(nm, r.rarity)
            chest := (it.type = "chest")
            label := (chest || RegExMatch(nm, "i)\b" rar "\b")) ? nm : StrTitle(rar) " " nm
            w := r.HasOwnProp("wish")
            if w
                wish.Push(nm)
            else if (!chest && (rar = "legendary" || rar = "mythic" || rar = "divine"))
                rare.Push(label)
            if (w && this.dcWish)
                continue                      ; posted as a wishlist drop
            if ((!chest && InStr("," this.dcRars ",", "," rar ",")) || WatchHit(nm, this.dcNames))
                post.Push(label)
        }
        shot := "", keep := (rare.Length || wish.Length)
        if ((keep || (post.Length && this.dcShot && this.dcUrl != "")) && rd.HasOwnProp("shot") && IsObject(rd.shot))
            shot := this.SaveShot(rd, wish.Length ? wish[1] : rare.Length ? rare[1] : post[1], keep)
        rd.shot := 0                      ; frees the picture
        if (this.dcUrl = "")
            return
        lines := []
        if this.dcWish
            for n in wish
                lines.Push("Wishlist drop: **" n "**")
        for n in post
            lines.Push("Drop: **" n "**")
        if !lines.Length
            return
        where := Trim((rd.HasOwnProp("map") ? rd.map : "") " - " (rd.HasOwnProp("diff") ? rd.diff : ""), " -")
        this.DcSend(JoinList(lines, "`n") "`n" rd.title (where != "" ? " (" where ")" : ""), this.dcShot ? shot : "")
    }

    ; The whole game window right now (at most 1920 wide), with Nexus's
    ; overlays hidden for a moment; kept until the reward screen closes
    GrabShot() {
        g := this.gameRect
        if (g[3] < 300 || g[4] < 200)
            return 0
        hid := false
        if (this.HasOwnProp("ov") && this.ovShown && !this.hideCap) {
            this.ov.Hide(), this.ovShown := false, hid := true
            Sleep(30)
        }
        k := Min(1, 1920 / g[3])
        d := DibFromScreen(g[1], g[2], g[3], g[4], Round(g[3] * k), Round(g[4] * k))
        return d                         ; (the status overlay comes back on the next tick)
    }

    ; Saves a round's screenshot as JPG: "Nexus Rewards\Drops" with Drop
    ; screenshots on, else only a temp file for the Discord message
    ; keep: a rare or wishlist drop (kept in Drops while Drop screenshots is on);
    ; otherwise the picture is only for the Discord alert
    SaveShot(rd, label, keep := true) {
        dir := (keep && this.shotOn) ? this.rwDir "\Drops" : A_Temp "\Nexus Drops"
        try DirCreate(dir)
        stamp := RegExReplace(rd.time, "[: ]", "-")
        p := dir "\" stamp " " Trim(SubStr(RegExReplace(label, "[^A-Za-z0-9 '\-]"), 1, 40)) ".jpg"
        d := rd.shot, ok := false
        try ok := DibSaveImage(d, 0, 0, d.w, d.h, p)
        return ok ? p : ""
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
        rd := {sig: sig, title: this.rwTitle, rewards: rewards, words: this.rwWords, plain: []
            , time: FormatTime(, "yyyy-MM-dd HH:mm:ss"), map: this.curMap, diff: this.curDiff, shot: 0}
        if (this.shotOn || (this.dcShot && this.dcUrl != ""))
            try rd.shot := this.GrabShot()     ; before any tooltip shows (saved only for a rare drop)
        if (IsObject(this.rwRound) && this.rwRound != rd)
            try this.FinishRound(this.rwRound)  ; a screen that closed without being noticed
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
            if (r.name = "" && this.items.Has(r.id) && !this.KnownIcon(r.id))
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

    ; OCR of a screen rectangle, in screen pixels, without Nexus's own windows.
    ; noEdge: without words that touch the rectangle's edge (cut in half there,
    ; like "LEAVE" read as "EAVE")
    ReadArea(rc, noEdge := false) {
        if (rc[3] < 60 || rc[4] < 40)
            return []
        own := this.OwnRects(), out := []
        for wd in WinOCR.Read(this.GrabRect(rc[1], rc[2], rc[3], rc[4])) {
            if (noEdge && (wd.x <= 2 || wd.y <= 2 || wd.x + wd.w >= rc[3] - 2 || wd.y + wd.h >= rc[4] - 2))
                continue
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
            if (r.name = "" && this.items.Has(r.id) && !this.KnownIcon(r.id) && m[1] >= r.sx && m[1] < r.sx + r.ss && m[2] >= r.sy && m[2] < r.sy + r.ss) {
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

    ; The icon alone says what it is (gold, gems, EXP, a chest, a named game item
    ; like Memory Scroll): no tooltip to read
    KnownIcon(id) {
        if !this.items.Has(id)
            return false
        t := this.items[id].type
        return IsCurrency(t) || t = "chest" || GameItemName(this.items[id].name) != ""
    }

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

    ; A name read from a tooltip, in the game's own spelling. Perks only: a
    ; perk's name is a game perk's or "" (not readable); other items keep the
    ; text as OCR read it.
    CanonName(id, rarity, name) {
        if (name = "" || !this.items.Has(id) || this.items[id].type != "perk")
            return name
        return (m := PerkMatch(name, IconRarity(this.items[id].name, rarity))) ? m.name : ""
    }

    ; Reads the area around the mouse and picks out the tooltip's title.
    ; A perk slot only takes a game perk's name ("" otherwise: read again).
    ; An icon Nexus hasn't learned yet whose tooltip clearly names a perk is
    ; that rarity's perk icon from then on (a perk icon drawn a little
    ; differently, or the first Mythic / Divine perk).
    ReadTooltip(rd, r, mx, my) {
        words := this.ReadArea(this.TipRect(r, mx, my), true)
        if !words.Length
            return ""
        base := []
        for wd in rd.words
            base.Push(wd)
        for wd in rd.plain
            base.Push(wd)
        it := this.items.Has(r.id) ? this.items[r.id] : 0
        if (it && it.type = "perk")
            return (m := TooltipPerk(words, base, IconRarity(it.name, r.rarity))) ? m.name : ""
        if (it && it.type = "other" && RegExMatch(it.name, "^New item \d+$")
            && (m := TooltipPerk(words, base, r.rarity, true))) {
            it.type := "perk", it.name := StrTitle(m.rarity) " Perk"
            this.SaveItem(it)
            for id, o in this.items                 ; that rarity's perk icon is known already: a look-alike
                if (id != it.id && o.type = "perk" && o.name = it.name && !this.SameOf(o)) {
                    this.SetSame(it.id, id)
                    break
                }
            return m.name
        }
        return TooltipName(words, base)
    }

    ; Gives a slot of the current round its name (overlay + session totals)
    NameReward(i, name, show := true) {
        rd := this.rwRound
        r := rd.rewards[i]
        name := this.CanonName(r.id, r.rarity, name)    ; "MIGH" -> "Mighty"
        if (name = "")
            return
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
            if this.IsIgnored(sig, it)
                continue                                   ; deleted on the Missions page: not tracked
            if !it
                it := this.NewItem(sig)
            if !FileExist(this.IconPath(it.id)) {          ; the picture only, without the count
                isz := Round(sl.s * 0.64)
                DibSavePng(d, Round(sl.x + sl.s * 0.18), Round(sl.y + sl.s * 0.06), isz, isz, this.IconPath(it.id))
                if this.b64.Has(it.id)
                    this.b64.Delete(it.id)
            }
            ; its own picture is kept (above); a look-alike counts as its "Same as" item
            out.Push({id: this.Canon(it).id, rarity: rarity, count: SlotCount(d, sl, words), name: ""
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
            , tick: tick, dur: dur, map: this.curMap, diff: this.curDiff})
        rare := false, bp := 0, earned := Map("rounds", 1)
        for r in rewards {
            type := this.items.Has(r.id) ? this.items[r.id].type : "other"
            if (type = "bpxp")
                bp += r.count
            if IsCurrency(type)
                earned[type] := (earned.Has(type) ? earned[type] : 0) + r.count
            name := r.HasOwnProp("name") ? r.name : ""
            key := r.id "|" r.rarity "|" name
            if this.session.Has(key)
                this.session[key].count += r.count
            else
                this.session[key] := {id: r.id, rarity: r.rarity, count: r.count, name: name}
            if (!this.IsCur(r.id) && InStr("," this.rareRars ",", "," r.rarity ","))    ; Missions > Rare drop sound
                rare := true
        }
        if bp
            this.BpAdd(bp)
        for g in this.goals
            if (!g.done && earned.Has(g.type))
                g.got += earned[g.type]
        this.GoalsCheck()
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
        this.items := Map(), this.ignored := Map()
        try DirCreate(this.rwDir "\icons")
        f := this.rwDir "\items.ini"
        secs := ""
        if FileExist(f)
            try secs := IniRead(f)
        for sec in StrSplit(secs, "`n") {
            if RegExMatch(sec, "^ignore (\d+)$", &m) {      ; deleted on the Missions page (DeleteItem)
                id := Integer(m[1])
                this.ignored[id] := {id: id, name: IniRead(f, sec, "name", "New item")
                    , type: IniRead(f, sec, "type", "other"), sig: SigFromStr(IniRead(f, sec, "sig", "")), same: IniInt(f, sec, "same")}
                continue
            }
            if !RegExMatch(sec, "^item (\d+)$", &m)
                continue
            id := Integer(m[1])
            this.items[id] := {id: id, name: IniRead(f, sec, "name", "New item")
                , type: IniRead(f, sec, "type", "other"), sig: SigFromStr(IniRead(f, sec, "sig", "")), same: IniInt(f, sec, "same")}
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
                gone := false                     ; a starting item you deleted stays deleted
                for igId, ig in this.ignored
                    if (SigDist(seed.sig, ig.sig) <= 18)
                        gone := true
                if gone
                    continue
                id := (this.items.Has(seed.id) || this.ignored.Has(seed.id)) ? this.NextItemId() : seed.id
                this.items[id] := {id: id, name: seed.name, type: seed.type, sig: seed.sig, same: 0}
                this.SaveItem(this.items[id])
            } else if ((found.type = "other" && (RegExMatch(found.name, "^New item \d+$") || found.name = seed.name))
                || (seed.HasOwnProp("was") && found.name = seed.was)) {
                found.name := seed.name, found.type := seed.type
                this.SaveItem(found)
            }
        }
        ; unnamed items from before 1.632 whose icon is a game item get its name
        for id, it in this.items
            if (it.type = "other" && RegExMatch(it.name, "^New item \d+$") && !this.SameOf(it) && this.GameName(it))
                this.SaveItem(it)
        this.SameCheck()
    }

    SameOf(it) => (it.HasOwnProp("same") && IsInteger(it.same)) ? Integer(it.same) : 0

    ; "Same as" points at a tracked item that is its own item (no chains)
    SameCheck() {
        for id, it in this.items {
            t := this.SameOf(it), hops := 0
            while (t && this.items.Has(t) && this.SameOf(this.items[t]) && hops < 5)
                t := this.SameOf(this.items[t]), hops++
            t := (t && t != id && this.items.Has(t) && !this.SameOf(this.items[t])) ? t : 0
            if (t != this.SameOf(it))
                it.same := t, this.SaveItem(it)
        }
    }

    NextItemId() {
        id := 1
        for k in this.items
            id := Max(id, k + 1)
        for k in this.ignored                     ; a deleted item's id isn't given out again
            id := Max(id, k + 1)
        return id
    }

    SaveItem(it) {
        f := this.rwDir "\items.ini", sec := "item " it.id
        IniWrite(it.name, f, sec, "name")
        IniWrite(it.type, f, sec, "type")
        IniWrite(SigToStr(it.sig), f, sec, "sig")
        if this.SameOf(it)
            IniWrite(this.SameOf(it), f, sec, "same")
        else
            try IniDelete(f, sec, "same")
    }

    ; The item an icon counts as: the one it was set "Same as" (Missions page)
    Canon(it) => (it && this.SameOf(it) && this.items.Has(this.SameOf(it))) ? this.items[this.SameOf(it)] : it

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

    ; A deleted item's icon: closer to it than to any tracked item
    IsIgnored(sig, it) {
        best := it ? SigDist(sig, it.sig) : 999
        for id, ig in this.ignored
            if ((dd := SigDist(sig, ig.sig)) <= 18 && dd < best)
                return true
        return false
    }

    ; Deletes a reward item (Missions page): its icon picture goes, and Nexus
    ; stops tracking it. Its name, type and fingerprint move to "ignore <id>"
    ; in items.ini, so its icon is skipped on reward screens from then on (not
    ; counted, logged, alerted or shown), and it leaves this session's totals.
    ; Icons set "Same as" it go with it. RestoreItems undoes it. 1 = deleted.
    DeleteItem(id) {
        id := Integer(id)
        if !this.items.Has(id)
            return 0
        it := this.items[id], f := this.rwDir "\items.ini"
        try {
            IniWrite(it.name, f, "ignore " id, "name")
            IniWrite(it.type, f, "ignore " id, "type")
            IniWrite(SigToStr(it.sig), f, "ignore " id, "sig")
            if this.SameOf(it)
                IniWrite(this.SameOf(it), f, "ignore " id, "same")
            IniDelete(f, "item " id)
        } catch
            return 0
        this.items.Delete(id)
        this.ignored[id] := it
        try FileDelete(this.IconPath(id))
        if this.b64.Has(id)
            this.b64.Delete(id)
        gone := []
        for key, e in this.session
            if (e.id = id)
                gone.Push(key)
        for key in gone
            this.session.Delete(key)
        alias := []
        for oid, o in this.items
            if (this.SameOf(o) = id)
                alias.Push(oid)
        for oid in alias
            this.DeleteItem(oid)
        return 1
    }

    ; Tracks every deleted item again, with its name and type (its icon
    ; picture is saved again the next time it shows up). Returns how many.
    RestoreItems() {
        f := this.rwDir "\items.ini", cnt := 0
        for id, it in this.ignored {
            it.id := this.items.Has(id) ? this.NextItemId() : id
            this.items[it.id] := it
            this.SaveItem(it)
            try IniDelete(f, "ignore " id)
            cnt++
        }
        this.ignored := Map()
        this.SameCheck()
        return cnt
    }

    NewItem(sig) {
        id := this.NextItemId()
        it := {id: id, name: "New item " id, type: "other", sig: sig, same: 0}
        this.GameName(it)
        this.items[id] := it
        this.SaveItem(it)
        return it
    }

    ; An unnamed item whose icon is clearly a game item (GameIconMatch) gets the
    ; game's name and type. If another item has that name already (the same
    ; icon on another kind of slot: a rarity tint, a level letter), this one
    ; counts as it ("Same as"). 1 = named.
    GameName(it) {
        if !(g := GameIconMatch(it.sig))
            return 0
        it.name := g.name, it.type := g.type
        for id, o in this.items
            if (id != it.id && o.name = g.name && !this.SameOf(o)) {
                it.same := id
                break
            }
        return 1
    }

    SetItem(id, name, type) {
        id := Integer(id)
        if !this.items.Has(id)
            return 0
        name := SubStr(Trim(RegExReplace(name, "[\t\r\n|]")), 1, 24)
        if (name != "")
            this.items[id].name := name
        if RegExMatch(type, "^(gold|silver|gems|exp|bpxp|perk|chest|artifact|serum|other)$")
            this.items[id].type := type
        this.SaveItem(this.items[id])
        return 1
    }

    ; Missions page: an icon that is another item drawn a little differently
    ; (a perk icon with a letter over its corner) counts as that item from now
    ; on; target 0 = its own item again. Icons that were the same as this one
    ; follow it to target, and this session's rounds move over too. 1 = done.
    SetSame(id, target) {
        if (!IsInteger(id) || !IsInteger(target))
            return 0
        id := Integer(id), target := Integer(target)
        if (!this.items.Has(id) || (target && !this.items.Has(target)))
            return 0
        if (target && this.SameOf(this.items[target]))
            target := this.SameOf(this.items[target])     ; one step: no chains
        if (target = id)
            return 0
        it := this.items[id]
        it.same := target
        this.SaveItem(it)
        if !target
            return 1
        for oid, o in this.items
            if (this.SameOf(o) = id)
                o.same := target, this.SaveItem(o)
        for rd in this.roundLog
            for r in rd.rewards
                if (r.id = id)
                    r.id := target
        moved := []
        for key, e in this.session
            if (e.id = id)
                moved.Push(key)
        for key in moved {
            e := this.session[key]
            this.session.Delete(key)
            nk := target "|" e.rarity "|" e.name
            if this.session.Has(nk)
                this.session[nk].count += e.count
            else
                this.session[nk] := {id: target, rarity: e.rarity, count: e.count, name: e.name}
        }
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
        return {cur: cur, named: (name != "" || chest || GameItemName(it.name) != ""), color: TypeColor(it.type, rarity), icon: this.IconPath(id)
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
            rank := (it.type = "gold") ? 0 : (it.type = "silver") ? 1 : (it.type = "gems") ? 2 : (it.type = "exp") ? 3 : (it.type = "bpxp") ? 4 : (it.type = "chest") ? 5 : 20 - RarityRank(e.rarity)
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
    ;       <tab> timed rounds <tab> their total ms <tab> fastest ms <tab> gold in the timed rounds <tab> silver
    ; (rounds with a map / difficulty set are grouped apart: "Mission Completed  ·  Forest  ·  Severe")
    TitleList() {
        t := Map(), order := []
        for rd in this.roundLog {
            where := Trim((rd.HasOwnProp("map") ? rd.map : "") "  ·  " (rd.HasOwnProp("diff") ? rd.diff : ""), " ·")
            title := rd.title (where != "" ? "  ·  " where : "")
            if !t.Has(title)
                t[title] := {rounds: 0, gold: 0, silver: 0, exp: 0, gems: 0, bpxp: 0, rare: 0, timed: 0, ms: 0, best: 0, tgold: 0}, order.Push(title)
            e := t[title]
            e.rounds += 1
            d := rd.HasOwnProp("dur") ? rd.dur : 0
            if d {
                e.timed += 1, e.ms += d
                e.best := e.best ? Min(e.best, d) : d
            }
            for r in rd.rewards {
                if !this.items.Has(r.id)
                    continue                  ; deleted: not tracked
                type := this.items[r.id].type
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
                . "`t" e.timed "`t" e.ms "`t" e.best "`t" e.tgold "`t" e.silver "`n"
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
        this.HistoryHeader(f)
        s := FileExist(f) ? "" : CsvRow(HistoryColumns())
        for rd in pend {
            for r in rd.rewards {
                if !this.items.Has(r.id)
                    continue                  ; deleted: not tracked
                it := this.items[r.id]
                cur := IsCurrency(it.type)
                name := (!cur && r.HasOwnProp("name") && r.name != "") ? r.name : it.name
                s .= CsvRow([rd.time, rd.title, name, it.type, (cur || it.type = "chest") ? "" : r.rarity, r.count
                    , rd.HasOwnProp("map") ? rd.map : "", rd.HasOwnProp("diff") ? rd.diff : ""])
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

    ; A history.csv from before 1.6 has 6 columns: its header line gets the
    ; Map and Difficulty columns once (rows are untouched; old rows just have
    ; them empty). Skipped while the file is locked, tried again next time.
    HistoryHeader(f) {
        if (this.HasOwnProp("histHeadOk") || !FileExist(f))
            return
        old := CsvRow(["Time", "Result", "Item", "Type", "Rarity", "Count"])
        try {
            txt := FileRead(f, "UTF-8")
            if (SubStr(txt, 1, StrLen(old)) == old) {
                tmp := f ".tmp"
                try FileDelete(tmp)
                FileAppend(CsvRow(HistoryColumns()) SubStr(txt, StrLen(old) + 1), tmp, "UTF-8")
                FileMove(tmp, f, 1)
            }
            this.histHeadOk := true
        }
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
    ; time <tab> result <tab> item <tab> type <tab> rarity <tab> count <tab> map <tab> difficulty <tab> item as saved
    HistoryRows() {
        this.LogPending()
        f := this.rwDir "\history.csv"
        if !FileExist(f)
            return ""
        out := ""
        for row in CsvRead(f, 10000) {
            if (row.Length < 6 || row[1] = "Time" || !IsInteger(row[6]))
                continue
            while (row.Length < 8)
                row.Push("")                  ; rows from before 1.6: no map / difficulty
            for i in [1, 2, 3, 4, 5, 7, 8]
                row[i] := RegExReplace(row[i], "[\t\r\n]", " ")
            saved := row[3]                   ; NamePerkRow finds the row by it
            if (row[4] = "perk")              ; a name misread before 1.625 ("EAVE") shows as "Rare Perk"
                row[3] := (m := PerkMatch(row[3], row[5])) ? m.name : Trim(StrTitle(row[5]) " Perk")
            out .= row[1] "`t" row[2] "`t" row[3] "`t" row[4] "`t" row[5] "`t" Integer(row[6]) "`t" row[7] "`t" row[8] "`t" saved "`n"
        }
        return RTrim(out, "`n")
    }

    ; History page: names a perk row whose name wasn't read ("Rare Perk").
    ; The first history.csv row with this time, result, saved item text and
    ; rarity (and no perk name PerkMatch reads) takes the game perk's name,
    ; and the perk counts in the collection (perks.ini). If the round is from
    ; this session, its reward takes the name too. No alerts, no goals.
    ; 1 = done; 0 = not a game perk, no such row, or history.csv is in use.
    NamePerkRow(time, result, saved, rarity, name) {
        name := GamePerkName(name)
        if (name = "" || time = "")
            return 0
        this.LogPending()
        f := this.rwDir "\history.csv"
        txt := ""
        try txt := FileRead(f, "UTF-8")
        rows := StrSplit(txt, "`n"), hit := 0, cnt := 0
        for i, rowTxt in rows {
            if (SubStr(rowTxt, 1, StrLen(time)) != time)
                continue
            fl := CsvFields(RTrim(rowTxt, "`r"))
            if (fl.Length < 6 || fl[1] != time || fl[4] != "perk" || fl[5] != rarity || !IsInteger(fl[6])
                || RegExReplace(fl[2], "[\t\r\n]", " ") != result || RegExReplace(fl[3], "[\t\r\n]", " ") != saved
                || PerkMatch(fl[3], fl[5]))
                continue
            fl[3] := name
            rows[i] := RTrim(CsvRow(fl), "`r`n") (SubStr(rowTxt, -1) = "`r" ? "`r" : "")
            hit := i, cnt := Integer(fl[6])
            break
        }
        if !hit
            return 0
        tmp := f ".tmp"
        try {
            try FileDelete(tmp)
            FileAppend(JoinList(rows, "`n"), tmp, "UTF-8")
            FileMove(tmp, f, 1)
        } catch
            return 0
        if !this.perks.Has(name)
            this.perks[name] := {count: 0, first: time}
        e := this.perks[name]
        e.count += cnt
        if (StrCompare(time, e.first) < 0)
            e.first := time
        try IniWrite(e.count "|" e.first, this.rwDir "\perks.ini", "perks", name)
        for rd in this.roundLog {
            if (rd.time != time || rd.title != result)
                continue
            for r in rd.rewards {
                if (r.HasOwnProp("got") || r.rarity != rarity || !this.items.Has(r.id) || this.items[r.id].type != "perk"
                    || (r.name != "" ? r.name : this.items[r.id].name) != saved)
                    continue
                r.got := true                     ; counted above
                old := r.id "|" r.rarity "|" r.name
                r.name := name
                if this.session.Has(old) {
                    this.session[old].count -= r.count
                    if (this.session[old].count <= 0)
                        this.session.Delete(old)
                    key := r.id "|" r.rarity "|" name
                    if this.session.Has(key)
                        this.session[key].count += r.count
                    else
                        this.session[key] := {id: r.id, rarity: r.rarity, count: r.count, name: name}
                }
                return 1
            }
        }
        return 1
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
            if (IniRead(f, "meta", "fixed", "") = "")
                this.PerkRepair(f)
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
            IniWrite(NexusVersion, f, "meta", "fixed")      ; and already reads names like PerkRepair
            for name, e in this.perks
                IniWrite(e.count "|" e.first, f, "perks", name)
        }
    }

    ; Once (from 1.625): history.csv rows whose perk name the matcher before
    ; 1.625 couldn't read ("AMANCLE", "A FORCEFU") were never counted. The
    ; ones PerkMatch reads now are added to the collection.
    PerkRepair(f) {
        h := this.rwDir "\history.csv"
        rows := FileExist(h) ? CsvRead(h) : []
        if (FileExist(h) && !rows.Length)
            return                                      ; in use or empty: next start
        add := Map()
        for row in rows {
            if (row.Length < 6 || row[4] != "perk" || !IsInteger(row[6]) || GamePerkName(row[3]) != ""
                || NameMatch(row[3], GamePerks(), row[5]) || !(m := PerkMatch(row[3], row[5])))
                continue
            if !this.perks.Has(m.name)
                this.perks[m.name] := {count: 0, first: row[1]}
            e := this.perks[m.name]
            e.count += Integer(row[6])
            if (StrCompare(row[1], e.first) < 0)
                e.first := row[1]
            add[m.name] := 1
        }
        try {
            for name in add
                IniWrite(this.perks[name].count "|" this.perks[name].first, f, "perks", name)
            IniWrite(NexusVersion, f, "meta", "fixed")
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
        for g in this.goals
            if (g.type = "perk" && !g.done && g.perk = name)
                g.got += r.count
        isNew := !this.perks.Has(name)
        if isNew
            this.perks[name] := {count: 0, first: FormatTime(, "yyyy-MM-dd HH:mm:ss")}
        e := this.perks[name]
        e.count += r.count
        try IniWrite(e.count "|" e.first, this.rwDir "\perks.ini", "perks", name)
        pr := GamePerkRarity(name)            ; its own rarity is picked for the Rare drop sound, its bar's wasn't (a Divine perk)
        if (this.rareAlert && !this.wishlist.Has(name) && pr != r.rarity
            && InStr("," this.rareRars ",", "," pr ",") && !InStr("," this.rareRars ",", "," r.rarity ","))
            this.Cue("rare", true)
        if this.wishlist.Has(name) {
            r.wish := true                     ; for the screenshot and the Discord alert
            if this.wishAlert
                this.Cue("wish", true)
            this.ovNote := "Wishlist drop  ·  " name, this.ovNoteUntil := A_TickCount + 8000
            try this.wnd.toast("Wishlist drop · " name)
        } else if isNew {
            this.ovNote := "New perk  ·  " name, this.ovNoteUntil := A_TickCount + 6000
        }
        this.GoalsCheck()                      ; after the notes above, so "Goal reached" is the one shown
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
        this.GoalsCheck()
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

    ; Items for the Missions page: id <tab> name <tab> type <tab> icon <tab> deleted (1 = not tracked)
    ; <tab> the id of the item it is "Same as" (0 = its own item)
    ItemList() {
        out := ""
        for id, it in this.items
            out .= id "`t" it.name "`t" it.type "`t" this.IconData(id) "`t0`t" this.SameOf(it) "`n"
        for id, it in this.ignored
            out .= id "`t" it.name "`t" it.type "`t`t1`t" this.SameOf(it) "`n"
        return RTrim(out, "`n")
    }

    ResetSession() {
        this.LogPending()
        s := 0
        try s := this.SaveSessionSummary()
        if (IsObject(s) && this.dcUrl != "" && this.dcSession)
            this.DcSend(SessionText(s))
        this.session := Map()
        this.rounds := 0
        this.roundLog := []
        this.trackStart := EpochMs()
        return 1
    }

    ; ----- Session summaries ("Nexus Rewards\sessions.csv") -----
    ; A session runs from the start of Nexus (or Reset) to Reset or exit; an
    ; update's restart keeps it going. Returns 0 if it had no rounds.
    SessionSummary() {
        if !this.roundLog.Length
            return 0
        s := {rounds: 0, gold: 0, silver: 0, exp: 0, gems: 0, bpxp: 0, rare: 0, best: "", where: ""}
        bestRank := 0, places := Map()
        for rd in this.roundLog {
            s.rounds += 1
            w := Trim((rd.HasOwnProp("map") ? rd.map : "") " " (rd.HasOwnProp("diff") ? rd.diff : ""))
            if (w != "")
                places[w] := (places.Has(w) ? places[w] : 0) + 1
            for r in rd.rewards {
                if !this.items.Has(r.id)
                    continue                  ; deleted: not tracked
                type := this.items[r.id].type
                if IsCurrency(type) {
                    s.%type% += r.count
                    continue
                }
                rank := RarityRank(r.rarity)
                if (type = "chest")
                    continue
                if (rank >= 5)
                    s.rare += r.count
                if (rank > bestRank) {
                    bestRank := rank
                    nm := (r.HasOwnProp("name") && r.name != "") ? r.name : this.items.Has(r.id) ? this.items[r.id].name : "Item"
                    s.best := RegExMatch(nm, "i)\b" r.rarity "\b") ? nm : nm " (" r.rarity ")"
                }
            }
        }
        n := 0
        for w, c in places
            if (c > n)
                s.where := w, n := c
        s.start := EpochLocal(this.trackStart)
        s.end := FormatTime(, "yyyy-MM-dd HH:mm:ss")
        s.minutes := Max(1, Round((EpochMs() - this.trackStart) / 60000))
        return s
    }

    SaveSessionSummary() {
        s := this.SessionSummary()
        if !IsObject(s)
            return 0
        f := this.rwDir "\sessions.csv"
        this.SessionHeader(f)
        row := (FileExist(f) ? "" : CsvRow(SessionColumns()))
            . CsvRow([s.start, s.end, s.minutes, s.rounds, s.gold, s.exp, s.gems, s.bpxp, s.rare, s.best, s.where, s.silver])
        try {
            DirCreate(this.rwDir)
            FileAppend(row, f, "UTF-8")
        }
        return s
    }

    ; A sessions.csv from before 1.630 has no Silver column: its header line
    ; gets it once (old rows just end a column early). Skipped while locked.
    SessionHeader(f) {
        if (this.HasOwnProp("sessHeadOk") || !FileExist(f))
            return
        old := CsvRow(["Start", "End", "Minutes", "Rounds", "Gold", "EXP", "Gems", "BP XP", "Legendary + mythic", "Best drop", "Where"])
        try {
            txt := FileRead(f, "UTF-8")
            if (SubStr(txt, 1, StrLen(old)) == old) {
                tmp := f ".tmp"
                try FileDelete(tmp)
                FileAppend(CsvRow(SessionColumns()) SubStr(txt, StrLen(old) + 1), tmp, "UTF-8")
                FileMove(tmp, f, 1)
            }
            this.sessHeadOk := true
        }
    }

    ; sessions.csv for the History page, oldest first (the last 200):
    ; start <tab> end <tab> minutes <tab> rounds <tab> gold <tab> exp <tab> gems <tab> bp xp <tab> rare <tab> best <tab> where <tab> silver
    SessionRows() {
        f := this.rwDir "\sessions.csv"
        if !FileExist(f)
            return ""
        out := ""
        for row in CsvRead(f, 200) {
            if (row.Length < 11 || row[1] = "Start" || !IsInteger(row[4]))
                continue
            while (row.Length < 12)
                row.Push("0")                 ; from before 1.630: no Silver column
            ln := ""
            Loop 12
                ln .= (A_Index = 1 ? "" : "`t") RegExReplace(row[A_Index], "[\t\r\n]", " ")
            out .= ln "`n"
        }
        return RTrim(out, "`n")
    }

    ; ----- Goals: up to 3, counted from when they were set -----
    ; type = gold | silver | exp | gems | bpxp | rounds (earned since) | tier (battle
    ; pass tier to reach) | perk (that perk got since). 1 = added, 0 = not valid.
    GoalAdd(type, target, perk := "") {
        if (this.goals.Length >= 3 || !RegExMatch(type, "^(gold|silver|exp|gems|bpxp|rounds|tier|perk)$"))
            return 0
        if (type = "perk") {
            if ((perk := GamePerkName(perk)) = "")
                return 0
            target := 1
        } else {
            target := ParseAmount(target)
            if (target < 1 || target > 1000000000000)
                return 0
            if (type = "tier" && (target > 9999 || this.bpMax <= 0 || target <= this.bpTier))
                return 0
            perk := ""
        }
        this.goals.Push({type: type, target: target, got: 0, done: 0, perk: perk})
        this.GoalsSave()
        return 1
    }

    GoalDel(i) {
        if (!IsInteger(i) || i < 1 || i > this.goals.Length)
            return 0
        this.goals.RemoveAt(Integer(i))
        this.GoalsSave()
        return 1
    }

    GoalsSave() => IniWrite(GoalsStr(this.goals), this.ini, "Nexus", "goals")

    GoalProgress(g) => (g.type = "tier") ? this.bpTier : g.got

    ; Marks goals that are reached: sound, overlay note, Discord. Saves the list.
    GoalsCheck() {
        for g in this.goals {
            if (g.done || this.GoalProgress(g) < g.target)
                continue
            g.done := 1
            this.Cue("goal", true)
            this.ovNote := "Goal reached  ·  " GoalLabel(g), this.ovNoteUntil := A_TickCount + 8000
            try this.wnd.toast("Goal reached · " GoalLabel(g))
            if (this.dcUrl != "" && this.dcGoal)
                this.DcSend("Goal reached: **" GoalLabel(g) "**")
        }
        this.GoalsSave()
        try this.wnd.onGoals()
    }

    ; Goals for Home: label <tab> progress <tab> target <tab> done (1 / 0) <tab> type
    GoalList() {
        out := ""
        for g in this.goals
            out .= GoalLabel(g) "`t" this.GoalProgress(g) "`t" g.target "`t" g.done "`t" g.type "`n"
        return RTrim(out, "`n")
    }

    ; This session for the planner: rounds <tab> gold <tab> exp <tab> gems <tab> bp xp <tab> minutes
    SessionTotals() {
        s := this.SessionSummary()
        return IsObject(s) ? s.rounds "`t" s.gold "`t" s.exp "`t" s.gems "`t" s.bpxp "`t" s.minutes : "0`t0`t0`t0`t0`t0"
    }

    ; The first goal not reached yet, for the status overlay ("" = none)
    GoalLine() {
        for g in this.goals
            if !g.done
                return "Goal  ·  " ShortNum(this.GoalProgress(g)) " / " ShortNum(g.target) "  " GoalUnit(g)
        return ""
    }

    ; ----- Discord alerts: messages to your own webhook, one at a time -----
    ; 1 = saved ("" clears it), 0 = not a Discord webhook link
    SetWebhook(url) {
        url := Trim(url)
        if (url != "" && !WebhookOk(url))
            return 0
        this.dcUrl := url, this.dcQueue := []
        IniWrite(url, this.ini, "Nexus", "dcUrl")
        return 1
    }

    ; The webhook without its secret part, for the page ("" = none)
    WebhookInfo() => (this.dcUrl = "") ? "" : RegExReplace(this.dcUrl, "^https://([^/]+)/api/webhooks/(\d+)/.*$", "$1 · webhook $2")

    DcTest() {
        if (this.dcUrl = "")
            return 0
        this.DcSend("Nexus is connected. The alerts you picked on the Discord page will show up here.")
        return 1
    }

    ; img = a picture to attach ("" = text only). At most 10 wait in line.
    DcSend(text, img := "") {
        if (this.dcUrl = "" || this.dcQueue.Length >= 10)
            return
        this.dcQueue.Push({text: text, img: img})
        if !this.dcBusy
            this.DcNext()
    }

    DcNext() {
        if !this.dcQueue.Length {
            this.dcBusy := false
            return
        }
        this.dcBusy := true
        m := this.dcQueue.RemoveAt(1)
        json := DiscordJson(m.text)
        if (m.img != "" && FileExist(m.img) && FileGetSize(m.img) < 8000000)
            body := DiscordMultipart(json, m.img, &ctype)
        else
            body := ByteArray([json]), ctype := "application/json"
        NexusHttp(this.dcUrl, "", ObjBindMethod(this, "DcDone"), "POST", body, ctype)
    }

    DcDone(status, *) {
        this.dcLast := status
        if !(status = 200 || status = 204) {
            this.ovNote := "Discord alert not sent" (status ? " (" status ")" : ""), this.ovNoteUntil := A_TickCount + 5000
            try this.wnd.toast("Discord alert not sent" (status ? " (error " status ")" : " (no connection)"))
        }
        SetTimer(ObjBindMethod(this, "DcNext"), -1200)    ; a webhook takes a few messages a second
    }

    ; ----- Hide from screen capture (Windows 10 2004 or newer) -----
    ApplyCapture() {
        for g in [this.HasOwnProp("gui") ? this.gui : 0, this.HasOwnProp("ov") ? this.ov : 0, this.mov, this.upGui]
            this.CaptureMark(g, true)
    }

    CaptureMark(g, always := false) {
        if (IsObject(g) && (this.hideCap || always))
            try DllCall("SetWindowDisplayAffinity", "Ptr", g.Hwnd, "UInt", this.hideCap ? 0x11 : 0)
    }

    ; Opens one of Nexus's folders in Explorer (drops | sounds)
    OpenFolder(which) {
        dir := (which = "sounds") ? A_ScriptDir "\Nexus Sounds" : this.rwDir "\Drops"
        try DirCreate(dir)
        try Run('explorer.exe "' dir '"')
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
            if !this.items.Has(r.id)
                continue                                   ; deleted: not tracked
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
        g.BackColor := this.pal.bg
        g.MarginX := 0
        g.MarginY := 0
        g.SetFont("s7 bold c" this.accent, "Segoe UI")
        g.Add("Text", "x" P(14) " y" P(9) " w" P(272), "NEXUS  ·  " StrUpper(title))
        y := 30
        for v in rows {
            if FileExist(v.icon)
                g.Add("Picture", "x" P(12) " y" P(y) " w" P(28) " h" P(28), v.icon)
            g.SetFont("s9 bold c" this.Ink(v.color), "Segoe UI")
            g.Add("Text", "x" P(48) " y" P(y + 5) " w" P(186), v.label)
            g.SetFont("s9 bold c" this.pal.text, "Segoe UI")
            g.Add("Text", "x" P(234) " y" P(y + 5) " w" P(52) " Right", v.amount)
            y += 34
        }
        if unnamed {
            g.SetFont("s8 norm c" this.pal.muted, "Segoe UI")
            g.Add("Text", "x" P(14) " y" P(y + 1) " w" P(272), "Rest your mouse on a perk to see its name")
            y += 20
        }
        g.Show("Hide w" P(298) " h" P(y + 6))
        DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", g.Hwnd, "UInt", 33, "Int*", 2, "UInt", 4)
        this.CaptureMark(g)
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
        g.BackColor := this.pal.bg
        g.MarginX := 0
        g.MarginY := 0
        g.SetFont("s7 bold c" this.accent, "Segoe UI")
        g.Add("Text", "x" P(18) " y" P(14) " w" P(364), "NEXUS  ·  UPDATE")
        g.SetFont("s11 bold c" this.pal.text, "Segoe UI")
        g.Add("Text", "x" P(18) " y" P(31) " w" P(364), "New update would you like to download now?")
        g.SetFont("s8 norm c" this.pal.muted, "Segoe UI")
        g.Add("Text", "x" P(18) " y" P(57) " w" P(364), "v" NexusVersion "  →  v" ver (src = "github" ? "  from GitHub" : "")
            . "   ·   your settings and session carry over")
        Btn(x, w, label, bg, fg, answer) {
            g.SetFont("s9 bold c" fg, "Segoe UI")
            b := g.Add("Text", "x" P(x) " y" P(84) " w" P(w) " h" P(32) " Center 0x200 Background" bg, label)
            ; closes once the button is let go, so the release doesn't land in the game
            b.OnEvent("Click", (*) => (KeyWait("LButton", "T2"), this.UpdateAnswer(answer)))
        }
        Btn(18, 92, "Yes", this.accent, this.pal.on, "yes")
        Btn(118, 92, "No", this.pal.btn, this.pal.text, "no")
        Btn(218, 164, "Remind me later", this.pal.btn, this.pal.text, "later")
        g.Show("Hide w" P(400) " h" P(134))
        DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", g.Hwnd, "UInt", 33, "Int*", 2, "UInt", 4)
        this.CaptureMark(g)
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
    ; then the round log: "R" lines (time, title, tick, round ms, map, difficulty),
    ; each followed by its "W" rewards. (Older copies of Nexus skip the R / W lines.)
    SaveResume() {
        this.LogPending()
        s := A_TickCount "|" (this.macroOn ? 1 : 0) "|" (this.visible ? 1 : 0) "|" this.rounds "|" this.sessionStart "|" (this.chatting ? 1 : 0) "|" this.trackStart
        for key, e in this.session
            s .= "`n" e.id "`t" e.rarity "`t" e.count "`t" e.name
        for rd in this.roundLog {
            s .= "`nR`t" rd.time "`t" rd.title "`t" (rd.HasOwnProp("tick") ? rd.tick : 0) "`t" (rd.HasOwnProp("dur") ? rd.dur : 0)
                . "`t" (rd.HasOwnProp("map") ? rd.map : "") "`t" (rd.HasOwnProp("diff") ? rd.diff : "")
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
                    , dur: (p.Length >= 5 && IsInteger(p[5])) ? Integer(p[5]) : 0
                    , map: (p.Length >= 6) ? GameMapName(p[6]) : "", diff: (p.Length >= 7) ? GameDiffName(p[7]) : ""}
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
        try this.wnd.ddClose()
        this.Fade(this.Alpha(), 0)
        try this.wnd.fxStop()
        this.gui.Hide()
        this.visible := false
    }

    MinimizeUI() {
        try this.wnd.ddClose()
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

    ; The theme's colors for Nexus's own windows: the status overlay, the
    ; mission overlay and the update alert. Their panel sits between the
    ; theme's two backgrounds; text and buttons use the theme's text colors.
    SetTheme(bg, bg2, text, muted, accent, on, dark) {
        c := []
        for h in [bg, bg2, text, muted, accent, on] {
            h := LTrim(Trim(h), "#")
            if !RegExMatch(h, "^[0-9a-fA-F]{6}$")
                return 0
            c.Push(StrUpper(h))
        }
        panel := ColorMix(c[1], c[2], 0.5)
        this.pal := {bg: panel, text: c[3], muted: c[4], on: c[6], dark: (dark = 1) ? 1 : 0
            , dim: ColorMix(c[4], panel, 0.35), btn: ColorMix(panel, c[3], 0.10)}
        this.SetAccent(c[5])
        try this.gui.BackColor := c[1]
        if this.HasOwnProp("ov") {
            this.ov.BackColor := panel
            this.ovKey := ""                     ; the next tick recolors its text
            try WinRedraw(this.ov)
        }
        return 1
    }

    ; An item or status color, darker on a light theme so it stays readable
    Ink(hex) => this.pal.dark ? hex : ColorMix(hex, this.pal.text, 0.45)

    ; Editing keys for the page's text boxes. An AutoHotkey window doesn't pass
    ; keys through the web control's TranslateAccelerator, so Ctrl+V / C / X / A,
    ; Delete and the arrows never reached the page. Only those are passed on:
    ; F5 (reload), Backspace (back) or Ctrl+P / N / O would blank or leave the page.
    WebKey(wParam, lParam, msg, hwnd) {
        static m := Buffer(48, 0)
        if (!this.wbKeys || GetKeyState("Alt"))
            return
        vk := wParam & 0xFF
        if (vk = 0x2E || (vk >= 0x23 && vk <= 0x28))                    ; Delete, End, Home, arrows
            pass := true
        else if ((vk = 0x0D || vk = 0x1B || vk = 0x21 || vk = 0x22) && this.ListOpen())
            pass := true                                                  ; Enter, Esc, Page Up / Down for an open list
        else if GetKeyState("Ctrl")                                       ; Ctrl+A C V X Y Z, Ctrl+Insert
            pass := (vk = 0x41 || vk = 0x43 || vk = 0x56 || vk = 0x58 || vk = 0x59 || vk = 0x5A || vk = 0x2D)
        else
            pass := (vk = 0x2D && GetKeyState("Shift"))                   ; Shift+Insert
        if !pass
            return
        try {
            if (WinGetClass(hwnd) != "Internet Explorer_Server")
                return
        } catch {
            return
        }
        NumPut("Ptr", hwnd, m, 0), NumPut("UInt", msg, m, A_PtrSize), NumPut("UPtr", wParam, m, A_PtrSize * 2)
        NumPut("Ptr", lParam, m, A_PtrSize * 3), NumPut("UInt", A_EventInfo, m, A_PtrSize * 4)
        r := 1
        try r := ComCall(5, this.wbKeys, "Ptr", m, "Int")              ; TranslateAccelerator
        if (r = 0)
            return 0
    }

    ; A dropdown list is open in the page (the page draws its own, in the theme's
    ; colors): its Enter / Esc / Page keys have to reach it
    ListOpen() {
        try return !!this.wnd.ddOn
        return false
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
; POST sends body (a byte array from ByteArray) with the content type ctype.
class NexusHttp {
    __New(url, saveTo, done, method := "GET", body := "", ctype := "") {
        this.saveTo := saveTo, this.done := done, this.start := A_TickCount
        this.fn := ObjBindMethod(this, "Poll")
        try {
            this.req := ComObject("WinHttp.WinHttpRequest.5.1")
            this.req.Open(method, url, true)
            this.req.SetRequestHeader("User-Agent", "Nexus-macro")
            if InStr(url, "//api.github.com/")
                this.req.SetRequestHeader("Accept", "application/vnd.github+json")
            if (ctype != "")
                this.req.SetRequestHeader("Content-Type", ctype)
            if (method = "GET")
                this.req.Send()
            else
                this.req.Send(body)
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
    SetTheme(bg, bg2, text, muted, accent, on, dark) => this.app.SetTheme(String(bg), String(bg2), String(text), String(muted), String(accent), String(on), dark)
    ClipText() => SubStr(Trim(A_Clipboard), 1, 4000)          ; Save / Import with an empty box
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
    DeleteItem(id) => this.app.DeleteItem(String(id))
    RestoreItems() => this.app.RestoreItems()
    SetSame(id, target) => this.app.SetSame(String(id), String(target))
    ItemNames() => GameIconNames()
    NamePerkRow(time, result, saved, rarity, name) => this.app.NamePerkRow(String(time), String(result), String(saved), String(rarity), String(name))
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
    ; map <tab> difficulty <tab> map key <tab> difficulty key
    Where() => this.app.curMap "`t" this.app.curDiff "`t" this.app.mapKey "`t" this.app.diffKey
    SetWhere(kind, name) => this.app.SetWhere(kind = "map" ? "map" : "diff", String(name))
    GoalList() => this.app.GoalList()
    GoalAdd(type, target, perk) {
        ok := this.app.GoalAdd(String(type), String(target), String(perk))
        if ok
            this.app.GoalsCheck()
        return ok
    }
    GoalDel(i) => this.app.GoalDel(IsInteger(i) ? Integer(i) : 0)
    SessionRows() => this.app.SessionRows()
    SessionTotals() => this.app.SessionTotals()
    SetWebhook(url) => this.app.SetWebhook(String(url))
    WebhookInfo() => this.app.WebhookInfo()
    DcTest() => this.app.DcTest()
    SoundList() => this.app.SoundList()
    SoundPick(cue) {
        SetTimer(ObjBindMethod(this.app, "SoundPick", String(cue)), -1)   ; the file dialog waits for you
        return 1
    }
    SoundReset(cue) => this.app.SoundReset(String(cue))
    SoundTest(cue) {
        this.app.Cue(String(cue), true)
        return 1
    }
    OpenFolder(which) => this.app.OpenFolder(String(which))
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

HistoryColumns() => ["Time", "Result", "Item", "Type", "Rarity", "Count", "Map", "Difficulty"]

SessionColumns() => ["Start", "End", "Minutes", "Rounds", "Gold", "EXP", "Gems", "BP XP", "Legendary + mythic", "Best drop", "Where", "Silver"]

; Epoch milliseconds (EpochMs) as local "yyyy-MM-dd HH:mm:ss"
EpochLocal(ms) {
    t := DateAdd("19700101000000", ms // 1000, "Seconds")
    off := Round(DateDiff(A_Now, A_NowUTC, "Minutes") / 15) * 15
    return FormatTime(DateAdd(t, off, "Minutes"), "yyyy-MM-dd HH:mm:ss")
}

; "150k", "1.5m", "2,000,000" -> a whole number (0 = not a number)
ParseAmount(s) {
    s := StrLower(RegExReplace(Trim(s), "[,\s_]"))
    if !RegExMatch(s, "^(\d{1,13}(?:\.\d+)?)([kmb]?)$", &m)
        return 0
    return Round(Float(m[1]) * ((m[2] = "k") ? 1000 : (m[2] = "m") ? 1000000 : (m[2] = "b") ? 1000000000 : 1))
}

; 950, 1.5k, 82k, 1.25M
ShortNum(n) {
    n := Round(n)
    if (n >= 1000000)
        return RTrim(RTrim(Format("{:.2f}", n / 1000000), "0"), ".") "M"
    if (n >= 10000)
        return Round(n / 1000) "k"
    if (n >= 1000)
        return RTrim(RTrim(Format("{:.1f}", n / 1000), "0"), ".") "k"
    return String(n)
}

DurText(m) => (m >= 60) ? (m // 60) "h " Format("{:02}", Mod(m, 60)) "m" : m " min"

; Goals in the ini: "type:target:got:done:perk|..." (at most 3)
GoalsParse(s) {
    out := []
    for part in StrSplit(s, "|") {
        p := StrSplit(part, ":")
        if (p.Length < 4 || !RegExMatch(p[1], "^(gold|silver|exp|gems|bpxp|rounds|tier|perk)$") || !IsInteger(p[2]) || !IsInteger(p[3]))
            continue
        perk := (p.Length >= 5) ? GamePerkName(p[5]) : ""
        if (p[1] = "perk" && perk = "")
            continue
        out.Push({type: p[1], target: Max(1, Integer(p[2])), got: Max(0, Integer(p[3])), done: (p[4] = "1") ? 1 : 0, perk: perk})
        if (out.Length >= 3)
            break
    }
    return out
}

GoalsStr(goals) {
    s := ""
    for g in goals
        s .= (s = "" ? "" : "|") g.type ":" g.target ":" g.got ":" g.done ":" g.perk
    return s
}

GoalUnit(g) => (g.type = "gold") ? "gold" : (g.type = "silver") ? "silver" : (g.type = "exp") ? "EXP" : (g.type = "gems") ? "gems" : (g.type = "bpxp") ? "BP XP" : (g.type = "rounds") ? "rounds" : (g.type = "tier") ? "tier" : g.perk

GoalLabel(g) => (g.type = "perk") ? "Get " g.perk : (g.type = "tier") ? "Battle pass tier " g.target : NumFmt(g.target) " " GoalUnit(g)

; The text of a session summary (Discord)
SessionText(s) {
    t := "Session ended: **" s.rounds (s.rounds = 1 ? " round" : " rounds") "** in " DurText(s.minutes)
    t .= "`n" NumFmt(s.gold) " gold · " ((s.HasOwnProp("silver") && s.silver) ? NumFmt(s.silver) " silver · " : "") NumFmt(s.exp) " EXP · " NumFmt(s.gems) " gems · " NumFmt(s.bpxp) " BP XP"
    if (s.minutes >= 5)
        t .= " · " ShortNum(s.gold * 60 / s.minutes) " gold/h"
    if (s.best != "")
        t .= "`nBest drop: " s.best
    if (s.where != "")
        t .= "`nMostly " s.where
    return t
}

; ----- Discord webhooks -----
WebhookOk(url) => RegExMatch(url, "D)^https://(?:(?:ptb|canary)\.)?discord(?:app)?\.com/api/webhooks/\d{5,25}/[A-Za-z0-9_\-]{20,100}$")

; Text as a JSON string; anything outside plain ASCII as \u escapes
JsonStr(s) {
    out := '"'
    Loop Parse, s {
        c := Ord(A_LoopField)
        if (c = 34)
            out .= '\"'
        else if (c = 92)
            out .= '\\'
        else if (c = 10)
            out .= '\n'
        else if (c < 32)
            continue
        else if (c > 126)
            out .= Format("\u{:04x}", c)
        else
            out .= A_LoopField
    }
    return out '"'
}

; The message as Discord's webhook JSON; mentions in it never ping anyone
DiscordJson(text) => '{"username":"Nexus","content":' JsonStr(SubStr(text, 1, 1900)) ',"allowed_mentions":{"parse":[]}}'

; A message with a picture attached (multipart/form-data)
DiscordMultipart(json, img, &ctype) {
    b := "NexusPart" A_TickCount Random(1000, 9999)
    ctype := "multipart/form-data; boundary=" b
    SplitPath(img, &fn, , &ext)
    fn := RegExReplace(fn, "[^A-Za-z0-9 ._\-]")
    mime := (StrLower(ext) = "png") ? "image/png" : "image/jpeg"
    return ByteArray(["--" b '`r`nContent-Disposition: form-data; name="payload_json"`r`nContent-Type: application/json`r`n`r`n' json "`r`n"
        . "--" b '`r`nContent-Disposition: form-data; name="files[0]"; filename="' fn '"`r`nContent-Type: ' mime "`r`n`r`n"
        , {file: img}, "`r`n--" b "--`r`n"])
}

; Sends a text message right away and waits (at most a few seconds): used on exit
DiscordPostNow(url, text) {
    req := ComObject("WinHttp.WinHttpRequest.5.1")
    req.SetTimeouts(3000, 3000, 3000, 4000)
    req.Open("POST", url, false)
    req.SetRequestHeader("User-Agent", "Nexus-macro")
    req.SetRequestHeader("Content-Type", "application/json")
    req.Send(ByteArray([DiscordJson(text)]))
    return req.Status
}

; Strings (sent as UTF-8) and {file: path} pieces as one byte array (what WinHttp's Send takes)
ByteArray(parts) {
    bufs := [], total := 0
    for p in parts {
        if IsObject(p) {
            f := FileOpen(p.file, "r"), n := f.Length, b := Buffer(Max(n, 1)), f.RawRead(b, n), f.Close()
        } else {
            n := StrPut(p, "UTF-8") - 1, b := Buffer(n + 1), StrPut(p, b, "UTF-8")
        }
        bufs.Push([b, n]), total += n
    }
    arr := ComObjArray(0x11, Max(total, 1))
    pv := 0
    DllCall("oleaut32\SafeArrayAccessData", "Ptr", ComObjValue(arr), "Ptr*", &pv)
    off := 0
    for x in bufs
        DllCall("RtlMoveMemory", "Ptr", pv + off, "Ptr", x[1], "Ptr", x[2]), off += x[2]
    DllCall("oleaut32\SafeArrayUnaccessData", "Ptr", ComObjValue(arr))
    return arr
}

; ----- Sound cues: [cue, label]; a file "Nexus Sounds\<cue>.wav|mp3" replaces the tone -----
SoundCues() {
    static list := [["on", "Macro started"], ["off", "Macro stopped"], ["tick", "Switch / map key"], ["chat", "Chat pause"]
        , ["reward", "Rewards read"], ["rare", "Rare drop"], ["wish", "Wishlist drop"], ["goal", "Goal reached"], ["update", "Update ready"]]
    return list
}

CustomSound(cue) {
    for ext in ["wav", "mp3"]
        if FileExist(p := A_ScriptDir "\Nexus Sounds\" cue "." ext)
            return p
    return ""
}

; Copies a 16-bit PCM WAV with its samples scaled by vol (0..1). False if it
; isn't one or is too long to scale quickly (it then plays as it is).
ScaleWav(src, dst, vol) {
    try {
        f := FileOpen(src, "r"), n := f.Length
        if (n < 44 || n > 4 * 1024 * 1024) {
            f.Close()
            return false
        }
        buf := Buffer(n), f.RawRead(buf, n), f.Close()
    } catch {
        return false
    }
    if (StrGet(buf, 4, "CP0") != "RIFF" || StrGet(buf.Ptr + 8, 4, "CP0") != "WAVE")
        return false
    pos := 12, fmt := 0, bits := 0, dpos := 0, dlen := 0
    while (pos + 8 <= n) {
        id := StrGet(buf.Ptr + pos, 4, "CP0"), size := NumGet(buf, pos + 4, "UInt")
        if (id == "fmt " && size >= 16)
            fmt := NumGet(buf, pos + 8, "UShort"), bits := NumGet(buf, pos + 22, "UShort")
        else if (id == "data" && !dpos)
            dpos := pos + 8, dlen := Min(size, n - pos - 8)
        pos += 8 + size + (size & 1)
    }
    if (!(fmt = 1 || fmt = 0xFFFE) || bits != 16 || !dpos || dlen > 2 * 1024 * 1024)
        return false
    if (vol < 0.999) {
        p := buf.Ptr + dpos
        Loop dlen // 2 {
            o := (A_Index - 1) * 2
            NumPut("Short", Round(NumGet(p, o, "Short") * vol), p, o)
        }
    }
    try {
        f := FileOpen(dst, "w"), f.RawWrite(buf, n), f.Close()
    } catch {
        return false
    }
    return true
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
DibSavePng(d, x, y, w, h, path) => DibSaveImage(d, x, y, w, h, path)

; Saves part of a DIB as PNG or JPG (by the file's extension; JPG at quality 90)
DibSaveImage(d, x, y, w, h, path) {
    static png := 0, jpg := 0
    GdipStart()
    if !png {
        png := Buffer(16), jpg := Buffer(16)
        DllCall("ole32\CLSIDFromString", "WStr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "Ptr", png)
        DllCall("ole32\CLSIDFromString", "WStr", "{557CF401-1A04-11D3-9A73-0000F81EF32E}", "Ptr", jpg)
    }
    isJpg := RegExMatch(path, "i)\.jpe?g$")
    params := 0, q := Buffer(4)
    if isJpg {
        ; EncoderParameters: a count, then one EncoderParameter {GUID, count, type, value*}
        o := A_PtrSize
        params := Buffer(o + 24 + A_PtrSize, 0)
        NumPut("UInt", 1, params, 0)
        DllCall("ole32\CLSIDFromString", "WStr", "{1D5BE4B5-FA4A-452D-9CDD-5DB35105E7EB}", "Ptr", params.Ptr + o)   ; quality
        NumPut("UInt", 90, q)
        NumPut("UInt", 1, params, o + 16), NumPut("UInt", 4, params, o + 20), NumPut("Ptr", q.Ptr, params, o + 24)
    }
    pb := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", w, "Int", h, "Int", d.w * 4, "Int", 0x22009, "Ptr", d.p + (y * d.w + x) * 4, "Ptr*", &pb)
    r := DllCall("gdiplus\GdipSaveImageToFile", "Ptr", pb, "WStr", path, "Ptr", isJpg ? jpg : png, "Ptr", params ? params.Ptr : 0)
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
; rarity, a number or a sentence. "" if there is none. (Perks: TooltipPerk.)
TooltipName(words, base) {
    seen := SeenWords(base)
    best := "", bh := 0, by := 0
    for ln in OcrLines(words) {
        if !FreshLine(ln, seen)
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
PerkName(ocr, rarity := "") => (m := PerkMatch(ocr, rarity)) ? m.name : ocr

; The game perk a tooltip names ({name, rarity, cost}), or 0. Every line of
; new text (not on the reward screen before) with at most 5 words is tried,
; and every run of 1 to 4 words in it ("A FORCEFU": an icon read as "A";
; a name OCR split in two). Of the lines that name a perk, the one in the
; biggest letters is the title. Screen text like "EAVE" (LEAVE cut off) or
; "TIME TAKEN" names no perk, so it is never taken for one.
TooltipPerk(words, base, rarity, strict := false) {
    seen := SeenWords(base)
    best := 0, bh := 0, by := 0
    for tl in OcrLines(words) {
        if (tl.words.Length > 5 || !FreshLine(tl, seen))
            continue
        lm := 0, k := tl.words.Length
        Loop k {
            s := A_Index, t := ""
            Loop Min(4, k - s + 1) {
                t .= tl.words[s + A_Index - 1]
                if ((m := PerkMatch(t, rarity, strict)) && (!lm || m.cost < lm.cost))
                    lm := m
            }
        }
        if (lm && (!best || tl.h > bh * 1.1 || (tl.h >= bh * 0.9 && (lm.cost < best.cost || (lm.cost = best.cost && tl.y < by)))))
            best := lm, bh := tl.h, by := tl.y
    }
    return best
}

; The game perk an OCR'd name is ({name, rarity, cost}), or 0 if it isn't
; clearly one. Letters only; OcrCost says how far apart two names are.
; rarity: the slot's ("rare"), or its icon's and bar's ("rare|epic").
; Perks of that rarity may be about one mistake per 8 letters off, or cut
; off at the end with one look-alike letter (one more slip from 10 letters).
; A perk of another rarity has to be all there with at most one look-alike
; letter. strict (an icon Nexus doesn't know yet): at most about that for
; any perk. Two perks less than half a mistake apart = unsure (0).
PerkMatch(ocr, rarity := "", strict := false) {
    static list := 0, exact := 0, cache := Map()
    if !list {
        list := [], exact := Map()
        for p in GamePerks() {
            nw := NormWord(p[1])
            list.Push({name: p[1], rarity: p[2], ch: StrSplit(nw), cnt: ShapeCount(nw)})
            exact[nw] := p
        }
    }
    o := NormWord(ocr)
    if exact.Has(o)
        return {name: exact[o][1], rarity: exact[o][2], cost: 0}
    if (StrLen(o) < 4)
        return 0
    rarity := StrLower(rarity)
    key := o "|" rarity "|" (strict ? 1 : 0)
    if cache.Has(key)
        return cache[key]
    if (cache.Count > 3000)
        cache := Map()
    grp := "|" rarity "|"
    if InStr(grp, "|mythic|")
        grp .= "divine|"                        ; a Divine bar's color isn't known yet
    oc := StrSplit(o), lo := oc.Length, ocnt := ShapeCount(o)
    best := 0, bc := 99, second := 99
    for e in list {
        nl := e.ch.Length
        loose := !strict && (rarity = "" || InStr(grp, "|" e.rarity "|"))
        need := loose ? Max(4, Ceil(nl * 0.6)) : nl
        if (lo > nl + 4 || lo < need - 2)
            continue
        ; every letter of the name without a look-alike in the OCR text costs 1 at least
        same := 0
        for c, v in ocnt
            if e.cnt.Has(c)
                same += Min(v, e.cnt[c])
        if (need - same > (loose ? 0.5 + 0.12 * nl : strict ? 0.6 : 0.5))
            continue
        r := OcrCost(oc, e.ch, loose)
        if (r.cost > (!loose ? (strict ? 0.6 : 0.5) : (r.len < nl) ? 0.6 + 0.06 * r.len : 0.5 + 0.12 * r.len))
            continue
        if (r.cost < bc)
            second := bc, bc := r.cost, best := e
        else if (r.cost < second)
            second := r.cost
    }
    res := (best && second - bc >= 0.5) ? {name: best.name, rarity: best.rarity, cost: bc} : 0
    cache[key] := res
    return res
}

; Letters counted by look-alike group (OcrLike): "0" and "O" count as one
ShapeCount(t) {
    static grp := Map("0", "O", "Q", "O", "D", "O", "C", "O", "G", "O", "6", "O", "1", "I", "L", "I", "J", "I"
        , "5", "S", "2", "Z", "8", "B", "V", "U", "Y", "U", "P", "R", "F", "E")
    out := Map()
    for c in StrSplit(t) {
        c := grp.Has(c) ? grp[c] : c
        out[c] := (out.Has(c) ? out[c] : 0) + 1
    }
    return out
}

; How far OCR letters o are from a name's letters n (arrays of characters).
; A wrong letter costs 1, a look-alike OCR mixes up (OcrLike) 0.5, a missing
; or extra letter 1. Up to 2 stray characters before or after the name cost
; 0.5 each (an icon or a border read as "A" or "I"). cut: the name may end
; early if at least 60% of it (4+ letters) is there, for 0.1 more.
; Returns {cost, len}: len = how many of the name's letters were matched.
OcrCost(o, n, cut := false) {
    lo := o.Length, nl := n.Length
    prev := [0]                                 ; prev[j + 1]: o[1..i] against n[1..j]
    Loop nl
        prev.Push(A_Index)
    rows := Map()
    Loop lo {
        i := A_Index, c := o[i]
        cur := [(i <= 2) ? i * 0.5 : i - 1]     ; stray characters before the name
        Loop nl {
            j := A_Index
            cur.Push(Min(prev[j + 1] + 1, cur[j] + 1, prev[j] + ((c == n[j]) ? 0 : OcrLike(c, n[j]) ? 0.5 : 1)))
        }
        if (i >= lo - 2)
            rows[i] := cur
        prev := cur
    }
    best := 99, blen := 0
    Loop 3 {
        k := A_Index - 1                        ; stray characters after the name
        if !rows.Has(lo - k)
            continue
        row := rows[lo - k]
        if ((v := row[nl + 1] + k * 0.5) < best)
            best := v, blen := nl
        if cut {
            j := Max(4, Ceil(nl * 0.6))
            while (j < nl) {
                if ((v := row[j + 1] + k * 0.5 + 0.1) < best)
                    best := v, blen := j
                j++
            }
        }
    }
    return {cost: best, len: blen}
}

; Letters Windows OCR mixes up in the game's tooltip font
OcrLike(a, b) {
    static pairs := "|O0|OQ|OD|0D|QD|OC|OG|CG|G6|I1|IL|L1|IJ|S5|Z2|B8|UV|VY|RP|EF|"
    return InStr(pairs, "|" a b "|") || InStr(pairs, "|" b a "|")
}

; The rarity a perk slot is: its icon's ("Rare Perk" -> rare) and its bar's
; when they differ ("rare|epic"), or the bar's for an icon without one
IconRarity(name, bar) {
    if !RegExMatch(name, "i)^(common|rare|epic|legendary|mythic|divine) perk$", &m)
        return bar
    ic := StrLower(m[1])
    return (bar = "" || bar = ic) ? ic : ic "|" StrLower(bar)
}

; The reward screen's own words, as NormWord gives them
SeenWords(base) {
    seen := Map()
    for wd in base
        if ((nw := NormWord(wd.text)) != "")
            seen[nw] := 1
    return seen
}

; A line with a word that wasn't on the reward screen before. A piece of a
; screen word ("EAVE" of LEAVE, cut at the edge of the read area) isn't new.
FreshLine(ln, seen) {
    for w in ln.words {
        nw := NormWord(w)
        if (StrLen(nw) < 2 || seen.Has(nw))
            continue
        piece := false
        if (StrLen(nw) >= 3) {
            for sw in seen
                if (StrLen(sw) > StrLen(nw) && InStr(sw, nw, true)) {
                    piece := true
                    break
                }
        }
        if !piece
            return true
    }
    return false
}

; The game's spelling of a perk name ("mighty" -> "Mighty"), or "" if it isn't one
GamePerkName(n) {
    n := Trim(n)
    for p in GamePerks()
        if (p[1] = n)
            return p[1]
    return ""
}

; A game perk's rarity ("" if the name isn't a game perk)
GamePerkRarity(n) {
    n := Trim(n)
    for p in GamePerks()
        if (p[1] = n)
            return p[2]
    return ""
}

; The rarity a drop counts as for alerts: a named game perk's own rarity (a
; Divine perk too, whose bar color Nexus doesn't know), divine for a Divine
; Fragment, otherwise its bar color
DropRarity(name, bar) {
    if ((r := GamePerkRarity(name)) != "")
        return r
    return RegExMatch(name, "i)\bdivine\b") ? "divine" : bar
}

; True if name has one of the "|"-separated words in it (any letter case)
WatchHit(name, list) {
    for w in StrSplit(list, "|")
        if (w != "" && InStr(name, w))
            return true
    return false
}

; A rarity list setting ("legendary,mythic"): known rarities only, in order
RarList(s) {
    out := ""
    for r in ["common", "uncommon", "rare", "epic", "legendary", "mythic", "divine"]
        if InStr("," s ",", "," r ",")
            out .= (out = "" ? "" : ",") r
    return out
}

; The Discord names list: up to 20 names of 3 to 30 characters, "|" between
WatchNames(s) {
    out := [], seen := Map(), seen.CaseSense := false
    for w in StrSplit(s, "|") {
        w := SubStr(Trim(RegExReplace(w, "[\t\r\n]", " ")), 1, 30)
        if (StrLen(w) < 3 || seen.Has(w))
            continue
        seen[w] := 1, out.Push(w)
        if (out.Length >= 20)
            break
    }
    return JoinList(out, "|")
}

; An ini value as a whole number (0 if it's missing or not a number)
IniInt(f, sec, key) {
    v := IniRead(f, sec, key, "0")
    return IsInteger(v) ? Integer(v) : 0
}

; Finds which [name, group] entry of list an OCR'd name is, or 0 (item names
; like the raid chests; perks use PerkMatch).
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
; Memory Scroll: Items.luau (Rare, Type "Drop", "[REROLLS MEMORIES]" in Descriptions.luau);
; Silver: Items.luau "Silver" (the regiment currency, Regiment.luau);
; its icon confirmed with a screenshot of the item (Dec 2026).
GameItems() {
    static list := [
        ["Raider's Chest", "chest"],
        ["Emperor's Trove", "chest"],
        ["Memory Scroll", "other"],
        ["Gems", "gems"],
        ["Silver", "silver"]
    ]
    return list
}

; The game's spelling of a GameItems name ("" if it isn't one)
GameItemName(n) {
    n := Trim(n)
    for p in GameItems()
        if (p[1] = n)
            return p[1]
    return ""
}

; ----- Game item icons -----
; Every image in the game's Items.luau (Dec 2026 decompile: 493 images, all
; with a rarity: perks, currencies, artifacts, serums, drops, cosmetics...) as
; the IconSig cells it gives on a reward screen, made from the image itself
; (the asset's Roblox thumbnail). Two kinds of slot, each fitted to icons Nexus
; read on real reward screens: mission reward slots (box A: the icon at x 0.258,
; y 0.219 and 0.502 of the slot wide) and the big slots that show a perk's level
; letter (box B: 0.218, 0.182, 0.563). A cell is the icon's color times its
; coverage, and the coverage, so the slot's own background (gray, or a rarity
; tint) and the icon's brightness (dimmed on mission screens) are put in when
; an icon is compared (GameIconDist). Items sharing one image under different
; names are left out (only Drowned Prophet / Divine Child); raid chests aren't
; in Items.luau. Names are the game's (Items.luau key, "_" as a space).
GameIcons() {
    static list := 0
    if IsObject(list)
        return list
    val := Map()                                   ; case-sensitive: "a" and "A" differ
    loop parse "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
        val[A_LoopField] := A_Index - 1
    list := []
    loop parse GameIconData(), "`n", "`r" {
        f := StrSplit(A_LoopField, "|")
        if (f.Length != 3 || StrLen(f[3]) != 160)
            continue
        a := [], b := [], ok := true
        loop parse f[3] {
            if !val.Has(A_LoopField) {
                ok := false
                break
            }
            v := val[A_LoopField]
            x := (Mod(A_Index - 1, 4) = 3) ? v / 63 : v * 255 / 63     ; coverage 0-1, or a color 0-255
            if (A_Index <= 80)
                a.Push(x)
            else
                b.Push(x)
        }
        if ok
            list.Push({name: f[1], type: f[2], a: a, b: b})
    }
    return list
}

; How far a screen icon (IconSig) is from a game icon's cells: the icon's
; brightness k is fitted first (least squares, 0.45 to 1.05), then SigDist's
; arithmetic, leaving out the trim worst cells (a level letter over a corner).
GameIconDist(sig, cl, trim := 0) {
    sxy := 0, sxx := 0
    loop 20 {
        c := (A_Index - 1) * 4, s := A_Index * 3
        loop 3 {
            x := cl[c + A_Index] - sig[A_Index] * cl[c + 4]
            y := sig[s + A_Index] - sig[A_Index]
            sxy += x * y, sxx += x * x
        }
    }
    k := sxx ? Min(1.05, Max(0.45, sxy / sxx)) : 1
    ds := []
    loop 20 {
        c := (A_Index - 1) * 4, s := A_Index * 3
        ar := sig[s + 1], ag := sig[s + 2], ab := sig[s + 3], bk := 1 - k * cl[c + 4]
        br := Round(k * cl[c + 1] + bk * sig[1]), bg := Round(k * cl[c + 2] + bk * sig[2]), bb := Round(k * cl[c + 3] + bk * sig[3])
        devA := Max(Abs(ar - sig[1]), Abs(ag - sig[2]), Abs(ab - sig[3]))
        devB := Max(Abs(br - sig[1]), Abs(bg - sig[2]), Abs(bb - sig[3]))
        if (Max(devA, devB) > 10)
            ds.Push((Abs(ar - br) + Abs(ag - bg) + Abs(ab - bb)) / 3 + (Abs((ar - ag) - (br - bg)) + Abs((ab - ag) - (bb - bg))) / 2)
    }
    if !ds.Length
        return 0
    if (trim && ds.Length >= 8)
        loop trim {
            m := 1
            for j, v in ds
                if (v > ds[m])
                    m := j
            ds.RemoveAt(m)
        }
    tot := 0
    for v in ds
        tot += v
    return tot / ds.Length
}

; The game item a new icon is ({name, type} from GameIcons), or 0 when no item
; is clearly the closest: on either kind of slot the best must be near (A 15,
; B 22) and nearer than the next best by 6 (A) or 8 (B), and if both kinds
; name an item it must be the same one. Tried on the icons read on real reward
; screens (14 named right, none wrong, the rest left unnamed) and on every game
; image drawn with a slightly wrong box, noise and a letter (about half named,
; none wrong; when its item is left out of the list, 4 in 988 got a wrong name).
GameIconMatch(sig) {
    if (!IsObject(sig) || sig.Length != 63)
        return 0
    best := 0
    for prof in [1, 2] {
        d1 := 999, d2 := 999, b1 := 0
        for e in GameIcons() {
            d := GameIconDist(sig, prof = 1 ? e.a : e.b, prof = 2 ? 3 : 0)
            if (d < d1)
                d2 := d1, d1 := d, b1 := e
            else if (d < d2)
                d2 := d
        }
        if (prof = 1 ? (d1 <= 15 && d2 - d1 >= 6) : (d1 <= 22 && d2 - d1 >= 8)) {
            if (best && best != b1)
                return 0
            best := b1
        }
    }
    return best
}

; Every name GameIcons knows, "|" between them (the Discord page's name list)
GameIconNames() {
    s := ""
    for e in GameIcons()
        s .= (s = "" ? "" : "|") e.name
    return s
}

; GameIcons' data, made by gen_icons.js from the game's images: name|type|cells,
; cells = 160 characters (A then B: 20 cells of r, g, b, coverage, each 0-63
; as one of A-Z a-z 0-9 + /).
GameIconData() {
    return "
    (
+1 Drop|other|AAAAAAAAGEDMDCBEAAAAAAAAVQMcjdR5hcSvDCCFCBBJkYP2ZPIwVOInKGETCBAGZQJ0mbP1iWM0GDCMAAAAFEDHIGEVIGEPAAAAEDCHjbTupgT4ohU0IFDOHECUmaQ8VNHuaSLsFCCTKGDUdTL0jZP0jXN3HECQ
12 FPS|other|AAAAAAAAAAAAAAAAAAAAKKKKDDDDAAAAAAAAAAAACCCCnnnnooopMMMMAAAAAAAAjjjj0000UUUUBBBBCCCCAAAAAAAAAAAAAAAAKKKKAAAAAAAAAAAAAAAAPPPPwwwwwwwxPPPPAAAAGGGG22222223ZZZZDDDD
2x Gold Boost|other|AAAAAAAAAAAAAAAAAAAABBBBSQLULHDUJHCaAAAACCCCnaOxkTG/aQIsEEDEDDCDfWKuziP/mcOvBBABAAAAAAAAAAAAAAAAAAAAFECFeaTkSMGbPLEoAAAAIHEMsdP7hRE/hWMyHGEIFECJugN+0kR/tiR0AAAA
2x Luck Boost|other|AAAAAAAAAAAAAAAAAAAABBABXaQaFLHODJFbAAAABBABTjUrJcb/anf6DEBEDECENmTwQye/QoYzBBABAAAAAAAAAAAAAAAAAAAABCACjpZrFOJZEMIpBCACHKDLVse7GYa/dsh+LNHNEGCMO0b/S0g/QrZ6CCBC
2x XP Boost|other|AAAAAAAAAAAAAAAAAAAAAAAAKHLNOLQUJGMaAAAABABBaRelcRm/ZQjyDCDDCBCCkUqwya8/pZx0BBBBAAAAAAAAAAAAAAAAAAAAFDGGOKPTSNWfLIQpBABBAAACkXq2XMi/dUn5GEGHGEHMzb8/1c8/uc4+BBCC
Abyssion|other|AAAAAAAAAAABAAAAAAAAAAAABAEGBBFWABDNAAAAAAABCBLbBBLfCBNkAAADAAABCCKXFBNeGCTtBACEAAAAAAABAAACAAACAAAAAAAACAJRCBIcABDSAABDABDIBCMjBBOgDBQpBBDJABEIEBLXEBMdGDRvCAGL
Ad Astra|other|AAAAAAAAAABBAAAAAAAAAAAAAFRVFPdgDKVYAABCAACDEQinHVtyCIXcAABBAAAABHVaERqvFOaeABEFAAAAACFFAACDAACDAAAAACHICJYeHUmqEOchAADDBEKMHWptGRrwBIYdAABCABDDBJelESrwFQcgACHI
Adv. Custom|other|AAAAAAAABBBBAAAAAAAAAAAATQKXfYS3faSsCCBCCBBFgUM3dQK+dRK9NJFSAAADeVK2gUL9hTK3IGDJAAAABBABLJHOEEDEAAAADDBEkeUshZS8ogW7JIFJPKFYgVN6gRL+fSL+SLHeJHCTnaO9jWL9hTK4QMFT
Aincrad Blade|other|BBBCAAAAAAAAAAAAAAAABAADEDCWAAAAAAAAAAAAAAAABAAEEDDRAAAAAAAAAAAAAAAABBAHIGFhBAABCCCGAAAAAAAAAAAAAAAABAAGHGFYAAAAAAAAAAAAAAAABBAFGFEYAAAAAAAAAAAAAAAABBAFIGEhCCBF
Aincrad Gear|other|AAAAAAAAAAAAAAAAAAAAAAAACBBCDCBDAAAAAAAAAAAAPMJkcVP4NLIWAAAAAAAAECBKDCCOFDCPAAABAAAAAAAAAAAAAAAAAAAAAAAAFEDHEDCHAAAAAAAABAADXSN5aUO8SPMdBBBBBBADDCBKCBBKEDBNBBAE
Aincrad Sheath|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJHFVWQMqMJGwAAAFAAAAGEDnLHEeCBBRAAABAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEDCGPLIfWQKxPLI5AAAPCCBQNJGrJFDeGFDOAAAB
Akatsuki's Attire|other|AAAAAAABAAAJAAABAAAAAAAAJEB5BBA+GCBvAAABCBAFGCA0bGE/LDC7BAAGAAAAPHDdSEB/MCAzAAAABBAFDBAMCBAZAAAGAAAADBAVCAA/CBB/JCC5AAAKFCATHCB4lHF/JCB8BAAOAAAAWJEtRFB/OCA8AAAB
Altar Chains|other|AAAAAAAAHHGIKJIKAAAAQPNTvpj4xrl4vnh4KJHOJIGOEDCFJHGLLJHNMKIREEDGAAABAAAAAAAALJHSHHGIKJILVTQWXVSZAAAAgcXntoi43vp/0qj/VROcJIGNAAAADCCEHGFJMKJQFEDGAAAAAAAAAAAAQNKX
Amethyst Ticket|other|AAAAAAAAAAAAAAAAAAAAAAAANJRXeZgsDDDEAAAAEEEHibf2xo2/aSeoAAAAAAAAOMNTkXr5pa2/FDFQAAAAAAAAEDFHAAAAAAAAEEEGaTktojo2GFFIAAAAKILVlef7xp3/gWmxBBBCBBBCURTelVv9tc7/KGMd
Angel's Halo|other|AAAABBABFFEFAAAAAAAAAAAAXXQXkkYkffVfAAAAAAAAZZRZFFDFYYPYHHEHCCBCUULUBBABLLGLJJFJAAAACCCCOOJOIIFIAAAABBBBttftkkYkmmamDDCDJJGJXXPXAAAAVVNVNNJNMMHMSSKSAAAAHHEHPPKP
Angel's Wings|other|BBBBAAAAAAAAAAAABBBBXXQXiibiAAAAZZTZaaTaYYQY//x/YYTY88w8ffWfHHFH33q3XXQX88s8MMIMEEDEAAAAAAAAAAAAFFDFnncnlldlAAAAhhahnndnppep//y/VVRV++y+ppepWWQW//x/NNKN++v+WWPW
Anime All-Stars [2]|other|AAAAAAAAAAAAAAAAAAAALLLLkiepXVSdWVSYDCCEVTRW3vf/0rU/xpU/XUPaMKINYWU/skc/nhZ/QPOXAAAAAAAAAAAAAAAAAAAAZWSftpgyljdqdbWgKJJMlhcp2vi/yoT/vmQ/khZnPONgUSR/qjc/nia/YVSk
Anime All-Stars [3]|other|AAAAAAAAAAAAAAAAAAAAFEBLaYFnRSPgNMJXBBADLKBUohD/lgU/kgU/QNBYAAANNPH/QOD/SRE/BCAZAAAAAAAAAAAAAAAAAAAAUQDgceFwbcawUURhCCAKaWDnwmD/lhX/ifV/dYCoCDAgRVL/TOC/YTE/FHDk
Anime All-Stars [4]|other|AAAAAAAAAAAAAAAAAAAAJHGLUMJpMIGdLIHYCCBENLKYTQP/VPO/PJI/LJIaOMLSZVS/PNL/bYV/JHGZAAAAAAAAAAAAAAAAAAAARNLfUMJyTNLqMJHgHGFMURQqUQO/TNM/UOM/OLKnTQOmURP/JHG/TQO/PNLk
Anime All-Stars [5]|other|AAAAAAAAAAAAAAAAAAAACCBJXULkWUJaNLISCCADCBAVKEB/NGB/OIG/EDAZBBBNpTH/aID/bKE/IDCZAAAAAAAAAAAAAAAAAAAAKIDdfbQseaLnUSMcFEBKECBnICA/FBA/LEB/FCAoKECg2cK/cID/fJD/QIDj
Anime All-Stars [6]|other|AAAAAAAAAAAAAAAAAAAAEDCFjeenaZXdSQRVCCCDDCCIlaS+lbY/lec/LJHSECEFrZj3fPY+fVc2RNQTAAAAAAAAAAAAAAAAAAAAVSQbmgiwjgfpZWYeHGHIOLHYwiT/iZU/idZ/VQLeOLNV2fq/fKW/dRa5aVZh
Anime All-Stars|other|AAAAAAAAAAAAAAAAAAAADCBHUMHfMFBTIDBOBBACCCBSICB/MDA/TGB/DBBYCBBMRAA/dLJ/cNK/EBBZAAAAAAAAAAAAAAAAAAAALHFYYLFjRGCcNFCUCBBGDCClCAA/FCA/QHB/FDCmEBBfYBB/hNK/hQN/KDDk
Ape Tail|other|AAAABBABFDBHAAAAAAAAAAAAVLEgDBAVAAAAAAAAAAAAbNElHEBJAAAAAAAAAAAADBAHjPFyaMDiNHCPAAAAHEBNHEBUAAAAAAAAMHDOVLEkAAAKAAAAAAAACBAEkRGxGEBHAAAAAAAAAAAAHDBNnRF3aNEgQIDT
Aqua Whisper|other|AAAAAAAABCCDAAAAABBCABCDCPadCNYbADJLBDEEBDEEERbdDTilERbdBDFFAAAAAELNBJVaGXdeBFGGAAAAAAAACHIIAAAABCCCBHMODVknCMZdBHSVBEFGBHLLETfhBNbfEScfCHJJAABBBFMNBIVZFWgiCIJJ
Arcane Surge|other|AAAAAAAABBCCAAAAAAAAAAAABBDDOJZdCBEGAAAAAABCECPWMHahKFclAABCAAAAHDSYKGUYJFUZAACDAAAAAAAADCFGAAAAAAAAAAAACCGIVNjpCBILAAABBAHKIFXfLHXdLGemDBHJBAEGLGYfMIWaKGVaBBFG
Archer's Attire|other|AAAAEBAEBAACAAAAAAAAAAAAaBA8WFD+QCBzCAAIAAAAMBAqSEC/OCB1CAAIAAAARCBURAA/OAAxAAAAFBAHMBAQECBQDBBFAAAAIAAVTBA/REC/YCB/HAAUFAANTAAuWEC/TCB5EAANAAAAcDBjPAA/RAA6AAAA
Armored Scars|artifact|AAAAAAAAAAAAAAAAAAAAAAAACABFAAAACBBGAAAAAAAADBBFAAAADBBFAAAAAAAAICCQAAABJCDRAAAAAAAAAAAAAAAAAAAAAAAAAAAACBBHAAAACBBHAAAAAAAAEBBGAAAADBBGAAAAAAAAMDEZAAAAKDDTAAAA
Armored Serum|serum|BAADAAABAAAAAAAAAAAABAAFHDANCBAEAAAAAAAAAAAAEBANRKBcAAAAAAAAAAAAAAAAGFAKGDARAAAADBAHAAAAAAAAAAAAAAAACBAGNFBZBAAEAAAAAAAAAAABEBAPWPCjAAAAAAAAAAAAAAAAFEAJJEAZAAAA
Armored Shard|other|AAAAAAAAFEEHAAAAAAAABBBBQONlbVT+bUQtFEEFAAAAWSSvkdc/reX/LKJMAAAAbXVvZTR/aTR0CCCDAAAACCCDLJJWDDCDAAAAGHHOWSR6aTS/jaU7LJIPFFFHcVV8mff/sfY/RONVMKJUZVTzZSQ/aUS3FEEI
Ascendant Dice|other|AAAAAAAAAAAAAAAAAAAABBBBWYabsrg1YXReAAAAAAAAklfuv2y/prg6AAAAAAAASQGerpZ/ghbxCCDDAAAABBCCEFFJAAABAAAAEFFGqtrz54v/mkYvAAAAEFEI32o/t22/xzm/BCBFAAAAfbKwrrc/iia0IIJJ
Ascendant Ticket|other|AAAAAAAAAAAAAAAAAAAACBBCQNIUoiWwLJFLAAAACBBEkdSy92g/oiSuAAABAAAAPMIRulV38wY/MICSAAAAAAAAGFEIBBABAAAAEDCEicQoxpa7SPKTAAAAJHERpiX592f/voV1DDBFBAABZVNcynV89wW/VPFf
Aspiring Warrior's Attire|other|EDDEIHGJCCCCAAAAAAAANMKRrmg50vn8plfzMLJRAAAAFEDHaUP/VQN1DCCEAAAADBAHGCA/DBAyAAAANMKQQPNTPOMQEDDFAAAAXVSeqlf22vn/yrk/bYUjAAAAGEDRSNJ/SNJ8AAAAAAAADBAREBA/CBA7AAAA
Astolfo [2]'s Attire|other|BAABKIIKCCCCAAAAAAAADDDEtal/jUd1eSatECEHDCDEULPpOIIrYNRxECDIAAAACBBDHBA/EBAoAAAAIFGJSMPWGEFJAAAAAAAATMPXrZk/kVe7pYi9KFJRFCDORJLrKHGoVNO0GDFNAAAAGDBPHBA/EBAqAAAA
Astolfo's Attire|other|AAAAAAAAAAAAAAAAAAAAAAAAECBWRIFrJFDhAAAAAAAATMGuUJC/SJD/CBBGDDCFEDCQLGD6GDCoCCBGAAAAAAAAAAABAAAAAAAAAAAAIECqTIE4NHEvAAAFEDCJbQI9TID/TJE/GECRFFEKCCBJNGC/FCBpCCBH
Astral Dice|other|AAAAAAAACCCHAAAAAAAAEEEFMQYntuw+UYgvDDEKFFFNVaj/Pe1/Wdp/FHKYCCCHLNRyPao/NRY4EEEOAAAABBADMLLVBBBEAAAAHILVWcn7xz3/bhs8HJMVILQgWbj/Ia1/Wco/ILQgGGGVMQV7Wiu/PVc8GGGV
Asuna's Attire|other|AAAAAAAAJHGKDBBEAAAAQKHRtfXx70w/tokwMGENIIHJpnkt4qn+1ok6ONMPAAAAihgi3wt81ws6EEEEIAAILDCNYTRZLIHMAAAAhZVjwoiz83z/60v9VOKXURQUwroy3jf+2kg9VTRWBBBBywvy5xu/4yv9LLKL
Atomic Bomb|other|AAAAECBFKGCNGEBIAAAAAAAAMHCVmWH/NHBlAAAAGFEHSPKZtdI/SNHlFECGGFDIicRrgWM/mdR2GECJAAAANIDRUMEcQKDWAAAAAAAAQHBfoZK/MGBrAAAAQPLUPKDayhH/PJEkMKGNPMHSmeS1gYO/riU7LIEP
Attack Scars|artifact|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAACDAAHBAACCAAGCAAEAAAABAACAAABBAACAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACAAGDAAICAAEDAAHCAAGAAAAAAAAAAABBAACAAAA
Attack Serum|serum|BAACAAABAAAAAAAAAAAABAACFCATCBAHAAAAAAAAAAAABAALKOBdAAABAAAAAAAAAAAAGHAJFDAQAAAADCAHAAAAAAAAAAAAAAAAAAAEIEAeBBAFAAAAAAAAAAAADBANKSBfAAAAAAAAAAAAAAAAFHAJGEAWAAAA
Attack Shard|other|AAAAAAAACCCGAAAAAAAADDDFOLKpSPP8URQsCCCCEDDFbZV5jib/fYX/EEDGBBBBYUS2eVS/dWU2CCCDAAAACCCIHFFTBBBBAAAAKJHUQNN8URQ/ZVU7IHHLKHGThib/lkd/cXW/KIIQJHHTWRP2eVS/dWU3FEEI
Auto Sell|other|AAAAAAAABBBBAAAAAAAAAAAASQKWicV0dZQrCCBCCBBFWOHqaQJ7PLHwNJFSAAADeUJzcRM9fTL0IGDJAAAABBABLJHOEEDEAAAADDBEidTreZR5icS5JIFJPKFYUNIpfSL8RMItSLHeJHCTiXM6iXR+gRK2QMFT
Autumnal|other|AAAABBABBBABBBABAAAABBABJGDJLHDLIGDJBBABAAAAJGDJKGDKDCBDDCBDCBBCDCBDIFCIFECFBBABBBABIGCIDCBDDDBDBBBBFDCFKGDKNIENHGDIBBBBCBBCKGDLJGDKFDCFEDBEDCBDFDBFIFCIEDCECBBC
Axe Head|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAIEBUCBAKAAAAFDCUGDBYCBALAAAABAACCAAzBAAUAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKFBaFCATCBBFGDCbHDBcAAAFAAAABAAOBAA3BBAWAAAAAAAA
Azure Flames|other|AAAAAAAAAAABAAABAAAAABCCEPYZDNSWDHNRAAABAAAAEPYaGborHhrtBCEFAAAAEHNQGUbgDOdiAAABAABBAACDAAACAABCAAAABEHIGajmEQYdFMUYCEFFAABCFSfiKfrtGktuBGLNAAABEIRVGTdiEQhmABDE
Backpack|artifact|AAAAAAAAAAAAAAAAAAAAAAAAUMFqhSHyYME0AAABAAAAGBAqLBA/DAA4AAAAAAAABAAnBAA/AAA3AAAACCBCIGDJAAAAHFCICBBCECBLbPG/mTH/YLD/ECALAAACHBA5KBA/EAA/AAACAAABCAA8AAA/AAA/AAAC
Bakuya|other|AAAAAAAAAAAAAAAABAABAAAAAAAAAAAAEBAOCBAGAAAAAAAAJFEMPIGjAAAAAAAAHECLVLImBBADAAAAAAAAAAAAAAAAAAAACBBGAAAAAAAAAAAAFCBRBAAHAAAAAAAAKGENSKHqAAAAAAAAKFEPXMJqBAACAAAA
Balance|other|AAAAAAAAAAAAAAAAAAAAAAAAEEEGIIIRCCCRAAACAAAADEDUPQPbIJIYAAADAAABFFETPPPcMMLSAAAAAAAAAAAABBBCBABBAAAAAAABJJJNKKKXCCCYAAAFAAAHEFEXPQOdIIIVCCCFAAAHHHHXMMMbOOOUAAAA
Bambietta's Wings|other|AAAAAAAAAAAAAAAAAAAALCCLBAABAAAAAAAALCBLYFFYjMMjIDCIaKKaeHHeKDDKWJJWRJIRXKJXKDDKAAABAAABAAABABABBBBBOCCOAAAAAAAAAAAAQCCQnKLnbLKbGCCGZLKZnKKnSFESRIIRNHGNQIIQREER
Banana's Attire|other|AAAAAAAAAAAFAAAAAAAAAAAAAAAAkhMpGGCGAAAABAAFMKDx/8L/eaDvAAAGAAADGEAenlK/XUEpAAACAAAAAAAAFEBMAAAAAAAAAAAAEECEzvQ3JJCJAAAACBAVWUE4/8K/jeE4AAAPAAAJIGBisrN/ZWFrAAAE
Baseball Cap|other|AAAAAAAAEDCEAAAAAAAAAAAAdcUd68z+liXmAAAAAAAA0ve1120/tmY/BBACBBABpeK6kbQ/QKE/DCBHAAAAEDCERRLSDDCDAAAAEECE21p3893/2yi3BBABRPIR61k/53y/umZ/FEBNQNFUobH/gYP/IEC/DCAQ
Battle Pass XP|bpxp|AAAAAAAAAAABAABBAAAAAAAANPSTNSXYOTXZAABBAAAAdhmnhmuwqu12ABCCAAAAXbghcipqQWceAABBAAAAABCCABBCABCCAAAAABCCWbgiWbghXcikBCEEACEFhmvwnryzrv23GIKKACDEgltulpvxVbijABCC
Bearer of Worlds|other|AAAAAAAAAAAAAAAACCBCAAAADDBDPNERPMMZYWJYBBABLKFMSQHUeWTzaVHbHGCHslLxQLCWNHCXLIBLAAAAAAAAAAAAAAAAFFDFAAAAJHCKTQHUUQOfjeOkDDCEQOHSPOIQeXT0fXJiOODPynM7NKDQKFBUPLBQ
Beast Serum|serum|BAAFAAABAAAAAAAAAAAABAAEHCBPDBAGAAAAAAAAAAAADAALNFEcAAAAAAAAAAAAAAAAEDFJFDDTAAAACAAHAAAAAAAAAAAAAAAAAAABOFCeDCBGAAAAAAAAAAAAEBAQNEEeAAAAAAAAAAAAAAAADCDIHDDbAAAA
Beast Shard|other|AAAAAAAACCCEAAAAAAAAEDCFTNInXPL8mdStGFFHDDCEgaU4mbW/4uf/NMJOCCCDVTQwIFE/TOK2DCCHAAAADCBEIGFSBBABAAAAROHTSMI6ZPM/ymW8POLQPOLQaUQ+ndY/4ue/YVQZLKHUNMLwHFE/RMI4GFFO
Beater|other|DDDDBBBBAAAAAAAADDDDTTTTOOOOXXXXOOOOUUUURRRRMMMMkkkkMMMMQQQQEEEETTTTTTTTUUUUJJJJMMMMFFFFAAAAEEEEMMMMTTTTQQQQYYYYOOOOTTTTRRRRWWWWYYYYNNNNRRRRNNNNUUUUTTTTVVVVNNNN
Benihime|other|BAACAAABAAAAAAAAAAAACBBCEDCPAAAAAAAAAAAAAAAACBBCGECNAAAAAAAAAAAAAAAABBAELFAVAAAACBBFAAAAAAAAAAAAAAAACBBEIGESAAAAAAAAAAAAAAAACBBCHEDSAAAAAAAAAAAAAAAACBBCQGAbAAAA
Berserker's Attire|other|AAAAAAAADCBJBAACAAAABAAEFCAZIEC3CBBfAAACAAAMAAA/CBA/BBA/AAAOAAABCBAtCAA/BAA0AAADAAAAAAAAJGEVCBBHAAAADCARGDBmGDC+ECBoAAAHAAAeBAA/DBA/CBA/AAAaBAAGBAA4CAA/BAA7AAAE
Berserker's Mane|other|DCBEIFCLAAABAAAAAAAAFCBUNFC/FDBpIDBlFCBQAAABEBA2EBA/CBA8BAAJAAAAFBArEAA/BAAuAAAAKGDSNIDXDCBFAAAAAAAAEBAkGCA/CAAvLFC1JEBgCAAPFBA/FBA/BAA/AAAKBAAHGBA8DAA/BAA4AAAA
Bikini's Attire|other|AAAAAAAABABBAAAAAAAAAAAAAAAAHBCSDACNAAAAAAAAGCALfDJobCGiCBACAAAAFBCJSBDpWBDlAAAAAAAAAAAABABDAAABAAAAAAAAAAAAHACXGBCUAAAADBAEQDDZlDLzjCHtCBADAAAAMBEWRCDsbAEqBAAD
Black Flash|other|AAAABAABAAAAAAABAAAAAAAACAAGCAAJDAAHAAABBAADDAARDAAZCAAKAAAAAAABFAAKDAAWHABTBAACAAAADAAGAAAABAABAAABAAABBAAHCAALEABIAAABDAAJBAARDAAaDAAOAAAABAABGABQCAAXGABRCAAI
Blade Burst [2]|other|AAAAHGGHAAAAAAAAAAAAKKJK4yt/phb0dYVoGGGGCCBCogb5cTQ/YVT/ONLPAAAAlcX4XMK/UQO/MLJOJJJJQNKRFEDFAAAAAAAAedcexpj/0sm/slf4OONQTQNUjZU/TIG/QNL/TRPXQNKUric/WJH/PKJ/QNLW
Blade Burst|other|AAAAAAAAAAAAAAAAAAAAAAAAdXNlUPKqMJGeCCBCAAAAbQEoSNJ/XOH/FEBFAAAAXKBmTOF/XPH8DCCDAAAAFFEFAAAAAAAAAAAAIHDJvlT/dXR5VQKsGECHAAAAaLC3JDB/PJF/KGCNAAAAdNB3NIC/UNG/MIEO
Blade Head|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAADCCDQJFZDCBLAAAAAAAAdVOqMGCTAAAAAAAAMKHQIGDOAAAAAAAAAAAAAAAAAAAAAAAABBBDAAAAAAAAGFDIULFfHECTAAAAAAAAkbR2KFCSAAAAAAAAUQLaGEDKAAAAAAAA
Bladed Gauntlets|other|AAAAAAAAAAAAAAAAAAAAAAAAAAABAAAACBBEBBABGDCIMGDnKECbMECkIECNDCBFFDCKAAAABBABJFDQAAAAAAAAAAAAAAAAAAAABBBDAAAAAAAACBAEGFEIJECYJDClOFCkNDCmJECVFDBJAAABAAAAAAAALGDT
Blazing Veil|other|AAAAAAAAAAAABAACAAAAAAAAFCAGMHNVIEELAAAAAAAAMDCPYOQbPJJSAABBAAAAWLJZaNMfRJHTEBAFAAAAAAAAAABBEBAEAAAAAAAAICAKOIRZGEEJAAAABAABUFCYXPRaVLMaBBCCGDDHZMKdcPMgRIHSFBAG
Blood Art|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAGCAAPCAALAAABAAACDABgHABpFABlAAAAAAACDAAbJABzEABlAAAGAAAAAAAAAAAAAAAAAAAAAAACCAAQCAASDAARAAABAAAKFABrIABrGABuAAACBAALEABiJAB2GABtAAAJ
Blood Sickle|other|AAAAAAAAAAAAAAAAAAAAAAAAICBLRCBgAAAAAAAAAAAASBAiKAAXMBATAAAAAAAAHAATAAAAFAAMAAABAAAAAAAAAAAAAAAAAAAAAAAATECdbEBvAAAAAAAAGBAHSBAtGAAQMBAXCAACHAARDAANAAAAFAAKBAAF
Blood Vial|other|AAAAAAAAAAAAAAAAAAAAAAABBAADAAAABAACAAABAAAAAAACFECIBAAEAAAAAAAAAAAAHCBIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADBAADAAAABAACAAADAAAAAAACFECJBAADAAAAAAAAAAAAHCBJAAAAAAAA
Bloodletting|other|AAAAAAAAAAAAAAAAAAAAAAAAAAACEBAOBAAHAAABAAAAAAAIOCA0MCAvBAAGAAAAEBAWKCApHBAhAAACAAAAAAAAAAAAAAAAAAAAAAAABAAEGBAVCAANAAADAAABBAANQCA3PCA0DAAMAAABICAkLCAuICApAAAE
Bloodrot|other|AAAAAAAAAAAAAAAAAAAAAAAAAAABAAAJAAAEAAAAAAAAAAAKAAAcAAANAAABAAAAAAAGAAARAAAGAAAAAAAAAAAAAAACAAAAAAAAAAAAAAADAAALAAAFAAAAAAABAAATAAAeAAAQAAADAAABAAAKAAATAAAFAAAB
Blue Lightning|other|AAAAAAAAAAAAAAAAAAAAAAAABABBCCEEGGKLCBDEAAAABBBBGHMOEFIKAAAAAAAABBCCBBDDFGLNAAAAAAAAAAAAAAAABABBAAAAAAAACCEFCCFGHHNPDDGHAAAAAABBIJRUFFKMAAABAAAACCDDBBDEJKQSAAAA
Blue Mechanitor|other|AAAAAAAABCCCAAAAAAAAAAAABCCDBBCCBCCCBCCCAAAABDEEDKMMCGHHBBCCAAAABBCCELNNBDDDABBBAAAAABCCABBBAAAAAAAAABBBBCDDAABBACCCBCCCAABBCHJJELNNDJLLABBBABBBBCDDDKMMBCDDABBB
Boar Mask|other|AAAAAAAAAAAAAAAAAAAAAAAAFDDGdYTiJGFTAAAAAAAARMJYkJJ/YMJ1AAAAAAAAWEDdbDE/fEF6AAAAAAAAAAAAAAAAAAAAAAAAAAAAKJJQrgZvNIHeAAAAAAAAgTOqfDE/fRN9BBBCAAAAkGGweDE/mEG/DCBH
Body Fragment|other|AAAABBBBAAAAAAAAAAAAAAAAUTQUOMFOHGCHAAAAAAAAbYOc6xP/odJxBBABAAAAOLCRujL4ecOfCCBCAAAADDCDAAAAAAAAAAAAEEDEheYhWTGWMLENAAAACBBCkfNm6yS/sfL5FFCFAAAAZSEevjL6aYNaIIFJ
Bowler Hat (Black)|other|AAAAAAAAJGDNCCBEAAAABBABOIDeaMD/ICAtAAABBAAEHGDwEDC/AAA0AAAHAAAAFGCPEECKAAABAAAAAAAAGECHSLEcGDBMAAAACBAIWMEzSHB/ICA6AAAFAAALNMG4DCB/AAA2AAAMAAABGHDWCBBEAAAAAAAA
Bowler Hat (White)|other|AAAAAAAANNMNEEDEAAAABBBCcaVf40r/ngWtBBBBDCCEXNEwaJC/VIC0DCBHAAAAFFAOFDAKAAABAAAAAAAAHIHIccZdMMKMAAAAHFEIsohz2vk/wma6DCBFFCBLcPE4ZIB/WIC2GDBMAAABHGAVCBAEAAAAAAAA
Bubble Swirl|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAACDDEAAAAAAAAAAAADEEFDFGGEHIJAAAABBBCEGHIBBBBDEFFAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACEEFAAAAAAAABBBCEGHIDFGGFIJKCDEECDDDDEFGABBBDEEFBBBB
Bunny Ears|other|AAAABBBBAAAAAAAAAAAAAAAAIFEjBBAFIIHJAAAAAAAAFCBbOHEnKHFkAAAAAAAACBAJFCBRBAAHAAAAAAAAEEDHAAAAAAAAAAAACCBDJED6BBADMLISAAAAAAAAICBoPIFmECBhDCBFAAAACBBOFDBNAAAGAAAA
Bunny Girl's Attire|other|AAAAAAAADDDGAAACAAAAAAAABBBBHGE0DCCbAAAAEEEFSPMdBAA/DCCtCBBDAAAACAAKBAA/AAAqAAAAAAAAAAAAGGFLCCBHAAAAAAAACBBLFDD7FEDoAAAALKJPROLnBAA/EDD3GFEJAAAADBAVBAA/AAAyAAAA
Bunny Girl's Ears|other|AAACAAAGAAAAAAAAAAAAAAAIBBBsAAAADCCOAAAGAAAABBAnBBBKBBBrAAAFAAAABBAPDCAVBAAQAAAAAAANBBBHAAAAAAAAAAAAAAAYBBBlAAAAEDDUBBAOAAADBBAwBBBJBBBvAAAEAAABCBAWECBTBAAQAAAA
Butcher Blade|other|AAABCBBEAAAAAAAAAAAADBBKNFCyDBAMAAAAAAAAAAAABAAJEBAuBAAPAAAAAAAAAAAAAAAIDBAXAAAAECBJBAAEAAAAAAAAAAAAGDBXNEB3DBAPAAAAAAAAAAAABAAJEAA0CAARAAAAAAAAAAAAAAAGDBAcAAAA
Caliburn|other|AAAAAAAAAAAAAAAABBACAAAAAAAAAAAAKHDVBBBDAAAAAAAAIGDMHEBOAAAAAAAAHFCKGECKAAAAAAAAAAAAAAAAAAAAAAAACBBEAAAAAAAAAAAAPJDeBBBCAAAAAAAANJFRFDBJBAABAAAAJGDOEDBHAAAAAAAA
Candy Cane Blades|other|AAAAAAAAAAAABAABBBACAAAAAAAABBBCMGEWCBACAAAAAAAAKFDRBBADAAAAAAAAMJHSBBADAAAAAAAAAAAAAAAAAAAACBBDDCBFAAAAAAAACBBCOHEaAAABAAAACCBCNHFWAAAAAAAADCCDOJHWAAAAAAAAAAAA
Candy Canes|other|AAAAAAAAAAAAAAAAAAAAAAAADBBDIDCICCBCAAAAAAAACAADMFENCBBDAAAAAAAABBBBIDCJIDCIAAAAAAAAAAAAAAAAAAAAAAAAAAAAEBBELDCMCBBCAAAAAAAAFCBFOFEPEBBEAAAABBBBBBBCGCBGNHGNBAAB
Canes|other|AAAAAAAABAACAAAAAAAAAAAAYOOhcNNrbPOpAAAAAAAAHCCMZPPfVHHhBBBBAAAABAADkVUzFBBHAAAAAAAADCCFNKKPEDDGAAAADBBGpVV5UIIglTT4CBBCAAAACAAGdTTjVHHkAAAAAAAAECCHoWW5FBBHAAAA
Cap ‘n’ Bells|other|AAAABBBBDDCEDCBEAAAAAAAATRObqkfxZXUrAAAAAAAANLJseXS/URP3CCBEDDCHFEEPKHFiCCCKFEDMAAAAIGFJHGFIKJHMAAAABBBBkhezwqk2YVT4BBBBHHGOQOM1bVR/RPN0FFEOGFEQBBAGKHFlBBBHGFEQ
Captain's Attire|other|AAAAAAAAAAAAAAAAAAAAAAAAZVRlVQLrUQMjDCCEAAAAbZVlnib/mga7EEDIAAAATSRUpnk/kgc9DDCDBBBBKKIKBBBBAAAAAAAAFFEGohb/bUN5ZTOxIGFOFFEGigbxtoh/uoh+KJHNAAAAgfdiqol/kgc/LKIM
Carrot|other|AAAAAAAAAAAAAAAAAAAABBACOGBSBAABAAAAAAAAAAAAEBAHdKAjDBADAAAAAAAAAAAAKCAQNFAYAAAABBACAAAAAAAAAAAAAAAAECAFVIBbAAABAAAAAAAAAAAAGBAKkMBrDBADAAAAAAAAAAAAJBARPFAfAAAA
Cat Ears|other|AAAAAAAAAAAAAAAAAAAAAAAAIGFOMLKXMKIUAAAABBBCIFEjBAANHFEcEDCLCBAIBBAMAAAAAAABJHFOAAAAAAAAAAAAAAAAAAAAAAAANLIdTRPgQOKiAAAAGFDRGEDiAAAADBBUIGEXDBBRAAADAAAAAAAAKHFP
Celestial|other|AAAAAAAAAAAAAAAAAAAAAAAABABCDDJLNCKQBABBAAAAJCJPOFTZYLagBABBAAAALGPSOFRXGBKPAABBAAAAAAAAAAAAAAAAAAAAAAAAEACFDEMPVERZDACEAAAANCPWOGTZXJbiDBCDBBDDQHUYMDPVICLQAACD
Chainsaw Puppy|other|AAAACAALCAANBAANAAACBBABZWN3skJ7dYL5DCALOLBO3qI/4iF/0dF/WKBYHEAHzYC7nGA2zOB/LEAOCBAIDBAaECBaCAAaBAAIOMFXjgV56wK+lfP3MJDWhaDi7tI/2fE/5gE/fOBiWNBZ2VB/qIB4yMB/TFAY
Character Slot|other|AAAAAAAAHHHIAAAAAAAAAAAAEEEFtttzGGGIAAAAAAABHHHLoootIIILAAABAAAAAAAAqqquBBBCAAAAAAAAAAABWWWYAAAAAAAAAAABNNNRwww2MMMPAAAACCCEBBBFtttyBBBECCCDAAAAAAABuuuzAAABAAAA
Chef's Attire|other|CCCCJIGLDDCEAAAAAAAALKILngZ/skc/icWzEDCJFEDGVQMmleX/fZT3EDDKAAAABBBBnfY/WQMoAAAAIHGMSPMWMKHRCCCFAAAAVSOdogY/riZ/ngZ/OLJXJHFNaVQkibV/fZT5HGEPAAAAMLJNiaT/bUPyAAAA
Chef's Toque Blanche|other|AAAACCCCKKJKBBABAAAAIIHIywt453y/20w3IIHJGFEKOLJ2QLI/URO5JIHQAAAAWVSY94s/ibTwAAAABBBBSSRSXXWXKKJKAAAAcbZfzwr/1ys/74z/WVSXKIHYKGF7MIG/PMK7MKJXAAAAlkfm/6v/qhY3AAAA
Chicken|other|AAAAAAAAAAAAAAAAAAAABBADMGBVAAAAAAAAAAAAAAAACBADKFBPEDCFAAAAAAAAAAAALICSdVIuAAAAAAAABAABAAAAAAAAAAAAECAJLFASAAAAAAAAAAAAAAAABAADLFAQFFDGAAAAAAAAAAAAKHCRlZI3AAAA
Christmas Constellation|other|AAAAAAAAAAABAAAAAAAAAAAAAAAADDCFCCBDAAAAAAAAEDCGDDDGDDDGAAAAAAAABBABEDBFBBABAAAAAAAAAAAACCADAAAAAAAAAAAABBABDDCFEECGAAAACCCEDCBEDDDGCCCEBBABAAAACBADEDBFCCCDAAAA
Christmas Crate|other|AAAAAAAABAABAAAAAAAAAAAAEPBZJICnCJBcAAAAAAAAHhBuGXA/BeA7AAAAAAAAGpCpJmA/BkA5AAAAAAAACAADBAABAAAAAAAADBAGDbAuJJBwCOAoBDAGBEAHMrB/HZA/BiA/ACAFADAEP0C/KmA/BuA/ABAC
Christmas Gear|other|AAAAAAAAAAAAAAAAAAAAAAAAOHFQRGFZIIGJAAAAECBHfMH2ySL8ZSMsDBBICBADDBBJWCBqFBASCBAFAAAAAAAACBBDAAAAAAAACCCCcMJeYIGjONKPAAAAOGDagMG5yPI9dTM2EBBKDBAIFBAIWCBtFBAQBBAG
Christmas Sheath|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAARBAVXQMjCAAKHAAIjBAycAA/RHFvBAAEFAAIWAA7AAAPAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACAACaBAfmaTyDAAUWBAcrBA/XAA/NFDuCBBFOAAbPAA4AAAMAAAAAAAA
Chroma Surge|other|AAAAAAAAABBBAAAAAAAAAAAAEEDGMOOURNPVCCCCBBDDJMMSEGDGDDCELJINAAABHFGKKJEMLNLQJIKLAAAAAAAABDCFCAACAAAAAABBEEDHSUSaXQTcFEFGDEHIPTQYBDBEAAABOLKRBBBCMJIRNNFQKMHPONPS
Cinder Lord|other|AAAAAAAAAAACAAAAAAAAAAAAAAAAHCAgCAALAAAAAAAAPIEpZJC6OGCwAAAAAAAAKGDuKEB/IEB9AAAAAAAAAAAABAAIBAACAAAABBBBAAAALEBlCAANAAAAECBMVLF7bKC/SHC3CBBJECBKNHD9IEB/GDB+CBAK
Citizen's Attire|other|CCCDIHGKGGFHBBABAAAAHHGIjfazwqk9kfazFFEJAAAACCCCleY/XUQtAAAAAAAABBBCaTO/MJHpAAAAKJINTSPWSROUEEDGAAAAQOMUieZztng/uoi+OMKUAAAAKIHNjcV/aVRyAAAAAAAAHFENbUP/SOKyAAAA
Cleaning Mask|other|AAAAAAAADDCDAAAAAAAAAAAAUSQZzvo/eaUsAAAAAAAALJHXPMKmXTPlAAAAAAAAUTQVlfY0VRMiAAAAAAAAEEEEQQPRGGFGAAAAAAAAnkfznib/icV7BBBDAAAANKHfWSPidaViBBBDAAAAhfalmgZ1cXRtAAAA
Cloak|artifact|AAAAAAAAAAAAAAAAAAAADBBHMGChDBAYJEBjDBBMEBANNFC/HCA/IBA/CAAZAAABGDBZHCByEBAnAAACAAAAAAAAAAAAAAAAAAAAIDBWOHDvDBAgMFBvFCBWIDBgLEB/JDA/HBA/DAAgAAAAIDBkFBAzEAAmAAAA
Clovers|other|AAAAABACAAAAAAAAAAAAAAAAABABADAFABABAAAAAAAAADAEADAGADAGABABAAAAADAGAFAJACAEABABAAAAABACAAAAAAAAAAAAAAAAAAABAEAHABACAAAAABACACADAFAKACAEABACABADADAGAHBMABADAAAB
Collapse|other|AAAAAAAAAAAAAAAAAAAAAAAACBCFLDLTHCHQAAAAAAAAFBELYBHvOBGjAAABAAAALCHRdEJoeDOuCABDAAAAAAABBABBBBBBAAAABAABGCFLSEOeKCJXBABCAAABKBGUYBGzRBHmBAACBABCSDLcfFKqgDPyHBEJ
Colossal Scars|artifact|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADCBHPJHdAAAAKGFSHDDPAAABOIHWAAAAOIHVBAACAAAAAAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAABKFEWPJHaAAAAOJHZKFEWDCBFQJIYAAAAMHGSDCBF
Colossal Serum|serum|CBAEBBAEAAAAAAAAAAAABAAIGDBaDBAIAAAAAAAAAAAAGBAUnGC2FBAHAAAAAAAAAAAAMAAaHBAlAAAAECAPAAABAAAAAAAAAAAACBAINEBjECAJAAAAAAAAAAAAKBAduFC7FBAIAAAAAAAAAAAANAAbICAyAAAA
Colossal Shard|other|AAAAAAAAFFFGAAAAAAAACCCDihfoztq8bWVqCBBCDDCErnk1pfd/rmk/IIHKAAAAaWVmhcc/Zac3DDDGAAAAGGGHOONSAAAAAAAANMLRzxv72vr/kcb5GGFKMLKOysp+mdc/qml/ONMUJJIMgaYwjdc/abe6EEEK
Command Key|other|AAAABAADBBAGCBBFAAAACBAGDCBIEDBLIGESBBBCBAACKLLPWTOeicTxBBCCAAAAIHFNQMFYURNbAAAAAAABDBBKBAAGDCBJAAAADCBKDCCGHECOLIGTEDDKCBAESTVXWTPdicSyLKJOAAAALJGRRNGYWTPdBBBC
Common Perk|perk|AAAAAAAAAAABAAAAAAAAAAAAAAAAQQQdAAAAAAAAAAAAOOPcrss9WWWoAAAABBBCdddyfff/eee7CCCFAAAAAAAACCCFAAAAAAAAAAAAAAAAZZasAAABAAAAAAABbbbyuvv/ggg3AAAAHHHLiij9hhh/ggg/GGGL
Company Standard|other|AAAAAAAAAAAACDBDAAAAAAAAQUMVVaRcYgTiFHEHGIFJPVNWDFDFNSKTEFDGCDCDJOHOSZPaVbQcEGDGAAAAAAAAEFDGJMHNAAAACDBDclXmVaRbXfShKNIOMRKSNTKUDFDFOULVDECEGJFJJNHNWfSgTZPaILGL
Conical Hat|other|AAAAAAAAEDCEAAAAAAAAAAAAAAAAVPLnAAAAAAAAAAAAAAAAncV7CCBLAAAAAAAAPMJTyka/UNKhAAAAAAAAAAAAJHGLAAAAAAAAAAAAAAAAaRN1AAABAAAAAAAAFEDIrfX+CBBLAAAAAAAAYSNezmb/VOKjAAAA
Cookie|other|AAAAAAAAAAAAAAAAAAAAAAAAgTFi4gH5kNBsCBADMFAN8fE/6XC/yQA/LDAXEBAGjIA6nHA/VDA/BAAPAAAABBACMHBNECBFAAAAKGBL0gJ5+lI/vRB7JDALfPBh9eD/6WB/zRA/UGAiLDAYpJA/jFA/bDA/BAAZ
Cosmic Dust|other|AAAAAAAAAAAAAAAAAAAAAAAACBDEHENQECHJAAAAAABBBDGIEGRVEGQTDEHHAAAAACFFCELOGJZeDDFGAAAAAAAABBCDAAAAAAAAAAAAECGIKGTXECJLAAAABBDDBEHIEHQUCGORGHNOAABBADHICEMOGIWbDEIK
Cosmic Nova|other|AAAAAAAAAAAAAAAAAAAAAAAABBDJAAAEAABIAAAAAAABCCGhBCFlCCGWAAAAAAAACBGaEBN5CBHiAAABAAAAAAAAAAAAAAAAAAAAAABECBFQAAAGABCMAAABABCICCIsCCHpBBGYAAAAAAABCBJoEBO9DCJnAAAC
Coulrophobic Blade|other|CCCEFEFHAAAAAAAAAAAAAAACTOOfEDDGAAAAAAAAAAAAAAAAPMLXCBCDAAAAAAAAAAAACBBDdPKpBBBEJHINJHHKAAAAAAAAAAAABBACWPPkFEEHAAAAAAAAAAAAAAAAOKKcCBCDAAAAAAAAAAAAAAAChPKvECCI
Coulrophobic Gear|other|AAAAECAFGCAJDAAFAAAAAAAAldWv1uj8YURdAAAAFEBIdZN6meS7tlZ2DCAHHEBOLKDVUOMhXQGpLIEUAAAANHBSMGCSGCALAAAALKHN0uo/4ym/fbYiAAAARMGcfeN6fXN5xoc7KGCRJHCVNJHUUOIdXSGmUNFl
Coulrophobic Sheath|other|AAAAAAAAAAAABBABAAAAAAAAFEDGeYTomeVuIHELJHELldR2iVS/zcY/UONYKHFUnZS/oZN/pfU4OKFQAAAAAAAADDCDKIGLAAAAAAAAQOISkcYzreW4VSMaVQJdjYP9iXU/zgV/fTQhURLoqaT/mWL/rbW+VRLc
Cowboy's Attire|other|CBBCHEDKDCBFAAAAAAAAJHELfQJ/RGC8PHExEDCJEDCGOHEmRJF/KFD3ECBJAAAABBACcUO/TOLqAAAAIFDMQJFWIECRCBBFAAAAOJFdZLG/MDB/PIF+KGDXHECNPHDnPIF/JFD6GECPAAAAHFDNaSM/WQLyAAAA
Cracked Shell|other|AAAAAAAAAAAAAAAAAAAAAAAAOOLO44r4hfUhAAAAAAAAxvhz+5l/5tZ9CBBEAAAAidOmsjVyYQHjBBBFAAAAAAAAKKIKDDCDAAAAAAAAhhbh//w/wscwAAAAONJP97n/+5k/8va/JGDPJIFJrkSwwnX1eTJqDCBG
Crimson Key|other|AAAAAAAACBBEECDKAAAAAAACCBBKNHHcQJKsEDDIBAAEFDDLIDEbNJJxBAABAAAADBBKNHHjGFFHAAAAAAAAAAABEBCJHEEPCBBFBBBGGDDPNIIbRLLyHFFQCBBIGEEMKGGaMIIwDBBGAAAAFCDOKFFkFEEFAAAA
Crow Clone|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADAAAJAAAAAAAAAAAEAAAFAAAHAAAAAAAAAAAFAAAOAAAIAAAAAAAAAAAAAAAAAAABAAABAAAAAAAAAAADAAAPAAAAAAAAAAAFAAAGAAAFAAAAAAAAAAADAAAQAAAIAAAA
Crown|artifact|AAAAAAAAAAAAAAAAAAAAAAAADDCFIHELBBBCBBACAAAAPNGSUKDeGGCIHHEJFECGqiM5mdK2jaG2JHDMAAAAAAAAAAAAAAAAAAAAEDCEEECFOMHTDDBECCBDMLGOFEBIZLDlEEBFLKFMTQGbriN9rhL5ndK0PNFV
Crystal Necklace|artifact|AAAAAAAAAAAAAAAAAAAAAAADCBBGBABDCBBFBAADAAAAAAABEDDHBAACAAAAAAAAAAAArptvFFGIAAAABAACAAAAAAAAAAAABAACBAAEBABGBBBECBBGBBBEAAAAAAABGEELAAABAAAAAAAAAAAA1z24EEGHAAAA
Cthulhu|other|AAAABBADAAAAAAAAAAAAAAAICBBnKHEbFDCZAAAAAAAZKHE/PHD/NHD/BAANBAAZCBA2FCB9EBA6EAAZAAAACCBJAAAAAAAAAAAACBBaGFDsUOIqKHEmAAABECBqLGD/OGC/LFC/DCBZDBBqBAAwFCB/FBA5EAAl
Cursed Energy|other|AAAAACCDABBBBCCDABBCAAAAAFHMBGIQBEFTAABCAAABABBQBDEUABBHAAAKACCDBGIUADEJAAAGAAADAAAAADEFACDEBEFKACCDAABBBHKPCHJVBEGXAAACAABGAAAQABBTAAAFAAAOBEFOBKNUABBEAAADAAAC
Cursed Markings|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGAAAAAAAAAAAAAAAFAAAIAAAHAAAAAAAAAAADAAAAAAAEAAAAAAAAAAAAAAAHAAAAAAAAAAAAAAAAAAAEAAAAAAAAAAADAAAHAAAJAAAFAAAEAAAAAAAFAAAAAAAEAAAA
Dawnbreak|other|AAAAAAAAAAAAAAAAAAAAAAAACBBCNKFNDCBDAAAAAAAAPLGQ2yZ2cYKcAAAAAAAAOLFOztVzMIEMAAAAAAAAAAAAAAAAAAAAAAAAAAAAIGDISOHSJHDJAAAABBABdXLd41b4hcMhAAAAAAAAZVJZ2xW2NJFNAAAA
Deathbound Spear Equipment|other|AAAAAAADAAAAAAAAAAAACBAINKFsAAAHAAAAAAAAAAAABBAWPMH1FECJAAAAAAAAAAAALIDiMIEoBBACAAAFCCBIAAAAAAAAAAAAJHEYIGDvAAAKAAAAAAAAAAAACCBiUPH5GFDNAAAAAAAAAAAAMJElOJErBBAE
Deathbound Spear Gear|other|AAAAAAAAEDCKAAABAAAADDCGHECUYTL+LHEbGFDKGECSHEC/PJE/MIE/HGEZEDBHFDAoPKF9DBApDCAOAAAABBACIGEZBBADAAAAHFDUJHDeeWN/MJFfKIFUHFCnECB/PIE/KHD/GECmGEBWDBAnMID/DCAqEDBW
Defense Fragment|other|AAAAAAAAAAAAAAAAAAAAAAAABDFFGKQQBDEEAAAAAAAARVefGSz4GMgpABCCAAAABDFFIa2/LVs8DGJJAAAABBBBAAAAAAAAAAAAAAAAIMRSGLRRDFIKAAAADEFFZhuxGS38GMkwBCDDAAAAFLPPGY0/ISs/FKQS
Delta's Attire|other|DCBEFDBKECBLAAACAAAAGEBTIFB/KGC/JGC3DCAQGEBQOIC2DBA3FDB4GDAVAAAADBAKFDA/BBAyAAAAGDCRGDCWLIDZBBAKAAAAQLCmLGB/HEB+MID/JGBiGEBgJEB2CBBxDBB2GDAfAAAADBAUCBA/BAA5AAAA
Delta's Tail|other|AAAAAAAACCBDDCBFAAAAAAAAAAAAlWQyqZQ8PNGRAAAARLFZdPK/RGD/OIAbDCBKOHCzCBB4AAAnAAABAAAAAAAAIFEMNJGTAAABAAAAEDCGraS7qYP/cWKhDCBEcSIraNJ/RGD/NFAlJFDdLFByCBB9AAAsAAAD
Demon Dweller|other|CBBECCBDAAAAAAAAAAAABAAHJEBoBAADAAAAAAAAAAAAAAAMEAAqAAADAAAAAAAAAAAAAAARFCAkAAAAHECOCBACAAAAAAAAAAAABAAPKDBtBAADAAAAAAAAAAAAAAAPEAAuAAAEAAAAAAAAAAAAAAARFCArAAAB
Demonic Gaze|other|AAAAAAAAAAAAAAABAAAAAAAAAAAZAAAXAABZAAABAAAHAABfAABwAABhAAABAAADAABcAABhAABdAAAAAAAAAAAAAAAAAAACAAABAAACAABtAAAeAABgAAAFAAAUAABfAAByAABgAAAGAAAGABBkAABgAABeAAAA
Detective's Attire|other|AAAAKIFKCBBEAAAAAAAACBBCgPC/hRI7WMGwECAKBBABWLBmhSD/cOC4FCAJAAAAAAAAfPE/SHBsAAAAHECJPKFWLJGQBBADAAAALFBVbMB/eNG/cQI+JEBXHEAMXMCqhRE/ePD6IEARAAAALJDMbLC/UIBzAAAA
Deus Ex Machina Blade|other|EDDEFFEFAAAAAAAAAAAAGFEIleXsFEDFAAAAAAAAAAAAECBHYQLfCBBCAAAAAAAAAAAAIDBQSKGkAAABOMKOHHGHAAAAAAAAAAAAKHFOpeXyEDDEAAAAAAAAAAAAFDBIaSNiBBBBAAAAAAAAAAAAHCBQYNIpCBBF
Deus Ex Machina Gear|other|AAAAAAAAAAAAAAAAAAAAAAAACCBEBAAFCBADAAAAAAAAUPMshaWzKHEdAAADAAAAGDBUIECiFDBUAAACAAAAAAAAAAAAAAAAAAAAAAAACBBJEDCKDCBGAAAADCBNgZU2pga6KHFeAAAGAAAAIECfJECmECBUAAAF
Deus Ex Machina Sheath|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMJIRTOKlVOKqECBJCBBDQIEtMGDjOJGZDBBHAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEEDFRNKZXRNtYQLxKFDTGCBSOGDuQJFlPJGaECBI
Deus Ex Machina Spear Equipment|other|AAAAAAAAAAAAAAAAAAAAAAAAIGEPLHEXAAAAAAAAAAAAMGDhZRM7QLIjAAAAAAAADCBGPJG4QJGrAAAAAAAAAAAAAAAAAAAAAAAAAAABQJFjPJGiBBBBAAAACBBENHEqcTN5TOKsBAABAAAAHEDNSLH9PJFuCBBE
Deus Ex Machina Spear Gear|other|AAAAAAAAAAAAAAAAAAAAAAAAFDBVEDDJGDBYAAAAAAAAFDBobVP9GDBzAAAAAAAAECAmJEC3GDBxAAAAAAAAAAAAAAAAAAAAAAAAAAABMHDrIIHLJFCnAAAACBAGGDC/hYQ/HEC+AAAAAAACECA6MFC5IDB6AAAA
Deus Ex Machina|other|AAAAAAAAAAAAAAAAAAAAAAAAlkioUSQaAAAAAAAAIHGLoic5cXUuYQJjKGCTIGEZiaS9UQM6RNI9IECgAAAAFFFFAAAAAAAAAAAAMMLM530+ZWUiAAAAAAAAXUQdkcW/cYUvdULpTMFgTPLomdU/OLI7RMI/NJFq
Devil's Wing|other|AAAAAAAAAAAAAAAAAAAAAAABBAANAAAWAAAlAAATAAAGAAAzAAA/BAA6BAAKAAAUBAA2BAAiBAARAAAAAAAAAAAAAAAAAAAAAAAABAAIBAAWBAAiAAAxAAAgBAATAAA/AAA/AAA/BAANAAAmBAA4BAAnBAARAAAA
Diamonds|other|AAAABBBBCCDDAAAABCCCBBCCHHQRMOZbHHPQDDGHAAAAGGOQNQgjNPceDEHHAAAAGHOQNQdfMPZaDDFFAAAADDFFGHKKBBCCDEFFCDFFJKWYNPceMOZbDEHIBBDEIJUWORikMObeJKOPAABBJKVYOQdfNQcdFFJK
Digital Fracture|other|AAAAAAAAAAAAAAAAAAAAAAAABEGICHKLFMPRAAAAAAAACILOEOUYEMQTCFGHAAAACHKMFQVZBCEEAAAAAAAAAAABBCCCAAAAAAAAAAAACFHIDKNPITWZAAAABCCDDLPTEQWaFNSVCHJMAABBDLQTEOUYABBCAAAA
Divine Fragment|other|AAAAAAAAAAADAAAAAAAAAAABAAAaCCCqAAAbAAAAAAABAAAhfff6AAAsAAACAAAFAAAmFFF3AAAuAAADAAAAAAABAAAKAAABAAAAAAAIAAAoIII0AAApAAACAAACAAAukkk4AAAuAAADAAANAAAzJJJ6AAA0AAAH
Divine General|other|AAAAAAAAFFCFAAAAAAAABBABTQKcpfOyeXJjFECGBBBBIIHQigb5fdZvCCCEOOOOmmlovsn+mjf9KJINAAAAHGDHJHCJFFCFAAAADDDGgZPxsiS5odLwJHELAAAAKJIRnke7hfayFFEJZZYZrrqsxuq/roj/VUSZ
Divine Perk|perk|AAAAAAAAAAAAAAAAAAAAAAAAPMSTiYknPMUUAAAABBBBXZZotqp/gkb2GFFHFEFFobRo+oY/4lS5GFEHAAAAAAAAFEFFAAAAAAAAGFIIYRdeufuzZUijBABBEFFIeif4utp/jpY8HIGLPLLP1kT1+mY/6lQ7OKHO
Divine Vessel|other|AAAABABBAAAABBBBAAAAAAAAOJSWYShilcloCBDDAAAAYVeknk5/rk17IFLOAAAAONVXOQlxWWZeBBCCAAAACBDECCCCHEGHBBBBCBDDaRgoeXqsujtxIGKLEDFHbZnvlk5/to3+NJRVCCDELMUXNNjxWWYdCBBC
Dread and Doom|other|AAAAAAAAAAADAAACAAAABACEGDLeECHhDCGaAAABAAADDEGdFGIrHEPwDBFQAAAEGCKhGDLmGFMuDAFKBACDBACEAAAFBABEAAAAFCJTGDLgECJkECHhAABGAABKDDGcHGKuGFNwFCLZBBBOHDLpFCKiFHKvEBIR
Drippy Glasses|other|AAAAAAAAAAAAAAAAAAAAAAADAAACAAAAAAAAAAAEAAACOKGnDCBmLHErAAAGAAAACBAHAAALCBALAAAAAAAAAAAAAAAAAAAAAAAABBAHAAABAAAAAAAAAAAHAAAIWQK0BBArRLG2AAAHAAAACBALAAAGCBALAAAA
Dual Cosmetic|other|AAAAAAAABBBBAAAAAAAAAAAAURLeSPLkcXPnCCBCCBBFWPHnTOItSMGmNJFSAAADaSIvbSLyaQJuIGDJAAAABBBBLJHOEEDEAAABEDBEkfV3NKHebVNwLJGLPKFYTMIhZTMxPJFeSLHeJHCTcTKxZPK0UMIrQMFT
Dual Wield|other|AAADAAAAAAAAAAAAAAABAAADDCBQCCBHFECODCBFAAAACCBKEDBhFECWAAAAAAAABBAJBBAVAAASAAAABBBGAAAAAAAAAAAACCBEBAAEFDCYCCBHKJGWCCBFAAAAEDCOFDBmEDCUAAABAAAACBAPBBAUAAAZAAAA
Duality|other|AAAAAAAAAAAAAAAAAAAAAAAAABBQHHHPBBCcAAAAAAAAGGGNGGGqEEFkBBBBAAAAEEEQDDEqLLLaCCCJAAAAAAABAAABAAAFAAAABBBIBCCWLLLVBCCmAAABCCCCIIIQGGGqEEFoCCCDAAADGGGZDDDuMMMbEEEP
Easter Bunny's Attire|other|AAAAAAAABAACAAAAAAAAAAAAAAAAOLHfAAAAAAAAAAAABAAXLFC8BAAeAAAAAAAAAAAGRJF/DCBOAAAAAAAAAAAACCBGAAAAAAAAAAAAAAAAWSMsAAAAAAAAAAAADBAwPHC/CBAmAAAAAAAAFDCNSKF/DCBNAAAA
Easter Crate|other|AAAAAAAADCBDAAAAAAAAAAAAOONQZTMtcRJdAAAABBACtgX4jVM+eMG6BAAFBBAB5VD+nHA/QBA/DBANAAAAAAAAKHDOCCBCAAAAAAAAacakWSNwkVLlFEDGRMJUthY/laQ9bKE8BAAKVJCW3RC/oHA/RBA/FBAV
Easter Spear Equipment|other|AAAAAAAAAAAAAAAAAAAABBABFEALFDAHAAAAAAAAAAAAJFAOYIAqFDAUAAAAAAAAAAAALFBrLEAkAAABAAAABAADAAAAAAAAAAAACBAFFEANJEANAAAAAAAAAAAAQHAYYIAsHEBZAAAAAAAAAAABLGBvJEAkBAAD
Easter Spear Gear|other|AAAAAAAAAAAAAAAAAAAAAAAATNEiaSFpWREjBBBBAAAALGCxgZO7ZRI7AAABAAAAGFDQZVMoFECQAAAAAAAAFFDFBBABEEBEAAAACCAGeSF4eUG1aSEwDCBEDCBKNIF9ibQ7aTK7DCBJBBABIIETcWMuGECPAAAA
Eclipse|other|AAAAAAACAAAAAAAAAAAAAAACAAAfEFELAAADAAAAAAAAAAAFDEEUAAAcAAACAAAAAAASBBBQABAXAAAEAAACAAAIAAAAAAAAAAAAAAALBCClDEDJAAAHAAAAAAAABBBIEFEZAAAeAAAHAAAEAAAVBBBPABAZAAAG
Elderflame Blade|other|DDDDBBBBAAAAAAAAAAAACCBCPNLQAAAAAAAAAAAAAAAACBBCNKHQAAAAAAAAAAAAAAAADCBEKHEYAAACGGFHAAAAAAAAAAAAAAAADDCETQMVAAAAAAAAAAAAAAAACBBCSNJVAAAAAAAAAAAAAAAACBACOKGZAAAG
Elderflame Gear|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFDBbPIEvGDCYAAAAAAAABAAOBAAOCBBRAAABAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADMGDwRJE2IFEdAAADAAACBAAPBAAMBBAMAAAG
Elderflame Sheath|other|AAAAAAAAAAAAAAAAAAAAAAAAAAABHFEJEEDEAAAAAAAAMJGcTMI7PGD1AAAGAAABJECkDAAbDBARAAABAAAAAAAAAAAAAAAAAAAAAAAADCCDHFDMFEDGAAAAFDCJUPKoQLH/PFC7AAAPGDCQIDBoDAAcEBAPAAAB
Elf Hat|other|AAAAAAAACCACHHBIAAAAAAAAAAAAVVBdONBkAAAAAAAAEEAEwuB4HHARAAAAAAAAhcDo2xA/bXDwAAAAAAAAAAAAGGBGMMBWAAAAAAAAAAAAedCnHFBXDEALAAAANMBN2zB+IIAQAAABGFBIvqE13zA/gcC0CBAD
Emperor's Key|other|AAAAAAAAAAAAAAAAAAAAFDAGcNBfBBABAAAAAAAAAAAACBACVJBWFCBFAAAAAAAAAAAAJBAORDBZJBAPECAEBAABAAAAAAAAAAAATJBWaMBdBAABAAAAAAAAAAAACBADYKBaFDBGAAAAAAAAAAAAHBAMNCBUMDCS
Epic Perk|perk|AAAAAAAAAAABAAAAAAAAAAAACCCFTOZiFFFJAAAACCCDUPdrdQt/YPj0FEGHAAAAPLXjXOp/SMgwAAAAAAAAAAAADCEGAAAAAAAAAAAAJJJPbTkvKKKQAAAAFDJOdVo5bNt/bPp6HFKOAAAAVPh0WNn/WPl5AAAA
Equinox Moon|other|AAABAAAEAAAAAAAAAAAAAAAAXUTrQNMfAAABAAAABBBBrie3VPNpAAAAAAAAJFDTskd8YUQ2aZV0POLXAAAIBBBFAAAAAAAAAAAAEEENsok6UQOpAAABAAAAPNMSrgc/VNMqAAAAAAAAWSOkvnf/XSO4gfb3TSPi
Excalibur Morgan|other|BAADAAAAAAAAAAAAAAAAAAAECAAWAAAAAAAAAAAAAAAABAAFFAAWAAAAAAAAAAAAAAAAEAAIJAAeAAABCBBIAAAAAAAAAAAAAAAABAAHFAAZAAAAAAAAAAAAAAAABAAHGAAcAAAAAAAAAAAAAAAAEAAHIAAhCAAG
Explosion Art|other|AAAAAAAAAAAAAAAAAAAAAAAABABCKCFQQEKVAAAABAABPFKTpOfwnJYuLCGMAAAANDGRmOcsdKUfAAAAAAAAAAAAAAAAEBDEAAAAAAAAEABHQDJYbGShAAAAEBCFYJRcmMctqPexSDJVAAABXFObeITlgJUkAAAA
EXP|exp|AAAAAAAAAAABAABBAAAAAAAAQNSTSNWYTOXZAABBAAAAiclnphtwwp02BACCAAAAcWfhjcoqXQceAABBAAAABACCBABCBACCAAAABACCcVgicWfheXikCBEECAEFpguwumxzxq13IGKKCADEnfsurkvxcUijBACC
Family Bag|other|AAAAAAAABBBBAAAAAAAAAAAASQKVgbTxbXPpCCBCCBBFVNHlkZO/WQJtNJFSAAADaSIusdN+jXLvIGDJAAAABBABLJHOEEDEAAAADDBEhdTohaQ1hbR1JIFJPKFYTNIjiYO/TOJnSLHeJHCTgWLzwgQ/hVKuQMFT
Family Slot|other|DDDEBBBCAAAAAAABDDDETTTVQQQWeeemaaaiUUUWRRRTFFFKmmmtPPPWQQQTEEEGPPPWffflHHHMJJJLMMMOFFFHAAACEEEGMMMOTTTWRRRXiiisdddnTTTXRRRUMMMRnnntNNNURRRUNNNSMMMTfffkDDDHNNNR
Farmer Hat|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAIIGIAAAAAAAABBBBRQJR6wW+YUKeCCBDFFDFdbRdkiUldbQgIIFJAAAAAAAAAAAAAAAAAAAAAAAAAAAANNINCCBCAAAAEEDEcZMd4rR/aUKiEEDFMMIMhgUiliVmfdRjMLHN
Farmer's Attire|other|AAAAGDCHBBABAAAAAAAAAAAALDB1PHE6HCByAAAEAAAACBBMHEC/DBBjAAAAAAAACBBLHDC/ECBiAAAAEBBIGECTECBKFCBIAAAADBARKDB3LGD/HCB6BAANAAAADCBWFCB/DCBmAAAAAAAAECBVGDC/ECBmAAAA
Feathered Bicorn|artifact|AAAAAAAABBABAAAAAAAADCBFPIEXUGDjAAAAAAAAHECQiTI/OGD/MHEqAAAAAAAAIFDTbRKwlYP/LGDQAAABGDCHGCBHAAABAAABKHFNZKFqPDBpBBABAAAASKFjgRH/JEC/OIF3BBACAAACMHEbeTL3naQ/SLGb
Female Scars|artifact|AAAAAAAAAAAAAAAAAAAAAAABEBAJAAAADAAHBAACAAAADBAIAAAADAAHAAABAAAAOECTBAACMECRCBADAAAAAAAAAAAAAAAAAAAACAAFFBAKAAAAEBAJCAAFAAAACAAFAAAADAAHAAAAFCBHOECTAAAAGCBKFCBH
Female Serum|serum|BAAEAAACAAAAAAAAAAAABAAFHCASBAACAAAAAAAAAAAACAANOCBdBAABAAAAAAAAAAAAJAAMHBAQAAAADBAKAAAAAAAAAAAAAAAABAACMDAgBBACAAAAAAAABAADCAAMQBBgAAABAAAAAAAAAAAAIAALIBATAAAA
Female Shard|other|AAAAAAAAEEDFAAAAAAAADDCDcXSmcWT9WTQtEEDHCCCDgaU1bZb/dYZ/IIHNAAAAYVTtVRR/bXV3GFFHAAAAEEDFNLJTBBBCAAAANMJRldX6YSP/bWU8KJJRKIHNjbX+fcf/cZb/ONMYMLJTURPwVRR/bXW4KJIO
Festive Blade|other|CCBCAAAAAAAAAAAAAAAACAAGLIHWAAAAAAAAAAAAAAAABAAHECCSAAAAAAAAAAAAAAAABBAIFDCaBAACEDCIAAAAAAAAAAAAAAAADBBJJFFXAAAAAAAAAAAAAAAACAAIIFEXAAAAAAAAAAAAAAAABAAIIFEbBAAE
Festive Gear|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACBACgULvodT0aRKgDCBDEBAFNJETLJDPKDBQHCAKAAAAAAAAAAAAAAAAAAAAAAAAAAAADCBDDCCDAAAALFCSseV9ukY6eTMmGECGFBBISPGVKHDNJEDPJBAN
Festive Sheath|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADBADSJEbjUJtpWJ1NHCOIECKiRFsYKCgOJBVECBFAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACCBDAAAAHCALZNHkuaN3rWH8YNFaSJCalTGrYMCgPHBWDBAE
Festive Spear Equipment|other|AAAABBCDAAAAAAAAAAAAEEDHPQFxDDBKAAAAAAAAAAAAEGAXKMBwEECMAAAAAAAAAAAAJKDkZPG3DDCHCCCEFFDKAAAAAAAAAAAAKKFaNOCzEEBNAAAAAAAAAAABHJBkJMBzEFCPAAAAAAAAAAAAJJCmeRI8GFDM
Festive Spear Gear|other|AAAAAAAAAAAAAAAAAAAAAAAANKFVTTLVPMHYAAAAAAAAVNDvrcP+ZRH9CBADAAAAHECUheM0EDBcAAAAAAAADDCEAAAADDCEAAAAAAABYSHkdaRfVRIgCBBDIDBJXPD/qdQ/VQH/IDBNAAABJEDclgM3JFDgAAAC
Fireworks|other|AAAAAAAAAAAAAAAAAAAAAAAAFFFGFEDGFECGAAAAAAAAFFFGDDEEHFCIBAABAAAAEDBGFECGIHJLBAABAAAAAAAABBABAABBAAAABBBBHHGIFFGIEDBFCCBCAAABFEEGBBCCFECGDCBDBAABHEBIFECGKILMBBAB
First Day on the Job|other|AAAAAAAABBBBAAAAAAAAAAAADDDDyyyyNNNNGGGGAAAAhhhh6667QQQQAAAAKKKKtttt++++JJJJAAAAAAAAAAAAHHHHBBBBAAAAAAAAPPPP+++/OOOOJJJJBBBB0000999+RRRRAAAAYYYY2223////JJJJAAAA
Flame Breath|other|AAAAAAABAAABAAAAAAAAAAABMEAUMHAPRKAXAAAABAABXMAbreCwbTCeBAACAAAAHDAIaQBeTKBYKGALAAABCBADCBADFEAFAAAAIFALWJAfMHAOZMBiAAAAGCAIlUBrsbCzdVChECAGBBABIDAKYPBbPIBSQMBT
Forsaken|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAASLHjULHgAAAAAAAAcaUcdXQ7cVO3JHFKDCBDYSM6PJF/OJG+ECCLAAAAAAAADDCEGGFHAAAAAAAAAAAAVKGuaMHtAAAAFFEFtqfugaS+ZRL8RPKTMJFWTNI/QKG/PKH/FDCW
Fractured Surge|other|AAAAAABBDDDEAAAAAAAAAAAAJGOOQLVVEDIJBBCCBBCCNKQSQMWYPKTTDAFFDBGHMGUVQMVWLCTUDAFHAAAAAACCHHIIAAAAAABBGEIIOJTUSKZZHEMODCEEFDGGIGKMNJVWOKRSGBJJICMNPJTUSOWWOEXYFAKM
Frankenstein|other|AAAAAAAADCBGBAACAAAAJHEKSOIUgaNvQNGZFFDHLGBZWME/WNF/ZQF/OJDXIDAZPGA7OFA/MFA5FCAOAAAAAAAAJGCQCBAFAAAAPMFUcWMeldP0WSJhKIFNOGBqTJC/MEB/VMD/OICfJDAnRHB+QGA/NGA8GDAV
Frostbite|other|AAAAAAAAAAAAAAAAAAAAAABBAEGGAEGHCJOOAAAAAAAADOTTDLRRBHLLAAAAAAAAETYYGXcdCOUUBEFFAAAAAAAAABCCAAAAAAAAABBBBIMMBGKKDNTTAAAAACDDDRXXDMSSBGLLABCCACDDHbiiHZffERWWBILL
Frosty Flakes|other|AAAAAAAABCCCBBCCAAAABBCCKOQQTbddOTVVBCCCBCCCSaccjrssYhjjBDEEAABBLRTTfnppYhjjBBCCAAAABCCCDFGGDEFFBCCCGIJJPVXXYhjjUbddCDEEFHIIXhjjksssakmmEHJJCDEEQXaaeoppZkmmCEFF
Gae Bolg|other|AAAAAAAAAAAAAAAACAACAAAAAAAAAAAADAAECAACAAAAAAAADAAEDBADAAAAAAAAFAAJDAADAAAAAAAAAAAAAAAAAAAAAAAADBBEAAAAAAAAAAAAFCBGBAACAAAAAAAADAAFBAACAAAAAAAAHAAOCAADAAAAAAAA
Game Master|other|AAAAAAAAIFCICCACAAAAAAAABAABfMD5HDAWAAAAPEAPlLBnRHB/YIByKCAMOAAZfCA/eIC/WCA/NDAYAAAAAAAASKCVECBGAAAAAAAAIDBIYHB/GBAcAAAAfJBfqPCwQHC/dLB5RDATWBAqaBA/hKC/TCA/QCAi
Gems|gems|AAAAAAAAAAAADDDDBBBBAAAABBCCVbnpZnx4NSUUDEEERgpqn2//bt7/OSYaMOSThy9/j1+/Si1/HIRWAAAAAAAAAAAAIKKKHHIIAAAAFGJKfm15Ul0/XfiiLOPPTr34o4//Zs7/SZikagnoex9/n2//Sk3/LMbj
Geto's Attire|other|AAAACCBFAAAAAAAAAAAAAAAADCB2EBBwEBApAAAGAAAAIGEqFAA/FAA3AAAHAAAAHFBJHAA/DAAqAAAACCBHCCBRBBBHAAAAAAAADCBTAAA/EAA8IBA4BAAQCBBLIFDwFAA/GAA6BBBNAAAAIFBUIAA/FAAzAAAA
Gilded Dice|other|AAAAAAAABBBFAAAAAAAAAAAAAAADdZT1ONLUAAAAAAAAOLFfwnR/eYO6CBBFAAAEOLG4cWL/NKH+BBAGAAAAAAAAGEEQAAAAAAAAAAAADCBLkfV+WTPfAAAAAAACcWKy0qR/ibO/EDCOCCBWVQK/dWL/MJG/EDCO
Gilgamesh's Attire|other|AAAAJICKAAAAAAAAAAAABAABgQB4eMBzdPCuGDAIAAAAREAylPB/bJA8DBAJAAAAJCAPnMA/YGAoAAAAFCBIRMDXDDADAAAAAAAALHAPdKA/lOA+iRC8MFBUEBALVFB/mRB/fMB9GCASAAAASEAcnNA/bJAsCAAC
Gingerbread Blades|other|AAAAAAAAAAAADBBDAAAAAAAAAAAACBADTGChECBHAAAAAAAAJEBRKDBTAAAAAAAAQICSFCBHAAAAAAAAAAAAAAAAAAAAFCBIAAAAAAAAAAAAECBEbJErGDBLAAAAAAAALECSKDBRAAAABAABWKDaDBAHAAAAAAAA
Giyuu's Attire|other|AAAAFCBGAAAAAAAAAAAACBACbCB+PDC5SOBsDCAHDBBEYECxWCC/aXD6DDAIAAAAjDCnaDC/bXF8BBACGBBIHCBRHCBNBAACAAAAKAAVQAA/JAA/aTB6HFAQKCBObCB3XCB/cXC+HHBMFBBFyEC5TBA/VTD9JIBL
Glasses|artifact|AAAAAAAAAAAAAAAAAAAAAAAACCCCBBBBDDDDAAAAEEEEbVQqeaVjfXSvIIGJCCCDNHFhOLJUMHFlGFEGAAAAAAAAAAAAAAAAAAAAAAAADDDEDDDDDDDEAAAANLJPfVP0ZWSegXRzNLJQHGFLPJGqKIGNOIGpIGFL
Goggles|artifact|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEDCHcVQmKECcZQLmGFEMCBBEOLHTGDBPMIFTDCCGAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQNJWlcUwLFChhXQwNKHWFFDIMJHQDCBJLIFQEDCI
Gojo's Blindfold|other|AAAAAAAAAAAAAAAAAAAAAAAACAAHDBANAAAKAAAAAAAAEBA4CAA/AAA/AAAKAAAAAAAUAAAWAAAZAAADAAAAAAAAAAAAAAAAAAAAAAACDBASHDBZAAASAAACDBAUDAA/BAA/AAA/AAAVAAAFAAAZAAATAAAZAAAF
Gojo's Glasses|other|AAAAAAAAAAAAAAAAAAAAAAAAAAABAAAAAAABAAAAAAACAAAzAAAaAAA6AAAIAAAAAAANAAADAAAPAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAIAAAAAAAJAAAAAAATAAA/CCBYAAA/AAATAAABAAAOAAAAAAANAAAB
Goku's Attire|other|BBBBIECKAAAAAAAAAAAAAAABPFBUYFDyRFCfAAABBBBCEDDYqKF/XIFqAAABAAAAFEAF9RC/jFBlAAAADCBHTIBVCBAFAAAAAAAAAAAARDAScED9bJDvCAADBBBHIDCcmKF/WJGuAAAFAAAAPHBP9TC/lIBoAAAA
Gold|gold|AAAABBBBNMMNFEEFAAAACCCCtsqt53z/1zs3GFCISQLU0wk/soc/vnS/UOEcIGDQfWH/umQ/kaI/JFBUAAAALLLLccbcPPNPAAAARQPR65391zu/86y/QOHUkhYovrg/soc/tkO/dVHpUOGkdTE/xqR/mcJ/NICg
Grapple Pack [1]|other|AAAAAAAAAAAAAAAAAAAAHHHHSSSSAAAAAAAAAAAAHHHHzzzzhhhhAAAAAAAAAAAAssssjjjjHHHHCCCCAAAACCCCAAAAAAAAAAAAXXXXOOOOAAAAAAAAAAAARRRR3333llllAAAAAAAALLLL7777ggggIIIIEEEE
Green Aura with Flies|other|AAAAAAAAAAAAAAAAAAAABAADDCAMCBAHAAACAAAABAALDAAyJDB9GCB5BBAOAAAAAAAAHCAyGCAgAAAAAAAAAAAAAAAAAAAAAAAABBAICBAOBBAKBAALBBAECAAaDBA0ICB/FBB/BAATAAAACBAMIDB3HCArAAAA
Green Goblin|other|AAAAAAAAJFJJECDEAAAAAAAABBADoNg6nMg2AAAADCDDPHMSVMO/neW7DBDEYKVZ2Ru/eKV/THN/ICGTAAAAAAAAWMVWOGNOAAAAAAAADCBLiIa/pOh/CABEHEGHSINaTKQ/ojU/KDIKpRlqyOn/gJZ/SHN/MDKe
Green Skeleton's Attire|other|AAAAAAAAGGFHBBABAAAAAAAABBBPTVMzGHDZAAAAAAAAHKFmTZO/PSM/AAAAAAAABCBKMMG/IKGlAAAAAAAAAAAANOJSCDCDAAAAAAAAFECkSWL6HJEiAAAEAAABKMH+ZfT/VZQ/AAALAAAACCBVMNH/IKFoAAAB
Green Skelosaur's Attire|other|AAAAAAAAGGCHFGBGAAAAAAAACBAFVgE4HSBiAAAABAAEJGBbPJC/JKCqBBAGBBANHMBxEIA/DIA2DFAPAAAAAAAAMRERJQBQAAAAAAAAJHBRRfD/FNBmAAAADCAMPKBoVPD/NPEwDEALEHBfGJB5CDA/BFA5EIBW
Grimmjow's Mask|other|AAAAAAAAAAAAAAAAAAAAAAAAKKJLWVTXSPMVAAAAAAAAaXUhzsj/gcWnAAAAAAAAXURcplezphYxAAAAAAAAAAAAAAAAAAAAAAAAAAAAUTRYbZWfcXRjAAAAAAAAlhdvzum/jfZqAAAABBBBlgctuqj5ypd7AAAA
Grumpy|other|AAAAAAAABAABAAAAAAAAAAAAAAABeUI5EDBLAAAAKCBPZNKjeYE/bTInBAAECAAZNEC6NJE/TOK/IFERAAAAAAAANDCOAAAAAAAAAAAAEDCLXSF/FECPAAAAPDBZkXRubVC/gXLsFAAJBAAqSHE7JGC/TQM/JBBb
Gunbai|other|AAAABBABAAAAAAAAAAAAAAAAGGEHAAAAAAAAAAAAAAAAEDCHfYQoBAADAAAAAAAACBBFxmb6bTNlAAAABBABDDCDAAAAAAAAAAAAAAAAIHFJAAAAAAAAAAAAAAAALIFQlcTwAAADAAAAAAAAGECL1qd/gXQsAAAA
Hallowed Horror|other|AAAAAAAAAAAEAAABAAAABAADJCARQDAaLEAhAAAFBAADLDAlVFApMDAbFBALAAACQDAdLCAfSFAfDBAGAAAAAAAAJCAOBAAGAAAAICAMIBAZQCAaPEAmBAANFBANPDAsXFAvMDAWIBAQGBAKREAfICAeSFAfDAAH
Halloween Crate|other|AAAAAAAAAAAAAAAAAAAACBADFCAiDBAbDAAZBAAGFDBJNGC/JFC/MID/AAALECBIPJD/fZM/PKE+AAAKAAAAAAAAAAAAAAAAAAAADBATFBAsDBAmDBAlBAAOGDBbKGC/OJD/QLE/BAAVFCAaSNF/pkR/UPG/CBAV
Handkerchief|artifact|AAAAAAAAAAAAAAAAAAAAFFEFZYWbYXWZYXUZHHGIBBBBdcae1vn/njerCCCDAAAATSRT1um/daWkAAAAAAAAAAAAAAAAAAAAAAAARRQSgfckhgdigfbjQPNSCCCCjhel3yp/olgsCCBCAAAAhfcj4xo/hdZmAAAA
Hardened Blade|other|CCCCBBABAAAAAAAAAAAAEEDFSSQXAAAAAAAAAAAAAAAAFFEHPOMUAAAAAAAAAAAAAAAAFFFJOJGeBBABGGFHAAAAAAAAAAAAAAAAHHHKUTRZAAAAAAAAAAAAAAAAFFFITSPZAAAAAAAAAAAAAAAAEEEIQMIiCCBE
Hardened Shield|other|AAAAAAAAFFGGEEEFAAAAAAAAbcinjm08egsyEEEENNOOx08/36+/jo5/OPRSQQQQ57+/vy7/psx0CDDDAAAACCCCQQRTKLMNAAAALLOQnp08lp4/ehy9MMNNefjk13+/57+/hm3/TVZckkkk14+/ux7/x057EFGG
Harugon|other|AAAAAAAACAACAAAAAAAABABCDBDFZMNhMFHSAAAAAAAAJFKSfTc5IFLYAAAAAAAAVQWexlx/QKYxCBDEAAAAAAAAGBBHDBBDAAAAECEHDBCDiSUtUJLbAAAAAAAAQIOceSc8IFKZAAAABBBBmfmu1pz/RKb5EDEH
Headband|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAECBJsmf0kdX4nhc0BAAPAAADJHGTKHFXJHGTAAAEAAAAAAAAAAAAAAAAAAAAAAAAAAABBBADAAAAAAAASMHd83w/nfZ/2vo/DBAbBAAHKIGSKHFUIGFRAAAG
Herbal Magic|other|AAAABBABAAAAAAAAAAAAAAAAZaPhXbOhQRKXCCBDDDCESWNbjoVxglUuEFDHBCBCSXNdWaOgUXNcCBBCAAAAFFDHCCBCAAAABAABEECFmqXzchSpWYNfGFDIIKFNSYPdlrX1gmVxKLGOHKFMVZOgTWMdTWNbDDCE
Hinata's Attire|other|AAAAAAAAAAAAAAAAAAAAAAAADCCDkba2PLLZAAAAAAAAGFFHsbY/UMLiAAAAAAAACBBISJI/FCBhAAAAAAAADDDEJHHLAAABAAAAAAAALHGNlaZ/VQPkAAAAAAAAQONSwgd/cTRmAAAAAAAAIEDUPHG/EBBlAAAA
Honor|other|AAAAAAAAAABCBBCDAAAAAAAAAAAACDKmEGTsAAAAAAAAHHJLbdgxJKMaAAAAAAAAIKMZZei+MPRfAAAAAAAAAAAABBCGDDHLAAAAAAAAAAAACDNvEGX1AAAAAAAAOPSXlnp3KLNZAAAAAAAANQWreim/MORhAAAA
Hoodie|artifact|AAAAAAAAAAAAAAAAAAAABBBBEEEEGGGGGGGGCCCCTTST961/75z8960/ZZWaLLKMpokqywtysrmtOOMPAAAAAAAAAAAAAAAAAAAAHHHHOONPIIIJOONPHHHHmlio961/970/971/mlhnXXUYvupw20v2vtoxXVTY
Hot Chocolate|other|AAAACCCCDDCDAAAAAAAAAAAAURNcpohrhfYhAAAADDDDvtly+4p/jZQ/EDCOBAABuqgveVN/IFDwBAADAAAAKJHMHHFHAAAAAAAAJIGKUSOhzyq2wtjxCCBDTROV00r2+3n/hXO/GEDbKKJK60l8cTM/JFD3CBAG
Icarus Equipment|other|AAAAAAAAAAAAAAAAAAAABBBCaWSgEEEGAAAAAAAAAAAARPMVjfatFEEGAAAAAAAAAAAAYSOjgVPwCBBDAAAACCBCAAAAAAAAAAAALJHNlgawFFEHAAAAAAAAAAABZWShokf1FFEHAAAAAAAAAAAAZUPljWP3EEDG
Icarus Gear|other|FDBFCCBCAAAAAAAAFDBFVLBYZOCdAAAAHDBJaNBfFBAImQByTPMWeRHoPFAXAAAAFCAIaPKoOGCYAAAAOJCPAAAAAAAAAAAAMHBOjSBpPIBSAAAAECAFhQBpMDASoSDzYTPceSIoTGAdAAAAKECNaPKrPGCcBAAB
Ichigo's Attire|other|BAAFDBAJBBACAAAAAAAAEDCVFED/HFEzIHFtAAARHGGRKJI2RPN/SQN/HGGWAAAAJDCiJHG/KIH/AAAICBARDCBVCBBJAAAAAAAAJHGoHGF/IGF7JIG7EDCjLJIgQNL5TRP/TRO/HHGjBAABLEC0KII/LJI/AAAS
Idol's Attire|other|AAAAKCCMBBACAAAAAAAABAABTBBpZCC+UBBuDAAFAAACEBBoqig/aVUzAAAFAAAAJEDQYNK2PHGqAAAAHBBJOBBYIBBOBBADAAAAFAAIMBBnWCB/ZBB9FAAMBAAOKFEywpn/kfe5AAAMAAAAOGEbZNK2RHGuAAAB
Ignited|other|AAAAECBFAAAAAAAAAAAABAABYKFZFDBFWKEXHDBIAAAANHDOWMEXdRFeFCBFEBBEOGDPULEURJDSVODVDBBDKDCKAAAACBACAAAAJDCKXKEXFCBFgPFhPHDPBAABUKFVZOFadTFeHDBIKECLNGDOaQFbTLEUZSEa
Ink|other|AAAAAAAAAAAAAAAAAAAAAAABAAAVAAAUAAAGAAACAAAAAAAUAAAZABAYAAAFAAAAAAAWAAAcABAmAAAAAAAAAAAAAAACAAAAAAACAAAOAAAWABAdAAAKAAADAAADAAAYAAAaAAAPAAANAAADAAAgABAgABAuAAAD
Internet Girl|other|AAAAAAAAACBCABABAAAAAAAABCBCAHFJBGFHABBBAAAAAECFBKHNCHFJAAAAAAAACKHNBNIRBLHNAAAAAAAAAAAAADCEACCDABBBAAAABDBEAGEHACCDBDCDAAABBGFHCOJRBHEJABABBECGCLINAMIQBKHMABBB
Inventory Curse|other|AAAAAAAAAAAAHFFIDBBEDBBEfRQnKGFaSHG2FCCVAAAAfLMwTFGwFCCRAAAACBBEPHGjEAAoPFFvAAABAAAAAAAAAAAAOJIRKFEOSLKUmUT3LHFkMEE4EBBcHCCKiJL8WGHrGDCKAAAAGDCHVJJvCAApOEF4EBBJ
Inverted Spear of Heaven|other|AAAAAAAAAAAAAAAAAAAAAAAACCBIBBBCAAAAAAAAAAAABBAFGDCjCBAFAAAAAAAAAAAACBBMECBUAAAAAAAAAAAAAAAAAAAAAAAAAAAAFDBQBBACAAAAAAAAAAAACBBLHECqDCBFAAAAAAAAAAAADCBLDBAXAAAA
Iridescent Waves|other|AAAAAAAAABCCAAAABABBAAAAICJMELLMGHLOICIJAAAANIPRYUehFDIJAAAAAAAAUVZaXimnhWmqIHKLAAAAAAAABCCCAAAAGCGHCADDPDSXHSSTDIJNFBFGBABBQOVWcUgkFDIKAABBIIJJWZefaimnhSkpRQTU
Jack 'O Lantern|other|AAAAAAAAAAAAAAAAAAAAAAAAOGCcVICwWOClBBACDBAImSB+dFA/ufA/HDAQCAAEiSA7teA/oWA/FBALAAAAAAAAAAABAAAAAAAAFDBIZLD0cJC/hWD2FDBJQJAbqVA/cEA/teA/QHAdIBAWsdA/1qA/scA/KBAX
Jester's Attire|other|AAAAAAAADCBNDDCFAAAANMLPsph7tlX/XTN3LKJPCBBESPMsnid/OKH8EDBPAAAAMLGPxnS/hbKtBAABGGGGNMLPDBAZGFEPAAAAXVTktog/1te/VSK+VTPdAAAKdbZvcYU/OLJ+CBATAAAAXTKdodK/mdLzAAAA
Jester's Mallet|other|AAADAAADAAAAAAAAAAAAAAADCAASAAAAAAAAAAAAAAAAAAADAAAOAAAAAAAAAAAAAAAAAAAGPMGaCCBDAAAKAAAAAAAAAAAAAAAAAAAECBAUAAAAAAAAAAAAAAAAAAAEAAASAAAAAAAAAAAAAAAAAAAHOLGbDDBD
Jet Black Sword|other|AAAAAAAAAAAAAAAAAAAAAAADBAAYAAABAAAAAAAAAAAAAAAFDBAUAAABAAAAAAAAAAAAAAACBAAGAAAAAAAAAAAAAAAAAAAAAAAACBBPBAAfAAABAAAAAAAAAAAAAAADECAYAAAAAAAAAAAAAAAAAAAABAAGAAAA
Jolly Mascot's Attire|other|AAAAAAAAEBBFAAAAAAAAHFEJgUR6hSQ9fQOyFDDHEEDFYUSwMHC/QMI5DCCKAAAAHFEIaQJ/NIFmAAAAFBAGKCBLODCUGAAJAAAAROMdeWU/cSR/gTR8LGFRMKJRXSPvKGC/NIF5GFEPAAAAOLIRcVO/PKHtAAAA
Jolly Mascot's Hat|other|AAAAAAAACCCCAAAAAAAACBAFCCBIjeVlFEDFCBAJEDBFlgRr/3a/ujN1GEBHBAACTMCimVE/cMBwBAAEAAAAAAAAIGELAAAAAAAAECBQGGEGohWsIIEIECAQLICN1wb6+1W/2qP9KGBOAAABZRDwkSD/dLB3AAAB
Journal|artifact|AAAAAAAAAAAAAAAAAAAABAAGKBBmLBAmJBAmCAAKAAAKLAA/NBA/JAA/CAARAAAKIAA/JAA/GAA/CAARAAAAAAAAAAAAAAAAAAAAFBAWLBByOBAyLBAyEAAYEAAbKAA/MBA/KAA/EAAdDAAbHAA/JAA/GAA/DAAd
Jötunn Blade|other|EEDEBBBBAAAAAAAAAAAAHHGHggemDDDDAAAAAAAAAAAAGFFKedblCCCCAAAAAAAAAAAAGFFOOLJiAAAALLKLDDDDAAAAAAAAAAAANNLRhheoDDDDAAAAAAAAAAAAKJIPlkhtBBBBAAAAAAAAAAAAFEENTPMpBBAE
Jötunn Gear|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAOLKYjeaxNIFbAAAAAAAACBBJNKIQGEDPBBACAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAaWTqqlh6PJGgBBACAAABFDCKPMJSGEDNCBAF
Jötunn Sheath|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAIHGLURPdaXUhEEDFCCCEYSOzUPNsNIGlCAAIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACCCEMKIRZWTkbXUlKJILLIHXdXT4RLJwJECnCAAP
Jötunn Spear Equipment|other|AAAACCCDAAAAAAAAAAAAGFFImiguGGFHAAAAAAAAAAAAQOOUlgfwFEEIAAAAAAAAAAAAPLJaidazCCCDFFEHGGFHAAAAAAAAAAAAVTRZpliwGGFIAAAAAAAAAAAAUSQYojg0HGGKAAAAAAAAAAAAQLJdlea4FEEG
Jötunn Spear Gear|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQNLafYU1VQMhAAAAAAAAJFDYQEB0KFDhAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADDCDAAAAAAAAAAAAeZUzkcW+cUPpCBBCAAAAOHEmSFA7LFDpAAAA
Jötunn|other|AAAAAAAAAAAAAAAAAAAAAAAAIHFNhfb2KJISAAAAKKKKaaYjggf/abahBBBBIKKZijh/lmk/acb/FFFKAAAAAAAAFEDIAAAAAAAAAAAAWTQgkie/ONLaAAAAQQQRddbuffd/dddjFFEGOQQqrsq/lmk/Yaa/IJIU
Kamish's Wrath [L]|other|AAAABAABAAAAAAAAAAAAAAAAKBALAAAAAAAAAAAAAAAAEAAHHAAUAAAAAAAAAAAAAAAABAAZCAAQAAAACAACBAABAAAAAAAAAAAAAAAAOBASAAAAAAAAAAAAAAAAGAAJHAAWAAAAAAAAAAAAAAAABAAcBAAUAAAA
Kamish's Wrath [R]|other|BBBBAAAAAAAAAAAAAAAABBBBQCCdBBACAAAAAAAAAAAAGAANZLCtIBAQAAAAAAAAAAAAGCAPJBAcAAAADCCDAAAAAAAAAAAAAAAAHAALUBBmCCBCAAAAAAAAAAAAEBAPgPC4NCBXAAAAAAAAAAAAHDAPMDAdCAAD
Kanshou|other|AAAAAAAAAAAAAAAACBACAAAAAAAAAAAAECBPBAAHAAAAAAAAAAAOGDClAAAAAAAAAAALAAAnAAADAAAAAAAAAAAAAAAAAAAADCBIAAAAAAAAAAAAGDBSAAAHAAAAAAAAAAAPIEDtAAAAAAAAAAAQAAArAAACAAAA
Katana|other|AAAAAAAAAAAAAAAAAAAAAAAAIHFJAAAAAAAAAAAAAAAABBABJHFMBBBCAAAAAAAAAAAAAAABGECNAAAAAAAAAAAAAAAAAAAAAAAADCCDLJHNAAAAAAAAAAAAAAAAAAAALIFOBBABAAAAAAAAAAAAAAAAJGCRAAAB
Katen Kyokotsu|other|AAAABBBBAAAAAAAAAAAAAAAAIHFcAAAAAAAAAAAAAAAAEDBQBAARAAAAAAAAAAAAAAAABAASDCAMAAAABBBBFEDHAAAAAAAAAAAAEDCELJHmAAAAAAAAAAAAAAAAECBYAAARAAAAAAAAAAAAAAAABAAWAAAKAAAA
Kazeshini|other|AAAAAAAACBBGFEDGAAAAAAAAIHFQQOLZCCBCAAAAFFEJKJIYAAAJAAAAAAAAAAAAAAAAAAADAAAKAAAAAAAAAAAAIGFSGFEHAAAABBABQOLlNLJPAAAAAAAAMLKXCCCPAAAKAAAAAAAAAAAAAAAAAAADAAAKAAAA
Kenny's Attire|other|AAAACCCCAAAAAAAAAAAAAAAAphZxOKH1ROKrFEDHAAAAYUPeHEC9MJH1FEDIAAAAAAAAECA5BAAmAAAADDCDNLIPHFEKBBBBAAAAJIGLwmb/JHF/RNJ6NKIQEEDFbWQkDBA/HFD5IGFNAAAAAAAADBA/AAAxAAAA
Kenny's Hat|other|AAAAAAAAAAAAAAAAAAAAAAAAEDBGRKFZDBAOAAAADCBFZSLimVJ/TMHvDCBGCCBDSNJZVPJeRMIZCBBDAAAAAAAAAAAAAAAAAAAAAAAAMIERZPImECBXAAAAIGDMlbRvoYM/YQK3HFDKGEDJVPKcVPKhRMIaCBBE
Key|artifact|AAAAAAACAAAAAAAAAAABAAAABBAFCCAECCBGAAABAAAAAAAALJEOAAAAAAAAAAAAAAAAHFBIAAAAAAAAAAACBBABAAAAAAAAAAACAAABBCAGEDBGCCBFAAABAAAAAAAAOKGQAAAAAAAAAAAAAAAALIDNAAAAAAAA
Kirito's Attire|other|CBADDCBGBBBFAAAAAAAADBARDBA+OLJ2HFEsAAAPDCBSECB2KGE/IFE+CBBVAAAAFBAaFDC/EDD+AAAAFCBODCBRFEDMDDCEAAAAFCAmCBB/SPM+JGF7AAAdCBAgHED5MIG/LHF/AAAfAAAAHCAqFED/FED/AAAI
Kisuke's Attire|other|AAAACBACAAAAAAAAAAAAAAAAJDByEBAvDBAmAAAHAAAAHCAkIDB/FBA7AAAIAAAAJGDRTNJ/JGD4AAAABBADECAPCAAIAAAAAAAACAALEBA/CBA5DBA1CAAQDBAJHCAuJCA/FCB/BAAPAAAAUPLgPIG/JGD9CCBG
Kisuke's Hat|other|AAAAAAAAAAAAAAAAAAAAAAAAKJGMYVMmSQHYAAAAAAAAigXkicM/miT1BBABDDCDecUnqpgycaRqHHFJAAAAAAAAAAAAAAAAAAAAAAAAbaRdbWLybYKlAAAACCBCxvi1eYI/snX+CCBDPPNPhdQwutlzaXMvOOLQ
Kitsune Blade|other|DDBDBBABAAAAAAAAAAAAGGEGaXQaAAAAAAAAAAAAAAAAHHFHbZPbBBABAAAAAAAAAAAAIHGImeYoDCCDJJFJAAAAAAAAAAAAAAAAMKGMecUeAAAAAAAAAAAAAAAAIHGIfdVfBBABAAAAAAAAAAAAGGEGxpizIEEJ
Kitsune Gear|other|AAAABBBBCCCCAAAAAAAAAAAAjfbkyul0VUQVAAAAIFELxfa/wjc9iaXlDCBDMJIRmZRufUQpfYVoVRKWAAAAGGFGFFEFCCBCAAAANJINzto272s9fdZfAAAAZQNfteZ+sgZ7oebsEDBEYQMfqeVxeUPnhaWtcXOe
Kitsune Mask|other|AAAAAAAAAAAAAAAAAAAAAAAAPNLSZWVZXTRcAAAAAAAAROMc0nj/cVRzAAAAAAAAYXVY853/hbXvAAAAAAAAAAAAAAAAAAAAAAAAAAAAgdammcbmkfcrCCCEAAAAXSQu4zu/aTP+AAAAAAAApolq/65/nfa1DCCD
Kitsune ODM Set|other|DDBEBBABAAAAAAAADDBDGGDHaWObAAAAUSLWLJFMAAAAHGEHmiWqPOJQAAAABAADfWSoztj5ulczDCCFJJFKAAAAAAAAAAAAJJFKMKGMecTfAAAAaXPdMKFMAAAAIHFIuqbxLLHNAAAAIEDMykb5vrj00si6IEDL
Kitsune Ribbon|other|AAAAAAAAAAAAAAAAAAAAAAAAIGGUKKJNIHHXBABBFEELMIJnNLL7KIIiHGGTBABDKHIgBBBnGEFqBAAFAAAAAAAAAAAAAAAAAAAAEDDHNLLjKKJTLJKjCCCHJHHfKIIWNJK+IGHTKJJeCCCKHGGmAAAlFEErBBBI
Kitsune Sheath|other|AAAAAAAAAAAABBACAAAAAAAAFCBFgaWmxja3LKIMIEDJsdX24nf/3rk/WURWSOMT7un/uZR8mbVvOLJOAAAAAAAABBBBMIGMECBEAAAAOHFRtkgzyfX8YURYUMJbzic97vn/3pi/ifbiiYTm7xq/xaR/qdWzYUSZ
Kitsune Spear Equipment|other|AAAADDBDAAAAAAAAAAAAHGDHtjb0LJHMAAAAAAAAAAAAUPMWshb0LJHMAAAAAAAAAAAAdWSjwib3GFDHDDBDLJFMAAAAAAAAAAAAXTNatib0NKIOAAAAAAAABAABdVSiymf6NLJOAAAAAAAAAAAAfYUl0oh8KIHM
Kitsune Spear Gear|other|AAAAAAAAIIIIAAAAAAAADCCDlZVo1vo4leZoGDDKIIHJpbX/5xq/rfb/NJISBBABSNLjwro3SONmFEEFAAAAAAAAWVUXAAABAAAAYURYrYTz70u/ujdyTPNYZTQceSQ/6yq/maX/UPNcKGFOOJIm3xu+RMLmJGGN
Kitsune TS Set|other|BAABEDBEAAAAAAAACCBCEDCGgYSoRPOUUPLbKIDNAAAAhUQs0um/shc9BBBCAAAAaSPqrlf5dUQ2CCCCJIDLDCCDAAAAAAAAGGDIKHGOmeYvZWTdeXSlOKGUFFEIubW/4wm/rZU/HGFLCCBDhXS6vpl6fVR7FEEH
Kokushibo's Attire|other|BABBFBCMBBBCAAAAAAAAGBDJLBE/NEH6GCDvBAAPGFENXPQ0XRP/cST8GEETAAAABAAFCAA/AAAyAAAAEBCLGBCXECCLAAAAAAAAKBEcKBD/ICE/LCF+EACbRNMbaSS4eZW/aTS9KFHaAAAADBAPBAA/AAA4AAAA
Krampus|other|AAAAAAAABBAHBAADAAAAAAAAAAAANHCmLFBtAAAAAAAADCBDVIC+ZMH2AAAAMGCSaLD4aLD/PGC/BAAEAAAAAAAACBARDBAHBAADAAAAAAAARIDuMEB4AAACAAAAHEBKUHC/gSM+BBACWLEjfMD9fPE/OFB/ECAP
Kubikirbocho|other|AAAAAAAAAAAAAAAAAAAAEDCFgXRqHFEJAAAAAAAAAAAAJFEOeSNvEDCGAAAAAAAAAAAAIEDRQMJYAAAADDCEGFEGAAAAAAAAAAAANJHSjYSwKIGNAAAAAAAAAAAAKGEQhTO0GEDHAAAAAAAAAAAAIECQVQMfAAAA
Kusanagi|other|DCCDAAAAAAAAAAAAAAAABBBDJJHRAAAAAAAAAAAAAAAABBBDFEDLAAAAAAAAAAAAAAAACCBFCBBPAAAAFFEHAAAAAAAAAAAAAAAACCBFHGFPAAAAAAAAAAAAAAAABBBDHGEPAAAAAAAAAAAAAAAABBBDDCBVAAAA
Kyokokukamusari|other|AAAABAACAAAAAAAAAAAAAAAAEAAJHBAKAAAAAAAAAAAADAAFPBAXAAAAAAAAAAAAAAAAFAAOEAAHAAAAAAAACAAEAAAAAAAAAAAACAAFIBASDAAFAAAAAAAAAAAAFAAJMAAVAAAAAAAAAAAAAAAAGBAPFBAIAAAA
Lantern|artifact|AAAAAAAAAAAAAAAAAAAAAAAARPNT2xu7daXhAAAAAAAAXTOZURKVaVQcAAAAAAAAVRMZXRKdXRNcAAAAAAAAAAAAOONOCCCCAAAABBBBlifp61x/qmjuBBBBAAAAeaShPMFReZThAAAAAAAAaVOhVPJccVQiAAAA
Lazurite Key|other|AAAAABBFABBEABBDAAAAAAADBCEMBBDGEEGLCCDFAAAANOPPPTXfcio3FFHKAAAAEEGJJMSdWafmAAAAAAADABBFAABDBCDGAAAAAABHDDEJCCFKGGKRDDFIAABBVWYYUZeniov8LNPUAAAAGHJMLQXjXbhoCDDE
Lazurite Ticket|other|AAAAAAAACDDFAAAAAAAABBBBRUZdloq0EEDFAAAAFFFHihfzjoz/XajtCCCCAAAAGFEJYcr7Vcy/IHFPAAAABBBCKKLOAAAAAAAAHIHLYfrzpsu6HHGIAAAAKKLSomj6ns4/Zdq2EFFGAAAAPONUWbt9Td4/MMMc
Legendary Perk|perk|AAAAAAAABAABAAAAAAAAAAAASQMZola1caVlAAAAEEDGrkY79yU/1rU/IIHMAAABZQJg3dG/lXJvDCCDAAAACCCDGGFHCCCDAAAAEEEFjgZyzwc/qmfzEEEFPPOZwmS/+zU/3sS/POMYEDCFhUJs5cE/nXJzFDCG
Lightning Breath|other|AAAAAAAAAAAAAAAAAAAAAAAADFFICFFJCHIPBBABAAABGJJMEGGMGIHVDDCGAAAAHLLVGIISEFFKCCBDAAAADDDFAAACAAAAAAAABBBCDFFJCFGLDLNZCBBDCCCFFIJMDEFNGGFYDDCGCDDEMONbILKTHJINCCBE
Lightning Flow|other|AAAAAAAABBBBCDDDAAAAAAAACDDDJORRFJKLAAAAAAAAHMPPJOSSEGIIAAAAAAAAKQTUNXaaFJLLBCDDAAAAAAAADFFGEHIIAAAAAAAAEFHHKQTUEIJJBBCCBCCCLRVWJOSSDGHHAAAAEGIIMUWXMUXYGKMNCEFF
Loadouts|other|AAAAAAAABBBBAAAAAAAAAAAASQKUeaSvZWOmCCBCCBBFiWM3fUL4bRL6NJFSAAADfXK0gXN0fUKyIGDJAAAABBABLJHOEEDEAAAADDBEieTmjdR1faQyJIFJPKFYlWN8bRL7cSL9SMHeJHCTodN4gXL3fUKwQMFT
Lucky Spins|other|AAAAAAAAABBBAAAAAAAAAAAAAAABUlkyZmZqABABBABCSMdqIQSYWgQqLMGOBBCDdWszOgipPaOfDDCDAAAAAAADFGGNCGDJAAAAAAAAABFKZxw4hzh3FFCGMGOQNJetFMNTPXNiTVIaNJPRfby4QjjqQfPkEFCH
Luminance|other|AAAAAAAAAAAAAAAAAAAAAAAADDCFDCBEKKHPLKHPBCCDSRNXOPMYefarHHGMAAAARQNWghepPQPYDEEIAAAAAAABAAAAAAAAAAAABBBBDCDGHFDIMMJSUTOdGGHJRPMYPQMZhiatIKJQAAABbbWiklftQROaGHHL
Luminosité Eternelle|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAGFEIFEDJAAAAAAAANMKRnjc2SRNdAAAACCBDVTNdSROYBBADAAABAAAAAAAACCCCAAAAAAAAAAAAAAAAGGEJHGFNAAAABBBCWURernf8WUQjAAAAGFEIaXRjQPMWAAABAAAD
Madara's Attire|other|AAAABBABCBACAAAAAAAAEBAFXKF8aBB4QBBrBAADAAAANFCzjBA/VDB3AAACAAAAKBAPZGD/LCBmAAAAEBBGJCBNHCBQBAACAAAAHCBZMDB/fAA/VCB4CAAMCBAOKAAyjCB/XDB7CBAKAAAARCBdZGD/NCBwAAAA
Mahoraga's Wheel|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAULBYAAAAAAAAJFBKYMBeTIBaRJBWRLBUAAAANFARQHATOHASFCAFAAAAAAAAAAAAAAAAAAAAEEBEAAAAgQCoAAAAEEAEVJBaSIBYWMBcQIBVWNBbDAAEKDAPPGATNGAQEBAF
Maid's Attire|other|AAAABBBBAAAAAAAAAAAAAAAARLHxKGDtJFDmBBAHAAAAGCBgWMF/TKE5CBBIAAAAIHFKkcT8ZTNtAAAACBBDKHEOCCBCAAAAAAAAFECMLGE/LGD4OJFzFDCQBBAGMGDsaOG/SJD7CBBNAAAASQNTmeW/gaT3AAAB
Maiden's Attire|other|CCBCHHHLCCDHAABCAAAAIHGJmhg/caa+YWWzEEEIEDDEbYVo4xq/rkf2FEEIAAAAIIHJqlduWTPaAAAAHHHMPOOXIIIUCCCHAAAATRPaoig/cZZ/cbb/KJJUGFFLcZXp4wp/umh5HGFMAAAARQOSjeZnXUQcAAAA
Maiden's Hat|other|AAAAAAAAHHHHAAAAAAAAAAAABBBB7757OONPAAAAEEEERRRR775/OQRZAAAAIIHIqqps876/ihhjAAAAAAAAAAAAWWWWBBBBAAAAAAAALLLL/+8/TTSUAAAAHHHHaaZb775/OQScAAAATTSU00z4997/mlknAAAA
Marleyan Patch|other|AAAAAAAAAAAAAAAAAAAACCBCFEDFAAAADDCDDCCDURDV9wK/5rU+8uK/TKCaLJCMhcFmdVKogaGmLIBPAAAAAAAAAAAAAAAAAAAAHGFIMKHMKJGKMKHMFEDHogCp+yF/4qW/9wF/hVBoVSEYhcFqgXKvhcFrRNCY
Mask of The Devil|other|DCBEBBBCAAAAAAAADDCEBBACPMIXAAAAPNKTDCCFAAAAJFCUiIGzOIFfAAAAAAAANGEQaHE4NHEdAAAAGFDJAAAAAAAAAAAAHGFJEDCGROJaAAABTRNYDDCFAAAASHDfoJG9RIFmAAAAAAAAVJFecDB+RIFjAAAA
Matrix|other|AAAAAAAAAAAAAAAAAAAAAAAAAAABCFDJFJEKBCBCAAAADFCNIaTzPja5EJGJAAAABCBQFVOuGQNzBCBMAAAAAAAAAAAAAAAAAAAAAAAABCBEDHELHPHTCDDDBBACFOIaHUP3NeY8IRMRBBBBBHFhFQKxHPM1CECY
Mechanitor|other|AAAAAAAAAAAABBBBAAAACCBCCCCDAAAADDCDCCCDBBBBEFFGPSPUIJILAAAAAAAACCCDOQNSHJIKBBBBAAAAAAAAABBBEDDEDDDEDDCDCCCCAAAAAAAAEEEFBBBCKNMORTQVLOMPAAAAAAAAHJILSUQXJMLNAAAA
Memory Bag|other|AAAAAAAABBBBAAAAAAAAAAAASQKVhbT0eaRqCCBCCBBFXPIuiVM9YRK3NJFSAAADdUJycRL8fTLzIGDJAAAABBABLJHOEEDEAAAADDBEidTpgZR5jdS3JIFJPKFYYQJtjUM+aSM1SLHeJHCTiXM4bRM8eRJ0QMFT
Memory Scroll|other|AAAAAAAAAAAACCCCCCBCAAAAAAAABBBBfbVmJGDPAAAAAAAAaSNiPKGYAAAAAAAAcaVhMIFXAAAAAAAAAAAAAAAAAAAADDDDJJGKAAAAAAAACCCCnjavKGCTAAAABBBBeSMoKGCUAAAAEEEEmibuIFCTAAAAAAAA
Midnight Mask|other|AAAAAAAAAAAAAAAAAAAACBAEECAJAAAAAAAGAAAHDBAIHCAcICArBAAeAAAOAAACJCAgLEAhCAAiAAAEAAAAAAAAAAAAAAAAAAAAGDANEBAKAAAABBALAAAODBALFBAbICAzAAAaAAAMCAALNDArLEBiBAAsAAAJ
Miku's Attire|other|AAAAAAAALLLMCCCCAAAADCBGIDByx2x/hfcuAAAFCCCGFFEpktr/bfd4AAAIAAAAAAABCHG2CGGkAAAAAAACCCBDWYWZLLKLAAAAFCBZQMK/w2y/urn6BAAODCCNLQOrjsq/gmk8BCCPAAAACAAJCDCzABBnAAAA
Military's Attire|other|AAAAECBIBBBBAAAAAAAAAAAAGCAyNID9IECvAAAIAAAACBAfFCA/CBA6AAAIAAAAAAAAGBA9BAAsAAAACBAEFCBVIGDOCCBFAAAACBALEBA/KEB/JEB9BAARBAAHDBAoHCB/DBA6AAANAAAAECAHCAA/BAA0AAAA
Moai|other|AAAAAAAABBABAAAAAAAAAAAARLHWobQ/OJFkAAAAAAAAWOHhfTL/QLHxAAAAAAAATMGfeRJ/MHEyAAAAAAAAFFDFKHEOEDCFAAAAAAAAiWNtkWN/TMHyAAAAAAAAfTKyTKF/MIF1AAAAAAAAeTLucPI/PJF6AAAA
Monarch's Aura|other|AAAAAAAAAAAAAAABAAAAAAAAAABGGAJNCBGTBACDAAAABACQQAalHAMWAABDAAAADAIUEBLhEALaAAABAAAAAAAAAAAAAAABAAAAAAADBABIKAQWDBIbBACEAAAEBADQSAcoIAOYAABDBADGGANdCBJkEAMeAAAD
Monk's Attire|other|AAAAAAAAFDBIBBACAAAACBADHCAZMFC3FBAdBAADGCALGBA/OFB/JCA/AAANBAACQICgeKB/ZHB6BAACAAAAAAAAJFCUBBAEAAAAFCAPLEBmQGC+IDBnCBAGHCAdGBA/MEB/HCA/BAAYAAADZMDocIA/ZHB+CBAF
Mouth Guard|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAASQDUTQDWWSDXHHBHAAAAKJBYMKBZMLBZEEALAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGGBGYXFZXVEZZXEZLLCLCCAJIGAbIGAZIGAZFEAO
Mushroom Cloud|other|AAAAFFFFNNNNIIIIAAAALLKL6616//7/++6+MMLMCCCCaaRa66x6fgagEEDECCCCTTTTzzwzaaYaBBBBCCCCVVUVaaaaXXWXCCCCiifi//3///6///6/abYbDDCDbbTb6616bbXbEEEEFFFFQQQQzzuzYYXYBBBB
Mushroom Hat|other|AAAAAAAAAAAAAAAAAAAAAAAATOKUgTOgYMIaAAAAHCBJgMHxcIFyZECyEBAOAAAAAAACAAAEAAACAAAAAAAAAAAAAAAAAAAAAAAAECBEmdVotZStlRLpCBBCQECZaHDzWEByVBA0JBBZAAAAAAACAAAJAAAFAAAA
Muzan's Fedora|other|AAAAAAAAEEEEBBABAAAAAAAARRRR9989bbacAAAAAAAAIIIaMML/KKKmAAAAHHHHhhhtlll/jjj0JJJJAAAAGGGGSSSSGGGGAAAAAAAAhhhh/+9/jjhkAAAAAAAAHGGrBAA/GGFvAAAAOOOOkkj4lll/kkk5MMMM
Mythic Perk|perk|AAAAAAAAAAAAAAAAAAAAAAAAPHITgNPnQGHUAAAABAABfJJoxLK/mJJ2GEEHFDDFiPNoyNM/sPO5GEEHAAAAAAAAEDEFAAAAAAAAGDEIWJLerPQzbKMjBABBGDDIqJJ4yOL/qHH8JEFLOIIPsRP1xMK/tNM7MHGO
Mythic Vessel|other|AAAABAABBAABAAAAAAAAAAAAPEDTYIFlGCCKEBAEAAAAPFESvVS/pRN2ECBFAAAAHEDHufZ2WMKXAAAAAAAAHBBIEBBFAAAAAAAABAABeJImeLIrJCCQHCBIAAAAXKHcsTR/xUO7IDDJAAAAOKIOwfZ4bQNcAAAA
Naruto's Attire|other|AAAACBACAAAAAAAAAAAABBABrJC7bGB4fICsCAADBBACTICurSC/iHB6AAADAAAAXKBixWH/rMB5AAAAFCAGMCAOFBAMAAABAAAAOCAVnEB/eHB/pMC6IBALDBANcJC0rPC/pKB7BAAKAAAAmPC0yXH/wPB/BAAF
Nel's Broken Horn|other|AAAAAAAALLLLCCCCAAAABBBBljgr5428usnzEEDEKKKK752/4426863/QPNSSSRS750/rrntWUQZYYXZAAAAKJJKXXWZNNMNAAAAPPOPyvr8876+1ys8MMKOcaXe765/3204762/aYVdjigm+95/rqltUSPYgfdh
Nichirin Cleaver|other|CBACBBABAAAAAAAAAAAABAACJFBZGDANAAAAAAAAAAAAAAAADBAbHDANAAAAAAAAAAAAAAACHBAdAAAAFDBHDCADAAAAAAAAAAAAAAACIEAhKFASAAAAAAAAAAAAAAAACAAbLFASAAAAAAAAAAAAAAABIBAmAAAA
Nichirin Katana|other|BBACAAABAAAAAAAAAAAAAAABCBAKAAACAAAAAAAAAAAAAAAAAAAMAAACAAAAAAAAAAAAAAAABBAUAAAACBAFAAAAAAAAAAAAAAAAAAABBAANAAACAAAAAAAAAAAAAAAAAAAOAAACAAAAAAAAAAAAAAAADBAaAAAA
Nightfall|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAEFEGUDEDRAAABAAABKHLhQMUpMNQrAAACAAAAIJLbRNX4TVbqAAABAAAAAAAAAAAAAAADAAAAAAABBBBLHGJZGHHXAAACAAAGTNVzQMSjLLOrBBAGAAAAPSWsRLX5VYeqBBBD
Nine Tail's Attire|other|AAAAAAAABBABAAAAAAAAIIBIyyH5nlH1liHxKKBOJJBJxxJx76J/42I+VVDVAAAAaaDg/+G/76H8SSCSEEAEKKBKHGAKDCAEAAABaaDd32K/wuL/xtL9XXDZSSCS22I298H/75H/edFeHHBIjjEt/+H/+8I+aaCa
Ninja War's Attire|other|AAAAAAAACCBCAAAAAAAAAAAARJD5YUE3QMDsAAABBBACGDBoVPE/MIB0AAADAAAAECBJYPI/FCBhAAAACBAFHFCNHGDPCCBDAAAAFCAVOIC/ZVD/WSF5BBAJDCANHEBrUPE/QMD1BAAKAAAAKHEVVPJ/HDAmAAAA
Ninja's Attire|other|AAAAAAAAAAAAAAAAAAAAAAAACBAKMJJxFDEcAAAAAAAAIFDeUPP8OKKyCBBFAAAAAAAAWSS6KIJnAAAAAAAAAAAAFEDKBBACAAAACCBECBATQLN/HFHuAAAAEDCFLHFlVRR/PLL5ECBNAAAABBBBVRS/NLMxAAAA
Obito's Mask|other|AAAAAAAAAAAAAAAAAAAAAAAARLBRweDyZLBZAAAAAAAArTCt0RB/xGB2AAAAAAAAgHBj1JB/jBAvAAAAAAAAAAAACCACAAAAAAAAAAAAobDo9jD/oQBoAAAAHDBJ5XC/1QB/4EB/AAABBAABxJB32KB/qCA5AAAA
Offense Fragment|other|AAAAAAAAAAAAAAAAAAAAAAAADBBDFDCGSJITAAAAAAAAVJIYnJJ3uUSxCBBCCBBClIKxtII/ZNMaAAAAAAAAAAAAAAAACBBCAAAAAAAAHDCIHDDHbNMdAAAACAACfMLkpII8yVU3HDDHLDEOtIL9sHH/aPNcAAAA
Onikiri Blade|other|AAAAAAAAAAAAAAAAAAAAEDDEUPLbFFEFAAAAAAAAAAAABAADQMJZCCBCAAAAAAAAAAAACBAHNJFcBBAEAAAAAAAAAAAAAAAAAAAALKIMaTOkGGGGAAAAAAAAAAAABAADRLHdBBBBAAAAAAAAAAAACBAHPLGeDCBH
Onikiri Gear|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAABBBCAAAAAAAAAAAAQNLdaVQzIGFYAAAAAAAADBBMHFDOFDCNAAABAAAAAAAAAAAAAAAAAAAAAAAABBBCDDCGAAAAAAAABAADeZVzcXT5MJHhBAADBAACFDCLFECLFCBMBBAE
Onikiri Sheath|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAOMJXQMIrTPLwAAAFAAAAZVPiNKGaIGEQAAABAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAHHFHTPLhRMH1cXS7CAAPONKOYSLnMJGbIGFNAAAB
Onikiri Spear Equipment|other|AAAAAAAAAAAAAAAAAAAAAAABEDChBAAHDDCEAAAAAAAACBBYHFDvIECdAAAAAAAAEDCFOIFueWP6DCCDAAAAAAABAAAAAAAAAAAACBBLGECzAAAHGFDGAAAAAAABDCBkHED3GDBhAAACAAAAIGFMOIFrgWO/FFEI
Onikiri Spear Gear|other|AAAAAAAAAAAAAAAAAAAAAAAACBBEQQQVJIISAAAAAAAALIGWyuq/cYUpAAAAAAAALIFZndU2VQMiAAAAAAAAAAAAAAAACCCCAAAAAAAADCCKddcgLJJVAAAABBABXRMsxtp/eYTwAAAAAAAARLGmodU5ZTOrAAAA
Onikiri|other|AAAAAAAABBACAAAAAAAAAAAAAAABLGDqFDBeFDBNEEEEJJIQOKJ/USQyAAACZZYZ971/fbX/TPM/EDCFAAAAAAAACBBIAAABAAAAAAAABAAHPJF3GECtHECVGGGGKJIcJHG/XWV1BBBBqqnq871/hdZ/UPM/KJHP
Onyx Blade|other|CCBCBBABAAAAAAAAAAAACAAFKGCXAAAAAAAAAAAAAAAABAAHECAUAAAAAAAAAAAAAAAACBAJFCAeBAABECBHAAAAAAAAAAAAAAAADBBKKGCZAAAAAAAAAAAAAAAABAAIIFBZAAAAAAAAAAAAAAAABAAIGDAiBAAE
Onyx Gear|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJFCcYRMvKHEVAAAAAAAACBAKFBAOBAAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEVNIwbUN2OKGbBAABAAACFBALFBALBAAOAAAD
Onyx Sheath|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABPKDaVOGvNHBwBAAEAAACICAqMEAgFCBWAAADAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAABAAAAIFCKWOGlWOH4SKC5BAAOFCASICAsPGBhHDBXAAAE
Pajama Hat|other|AAAAAAAAAAAAAAAAAAAAAAAAUMGZufSvVKFXAAAAAAAAjaSyiaS8YPJ7DCBJDCCDOMKXAAAAAAAAAAAAAAAAAAAABBABAAAAAAAAECBFoaPy7pZ9hQJkBAACKFDSrka8cUO+UNI9HEDUMLKTHGFKAAAAAAAAAAAA
Pajama's Attire|other|AAAABBABAAAAAAAAAAAAAAAAYFCwPCBuPCBmCAAHAAAAGBAVbHD8VEC0BAAGAAAAAAAAZFC1NBAfAAAACBADGCBOGDCHAAAAAAAAHBAKVBA/WCB7SCB1GBAQBAADHBAZjKF/VEC2CAAIAAAAAAAAYDB/OBAvAAAA
Permafrost|other|AAAAAAAAAAAAAABBAAAAAAAAEKOOFNTTDKRRAAABAAAACJQRMcjjFPWXBCEEABCCGTbbHVeeFPVWAAAAAAAAAAAAABDDBCEFAABBABCDLXeeFOUUEMUUABCCABCCENVWNelmFQXYCFIICGJJJYghHVeeGSaaAAAA
Phantasmal|other|AAAAAAAABBBCAAAAAAAAAAAACEGJJNQVLNPSBBCDAAAAFHILSbhvJPUeAAAACDEEGIKNJQVhGMQZCCCDAAAAAAABCDEFAAABAAABBBBCCFIOMRVdKPSZCDEGAAAALNQVScjxNUYhAABBGHIKGIKOKRXkFKOWCDEG
Philosopher's Energy|other|AAAAAAAAAAAABAABAAAAAAAACAACFBBGLCCOBAABAAAAFBBGPBBSSEEWEBBFAAAAKBBMVCDZPEESAAAAAAAAAAAAAAAAAAAAAAAAAAAAEBBFFAAGPDDSDAAEAAAAKBBMNBBQWJJZICCKBAABPBBUaDDfOBBRAAAB
Phoenix Blade|other|DDBDAAAAAAAAAAAAAAAAIHDIYXGYAAAAAAAAAAAAAAAAIHCIVTDVAAAAAAAAAAAAAAAAIGBIZXFcBBACJJDJAAAAAAAAAAAAAAAAMMEMXWFXAAAAAAAAAAAAAAAAJICJbZFbAAAAAAAAAAAAAAAAHFBHcZGeFFAG
Phoenix Gear|other|AAAABBABHFBHFDAFAAAAAAAAseNv3pX8fYJfAAAAHGBI0WF+oPD5kbHpJCBLMJCNYSIbXTGZaVHhLCAQAAAALICLSMETOKCOAAAAQMFQ7pV/2oV+nfNnAAAAWMCb0UE9jIB3pcFyMDBOUPFWaVHbXTFZcWFhQEBZ
Phoenix ODM Set|other|CCBDAAAAAAAAAAAADCBDHGDHYWHaAAAASQEUKJELAAAAHHDIheGlNLDOAAAABBACdPEmxdO9pdMzCBAEJIDJAAAAAAAAAAAAIIDJMLENYVGbAAAAVUGXMKEMAAAAIHDJojIsLJENAAAAGFBInTHwxdS/0jQ7GEBI
Phoenix Sheath|other|AAAAAAAAAAAACCBCAAAAAAAAUUHVjZIjuiHuMMBMMLCN5qG66oE/7sF/ZNBZTOBUycD/rTC1nWEqHDAHAAAAAAAAAAAAHHCHAAAADDCEnlLnuhKv5pI5ZYCZhXEi6rG+8tE/2lE/kSCkjbCnwXC/rUC5tdGwKFBK
Phoenix Spear Equipment|other|AAAADCADAAAAAAAAAAAAHFBIoMEwKJEKAAAAAAAAAAAAVRIWzyp1JHGKAAAAAAAAAAAAfaYitjW1HHEHFEBFJEBLAAAAAAAAAAAAVHCZqQGxNNJNAAAAAAAAAAABifUi20t5MJIOAAAAAAAAAAAAhcZlwkY5LLGL
Phoenix Spear Gear|other|AAAAAAAAJHCJAAAAAAAADDBDpcMqycN5mZMqJFCKJIDJ1eK/xfK/uYI/PJCTBBABVICjzfO3UEBlFECFAAAAAAAAYTJYBAABAAAAYRKYwcJ04hO/tdMzXRKYbSHcrTE/4kJ/qWF/ZSHcLFCOTEBm+oW+TGBlLFCO
Phoenix TS Set|other|BBABDCADAAAAAAAADCADECAGeLEnRNGTUJDdICAMAAAApXGswUH/0kP+CCBDAAAAdRHpwbK3hSH2AAAAIFBKCAACAAAAAAAAKGBMKBAPjTIsZUJbhVJmKBAQFEBH5fK/uWH/0aI/LKDNBBBDoWI62iN8mRH8FFCF
Photon|other|AAAAAAAAAAAAAAAAAAAAABBBBBDEAABBAABBABBBAAAABBEFABCDBBDDAAAAAAAABBDEAABCABCCAAAAAAAAAAAAAAAAAABBAAAAAAAABBFHABCCBBCCBBBBAABCBBFGBBEEBBDEAAAAAAAABCFGBBDECCFGAAAA
Pink Hearts|other|AAAAAAAABABBBABBAAAAAAAAGDFGCACCDBDDBAABAAAABABBMILNFDFGAAAABABBCBCCBABBGEGHAAAAAAAAAAAABABBDBDDBABBAAAAHDGHECEFCBCCBABBCBCCBABBMILNHDGHAAAAAAAAFCFFAAAAGEGHAAAA
Pirate's Attire|other|BAABGCBHFFEGAAAAAAAADBAEOAA/vgb/YPMxBAAICBAFIBBqTFE/KCB6CAAIAAAALAAQRED/LFD3AAAAEBAJICBSPMKUEEDGAAAAGAAXRBA/ocX/cOL9DAAREBBNNECrMDC/NDC/CAANAAAAWAAfOGE/MFD/BAAC
Pirate's Hat|other|AAAAAAAAAAAAAAAAAAAAAAAACBBFPGBmQNKjBAADAAAAGDBSWIB/OJG7FCAWECBJVMGxQFC/DBA8AAAHAAAAAAAAAAAAAAAAAAAAAAAAHEBQWJC0SOKwIHEMAAAALFBgYIB/MIF9HDBcKHDVUKE4OFC/CBA/BBAP
Pixel Flames|other|AAAAAAAAAAAAAAAAAAAAFBAGVNAbbNAgYQBfFCAGBAABkdDroSAwthD2RJAUAAAAcTBilVCtcPAhCBADAAAAAAAAAAAACCADBBABOGAReTBlmUAtbQBiOJBRHFAJumF3lNAtvjC4bRBgAAAAqfCykTCsbNAgEBAF
Plague Doctor's Mask|other|AAAAAAAADBAMBAACAAAAAAAGFDBrOHC/ECA0AAAKAAADMHElkWM/LHFyAAAFAAAAEBARcNE8CAAdAAAAAAAACBAJDBAZBBALAAAABAAXKFC6PIC/GDB8AAAWAAAEWOIvnZN/MIG1AAAEAAAAJDAeeOF/CAAlAAAA
Plucked Wings|other|AAAAAAAABBBBAAAAAAAAAAAABBABBBABAAAABBBBAAAAEEDEEEDECCBCEEDEDDCDBBABGGFGEEEEBBBBAAAAAAAABBBCAAAAAAAABBBBBBBBBBABAAAABBBBAAAAEEDEEEDEEEDEFFFFCCCDAAAAIIHJCCCCDDDD
Pointy Candy Cane Blades|other|AAAAAAAAAAAAHGEHAAAAAAAAAAAAAAAAXSMgDCBGAAAAAAAAMLJNRNJVAAAAAAAAGFDHRQNSAAAAAAAAAAAAAAAAAAAANKITDCBEAAAAAAAAAAAAQNJWKGEPAAAAAAAAOMJPTOKXAAAAAAAAMKINVTPVAAAAAAAA
Power Scouter|other|AAAAAAAAAAAADDDDAAAAAGAJBZBmBYBmhna0VUTWAKAQBqB/EqB/hra/VTRZAKAQBqB/TvC/enW8QOMXAAAAAAAAAAAAJJHKGGGGBTAcBhByBhBzgoY5edahBYBkBqB/EqB/hra/dcYjBXBkDqB/axC/gqZ+WURg
Priest's Attire|other|AAAABAABAAABAAAAAAAAAAAAFCCxCBB8CBAwAAAHAAAACAAmCAA/CAA4AAAHAAAAFBCXFAB/EAB3AAAABAADBBANBBAOAAADAAAACBBNCBB/CBA/DBB9BAARBAAKCAAwCAA/CAA6AAANAAAAGBClEAB/EAB+AAAD
Primera's Attire|other|AAAADDDDCCCCAAAAAAAAAAAAqmgylfX3gcWrFFEHAAAAebVridX/nhZ9IHGKAAAAHHFUcYT/YVQwAAAAEEDEPOLQMLJOAAABAAAAKJHLtnf/rkc8qkc6NLJRGFEJdZT4bVP/mgZ/LKIRAAAAPNLkaWS/cZT7AAAA
Primordial One|other|DDDDBBBBAAAAAAAADDDDTTTTPPPPWWWWOOOOUUUURRRRDDDDhhhhRRRRQQQQEEEEOOOOPPPPFFFFJJJJMMMMFFFFAAAAEEEEMMMMTTTTPPPPbbbbPPPPTTTTRRRRKKKKZZZZVVVVRRRRNNNNNNNNRRRRCCCCNNNN
Pulsar Blade|other|AAAAAAAAAAAAAAAAAAAAAAAASSTUAAAAAAAAAAAAAAAACCCCSSSTAAAAAAAAAAAAAAAAFFFFMJJbAAAABBBBAAAAAAAAAAAAAAAAGGGGffghAAAAAAAAAAAAAAAADDDDVVVWAAAAAAAAAAAAAAAADDDDPLLkBBAC
Pulsar Gear|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAALKJZgdawMKJZAAAAAAAABBAJMLKPEDDOBAACAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABZVTwmjf5QOMgBBACAAACGFFKJJIMCBBOAAAE
Pulsar Sheath|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJGFVZPKqXJFsAAAAAAAAHCClJEBcEBAJAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACBBGQKHigTNyeNI3DBBGCABMICBwKFCaDBAHAAAA
Pulsar Spear Equipment|other|AAAACCBDAAAAAAAAAAAADDCIUOKuFEEIAAAAAAAAAAAAKIHWdYY0GFFJAAAAAAAAAAAAQMMdWQP1DBCGCCBEFEDKAAAAAAAAAAAAKHFZWQMvHHGKAAAAAAAAAAAAQONdlgf3IGGMAAAAAAAAAAAAUPOhZUR5EDDI
Pulsar Spear Gear|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAACCCFAAAAAAAAAAAAMJIWTMLzWTSlAAAAAAAAECCVOJGxLHGjAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGDFNAAAAAAAAAAAAbTTtUOL6bVTxCBBDAAAAHEElUNJ4HDDqBABD
Pumpkins|other|AAAAAAAAAAABFDCMAAAAAAAARLBWZMCtWKD5AAAEKEBPzgI/2hJ/2bK/ODAVKDAToYM/0pX/yjW/REBcAAAAAAAABBADLGDbCBAFFDAHiWCqhRD4VJC4DBAObMBkxiO/1fI/0dM/ZGBjTFBmyjT/xkQ/1mY/ZHBp
Quincy Hat|other|AAAAAAAAAAAAAAAAAAAAAAAACCCCZWScHGFIAAAAAAAAZZWatjX/bVRwAAAAGGFIfcYmeaWpgdZrIHHLAAAAAAAAAAAAAAAAAAAAAAAAIIHImiaqMKIPAAAAAAAAvtovpdS/fYU9AAAAQPNTmjdwjfavkhcyNMLS
Quincy's Attire|other|AAAAEEEEAAAAAAAAAAAAAAAAlhbylhb6eaWuFEEHAAAAZQNoskd/tkc7GEEJAAAABBABndXvbWRiAAAAEEDEQPNRJJINBBAEAAAAJIHMmga/tng/ojc7MKIRFEDHfWSyrle/rjc9LHGRAAAADDDDkZUwgXTnAAAA
Rabbit Foot Necklace|other|AAAAAAAAAAAAAAAAAAAAAAABAAACAAABAAABAAABAAAAAAAAAAACCBBGAAAAAAAAAAAAAAAAQNIWAAAAAAAAAAAAAAAAAAAAAAAAAAACAAADAAADAAABAAACAAAAAAAAAAACCBAHAAABAAAAAAAAAAAAWSMeAAAA
Radiant Headband|other|AAAAAAAAAAAAAAAAAAAAAAAAKKKKBBBBJJJJAAAAFFFFiiiiggggiiiiGGGGDDDDOOOODDDDOOOOEEEEAAAAAAAAAAAAAAAAAAAAAAAATTTTBBBBRRRRAAAANNNNnnnnffffhhhhLLLLGGGGHHHHAAAAKKKKEEEE
Rare Perk|perk|AAAAAAAABBBCAAAAAAAAAAAACCCFRZdpGGGJAAAABBCETZesRgo/Udk0CDEHAAAAOQRZWjp9UYZkAAABAAAAAAAACEEHAAAAAAAAAAAAGGGOVhn3KKLPAAAAGIKPXgm5Oen/Vgn7EIKPAAABUXXoUho/YcdsAAAB
Recon Visor|other|AAAAAAAAAAAAAAAAAAAAAAAAGFDHMKHNHFDLAAAABBABlbS5jYO/jXP/FCBJAAAALHEfKGDmGDBmCBADAAAAAAAAAAAAAAAAAAAABBABPMIUWSMZNKHWBBABLIFUpeW/dTK/nZQ/KGEVEDCGKHErNHDnGDBtDCBH
Regiment Cloak (Black)|other|AAAAAAAADCBEBBADAAAAAAAAAAABKGCoCBBbAAAABAAJECB8BAA/AAA+AAAVAAALAAAzBAAkAAAeAAAJAAAAAAAAHECMBBAHAAAABBACECBMGDByBAAkAAABBAAdAAA/BAA/AAA/AAAgAAAeAAA4BAAmAAAhAAAL
Regiment Cloak (Green)|other|AAAAAAAACEDFBCBDAAAAAAAABBBCGMJpBCCbAAAABCBJCFE9BCB/ABA+AAAUBCBKABBzABBjABAdAAAIAAAAAAAAEHGMBCBHAAAABCBCCEDMEJHyBCBlAAABBDCdAAA/BCB/AAA/AAAgBCCdAAA1ABBjABAfAAAK
Rengoku's Attire|other|AAAAIIHICCCCAAAAAAAACCCChdZ9hdY8YURuFFEIAAAASRMmYVQ/UQK9BBBGAAAAXECYOJE/NFDxEAAEIIIIVTRWKJHOBBBCAAAAKJHVYVS/cYU/faV9KJHSBBBIcbTxROL/UQK/EECNBAABoECrDBA/FDCyKAAL
Rifle|artifact|BBBCAAAAAAAAAAAAAAAABBADECBPBBABAAAAAAAAAAAAAAACFBBYBAADAAAAAAAAAAAAAAAHECBZAAAACCBFAAAAAAAAAAAAAAAABBBFECBUBBABAAAAAAAAAAAAAAACFBBeBAADAAAAAAAAAAAAAAAFFCBcBAAB
Rin's Attire|other|DAAEJBBKBAABAAAAAAAAPBBUpAA/tDC+mBBzMAAQLAANdCBtkBA/jBA8MAARAAAACBAGCAA4AAAuAAAAPDDRRBBWKAAOCAAFAAAAfBBopAA/vCC/uBB/bBBkSAAXhDByhBA/hBA/SAAZAAAABBALBAA5AAA2AAAA
Ring|artifact|AAAAAAAAAAAAAAAAAAAAAAAACCCDRNKbHFEJAAAAAAAAOKHXMKJQVPMhAAAAAAAAIGFNlfa1MJHWAAAAAAAAAAAAAAAAAAAAAAAAAAAAIGFKWRNiMJHQAAAAAAAAaTQmDDCDaTPqAAAAAAAAPMJYqjf8PLJbAAAA
Riptide|other|AAAAAAAAABBBAABBAAAAAAAABEKKBJRSCOZZAAAAAAAABJSTCNZZBMWXABDDAABBBKTTBQefBCFGAAABAAAAABCCACDEBCEFAABBABCCCHQRBLTUBQccACEEABDEBLXYCNZaBPZZBDHHBCFGBQcdBRefBCFGAABB
Rock Lee's Attire|other|AAAAAAAAAAAAAAAAAAAAAAAAING2CEB0CFCpAAABAAAAnkfxTOI/YUP4BBBCAAAAEECFdXO/KHBhAAAABCBEEGDMCCBKAAAAAAAAGHEVIKG/ACA/CGC3BBBJONLRjfZ1WQJ/dYS6HHGKAAAAJKGOcYP/HDAmAAAA
Rose Petal|other|AAAAAAAAAAAAAAAAAAAAAAAACBCDDBDEDBDDAAABAAAABABBIEIJCBCDAAAADCDDLFLNDBDEBABBAAAAAAAAAAAAAAAAAAAAAAAACBCCBABBDBDDEBEEBABBAAAADBDDLFKLCBCCCBCCGDGHJEJKBABCAAAABABB
Rotting|other|AAAAAAABAAAAAAAAAAAAAAAAAAACAAADAAACAAAAAAAAAAACAAADAAABAAAAAAABAAACAAACAAAEAAABAAAAAAABAAABAAABAAAAAAACAAADAAADAAACAAAAAAAAAAADAAACAAABAAABAAAAAAADAAADAAAEAAAA
Rudolph Headband|other|BAACAAAAAAAAAAAACAACLBANqDBuAAAAlDBmQBARBBABeEBiBBACcFBhCBADAAABJEAWFDBFKFATBAADJCBJDBAEAAAADBADIBAIaCBbtDBvAAAAsDBtXBAZGDBHeEBjEDAGdFBjFCAGCAAFGCASBAABGCAQCAAF
Saber [Alter]'s Attire|other|AAADCBBJAAAAAAAAAAAAECCPKEF/SKN8KGJwBABQCACNJEI3fQY/XKS/CBCWAAAAUJKlVHH/NDE/DABNDBBNFCCUIFGNCBCEAAAAGCEjKDG/NIM/OIN+FCCjDACcRLN6hQY/bNW/ECEjCBBCbLN1RFG/NDD/FBBY
Saber's Attire|other|AAAACCCEAAAAAAAAAAAAAAAAFIK0LFF0GFGqABBIAAAAKFEzVLL/SKK9CBBKAAAAMKIUkXX/eVV8AAAABCCGEHHOCBAIBAACAAAABBBPDEG/NGF/KHH4BCDUFCBROGF+XNN/XON/DBBRAAAAZRNinYY/fVY/DCCH
Saitama's Attire|other|AAAAKKEKCCCCAAAAAAAAAAAAzmF6wkN5qgMxGEAIAAAAcMF3wmE/qaC6GDAKAAABomjz4rE/rfN0BBBBIIBIWTIYHGFJAAAAAAAAUQCV1mE/1lI/zlK/RNBUHAARXKG9ukD/qdC8HCASKKJM1yl/1mD/zmM9FFEF
Samehada|other|AAAABBBGAAAAAAAAAAAADCCIgXV6LJIQAAAAAAAAAAAAPLKh41v7POMPAAAAAAAAAAAAcZWmdZUnAAAADCCKHGFMAAAAAAAAAAAANJIbhYV9RPNXAAAAAAAABAACaWTs85y+TSQUAAAAAAAAAAABfcYpjfawAAAA
Sand Jar|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAASRLSxteyGECIAAAAiici3oZ7cQE4EDBGAAAAzsZ4sgN/LHCUAAAAAAAAAAAAAAAADDCDAAAAAAAAAAAAbXPb93k/RNGUIIHI21r26pa/XLC6GEBLSRKS6xb/sfM/NICWAAAA
Santa Hat|other|AAAAAAAAAAAAAAAAAAAAAAAACAACXECYDBADAAAAFEDFaJGj8GC/lCBrAAAACBBEfXSspaV9jYT5HFEMAAAAAAAAAAAAAAAAAAAAAAAAIBBJkHEkHBBHAAAAOMJPhGEu8EB/tCB2AAABHFEPtle7uke/oga/PMJY
Santa Sack|other|AAAAAAAAAAAAAAAAAAAAEAAESAAWlAAnYAAYAAAACAACCAADxAA35AA+HAAIAAAAAAAAlAAvjAA/KAANAAAAAAAAAAAAAAAAAAAALAAOXAAfzAA2pAAqAAAAAAAAAAAA4AA/6AA/RAATAAAAAAAArAA2iAA/RAAZ
Santa's Attire|other|AAAABBABAAAAAAAAAAAAAAAAcDCwmQM5YEDqBAACBAABgWRriRM/hSN6ECCGAAAAAAAApNK/TEDmAAAACBADKCBNKFEMCBBDAAAAKDCQgCB/mOK/gDD3GAALMKIPkaUtbPL/cRN5KHGNAAAALDCMnKI/ZIGpAAAA
Sasuke's Attire|other|AAAABBBBAAAAAAAAAAAABBBB42z6VUSXecagBBBBFFFFrnkzhZd5keg5EEDFAAAAHFGKUMR/GEGkAAAAFFFFNMMNCCCCAAAAAAAAVVUW750/YXVaqoltJIIKONMTlih0dVa8aVZ5LKJOAAAALILXcSW/GEHqAAAA
Scarf|artifact|AAAAAAAAAAAAAAAAAAAAAAAANCAQcBAvQBAZAAAAAAAAAAAAfAAoAAAAAAAAAAAAAAAAfAAtAAAAAAAAAAAAKBAKJAAMJAALAAAAAAAAQBATiAA7NBAVAAAAAAAAAAAAqAA2AAAAAAAAAAAAAAAAiAAyAAAAAAAA
Scathach's Attire|other|AAAAAAAADCBIAAACAAAAAAAAMHGvLGF+JFEwAAAIAAAAFBAsJCC/HBB8BAAKAAAABAAGHBB/CBApAAAAAAACKJINHFEWAAAGAAAABAALHED/GBB/MFE9DCCRBAAJCAA4MDD/ICC9BAARAAAACAATFBB/CBAwAAAA
Scorched Cloak|artifact|AAAAHFCKBBACBBAHAAAAAAAAFCAcGDBrEBAhAAAAAAAAFDCYgZV7SJDqAAAAAAAACBAdMIF6JCAuAAAADCBELHDXBAAEBAAPBBADAAAADBAgFDC1GCArAAAAAAAAIGFpnga+VKDyAAAAAAAACBBsLHE2KBA2AAAA
Scout Fashion [2]|other|AAAAHHGHAAAAAAAAAAAABAAEsmZ6gaQ4dYQwIHELAAAAfZP5JBA/GAA/GFDRAAAAeWL5KCB/RGB/KHDTFFEFVVRVLLKLBBBBAAAAVTMYneO/eXL/kdT/TQJaUTMVVOI/KBA/EAA/KIFeTQIVWNG/JAA/OEB/OKEe
Scout Fashion|other|AAAAAAAAAAAAAAAAAAAAAAACLIGcJGFYIGEOCCBCAAACMGD7DBB/HEC/CBBPBAACLFC7BAA2BAAwAAAKAAAAAAAAAAAAAAAAAAAAIGEPLHEpNJGiNKHYDDCHHEBVIDB/AAA/DCB/DCBcEBAVFBA/CBA+BAAzCBAV
Seraphic|other|AAAAAAAAAAAACAACAAAAAAAABAABEDEGHFDIAAAAAAAACBCEGFCIEDCEBBBBAAAAAAAAEFEHGJNPAABBAAAAAAAAAAAADBADAAAAAAABABBCHFFKIHFJAAAAAAAACCCEGFDICBBCEEDEAAAAAAAABDBEJNQTBBCC
Serum Bag|other|AAAAAAAABBBBAAAAAAAAAAAATQKWfZS0dZQrCCBCCBBFVNGoeUL6QLGxNJFSAAADbSIuaNI7cRJxIGDJAAAABBABLJHOEEDEAAAADDBEidTqdXP5hcS4JIFJPKFYVOIkjYM8UNHuSLHeJHCTeVLyeQJ7eRJxQMFT
Serum|serum|AAACAAABAAAAAAAAAAAAAAACAAATJJJNAAAAAAAAAAAAAAALmmmyIIIJAAAAAAAAAAAAOOOUAAAQAAAAAAAHAAAAAAAAAAAAAAAAAAAEAAAeRRRVBBBBAAAAAAAACCCNlll0IIIJAAAAAAAAAAAAPPPXAAAWAAAA
Shadow's Attire|other|AAAAAAAADCCIBBACAAAACBAHHDBlEDC7FCCjAAADDBAMMGB/GDB/JEB/CBANBAADRHDxMGC/LEB9AAAIAAAAAAABIGEWBBAGAAAAFCBYHDBzBBA/FCCwBAAKGEBfMGB/IEB/JEB/DCAXDCBMUIE8LFC/MFB+CAAQ
Shards|other|AAAAAAAAAAAAAAAAAAAAAAAAIIKQaXaoMLNQAAAAAAAAVTVvidZ/gcf5BABBAAAAKHMgWRU/WRV2AABBAAAAAAAAAABBAAAAAAAAAABBRRWjgcf3UTWbAAAACCEKaZa/iea/heg/EDFHBABCPLSxUQR/WRU9DCDF
Shiki|other|DDDDBBBBAAAAAAAADDDDTTTTOOOOWWWWPPPPUUUURRRRGGGGiiiiIIIIQQQQEEEERRRROOOORRRRJJJJMMMMFFFFAAAAEEEEMMMMTTTTOOOOYYYYRRRRTTTTRRRRMMMMccccGGGGRRRRNNNNLLLLQQQQQQQQNNNN
Shinobi Headband|other|AAAAAAAAAAAAAAAAAAAAAAAAaTOrjcWyVRNwAAAIAAAAOKGZRNKoKIGaAAAFAAAAAAAAAAAeAAAEAAAAAAAAAAAABBADAAAAAAAAIECRpgY+wof/jcW/AAATDBBHKHFYLJHpHFEYAAAIAAAAAAAAAAAfAAACAAAA
Shinobu's Attire|other|AAAAJJIKAAAAAAAAAAAACCCC3wo/hcX7cYTtFEDHDDDEkgbwmic/mhb7FEDIAAAAhgcnfdX/bYS8BBBEIIGIRPMVJIGNBAACAAAAUSPWunf/fZU/mfZ8LJHRJIHOmid2oke/lha/KJHNDCCFxvo5aYU/XVQ9JIFO
Shogun's Attire|other|BBBCBBBCAAAAAAAAAAAAHFDMUMG9TMH7OKHtGEDLECBJLFCxOHE/JFD7DCBMAAAAFDBOQKG/MIFtAAAAHFEKGECNFECNAAADAAAAMIEfKFD/XOJ/SNJ8LIFZHEBUMFCxLGD/GEC9DBARAAAALGDbIEC/MIF4AAAA
Shogun's Helm|other|AAAAAAAAAAAAAAAAAAAAAAAACCBCcWQkIGDKAAAABBABWRLleXM/YSKxBAABFDBGNHCnLHDlKFCmIGDLAAAAAAAAAAAAAAAAAAAAAAAALKIMldVxMLHRAAAAHGEIdVN1fYM/cVL5FEDGMHCWIFDqKGDmJFDnNJEV
Shukaku's Sands|other|AAAAAAAABAABBAABAAAAAAAADCBEVPGeSNEbCBADBBACUOEekaKycUHoAAAAAAAAOJDUUOFdNJCTAAAAAAAABAABECBFBBACCBADAAAAHFCKaTIlZTGkEDBGGEBJbTGnlcL0dVGqBAABDCAESNEbUOFdQKDXAAAA
Silver Bubbles|other|AAAAAAAAAAAAAAAAAAAACCDDEGJJJKNNILNNDDEEBBBBIKMMGHKKFGHHDEFFAAAACDDDIJLMIKNOCCDDAAAAAAAABCCCAAAAAAAAFGIIEFIIJLOOJMPPGHIIEGHHEFHHIKMMEFHHDEFGAAAACDEEKLPPILOOCCDD
Silver|silver|AAAAAAAAAAAAAAAAAAAAAAAACCCDSTUZEEFHAAAAAAAAWXYemor/VWYrAAAAAAAAMNNVcdg+NOQdAAAAAAAAAAAAAAAAAAAAAAAAAAAAIIJLcdemHHINAAAAAAAAkkmwjnp/WXZyAAAAAAAAVWXlabe/QSUkAAAA
Ski Mask|other|AAAABBACGEBNCBAEAAAAAAAAQMHqLEB/NHE4BBBDAAAAFDByWPH/JCB/CBBKAAAAiSGyVME/HCA/BAAIAAAAIFCNLFCZFDBQAAAAFEDKRMH+GBA/MHD/FECNBBANIFC/bSJ/LDB/ECBUJFCNtXI/PID/HBA/BAAT
Skip Roll|other|AAAAAAAABBBBAAAAAAAAAAAASQKUYUOoWTLhCCBCCBBFcTJsmdMvYSJpNJFSAAADYRHsXQHfXNGiIGDJAAAABBABLJHOEEDEAAAADDBEgcSjWSLnXULoJIFJPKFYgXMtqgM1YTJpSLHeJHCTbSJrbTIgPIEbQMFT
Slayer (F)'s Attire|other|AAAADCBKCBBDAAAAAAAAAAAAECB6FDC9FEDuAAAHAAAAKIGlMGE/FDC2AAAIAAAADCBFeVO2SMIkAAAADCBIECBVEDCQAAADAAAABAAVCBA/DCC/FDC7AAARCBBKJGFrNHF/KGE5DDCMAAAAHFDMfWP3WPLpAAAA
Slayer (M)'s Attire|other|AAAADCBKCCBDAAAAAAAAAAAAECB6FCC9EDCvAAAIAAAAJHFjJFE/DCC1AAAIAAAAAAAAJFE/GEDnAAAADCBIECBVEDCRAAAEAAAABAAVDBB/ECC/FED8AAARCBBKGEDoIFE/HFE4DDCMAAAACBAMDBB/EDCwAAAA
Slayer Box|other|AAAAAAAABAAFAAABAAAAAAAACBBHSKF3BAAgAAAAAAAANLIXQJG/AAAnAAAAAAAAROJWDAA/AAAnAAAAAAAAAAAAECBOAAAEAAAAAAAAJGEVWNH/BAAwAAAADCCFYVQhICB/AAAyAAAAEDCHUQJbDAA/AAAyAAAA
Slayer Mask 1|other|AAAAAAAAAAAAAAAAAAAAAAAASRHUnnlnljXnAAAAAAAAcbZd50t/rlf8AAAAAAAASSOU1xu/nkgwAAAAAAAABBBBAAAABBBBAAAAAAAAnmWqzzzz52l7BBBBAAAAvuqx5zq/ric/EDDFAAAAghcizur/xuq5AAAA
Slayer Mask 2|other|AAAAAAAAAAAAAAAAAAAAAAAASHHUnllnlSQnAAAAAAAAaXVe5zs/qeZ9AAAAAAAAROMVxrn/gbYxAAAAAAAABBBBAAAABBBBAAAAAAAAnWVqzzzz5cZ7BBBBAAAAsnkx4yq/qbW/EEDGAAAAdYVkvrn/mgd6AAAA
Slayer Mask 3|other|AAAAAAAAAAAAAAAAAAAAAAAASHHUnmlnlZXnAAAAAAAAUUSe2xq/keZ9AAAAAAAANLJVvqn+ebYxAAAAAAAABBBBAAAABBBBAAAAAAAAnWVqzzzz5nk7BBBBAAAAhgdx3xo/gZU/EEDGAAAAaXUitol/kfc6AAAA
Sleeping Mask|artifact|AAAAAAAAAAAAAAAAAAAAAAAADBAJBBAOBAALAAAACBBMNFD/ICC/BAA/BAAWCBAKMECyGCBfCBAwBAASAAAAAAAAAAAAAAAAAAAACBAEECBTCBAZCBAUBAAEGCCiQGF/ICC/BAA/AAAiHDBbNFD3FCBdDBB1CBAb
Slime Pal|other|AAAAAAAALLLLCCCCAAAAAAAAjjjj////wxxxCCCCKKKK69+/7++/w47/PSTVPPQQy58/jx4/anz/SPUZAAAAHHHHZZZZKKKKAAAAJJJJ6666////7889JJJJffff7++/7++/w58/Xcdgkkklw47/ly4/Yoz/dXem
Slime Sword|other|BAACAAAAAAAAAAAAAAAABAADBAAOAAAAAAAAAAAAAAAAAAADAAALAAAAAAAAAAAAAAAAAAAGBBARAAAABBAGAAAAAAAAAAAAAAAAAAAFBAANAAAAAAAAAAAAAAAAAAAEAAAOAAAAAAAAAAAAAAAAAAAEBBATAAAA
Snow Globe|other|AAAAAAAAAAAAAAAAAAAAAAAAQQQRutsxXXWYAAAAAAAAsrpx31z/0zx6AAAAAAAAjqd3640/yxt4BBBBAAAAAAAAAAAAAAAAAAAABBBBmmlo754/mmloAAAAJJJK531/41y/420/FEEFHPFRqtk/52y/42y+CCCC
Snow Lilies|other|AAAABBBBAAAAAABBAAAAAAAAGHIIAAAAEEEEAAAAAAAAEEEECCCCEEFFAAAAAAAAFFGGFFFFGHHHBBBBBBBBAAAAAAAABBBBAAAACCDDHIIIAAAAEEEEBBBBBCCCBBCCDDDDEEFFBBBBAAAAFFGGEFFFFGHHBBBB
Snowman Head|other|AAAAAAAAAAAAAAAAAAAAAAAALLLMhgdjcPLnDAAHEEDEwun483r/kfXzCCBDJJGKvjX/hUM/UPMxAAAAAAAAAAAAAAAAAAAAAAAABBBBbbbcvuqysYS7GCCOTTQWzwn/93p/rja+AAAAbXRewfS/hTM/XSO9AAAA
Solar Radiance|other|AAAAAAAAAAAAAAAAAAAAAAAAEDBEROGSDDBEAAAAAAAAHGDIbXJcSPHTBBABAAAAEDCELIELOLFOBBABAAAAAAAAAAAAAAAAAAAABAABNKENVRHWEDCEAAAAAAAAJHDKWTIXUQHVCBBCAAAAJHDJKIELQNGRAAAA
Sorcerer's Attire|other|AAAACCBHAAAIAAACAAAAAAAADCB5BBA9BAAwAAAHAAAACBAkBAA/AAA2AAAHAAAAAAAABAA/AAAmAAAABBBICBBTBAAWAAAIAAAACBAVAAA/AAA/BAA6AAARAAAKBBAqAAA/AAA5AAAMAAAADBALAAA/AAAtAAAA
Soul Reaper's Attire|other|AAAABBACAAAAAAAAAAAAAAAAHCAyFCBtDBBlAAAHAAAAKFDkSNK/TMJ6CBBKAAAABBABKFD/HFDwAAAABBADDBBPDBAGAAAAAAAADBALDBA/GCB5DCBzBAAQECBJJEDoYUR/YSP7EBBRAAAAFCAKIFE/KHF4AAAA
Sparkles|other|AAAAAAAAAAAAAAAAAAAAAAAAAAABCBBDBBABAAAAAAAAAAAACBBDBBABAAAABBABBBABCBBCBBABAAAAAAAAAAAABBACAAAAAAAAAAAABAABDDCECBACBBABAAAABAABDCBDBBABAAAAAAAACBBCDCBDBBABAAAA
Spins|other|AAAAAAAAABBBAAAAAAAAAAAAAAABRaeyOaeqAAABABBCFOaqFKOYHRbqBHKOABBDOahzMUbpJQVfACCDAAAAAAADFGGNCEEJAAAAAAAAACDKVgm4Rin3BDEGCILQEMdtEHLTGNViCKSaEKLRQen4LVdqKSXkADEH
Spirit Blade|other|AAAAAAAAAAAAAAAAAAAACBBEJECfAAAAAAAAAAAAAAAAFCBSECBOBAADAAAAAAAAAAAACAAJECBjAAABBBADAAAAAAAAAAAAAAAAGDCVIDBdAAAAAAAAAAAAAAAAFCBXECBPBAADAAAAAAAAAAAABAAIGDCtBBAE
Spirit Gear|other|AAAAAAAAAAAAAAAAAAAAAAAABBABAAAAGGFHAAAAAAAAUQMbnSduVSOeAAAAAAAACBBHKGEXGEDTAAAAAAAAAAAAAAAAAAAAAAAACCCDDDCDAAAAMLKMAAAACCBCdWRpvSk2VSOgAAAAAAAADCBKIFDVGECUAAAD
Spirit Sheath|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAABBBCEDBMAAAAAAAAJHDcQKG7iMF/DBAMAAABCBAnEBAeLDCgBAADAAAAAAAAAAAAAAAAAAAAAAAAAAAAEDDIHEBXAAADEDCIMJFsQID/kMG/GCAaBAAMDBAwDBAeMEBjBAAG
Spirit's Wing|other|AAAAAAAADDDDAAAAAAAAAAAAAAAAQQPQBBBBAAAACCCCikfkw+q+p7k7NTMTAAAAEFEFdmamgpcpNPLPAAAAAAAAGGGGAAAAAAAAAAAABBBBYaWaHJGJAAAAKKJKy2t2u/o/s/m/XgUgAAAAHIGIktgtmvhvTWRW
Split Soul Katana|other|AAAAAAAAAAAAAAAAAAAACCBDLHFVCBBEAAAAAAAAAAAABAACIEDYECCLAAAAAAAAAAAAAAAAMKHVCBAEAAAAAAAAAAAAAAAAAAAAGFEKNIFdDCCGAAAAAAAAAAAAAAABIDCaFDCOAAAAAAAAAAAAAAAAMLIWHFDK
Spooky Crate|other|AAAAAAAAAAABAAAAAAAAAAAIAAAaQJCwBAAaAAAKLGCUfPF/hQG/ZKF/HCCZNHCUgNE/fQH/WLG/ECBXAAAAAAAAJGBLAAAAAAAACBAYFDCmTLE6DBBlCBBUZOGogPF/hPD/ZIC/JCBlYLCocKD/fQH/YMG/IEDl
Starry Night|other|AAAAAACCAABBAAAAAAAAAAAAAADFAAGIAACDAABBAAAAABDEAAFHAAAAAABBAAABABCCAADEAABCAAAAAABBAAFIAACCAABBAAAAAAAABBEFABHJAACCAABCAAAAABEGAAFHAAAAAABBAAAABCEEAADDAABBAABC
Steampunker's Attire|other|CBADGEBKFECIAAAAAAAAGDBNJDB/JEB+IECzBAAIBBAHFDBqLGD/FCB2BAAIAAAAFDBKEBA/BAAqAAAAHEBNKGCYIFCWCCBGAAAAKFCfKEB/FCB/GDB/ECBVBBAQJFBsJEC/DBA6AAAPAAAAHDBVEBA/CAAyAAAA
Steampunker's Hat|other|AAAACCBCMLIMFEDFAAAAAAAAbQHvNGD/HFE7AAACAAAAbOFvMDA/AAA+AAAAEDCGaNF0KCA/DCB+HFDKAAAANKHQOMIZKIGSAAAAJFCNdOE/GBA/AAA/BAANGECIjSG/LCA/AAA/AAAILIERcLD/LCA/AAA/JGDR
Sukuna's Attire|other|DDCDKKJKEEEJBBBBAAAAPPOQ40v/nki/kig2ONMQLLKMnkiyfdc/mkh7NMLQAAAAKKKKvso/tqmyAAAAONMOUTRWLLLYCDDIAAAAjhel30v/plj/urp/baXfTSRYkhf1bZY/gfd8TSQWAAAAVUTVsol/xuq4AAAA
Sunforge Blade|other|CCBCCCCCAAAAAAAAAAAACCCDROJXAAAAAAAAAAAAAAAADCCDTRLVAAAAAAAAAAAAAAAAEDCHVOIZBAACHGFIAAAAAAAAAAAAAAAAEDBGWSMZAAAAAAAAAAAAAAAACBAEXVPZAAAAAAAAAAAAAAAADCCEYRJbDBAF
Sunforge Gear|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPMIZlhbvROIXAAAAAAAAECAKNMLQKGCPBBACAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABbVPtnjb1YUMfAAAABAACJGFOKJINJEBODBAE
Sunforge Sheath|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJGDTYRLqiZJoAAAAAAAAQHBdVMFfNKFRAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACBBEPKGfcUO0sfMyDCADIEAKWJBlXNGgOKGSAAAA
Sunforge Spear Equipment|other|AAAABBADAAAAAAAAAAAACBBGRNJqEDCGAAAAAAAAAAAAIGEQbUMuGFDIAAAAAAAAAAAAQJEbhVLwDCBDBBBDEDCKAAAAAAAAAAAAHFDXUPKoDCCGAAAAAAAAAAAANKHTcULzIGDLAAAAAAAAAAAAUMFelXN3EDBG
Sunforge Spear Gear|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAALIDSVNGtVQJgAAAAAAAAMFBWVJEyPFBiAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAYRGjdTL6cVLqCBACAAAATHBjcOG4VGAsAAAA
Sung Dripwoo's Attire|other|AAAAFEDHAAAAAAAAAAAAAAAAKFF5aVS1MJIrAAAAAAAAMGGqZTQ/PJI3AAAAAAAATKJnEAA/GCCvAAABDCCIHFETFEEIAAAAAAAAGDDVJDE/eZW9RML6AAAIBAAJLFFtZSO/QJI4AAAFCBBEaNL5DAA/GCB0BAAG
Superheated|other|AAAAAAAAAAAAAAAAAAAAAAAAIFDJOICRXMCaCBACAAAAMKHNTMFWdSFgHEAIAAABKIFLSNIUWOGZDBAEAAAABAABAAAAAAAAAAAAAAAAQLGRXODbeQDjHDAIAAAARNJSUNFWaQGdMHBODDCEPLHQSOKUVPGXHDBJ
Support Fragment|other|AAAAAAAAAAAABBBBAAAAAAAACKFQHcQfPXSXAAAABECEIiPyKta/UlcoABABBBBBGMIMIjRyEPIUAAAAAAAAAAAAAAAADEDEAAAAAAAAEWKjKnXrTfZgCCCCEQHTKpS8JrY/SkboCDCDBCBCHSKWKnTyFRKWAAAA
Susanoo's Wings|other|CCDDCCDDAAAAAAAADDEETOXXNKSSAAAAEDGGUPZZVPZZcVggHGIITPWWZSeeVOZZ0l//VOaaxi88ZSggIGKKBBCCAAAABBCCIGKKaTggCCDDAAAABBCCaTgggYnnXSaaGFGGVRYYgYnnjZqqzl//SMYYxj99iYqq
Sweater|artifact|AAAAAAAAAAAAAAAAAAAAAAAABBBBIHGLCCBEAAAAGDCRRKF+ZQL/QJF/GDCZBBAMJECrKEByHCBtBAAPAAAAAAAAAAAAAAAAAAAAFEDGJHFMOMKSJHFOFEDGIDBmMFC/VNJ/MGD/FBAlCBAbJEBwIDB0GCAxDBAa
Sword of Rupture|other|AAAAAAAAAAAAAAAACBADAAAAAAAAAAAAWOFfDBAEAAAAAAAAIGDUKFBSAAAAAAAACBBMBBAMAAAAAAAAAAAAAAAAAAAAAAAAECAFAAAAAAAAAAAAeUIrFCAHAAAAAAAAHGDYIDAQAAAAAAAADCBTBBBKAAAAAAAA
Tanjiro's Attire|other|AAAAEGCIAAAAAAAAAAAAAAAAJPC8GJC7CFBtABAHBBACMPEvHLD/FMC7BBAIAAAANOElLSE/JPE8ABAEDFBIEGCUCCBNBAACAAAAEHBVDJB/BHA/CGA8BCARECBMKQD2GIC/DLB/CEBOCCBDTYG4HOC/GJC9CHAP
Tengen's Attire|other|AAAAAAAADCCEAAABAAAABBABWLBZECB9KGDnDCADAAAAHDBgJFE/LGC1DCBFAAAAAAABGBA/DAAnAAAAAAAAAAAAFDDSAAAEAAAALHBMcNBlECC/LGD0GEAHFDBPNHDrIFE/GDD3ECCMAAAACBAMCBA/CAAwAAAA
Terrible Tornado|other|AAAAAAAAACBCACBCAAAAAAAACUKbDaPgBOFVABACAEBFCYKgEgSoFhTpAHEJAAAABRHYBZKiBUGdACBDAAAAAEBFADCEAEBGAAAAAGCJFeQnDfSoBWJfACADBMFQDaOiGhUqFjVsBNJQAFCHCYLgBYJiBVGfAEBG
The Dragon Slayer|other|BBBFCCCDAAAAAAAAAAAACBAJMHFpCCBDAAAAAAAAAAAAAAAPHFCtDCBGAAAAAAAAAAAAAAAZGDBqAAAAGEDPCCBCAAAAAAAAAAAACBASMHEvDCBEAAAAAAAAAAAAAAAVJGD1ECBHAAAAAAAAAAAAAAAaHEB0AAAA
The Perfect Idol|other|AAAAAAAAAAAAAAAAAAAAAAAADADELEJMECDEAAAAAAAAFADFNELQJDILAAAAAAAADBDEOGMPLEKNBABCAAAAAAABAAAAAAAAAAAABABBICHKMFKNKEIKAAAAAAAAJCGKMGLOMEKNAAAAAAAAGBFHNELPLDKMEBDF
Third Eye|other|AAAAAAAAAAAAAAAAAAAAAAAAAAACDCBGAAADAAAAAAAABAAMGDDWGEEXAAAAAAAABBAEECBTBBBYAAAAAAAABAABBBACAAAAAAAAAAAACBBHDBBICBBGAAAAAAABBAAQGEESHEFeBBBCAAAACBBEGDCYAAAYAAAA
Three Tailed Beast|other|AAAABAACAAAAAAAAAAAAAAAAGAAQEAAJAAAAAAAAAAAACAAFLAAgCAADIAAUFAAOJAAaJAAbLAAcIAAQAAAACAAFAAAAAAAAAAAAAAAALAAdEAAIAAAAAAAAAAAAGAANLAAiCAACOAAdKAAZHAARLAAgJAAXLAAa
Thunder Spear - Base|other|AAAAAAAAAAAAAAAAAAAACBBKMECnJECqOHEnDCBGCBAJKCA/DBA/FCB7DBAPBAALEBBiDBAwCBBcBAACAAAAAAAABBBBAAAAAAAAIDBdPFCxKFC5QJE1IECPFBAaGBA/EBA/GDB8DBAWEBAZCBAdDBA2CBAfBBAD
Thunder Spear - Handle|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAIECXJEBNAAAAAAAAEBBVLFCoTFBoCBAFBAACBBAFFCBeDBBTAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAALFCjQGBWAAAABAADJDBpIEBgODAlFBAQCBAFAAABEBAgGDBWAAAB
Thunder Spear - Thruster|other|AAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAGFDQBBBGAAAAAAAADCBQBBALAAAAAAAABBAMBAALAAAAAAAAAAAAAAAAAAAAAAAACBBFAAAAAAAAAAAAGEDSCBBHAAAAAAAADBBSBBAIAAAAAAAADBBSBAAIAAAAAAAA
Tiara|other|AAAAAAAAAAAAAAAAAAAAAAAACCBCBBABAAAAAAAAFEDGkeQvocNyiZIwJGENAAAADDBJGFCLJHDMBAABAAAAAAAAAAAAAAAAAAAAAAAAHGEIDDBEBBABAAAAOLHRqjR6zlU7pgL4QLGZBAACDCAKDDAHHGCIBBAC
Titanstrike|other|AAAAAAAAAAAABBBBAAAAAAAABBABCCBCGGDGEECECCBCONHOLKGLBBBBAAAAAAAAIIEINMHNHHEHAAAAAAAAAAAAAAAABBBBCCBCAAAABBBBDDCDHHEHEDCEHHEHKJFKONIOAAAAAAAAAAAAJJFKQPIQMMHMAAAA
Toji's Attire|other|AAAACCBFAAAAAAAAAAAAAAAACBAxCBAyBAAoAAAHAAAAAAAAOLJ/GEDrAAABAAAABBBBgaW/PLKnAAAACBBICBBRBBAGAAAAAAAABBAOCBA1AAA9CBA4BBAPAAAAIHGMMJH/HFEsAAAAAAAAMLKMeXU/TPMxAAAA
Tokens|other|AAAAAAABDCBHAAAAAAAAAAAChZMv30k+daSnAAAACBAOpdM/1rW/ujR/JHERBAAFXRK5kXL/cRK/KHFUAAAAHGEMOMJVBBBDAAAAJFCSyoT/86o/pkY3CBBGPMGitgP/znS/xkS/RMHdEDBWgYO/jWL/bQJ/PLHe
Toshiro's Scarf|other|AAAAAAAFAAANAAAIAAAAAAAANJFoLHD/JGEzAAACAAAAKGDmCBBaAAAEAAAAAAAAOLGmECBNAAAAAAAAAAAACBASAAAcAAAVAAAACCBHXPI7MIE/MIF1CBBGAAAANJE8AAAMAAABAAAAAAAATOH4CBBGAAAAAAAA
Truth Seeking Orbs|other|AAAAAAAABBBFAAAAAAAAAAAADCDLCCDKDCDLAAAACBCIBBBEAAAAAAAACCDJAAAECBCFAAAACCCDAAAFAAAAAAAADCDPAAAAAAAACBBGDCDOBBCDDDEMBBBGDCDLAAAAAAAAAAAACCCLBBCFAAAAAAAAAAAABBBF
Ulquiorra's Attire|other|AAAAEEEEAAAAAAAAAAAAAAAAkfZyaUP5YTPsFEEHAAAAYUQekeZ/jdX5FEDIAAAANNNO3xn/yrj5AAAAEEEEQPNRJIHNAAAEAAAAJIGLogZ/iZS/gYT7LJIRGFFGdaVnmha/jdX7KIGMAAAAaZXa3xo/2vl/EDCE
Ulquiorra's Wings|other|AAAAAAAAAAAAAAAAAAAAECBOCBBEAAAAAAAADCBNBAAZECBnCBBEDCBfAAAgAAAQAAAYAAAKAAAYAAATAAAAAAAAAAAAAAAAAAABGECUAAAAAAAAAAAAEDBUCBAqFDCgBBACECBgAAAqAAAaAAAXAAAHAAAWAAAZ
Ultra Instinct|other|AAAAAAAAAAABAAAAAAAABBCDDGLUQVhtGKPYAAABDEINju5/lu7/nw6/EGMTBBCEbis0tz7/ahs1BBCFAAAAAAAABBDGAAAAAAAADFJPHMWgXet5LQZkBBDFMTahq08/lv7/rz8/KOWfEFJPjs3+x28/dlw6CCEJ
Utahime's Attire|other|AAAADDDEAAAAAAAAAAAAAAAAcWT2VOMyTOMrDCCGAAAATQNnTBB/QGF2DDCHAAAAAAAATAA/LAAnAAAAFEEHJIGQEDDHAAAAAAAAMJITcUR/VNL9YRP6IGFQGFFMWOMtUBA/VHG3IGFMAAAALAAMPAA/NAAwAAAA
Vampiric Wings|other|AAAAAAAAAAAAAAAAAAAABBAWCBAWAAAACBALCBAaBAAZFBAzAAAADBAkEAAfBAAHQBA8EBBMKBA3FAAPBAADAAAAAAAAAAAABAADBAAoCBAPAAAADBAKDBAoDAAqFBApAAAACBAiGAAqGAAaQBA6DBBHIBA2IAAa
Verdant Glow|other|AAAAAAAABCBCAAAAAAAAAAAAGLINGLJNHMKOBCBCCEDEHMKOMXRbHMKOCDCDAAAAEIHIHNKPGLJMCEEFAAAAABBBBCCCAAAAAAAACDCDLTOXHNKPKROTDFEGEGGHIPMSOaSfFJHKDGFGAAAAFKILIOLRDHGIFJIK
VIP Server|other|AAAAAAAABBBBAAAAAAAAAAAASQKWcXRubXPnCCBCCBBFcTJthXP3dUL1NJFRAAADcTJxgVO7fUKxIGDJAAAABBABLJHOEEDEAAAADDBEidTqZUOygaQ2JIFJPKFYfVMweVN5gWL1QKGdJHCTgWM1lZQ9bRKvQMFT
VIP|other|AAAAAAAABBABAAAAAAAAAAAAPNIUUSMkVSMjBBBBBBAFXQJxWRLkRNIsKGEPAAACjZO3rfP4qbO5HFDIAAAAAAAAKIGMCCCDAAAADCBDeZRjVRLnaWOsFEDIOJEYgWO0QNHgWQLxOJFbJHCTugR+seP9tdP6OKFR
Vizard's Mask|other|AAAAAAAAAAAAAAAAAAAAAAAAGFEGlkgoPMKYAAAAAAAAUSNVleVzPKHzAAAAAAAACCBCcXQrUPL0AAAAAAAAAAAAIIIJAAAAAAAACCBCONLOroivYSPnAAAAAAAAfbTgtkZ7TNK/AAAAAAAABBBBfZSwXRN/AAAA
Vulcan's Grace|other|AAAAAAAAAAAAAAAAAAAAAAAAGCBHMEBOGCBIAAAAAAAANFBPlOEqcLEfBAABAAAAOGCQdKDiIDBJBBABAAAADCBEBBABABABAAAABBABJDBKQFBTKEBMABABDCBETHCWrSGxiOGlCBACCBACWIDZeKDjHCBIBBAB
Vulcano Caligorante|other|AAAAAAAAAAAAAAAACBADAAAAAAAAAAAALHEPCBADAAAAAAAAJHFMKHFMAAAAAAAAGEDIGFDIAAAAAAAAAAAAAAAAAAAAAAAAECAGAAAAAAAAAAAARLGXCAAEAAAAAAAANJGQHFEIAAAAAAAALIGOGFDHAAAAAAAA
Wallsteel Key|other|AAAABBAEBAADCBBEAAAAAAABDBBNDCCIEDDJEDDHAAAAAAAACCCIQRSkDDDGAAAAEEENIIIUDEEMAAAAAAACBBBGAAACDCCHBBABBAAEBAAFECCJGEEKHGGNAAAAAAAABBBFYZZsEEEKAAAAGGGRIIIWBBBFBBBC
Warrior's Armband|artifact|AAAAAAAAAAAAAAAAAAAABBBBDDCDAAAACCBCCCBCRDCT2LI/yaT90LI/LCCaJCBLfGEmbOJneHFmIBBPAAAAAAAAAAAAAAAAAAAAHGFHLKHMIHFILJHMFEDHjCBo2ED/ydV/0ED/VAAoTFDXfGEpcOJueGEqOCCX
Warrior's Medallion|other|AAAAAAAAAAAAAAAAAAAAAAABBAAEAAAABAADAAABAAAAAAAAIECQAAABAAAAAAAAAAAAPFCvAAAAAAAAAAABAAAAAAAAAAAAAAABAAACBBAGAAABBBAFAAACAAAAAAAALFCSAAAAAAAAAAAAAAAASHC6AAAAAAAA
Water Breath|other|AAAAAAAAAAAAAAAAAAAAAAAAJJJJGHHHBFGHFFFFDDDDSUVVCEGGFORRAAAABBBBKPQRIPRREKMMABBBAAAAEEEEAAAAAAAAAAAAEEEEILMMIJJJBHJJGGGGNNOORSTTCGHHHSVVABCCBBBBLPQQMTWWFJKKCEEE
Wendigo|other|AAAACCBCBBABAAAAAAAAAAAAFFDIROMXSRPWAAAAFDCLSNIimbR5iaTzEDBOCBAYKFD/LFC/FCB6DBAWAAAAHGFIAAAAAAAAAAAAAAABHGFLXSPgXWUaBBBDJGDXZRKolaQ8mcT4HECYCBAqNHE/OGD/EBA+DBAc
White Skeleton's Attire|other|AAAAAAAAGFEHBAABAAAAAAAABAAPPJF0ECBbAAAAAAAADCBmKHE/HED/AAAAAAAABAAJHDC/DCBkAAAAAAAAAAAANJGTBBADAAAAAAAADCAkPJE6FDBiAAAEAAAAFDB+MHF/KHE/AAALAAAABBAVHDC/ECBnAAAA
White Skelosaur's Attire|other|AAAAAAAAGGEGFEDGAAAAAAAACBAFbVO4KHEiAAAABAAEJFCbRHD/KGEqBAAGBAANIECwGEC/ECB2DCBPAAAAAAAANLIRKIFQAAAAAAAAJGDRZTM/HFDmAAAADBAMPHCnYLF/QKGwDCBLEDCeIEC4DBB/CBB5FDCV
Will of the Wisps|other|AAAAAAAAAAAAAAAAAAAAABACABACACBFBDBGAAABAAAAABACBDBGAEBHAEBGAAAAABABADBFBCBFAAAAAAAAAAAAABACABACAAAAACBEACBFABACBDBGACADAAAAABADACBEAHCLAEBHABADABACAEBHBDBHAAAB
Winter Crate|other|AAAADCEEAAAAAAAAAAAAAAAAFDmvKCX2QDPsEEGHCBACXRlueLl/OBi/DCFFAAAALImmVEq/DAx/AABBAACCEDSSFEHJEDDEAAAAGDHMAAx/IAX/VBQ5GFPQFDCHka18hMn/PAj/DDMNAAAASL07VCq/DAw/AALL
Witch Hat|other|AAAAAAAAAAAAAAAAAAAAAAAAEDBFWNFkFCBcAAAAFDCHgUJrmVH8dOD2FCAKAAAAAAACBAADECAMBBAEAAAAAAAABAABECBIAAAACBBCMIEQhTHzGCAiAAAAPJETiVJvmUG+iRE8KFBTAAAAAAABAAAABAAFAAAC
Wizard Hat|other|AAAAAAAAAAAAAAAAAAAAAAAAAAAAGEBIAAABAAAAAAAADCBDmVIyECAHAAAACBACXPFapYIrmVGtFDBGAAAAAAAAAAAAAAAAAAAAAAAAAAAAKGCNAAABAAAAAAAAHECHuaK7ECBHAAAAHEBIhWIkrZIw0dI3LGCO
Wizard's Attire|other|BBBDFDCKBBBBAAAAAAAADCBQECB/JFD8IEDyBBBRDBBRGDC/DBA/EBA/BAAVAAACKHFWJED/GCB7AAAAECBPHEDWFDCODCCFAAAAECBkDBB/EBB/KED/DCBhFDCmGDC/DBA/DBA/BBAgAAACPKHeIED/GCB/BBAE
World Eater|other|DDDDBBBBAAAAAAAADDDDTTTTOOOOPPPPVVVVUUUURRRRWWWWYYYYNNNNQQQQEEEEXXXXeeeeTTTTJJJJMMMMFFFFAAAAEEEEMMMMUUUUPPPPRRRRaaaaUUUURRRRZZZZeeeeOOOORRRRNNNNXXXXddddRRRRNNNN
Worn Key|other|AAAABAADBBBEBBACAAAAAAAACCBJDDCGCCBKCBBFAAAAAAAACBBIKGDkJGFUAAAAEDCOIFDdHEDdEDCNAAABBAAGBBBECBBGAAAABBADCCBHDDDGCBBGDCBKAAAAAAAACCBIOIErMJGZAAAAFEDSKGEjIFDhEDCR
Wreath Halo|other|AAAAAAAAAAAAAAAAAAAAAAAABBAUDCBaDCBYAAAEBBAIOLD9kdL3YTF/CBAMAAACGEBiPMErTQFnAAAEAAAAAAAAAAAAAAAAAAAABBAJCBAlGFCkFEBlBBAIEDBcVQE+qjN3dYH/DCBWBBAMHGBqSOFzWTFtBBAI
Yhwach's Cloak|other|AAAAGBAKEBAGAAAAAAAAAAAAVCAzQAA7MBA2FAAUAAAABAA1BAA/IAA/HAARAAAEAAAxAAAuGAAmEAAKCAAEMBAZIBARHBAKDBADHBANVDB/PAA/KAA/JAAhBAARAAA/BAA/EAA/NAAZAAAWAAAzAAAyFAAmIAAS
Ymir's Blessing|other|AAAAAAAABBBBAAAAAAAAAAAATQLZleZ5eXQsCCBCCBBFXOIxeUO6ULHzNJFSAAADYRIoZQLvUMGjIGDJAAAABBABLJGOEEDEAAAADDBEkdUxnea+lcT7JHFJPKFYXNIxcSN6QKHvRLHeJHCTaSJlZQL1NHEbQMFT
Young Annie's Attire|other|AAAAFECHBBABAAAAAAAAAAAAPJExMHD3MHDvBBAGAAAACBBGLFC/GDBmAAAAAAAABBAEFCA5CBAeAAAAECBIKGDTECBICCBDAAAAFDCNKGDtKFC9OHD7DCBQAAAAHECPPID/HECqAAAAAAAADCAOGCA/CBAmAAAA
Young Annie's Rain Poncho|other|AAAAAAAAAAAAAAAAAAAADCBGHECcIECgECBXBBAFFDCNGCB/HCB/DBA/CBAZAAAIEBAoEBA/BAAyAAAGAAAAAAAAAAAAAAAAAAAAIFDVLFCmJFDtGDCjECBNECBgFCB/FBA/ECB/BAAgCBAXGCBsEBA/BAA7AAAH
Young Reiner's Attire|other|AAAAEECFDCBGAAAAAAAAAAAASKF3ULF/MGCxBAAFAAAAFCBlJEB/FBA1BAAFAAAACBBIKEB/EBAlAAAAFECHKHERLIEUCCBEAAAAIFCUOGC/PGC/RJE+DCBQBAAIHDBpJEB/FCA2BAAJAAAAHECRLFB/GCAmAAAA
Z Sword|other|EDAEBAABAAAAAAAAAAAACBAFTMEbDDBDAAAAAAAAAAAAKFCMdGEeBAABAAAAAAAAAAAALAALcEDdAAAAGEAJAAAAAAAAAAAAAAAADCAIfSHkDDCDAAAAAAAACCACHGFMgDChAAAAAAAAAAAAAAAAJAAJfBBfBBBB
Zangetsu [M]|other|AAAABBABAAAAAAAAAAAAAAAAGGFdAAAAAAAAAAAAAAAAHFDZCBBjAAAAAAAAAAAAAAAAECBfIHGUAAAADDCEAAAAAAAAAAAAAAAAHHFPCBBmAAAAAAAAAAAAAAAALHEkBAAmAAAAAAAAAAAAAAAAGDBkLKJXAAAA
Zangetsu|other|BBBCAAABAAAAAAAAAAAABBBCCCBZAAAAAAAAAAAAAAAABBAMAAAQAAAAAAAAAAAAAAAACBAUHFETAAAABBBEAAAAAAAAAAAAAAAACCBNBBAXAAAAAAAAAAAAAAAACBBSBAATAAAAAAAAAAAAAAAACBAVHGEaAAAA
Zero Two's Attire|other|EAAFKBAKFAAFAAAAAAAAVGDX7QF/2KK/vDD2TBBURBATsCC20LK/xEE8SAAWAAAAICBJyHG/nAAyAAAAQBBRUDDVREETFAAGAAAAnKDq3RG/2GG/2II/mBBpcBAioGG33ML/1II+YAAhAAAAQDDTwJJ/tAA7AAAA
Zero Two's Horns|other|AAAAAAAAAAAAAAAAAAAAAAAAHBAJAAAAIEDIAAAABBBBbUSdONMOXSQYFFFGFFEGCCCCAAAAAAAAFFEHAAAAAAAAAAAAAAAAAAAAHBAJFAAIAAAADCBDKEDKQNMRWSRaPONQVTRWOMLQGGFHAAAAAAAAAAAAGGFI
🗿|other|AAAAAAAAFEDIBBABAAAAAAAAGFDLiZP+KIFaAAAAJIEJTQIZWQH/URKlCCBDFECZYTK/eZM/SOF/FFDRAAAABBBCQOLYEDCHAAAAAAAANJGbiYL/OLHkAAAANLFOVSKhLHD/SOHnHGDHHGCqgZN/hcO/WRG/DDCd
    )"
}

; Maps with missions (Objectives.luau "Missions") and the difficulties
; (Values.luau Difficulty_Gold_Gain), from the decompile (Dec 2026)
GameMaps() {
    static list := ["Shiganshina", "Trost", "Outskirts", "Forest", "Utgard", "Docks", "Stohess", "Chapel"]
    return list
}

GameDiffs() {
    static list := ["Easy", "Normal", "Hard", "Severe", "Aberrant", "Freedom"]
    return list
}

; The game's spelling of a map / difficulty ("" if it isn't one)
GameMapName(n) => ListPick(GameMaps(), n)
GameDiffName(n) => ListPick(GameDiffs(), n)

ListPick(list, n) {
    n := Trim(n)
    for v in list
        if (v = n)
            return v
    return ""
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
        ; brown / red rolled scroll learned on a reward screen (Dec 2026): a Memory Scroll,
        ; confirmed by a screenshot of the item. Up to 1.5 it was wrongly named Raider's
        ; Chest ("was"); the raid chests are learned from their tooltips instead.
        {id: 9, name: "Memory Scroll", type: "other", was: "Raider's Chest", sig:SigFromStr("24,24,24,23,23,23,23,23,23,24,23,23,32,32,30,31,30,27,21,21,21,22,22,22,23,23,22,99,87,65,39,32,24,21,21,24,22,22,25,76,54,42,41,33,27,21,21,24,25,28,36,96,87,71,42,36,35,23,25,34,22,25,34")},
        ; grey coin learned on a reward screen (Dec 2026) and named Silver by the player: the
        ; game's Silver currency (Items.luau "Silver", image 81707919492333, a silver coin)
        {id: 10, name: "Silver", type: "silver", sig: SigFromStr("25,25,25,24,24,24,24,24,24,24,24,24,24,24,24,24,24,24,22,22,22,30,31,31,69,70,73,30,30,31,22,22,22,22,25,22,82,84,85,107,115,122,59,62,65,22,25,22,25,35,23,48,57,50,71,76,80,41,50,45,25,35,23")},
        ; perk icons (one per rarity); the perk's own name comes from its tooltip
        {id: 4, name: "Common Perk", type: "perk", sig: SigFromStr("24,24,24,23,23,23,23,23,23,22,22,22,23,23,23,23,23,23,21,21,21,21,21,21,55,55,55,21,21,21,21,21,21,22,22,22,63,63,63,120,120,121,80,81,81,22,22,22,33,33,33,93,93,94,82,82,83,87,87,88,36,36,36")},
        {id: 5, name: "Rare Perk", type: "perk", sig: SigFromStr("24,24,24,23,23,23,23,23,23,24,25,26,23,23,23,23,23,23,21,21,21,30,31,31,55,79,91,26,26,27,21,21,21,30,35,39,65,90,105,49,92,114,51,80,96,21,24,28,22,25,34,52,60,67,68,99,114,41,48,56,22,25,34")},
        {id: 6, name: "Epic Perk", type: "perk", sig: SigFromStr("24,24,24,23,23,23,23,23,23,27,26,27,23,23,23,23,23,23,21,21,21,33,33,34,72,62,87,26,26,26,21,21,21,27,23,33,64,42,96,72,35,119,55,36,82,25,23,27,29,24,34,64,46,97,61,38,110,49,37,69,29,23,33")},
        {id: 7, name: "Legendary Perk", type: "perk", sig: SigFromStr("24,24,24,23,23,23,25,25,25,32,31,29,26,25,25,23,23,23,22,22,22,76,71,58,133,126,85,96,89,75,25,24,24,42,40,36,128,101,57,168,136,50,145,113,48,54,50,44,36,31,22,89,58,30,153,73,12,112,67,25,41,34,23")}
    ]
}

IsCurrency(type) => (type = "gold" || type = "silver" || type = "gems" || type = "exp" || type = "bpxp")

RarityRank(r) => (r = "mythic") ? 6 : (r = "legendary") ? 5 : (r = "epic") ? 4 : (r = "rare") ? 3 : (r = "uncommon") ? 2 : 1

RarityColor(r) => (r = "mythic") ? "FF4D6D" : (r = "legendary") ? "FFB020" : (r = "epic") ? "B061FF" : (r = "rare") ? "3B9BFF" : (r = "uncommon") ? "5EC54F" : "9CA3AF"

; silver: the game's own silver (Achievements.luau, RGB 190, 188, 200)
TypeColor(type, rarity) => (type = "gold") ? "F5C542" : (type = "silver") ? "BEBCC8" : (type = "gems") ? "7DD3FC" : (type = "exp") ? "C4B5FD" : (type = "bpxp") ? "60A5FA" : RarityColor(rarity)

; Two "RRGGBB" colors mixed: t = 0 gives a, 1 gives b
ColorMix(a, b, t) {
    x := Integer("0x" a), y := Integer("0x" b), out := 0
    for sh in [16, 8, 0]
        out |= Round(((x >> sh) & 255) * (1 - t) + ((y >> sh) & 255) * t) << sh
    return Format("{:06X}", out)
}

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
        . "<script>" . NexusData() . "`n" . NexusJS1() . "`n" . NexusJS2() . "`n" . NexusJS3() . "</script></body></html>"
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
.nav{position:relative;height:33px;line-height:33px;padding-left:14px;margin-bottom:4px;border-radius:10px;font-size:13px;font-weight:600;transition:background-color .25s,color .25s,padding-left .3s}
.nav .ico{display:inline-block;width:28px;font-size:15px;vertical-align:-2px;transition:color .25s}
.nav.active{padding-left:20px}
.indicator{position:absolute;left:-12px;top:8px;width:4px;height:18px;border-radius:0 4px 4px 0;transition:top .4s cubic-bezier(.2,.9,.2,1),background-color .4s}
.sidefoot{position:absolute;left:12px;right:12px;bottom:16px}
.pill{display:flex;align-items:center;padding:10px 12px;border-radius:10px;font-size:12px;font-weight:600;margin-bottom:10px}
.dot{width:8px;height:8px;border-radius:50%;margin-right:9px;background:#6b7280;transition:background-color .3s,box-shadow .3s}
.dot.on{background:#22c55e;box-shadow:0 0 10px #22c55e}
.ver{font-size:11px;padding-left:4px}
.main{position:absolute;left:196px;top:46px;right:0;bottom:0}
.page{position:absolute;left:0;top:0;right:0;bottom:0;padding:16px 22px 16px 20px;overflow-x:hidden;overflow-y:auto;-ms-overflow-style:none;opacity:0;pointer-events:none;visibility:hidden;transform:translateY(12px);transition:opacity .32s ease,transform .32s cubic-bezier(.2,.9,.2,1),visibility 0s linear .32s}
.page.show{opacity:1;pointer-events:auto;visibility:visible;transform:translateY(0);transition:opacity .32s ease,transform .32s cubic-bezier(.2,.9,.2,1),visibility 0s}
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
.ddpop{position:absolute;left:0;top:0;z-index:30;display:none;min-width:120px;max-width:340px;padding:4px;border-radius:10px;overflow-x:hidden;overflow-y:auto;-ms-overflow-style:none;font-size:12.5px}
.ddpop.on{display:block}
.ddpop.scroll{padding-right:14px}
.ddo{height:28px;line-height:28px;padding:0 10px;border-radius:6px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.ddo.sel{font-weight:600}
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
.irow .txtin{width:136px;height:32px;margin-right:10px}
.irow .rsel{width:104px}
.irow .rsel.isame{width:136px;margin-left:8px}
.irow .txtin[disabled],.irow .rsel.itype[disabled]{opacity:.45}
.itag{margin-left:12px;font-size:11.5px;font-weight:700}
.irow .itag{flex:1}
.idel{width:30px;padding:0;text-align:center}
.idel .ico{margin-right:0;font-size:13px;vertical-align:-2px}
.btn.ghost.idel.arm{background:#E5484D;color:#FFFFFF;border-color:#E5484D}
.idone .desc{flex:1;margin-right:10px}
.irow .itag{white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.hrow .hname{width:124px;height:24px;font-size:11.5px;margin-left:6px;padding:0 4px}
#hDays .hrow span,#hSess .hrow span{width:62px}
#hDays .hrow span:last-child{width:88px}
#hDays .hrow span.hd,#hSess .hrow span.hd{width:96px}
#hSess .hrow span.hg{flex:1;width:auto}
#lkList .hrow span.hr{width:104px}
#dcNameChips{margin-top:12px}
#sndRarChips .rchip{padding:0 10px;margin:10px 6px 0 0;height:26px;line-height:24px;font-size:11.5px}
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
.hfilt .hsel{width:137px;margin-right:9px}
.hfilt .hsel:last-child{margin-right:0}
.wsel{width:122px;margin-left:8px}
.gsel{width:126px;margin-right:8px}
.gin{width:104px}
.gperk{width:172px;display:none}
.goal{padding:9px 0}
.ghead{display:flex;align-items:center}
.ghead .grow{flex:1;padding-right:10px}
.gnum{font-size:12px;font-weight:700;white-space:nowrap}
.psel{width:120px;margin-left:8px}
.pchip.sel{border-width:2px}
.pline{font-size:12.5px;line-height:1.5;margin-top:5px}
.seg .qopt{position:relative;width:92px;height:32px;line-height:32px;text-align:center;font-weight:600;font-size:12.5px;transition:color .3s}
.seg .copt{position:relative;width:64px;height:32px;line-height:32px;text-align:center;font-weight:600;font-size:12.5px;transition:color .3s}
.qsub{display:none}
.qsub.show{display:block}
.chartbox{position:relative;margin-top:10px;height:170px}
#hChart{display:block;width:580px;height:170px}
.ctip{position:absolute;top:0;left:0;padding:6px 10px;border-radius:8px;font-size:12px;font-weight:600;white-space:nowrap;pointer-events:none;opacity:0;transition:opacity .15s}
.ctip.show{opacity:1}
#hRar{margin-top:8px}
.rbar{display:flex;align-items:center;padding:5px 0;font-size:12px}
.rbar .rl{width:92px;font-weight:600}
.rbar .rt{flex:1;height:8px;border-radius:4px;overflow:hidden}
.rbar .rf{height:8px;border-radius:0 4px 4px 0}
.rbar .rn{width:74px;text-align:right;font-weight:700}
.wk{margin-top:12px}
.wkh{display:flex;align-items:center;font-size:11px;font-weight:700;letter-spacing:1px;text-transform:uppercase;padding-bottom:4px}
.wkh .grow{flex:1}
.qrow{display:flex;align-items:center;padding:7px 0;font-size:12.5px}
.qrow .qc{width:24px;font-size:15px}
.qrow .qt{flex:1;padding-right:10px}
.qrow .qx{width:76px;text-align:right;font-weight:700;font-size:12px}
.qrow.done .qt{text-decoration:line-through}
.qrow.shut{opacity:.55}
.twrap{max-height:300px;overflow-y:auto;-ms-overflow-style:none;margin-top:8px;padding-right:14px}
.sbar{position:absolute;width:8px;border-radius:4px;z-index:4;opacity:0;visibility:hidden;transition:opacity .3s,visibility .3s,background-color .2s}
.sbar.on{opacity:1;visibility:inherit}
.sthumb{position:absolute;left:2px;right:2px;top:0;height:30px;border-radius:3px;transition:left .15s,right .15s,background-color .2s}
.sbar:hover .sthumb,.sbar.drag .sthumb{left:1px;right:1px}
.trow{display:flex;padding:6px 0;font-size:12px}
.trow span{flex:1;padding-right:8px}
.trow span.tn{flex:none;width:70px;font-weight:700}
.trow.got{opacity:.5}
.dtag{display:inline-block;margin-left:6px;font-size:9.5px;font-weight:700;letter-spacing:1px;padding:1px 6px;border-radius:8px;vertical-align:1px}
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
<div class='nav' data-page='planner'><i class='ico'>&#xE787;</i>Planner</div>
<div class='nav' data-page='discord'><i class='ico'>&#xE8BD;</i>Discord</div>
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
<div class='row' style='padding-top:0'><div class='grow'><div class='title'>Playing</div><div class='desc'>Pick the map and difficulty you are on. Rounds saved from now on are tagged with them (History, By result, Discord). Nexus can't see them in the game, so change them when you switch.</div></div><select class='rsel wsel' id='wMap'></select><select class='rsel wsel' id='wDiff'></select></div>
<div class='row' style='padding-bottom:0'><div class='grow'><div class='title'>Cycle keys</div><div class='desc'>Optional. One press moves to the next map or difficulty, with a tick and a note on the overlay. The key still reaches the game. Backspace removes a key.</div></div><span class='kbd' id='mapKeyLbl'>None</span><div class='btn ghost bindbtn' data-bind='mapk'>Map</div><span class='kbd' id='diffKeyLbl' style='margin-left:14px'>None</span><div class='btn ghost bindbtn' data-bind='diffk'>Difficulty</div></div>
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
<div class='earnhead'><div class='label grow'>Goals</div><span class='desc' id='goalCount'>0 of 3</span></div>
<div id='goalList'></div>
<div class='row' style='padding-bottom:0'><div class='grow desc'>Counted from when you add it and shown on the status overlay. Reaching one plays a sound (and posts to Discord if that alert is on).</div><select class='rsel gsel' id='gType'></select><input type='text' class='txtin gin' id='gTarget' maxlength='14' placeholder='150k, 2m...'><select class='rsel gperk' id='gPerk'></select><div class='btn ghost sm gadd'>Add</div></div>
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
<div class='row' style='padding-top:0;padding-bottom:0'><div class='grow'><div class='title'>Import a share code</div><div class='desc'>Paste a friend's code here (Ctrl+V or right-click), or leave it empty to use your clipboard. It's added as a profile; Load uses it. Code on a profile copies its share code.</div></div><input type='text' class='txtin' id='shareIn' placeholder='NEXUS1-...'><div class='btn shareimp' style='margin-left:10px'>Import</div></div>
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
<div class='row'><div class='grow'><div class='title'>Rare drop sound</div><div class='desc'>A brighter sound when an item or perk of a rarity picked here drops (by its bar color, or a perk's own rarity once its name is read). Plays even with Sound cues off.</div><div id='sndRarChips'></div></div><div class='toggle' data-key='rareAlert'><div class='knob'></div></div></div>
<div class='row'><div class='grow'><div class='title'>Save history (CSV)</div><div class='desc'>Adds each round to history.csv in the Nexus Rewards folder once its reward screen closes. Opens in Excel or Google Sheets.</div></div><div class='btn ghost sm openhist' style='margin:0 12px 0 0'>Open</div><div class='toggle' data-key='csvLog'><div class='knob'></div></div></div>
<div class='row'><div class='grow'><div class='title'>Overlay corner</div><div class='desc'>Sits under the status overlay if both use the same corner</div></div><div class='seg sm' data-key='missionPos' data-w='64'><div class='glider'></div><div class='sopt' data-val='tl'>Top L</div><div class='sopt' data-val='tr'>Top R</div><div class='sopt' data-val='bl'>Bot L</div><div class='sopt' data-val='br'>Bot R</div></div></div>
</div>
<div class='card'>
<div class='title'>Rarity filter</div>
<div class='desc'>Click a rarity to hide it from the overlay. Gold, silver, gems, EXP and battle pass XP always show, and hidden items still count on Home.</div>
<div id='rarChips'></div>
</div>
<div class='card'>
<div class='title'>Reward items</div>
<div class='desc'>Nexus learns each item by its icon the first time it shows up. Name new items and pick a type so they get the right color. If an icon is an item you already have drawn a little differently (a letter over its corner), pick Same as: it counts as that item from then on. The bin deletes an item: Nexus stops tracking it and skips its icon on reward screens until you click Track again.</div>
<div id='itemList'></div>
</div>
</div>
<div class='page' id='page-perks'>
<div class='pagehead'><h2>Perks</h2><div class='chip'><span id='perkCount'>0 / 0 collected</span></div><div class='seg sm' id='perkSeg'><div class='glider' id='pglider'></div><div class='popt active' data-f='all'>All</div><div class='popt' data-f='miss'>Missing</div><div class='popt' data-f='wish'>Wishlist</div></div></div>
<div class='card'>
<div class='row' style='padding-top:0'><div class='grow'><div class='title'>Wishlist alert</div><div class='desc'>When a perk on your wishlist (&#9733;) drops, Nexus plays a sound and shows it on the status overlay as soon as its name is read on the reward screen.</div></div><div class='toggle' data-key='wishAlert'><div class='knob'></div></div></div>
<div class='row' style='padding-bottom:0'><div class='grow'><div class='title'>Perk details</div><div class='desc'>Click a perk to see what it does at the level picked here (K is level 0, A is 10) and to add it to your wishlist. Values are for blades, from the game's perk table.</div></div><select class='rsel psel' id='pType'></select><select class='rsel psel' id='pLvl'></select></div>
</div>
<div id='perkGroups'></div>
</div>
<div class='page' id='page-history'>
<div class='pagehead'><h2>History</h2><div class='btn ghost sm histload'>Refresh</div><div class='btn ghost sm openhist'>Open CSV</div></div>
<div class='card'><div class='hfilt'><select class='rsel hsel' id='hDay'></select><select class='rsel hsel' id='hRes'></select><select class='rsel hsel' id='hMap'></select><select class='rsel hsel' id='hDiff'></select></div><div class='hfilt' style='margin-top:8px'><input type='text' class='txtin' id='hItem' maxlength='30' placeholder='Item name contains...'></div><div class='desc' id='hNote' style='margin-top:8px'></div></div>
<div class='card'><div class='chead'><div class='grow'><div class='title'>Last 14 days</div><div class='desc'>Per day, with the filters above except the day. Daily totals below has the numbers.</div></div><div class='seg sm' id='chartSeg'><div class='glider' id='cglider'></div><div class='copt active' data-m='gold'>Gold</div><div class='copt' data-m='silver'>Silver</div><div class='copt' data-m='exp'>EXP</div><div class='copt' data-m='bpxp'>BP XP</div><div class='copt' data-m='rounds'>Rounds</div></div></div><div class='chartbox'><canvas id='hChart' width='580' height='170'></canvas><div class='ctip' id='hTip'></div></div></div>
<div class='card'><div class='title'>Drops by rarity</div><div class='desc'>Items and perks in the rows that match the filters (gold, gems, EXP, BP XP and chests left out)</div><div id='hRar'></div></div>
<div class='card'><div class='title'>Daily totals</div><div class='htab' id='hDays'></div></div>
<div class='card'><div class='title'>Sessions</div><div class='desc'>Saved to sessions.csv when you click Reset on Home or close Nexus. A restart for an update keeps the session going.</div><div class='htab' id='hSess'></div></div>
<div class='card'><div class='title' id='hRowsTitle'>Rows</div><div class='desc'>A perk whose name wasn't read shows as its rarity's perk. Pick its name in the box next to it and it counts on the Perks page.</div><div class='htab' id='hRows'></div></div>
</div>
<div class='page' id='page-planner'>
<div class='pagehead'><h2>Planner</h2>
<div class='seg' id='qseg'><div class='glider' id='qglider'></div><div class='qopt active' data-q='bp'>Battle pass</div><div class='qopt' data-q='sk'>Skills</div><div class='qopt' data-q='dr'>Drops</div></div>
</div>
<div class='qsub show' id='q-bp'>
<div class='card'>
<div class='row' style='padding-top:0'><div class='grow'><div class='title' id='bpSeason'>Season</div><div class='desc' id='bpPlan'></div></div><select class='rsel psel' id='qDiff'></select><input type='text' class='txtin bpin' id='qPrest' maxlength='3' placeholder='Prestige'></div>
<div class='desc' id='bpPlanNote'></div>
</div>
<div class='card'><div class='title'>Weekly quests</div><div class='desc'>A new week opens every Monday. Click a quest when you finish it: Nexus can't see quest progress. Each one gives 1,000 BP XP. Your number for a quest is in the range shown (the game's minimum and maximum).</div><div id='bpWeeks'></div></div>
<div class='card'><div class='title'>Tier rewards</div><div class='desc' id='bpTierDesc'></div><div class='twrap' id='bpTiers'></div></div>
</div>
<div class='qsub' id='q-sk'>
<div class='card'>
<div class='row' style='padding-top:0'><div class='grow'><div class='title'>Skill gold</div><div class='desc'>Each skill you unlock makes the next one cost more: 1,850 gold times 1.063 for every skill you already have (from the game's skill code).</div></div><select class='rsel psel' id='skDiff'></select></div>
<div class='row'><div class='grow desc'>Skills you have unlocked</div><input type='text' class='txtin bpin' id='skHave' maxlength='3' placeholder='0'></div>
<div class='row'><div class='grow desc'>Skills you want to buy (up to 30)</div><input type='text' class='txtin bpin' id='skWant' maxlength='2' placeholder='1'></div>
<div class='row' style='padding-bottom:0'><div class='grow desc'>Gold you have (optional, like 250k)</div><input type='text' class='txtin bpin' id='skGold' maxlength='12' placeholder='0'></div>
</div>
<div class='card'><div class='title' id='skTotal'>Cost</div><div class='desc' id='skRounds'></div><div class='htab' id='skList'></div></div>
</div>
<div class='qsub' id='q-dr'>
<div class='card'>
<div class='row' style='padding:0'><div class='grow'><div class='title'>Drop chances</div><div class='desc'>From the game's drop tables. Luck is your luck multiplier (1 = no boost); items marked luck are scaled by it.</div></div><select class='rsel psel' id='dMap'></select><select class='rsel psel' id='dDiff'></select><input type='text' class='txtin bpin' id='dLuck' maxlength='5' placeholder='Luck'></div>
</div>
<div class='card'><div class='title' id='dTitle'>Missions</div><div class='htab' id='dList'></div></div>
<div class='card'><div class='title' id='lkTitle'>Your drops vs. the odds</div><div class='desc' id='lkNote'></div><div class='htab' id='lkList'></div></div>
<div class='card'><div class='row' style='padding:0'><div class='grow'><div class='title'>Raid chests</div><div class='desc'>Raider's Chest (free) and Emperor's Trove (premium). The game's weights as percent; items marked luck are scaled by your luck first.</div></div><select class='rsel psel' id='dRaid'></select><select class='rsel psel' id='dRDiff'></select></div><div class='htab' id='dRaidList'></div></div>
</div>
</div>
<div class='page' id='page-discord'>
<div class='pagehead'><h2>Discord</h2><div class='chip'><span class='dot' id='dcDot'></span><span id='dcState'>No webhook</span></div></div>
<div class='card'>
<div class='row' style='padding-top:0'><div class='grow'><div class='title'>Discord webhook</div><div class='desc'>Copy a webhook link from your own server (Server Settings, Integrations, Webhooks, Copy Webhook URL), paste it here (Ctrl+V or right-click) and click Save. With the box empty, Save uses your clipboard. Nexus only posts to it.</div></div><input type='text' class='txtin' id='dcIn' placeholder='https://discord.com/api/webhooks/...'><div class='btn ghost sm dcsave'>Save</div></div>
<div class='row' style='padding-bottom:0'><div class='grow'><div class='title' id='dcInfo'>No webhook set</div><div class='desc'>The link is kept in Nexus Settings.ini. Anyone with it can post to that channel, so don't share it.</div></div><div class='btn ghost sm dctest'>Test</div><div class='btn ghost sm dcdel'>Remove</div></div>
</div>
<div class='card'>
<div class='title'>Drop alerts</div>
<div class='desc'>Posts a drop when its rarity is on here, or when its name has one of the names below. A perk counts as its own rarity once its name is read, so Divine perks can be picked too. Chests only post by name. Gold, silver, gems, EXP and BP XP never post.</div>
<div id='dcRarChips'></div>
<div class='row' style='padding-bottom:0;margin-top:8px'><div class='grow'><div class='title'>Names</div><div class='desc'>A drop whose name has one of these posts whatever its rarity: a perk like Mighty, or an item like Blood Vial. Up to 20. Click a name to remove it.</div></div><input type='text' class='txtin' id='dcName' maxlength='30' placeholder='Perk or item name'><div class='btn ghost sm dcnadd'>Add</div></div>
<div class='pchips' id='dcNameChips'></div>
</div>
<div class='card'>
<div class='row' style='padding-top:0'><div class='grow'><div class='title'>Wishlist drops</div><div class='desc'>A perk on your wishlist, whatever its rarity</div></div><div class='toggle' data-key='dcWish'><div class='knob'></div></div></div>
<div class='row'><div class='grow'><div class='title'>Goals reached</div><div class='desc'>The goals on Home</div></div><div class='toggle' data-key='dcGoal'><div class='knob'></div></div></div>
<div class='row'><div class='grow'><div class='title'>Session summary</div><div class='desc'>Rounds, gold, silver, EXP, gems, BP XP and the best drop, when you click Reset on Home or close Nexus</div></div><div class='toggle' data-key='dcSession'><div class='knob'></div></div></div>
<div class='row' style='padding-bottom:0'><div class='grow'><div class='title'>Attach the screenshot</div><div class='desc'>Drop and wishlist alerts come with a picture of the reward screen</div></div><div class='toggle' data-key='dcShot'><div class='knob'></div></div></div>
</div>
</div>
<div class='page' id='page-settings'>
<div class='pagehead'><h2>Settings</h2>
<div class='seg' id='seg'><div class='glider' id='glider'></div><div class='opt active' data-sub='theme'>Themes</div><div class='opt' data-sub='weather'>Weather</div><div class='opt' data-sub='window'>Window</div><div class='opt' data-sub='macro'>Macro</div><div class='opt' data-sub='alerts'>Alerts</div></div>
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
<div class='row'><div class='grow'><div class='title'>Hide from screen capture</div><div class='desc'>Nexus and its overlays don't show in screenshots, recordings, OBS or Discord screen share. You still see them. Needs Windows 10 (2004) or newer.</div></div><div class='toggle' data-key='hideCap'><div class='knob'></div></div></div>
<div class='row'><div class='grow'><div class='title'>Show / hide key</div><div class='desc'>Click Change, then press a key. Esc cancels.</div></div><span class='kbd' id='bindKey'>RShift</span><div class='btn ghost bindbtn' data-bind='toggle'>Change</div></div>
<div class='row'><div class='grow'><div class='title'>Update alerts</div><div class='desc'>When this Nexus file gets a new version, asks if you want it now. Yes restarts Nexus in a second and keeps your settings and session.</div></div><div class='toggle' data-key='autoUpdate'><div class='knob'></div></div></div>
<div class='row'><div class='grow'><div class='title'>GitHub updates</div><div class='desc'>Looks for a newer release on github.com/<span id='ghRepo'>?</span> at start and every 6 hours, and asks before installing it. The old file is kept in the Nexus Backups folder.</div></div><div class='toggle' data-key='ghUpdate'><div class='knob'></div></div></div>
<div class='row'><div class='grow'><div class='title'>Check for updates</div><div class='desc' id='ghState'>Not checked yet</div></div><div class='btn ghost ghcheck'>Check now</div></div>
</div>
<div class='card'>
<div class='row'><div class='grow'><div class='title'>Reset settings</div><div class='desc'>Go back to the default theme, weather and window options</div></div><div class='btn ghost resetbtn'>Reset</div></div>
</div>
</div>
<div class='sub' id='sub-alerts'>
<div class='card'>
<div class='row' style='padding:0'><div class='grow'><div class='title'>Discord alerts</div><div class='desc'>Your webhook and the drops that get posted are on the Discord page.</div></div><div class='btn ghost sm gobtn' data-go='discord'>Open</div></div>
</div>
<div class='card'>
<div class='row' style='padding:0'><div class='grow'><div class='title'>Drop screenshots</div><div class='desc'>When a legendary, mythic, Divine or wishlist drop shows up, saves a JPG of the game window to the Drops folder in Nexus Rewards.</div></div><div class='btn ghost sm openfolder' data-f='drops' style='margin:0 12px 0 0'>Open</div><div class='toggle' data-key='shotOn'><div class='knob'></div></div></div>
</div>
<div class='card'>
<div class='chead'><div class='grow'><div class='title'>Sounds</div><div class='desc'>Use your own WAV or MP3 for any sound. Choose copies it to the Nexus Sounds folder next to Nexus (you can also drop files there named like rare.wav). 16-bit WAVs follow the volume slider.</div></div><div class='btn ghost sm openfolder' data-f='sounds'>Open folder</div></div>
<div id='sndList'></div>
</div>
</div>
</div>
</div>
<div class='toast' id='toast'></div>
<div class='ddpop' id='ddPop'></div>
</div>
    )"
}

; ===================== INTERFACE: JS (UI) =====================
NexusJS1() {
    return "
    (
window.onerror=function(m,u,l){try{toast('UI error: '+m+' (line '+l+')');}catch(x){}return true;};
var ahk=null,S={},T=null,FX='255,255,255',RAINC='185,205,255',binding=false,toastT=0;
var DEF={theme:'midnight',weather:'rain',intensity:60,wind:10,speed:100,opacity:100,ontop:0,anim:1,toggleKey:'RShift',hookSide:'both',hookMode:'hold',hookKey:'F',robloxOnly:1,switchKey:'',remaps:'',chatPause:1,overlay:1,overlayPos:'tr',sounds:1,volume:60,profile:'',missionTrack:1,missionOverlay:1,missionPos:'br',rarShow:'common,uncommon,rare,epic,legendary,mythic',autoHover:1,autoUpdate:1,chords:'',overlayKeys:1,rareAlert:1,csvLog:1,hookLeftKey:'q',hookRightKey:'e',ghUpdate:1,wishAlert:1,hideCap:0,shotOn:1,dcRars:'legendary,mythic,divine',dcNames:'',rareRars:'legendary,mythic,divine',dcWish:1,dcGoal:1,dcSession:1,dcShot:1,bpDone:'',prestige:0};
var NORESET={toggleKey:1,hookKey:1,hookSide:1,hookMode:1,robloxOnly:1,switchKey:1,remaps:1,chatPause:1,overlay:1,overlayPos:1,sounds:1,volume:1,profile:1,missionTrack:1,missionOverlay:1,missionPos:1,rarShow:1,autoHover:1,autoUpdate:1,chords:1,overlayKeys:1,rareAlert:1,csvLog:1,hookLeftKey:1,hookRightKey:1,ghUpdate:1,wishAlert:1,shotOn:1,dcRars:1,dcNames:1,rareRars:1,dcWish:1,dcGoal:1,dcSession:1,dcShot:1,bpDone:1,prestige:1};
var RAR=[['common','Common','#9CA3AF'],['uncommon','Uncommon','#5EC54F'],['rare','Rare','#3B9BFF'],['epic','Epic','#B061FF'],['legendary','Legendary','#FFB020'],['mythic','Mythic','#FF4D6D']];
var ITYPES=[['gold','Gold'],['silver','Silver'],['gems','Gems'],['exp','EXP'],['bpxp','BP XP'],['perk','Perk'],['chest','Chest'],['artifact','Artifact'],['serum','Serum'],['other','Other']];
var TCOL={gold:'#F5C542',silver:'#BEBCC8',gems:'#7DD3FC',exp:'#C4B5FD',bpxp:'#60A5FA'},lastItems=null;
var TARGETS=[['q','Q · Left hook'],['e','E · Right hook'],['Space','Space · Boost'],['r','R · Reload'],['LButton','Left click · Slash'],['RButton','Right click · Hold'],['f','F · Block'],['LShift','Shift · Run'],['c','C · Slide'],['LAlt','Alt · Climb'],['b','B · Hook break'],['w','W · Swerve forward'],['a','A · Swerve left'],['s','S · Swerve back'],['d','D · Swerve right'],['1','1 · Skill 1'],['2','2 · Skill 2'],['3','3 · Skill 3'],['4','4 · Skill 4'],['5','5 · Skill 5'],['Tab','Tab · Menu']];
var chatting=false,R=[],C=[],bindRow=-1;
var HOOKS={left:['Left Hook','Q'],right:['Right Hook','E'],both:['Double Hook','Q + E']};
var TOGGLES={ontop:'Always on top',anim:'Animations',robloxOnly:'Roblox only',chatPause:'Pause while chatting',overlay:'Status overlay',sounds:'Sound cues',missionTrack:'Track rewards',missionOverlay:'Mission overlay',autoHover:'Auto-read perk names',autoUpdate:'Update alerts',overlayKeys:'Held keys on overlay',rareAlert:'Rare drop sound',csvLog:'Save history',ghUpdate:'GitHub updates',wishAlert:'Wishlist alert',hideCap:'Hide from screen capture',shotOn:'Drop screenshots',dcWish:'Discord · wishlist drops',dcGoal:'Discord · goals',dcSession:'Discord · session summary',dcShot:'Discord · screenshots'};
var PRAR=[['common','Common','#9CA3AF'],['rare','Rare','#3B9BFF'],['epic','Epic','#B061FF'],['legendary','Legendary','#FFB020'],['mythic','Mythic','#FF4D6D'],['divine','Divine','#F0ABFC']];
var curPage='home',PF='all',HIST=[],histT=0,ghAsk=false,HISTT=0,HM=[];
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
var PAGES=['home','odm','remap','profiles','missions','perks','history','planner','discord','settings'],SUBS=['theme','weather','window','macro','alerts'];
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
+'.hrow+.hrow{border-top:1px solid '+line+'}.hhead{color:'+t.muted+'}'
+'.goal+.goal,.qrow+.qrow,.trow+.trow{border-top:1px solid '+line+'}.goal{border-color:'+line+'}'
+'.seg .qopt,.seg .copt{color:'+t.muted+'}.seg .qopt.active,.seg .copt.active{color:'+t.on+'}'
+'.pchip.sel{border-color:'+a+'}'
+'.ctip{background:'+t.bg2+';border:1px solid '+line+';color:'+t.text+';box-shadow:0 6px 18px rgba(0,0,0,.3)}'
+'.rbar .rt{background:'+track+'}.wkh,.qrow .qc{color:'+t.muted+'}.qrow.done .qc{color:'+a+'}'
+'.trow.next{background:'+rgba(a,.10)+'}.dtag{background:'+rgba(a,.15)+';color:'+a+'}'
+'.sbar:hover,.sbar.drag{background:'+hov+'}.sthumb{background:'+rgba(a,d?.42:.5)+'}.sbar:hover .sthumb,.sbar.drag .sthumb{background:'+a+'}'
+'.ddpop{background:'+t.bg2+';border:1px solid '+line+';color:'+t.text+';box-shadow:0 12px 32px rgba(0,0,0,'+(d?'.45':'.16')+')}'
+'.ddo.hi{background:'+rgba(a,d?.2:.14)+'}.ddo.sel{color:'+a+'}.ddo.dis{color:'+t.muted+'}'
+'.rsel.ddon{border-color:'+rgba(a,.65)+'}.rsel:focus::-ms-value{background:transparent;color:'+t.text+'}'
+'.nchip{color:'+a+';border-color:'+rgba(a,.55)+';background:'+rgba(a,.12)+'}';
}
function applyTheme(name){
if(!THEMES[name])name='midnight';
T=THEMES[name];S.theme=name;inkColors();
FX=T.dark?'255,255,255':'70,82,120';
RAINC=T.dark?'185,205,255':'70,90,140';
var old=$('themeCss');if(old)old.parentNode.removeChild(old);
var s=document.createElement('style');s.id='themeCss';s.type='text/css';
s.appendChild(document.createTextNode(themeCss(T)));
document.getElementsByTagName('head')[0].appendChild(s);
markActive('themeTiles','data-theme',name);
if(ahk){try{ahk.SetTheme(T.bg,T.bg2,T.text,T.muted,T.accent,T.on,T.dark?1:0);}catch(x){}}
}
var TCOL0=null,RAR0=[],PRAR0=[];
function mixHex(a,b,t){var x=parseInt(a.slice(1),16),y=parseInt(b.slice(1),16),o='#',sh,v;for(sh=16;sh>=0;sh-=8){v=Math.round(((x>>sh)&255)*(1-t)+((y>>sh)&255)*t);o+=(v<16?'0':'')+v.toString(16).toUpperCase();}return o;}
function ink(h){return (T&&!T.dark&&/^#[0-9A-Fa-f]{6}$/.test(h))?mixHex(h,T.text,0.45):h;}
function inkColors(){
var k,i;
if(!TCOL0){TCOL0={};for(k in TCOL){if(TCOL.hasOwnProperty(k))TCOL0[k]=TCOL[k];}for(i=0;i<RAR.length;i++)RAR0.push(RAR[i][2]);for(i=0;i<PRAR.length;i++)PRAR0.push(PRAR[i][2]);}
for(k in TCOL0){if(TCOL0.hasOwnProperty(k))TCOL[k]=ink(TCOL0[k]);}
for(i=0;i<RAR.length;i++)RAR[i][2]=ink(RAR0[i]);
for(i=0;i<PRAR.length;i++)PRAR[i][2]=ink(PRAR0[i]);
}
function reColor(){renderRarity();lastItems=null;renderItems();renderEarned();renderChips('dcRarChips','dcRars');renderChips('sndRarChips','rareRars');if(curPage==='perks')renderPerks();else if(curPage==='history'){renderHistory();renderSessions();}else if(curPage==='planner')renderPlanner();}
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
ddClose();
var navs=document.querySelectorAll('.nav'),i,idx=0,on;
for(i=0;i<navs.length;i++){on=navs[i].getAttribute('data-page')===id;setC(navs[i],'active',on);if(on)idx=i;}
$('ind').style.top=(idx*37+8)+'px';
for(i=0;i<PAGES.length;i++)setC($('page-'+PAGES[i]),'show',PAGES[i]===id);
curPage=id;sbTick();
if(id==='perks')renderPerks();else if(id==='history')loadHistory();else if(id==='planner')renderPlanner();else if(id==='discord')renderDiscord();
}
function showSub(id){
ddClose();
var opts=document.querySelectorAll('#seg .opt'),i,idx=0,on;
for(i=0;i<opts.length;i++){on=opts[i].getAttribute('data-sub')===id;setC(opts[i],'active',on);if(on)idx=i;}
$('glider').style.left=(3+idx*92)+'px';
for(i=0;i<SUBS.length;i++)setC($('sub-'+SUBS[i]),'show',SUBS[i]===id);
if(id==='alerts')renderAlerts();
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
renderWhere();renderGoals();renderAlerts();renderChips('sndRarChips','rareRars');renderChips('dcRarChips','dcRars');renderNames();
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
var box=$('itemList'),s='',L,i,j,f,row,inp,sel,o,tag,b,gone=[],own=[],ownId={},sm;
if(ahk){try{s=String(ahk.ItemList()||'');}catch(x){}}
if(s===lastItems)return;
lastItems=s;L=lines(s);
while(box.firstChild)box.removeChild(box.firstChild);
for(i=0;i<L.length;i++){f=L[i];if(f[4]!=='1'&&!(+f[5])){own.push([f[0],f[1]]);ownId[f[0]]=f[1];}}
for(i=0;i<L.length;i++){
f=L[i];if(f[4]==='1'){gone.push(f[1]);continue;}
sm=(+f[5]&&ownId.hasOwnProperty(f[5]))?f[5]:'';
row=el('div','irow');
row.appendChild(icon(f[3]));
inp=el('input','txtin iname');inp.type='text';inp.maxLength=24;inp.value=f[1];inp.id='in'+f[0];inp.setAttribute('data-item',f[0]);if(sm)inp.disabled=true;row.appendChild(inp);
sel=el('select','rsel itype');sel.id='it'+f[0];sel.setAttribute('data-item',f[0]);
for(j=0;j<ITYPES.length;j++){o=el('option','',ITYPES[j][1]);o.value=ITYPES[j][0];sel.appendChild(o);}
row.appendChild(sel);sel.value=f[2];if(sm)sel.disabled=true;
sel=el('select','rsel isame');sel.id='is'+f[0];sel.setAttribute('data-same',f[0]);sel.title='Same as another item';
o=el('option','','Its own item');o.value='0';sel.appendChild(o);
for(j=0;j<own.length;j++){if(own[j][0]===f[0])continue;o=el('option','','Same as '+own[j][1]);o.value=own[j][0];sel.appendChild(o);}
row.appendChild(sel);sel.value=sm||'0';
tag=el('span','itag');tag.id='ig'+f[0];
if(sm){tag.textContent='Counts as '+ownId[sm];tag.style.color='';}else setTag(tag,f[2]);
row.appendChild(tag);
b=el('div','btn ghost sm idel');b.setAttribute('data-del',f[0]);b.title='Delete';b.appendChild(el('i','ico',String.fromCharCode(0xE74D)));row.appendChild(b);
box.appendChild(row);
}
if(!box.firstChild)box.appendChild(el('div','desc empty','No items yet.'));
if(gone.length){row=el('div','irow idone');row.appendChild(el('div','desc','Not tracked (deleted): '+gone.join(', ')));row.appendChild(el('div','btn ghost sm irestore','Track again'));box.appendChild(row);}
}
function delItem(n){
var id=n.getAttribute('data-del'),inp=$('in'+id),name=inp?inp.value:'this item',ok=0;
if((' '+n.className+' ').indexOf(' arm ')<0){setC(n,'arm',true);n.title='Click again to delete';toast('Click the bin again to delete '+name);setTimeout(function(){setC(n,'arm',false);n.title='Delete';},3000);return;}
if(ahk){try{ok=ahk.DeleteItem(id);}catch(x){}}
if(ok==1){lastItems=null;renderItems();renderEarned();toast('Deleted · '+name+' is no longer tracked');}
else toast('Could not delete that item');
}
function restoreItems(){
var k=0;if(ahk){try{k=parseInt(ahk.RestoreItems(),10)||0;}catch(x){}}
lastItems=null;renderItems();renderEarned();toast(k?('Tracking again · '+k+(k>1?' items':' item')):'Nothing to restore');
}
function saveSame(n){
var id=n.getAttribute('data-same'),v=n.value,ok=0,a=$('in'+id),b=$('in'+v),nm=a?a.value:'This item',tn=b?b.value:'that item';
if(ahk){try{ok=ahk.SetSame(id,v);}catch(x){}}
lastItems=null;renderItems();renderEarned();renderTitles();
if(ok!=1){toast('Could not change that item');return;}
toast(v==='0'?nm+' is its own item again':nm+' now counts as '+tn);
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
sp=el('span','en',f[0]);sp.style.color=ink('#'+f[1]);c.appendChild(sp);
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
if(+f[11])parts.push(cnum(f[11]/n)+' silver');
if(+f[3])parts.push(cnum(f[3]/n)+' EXP');
if(+f[4])parts.push(cnum(f[4]/n)+' gems');
if(+f[6])parts.push(cnum(f[6]/n)+' BP XP');
row=el('div','row');info=el('div','grow');
info.appendChild(el('div','title',f[0]));
info.appendChild(el('div','desc',(parts.length?parts.join(' · ')+' per round':'No gold, silver, EXP, gems or BP XP read')+(+f[5]?' · '+f[5]+' legendary / mythic':'')));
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
function onRewards(){renderEarned();renderItems();renderTitles();renderBp();renderGoals();if(curPage==='perks')renderPerks();else if(curPage==='planner')renderPlanner();return 1;}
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
var box=$('perkGroups'),L=[],i,j,g,card,tt,chips,c,f,have,tot,got=0,list,on,col,msg,gp,sel=null,placed=false,shown=0;
if(ahk){try{L=lines(ahk.PerkList());}catch(er){}}
while(box.firstChild)box.removeChild(box.firstChild);
for(i=0;i<L.length;i++){if(+L[i][2])got++;if(L[i][0]===PSEL)sel=L[i];}
if(!sel)PSEL='';
$('perkCount').textContent=got+' / '+L.length+' collected';
for(g=0;g<PRAR.length;g++){
list=[];have=0;tot=0;
for(i=0;i<L.length;i++){
f=L[i];if(f[1]!==PRAR[g][0])continue;tot++;if(+f[2])have++;
if(PF==='miss'&&+f[2])continue;if(PF==='wish'&&f[4]!=='1')continue;
if(PT){gp=GD.perks[f[0]];if(!gp||gp.t!==PT)continue;}
list.push(f);
}
if(!list.length)continue;
shown++;col=PRAR[g][2];card=el('div','card');
tt=el('div','title',PRAR[g][1]+' · '+have+' / '+tot);tt.style.color=col;card.appendChild(tt);
chips=el('div','pchips');
for(j=0;j<list.length;j++){
f=list[j];on=+f[2]>0;
c=el('span','pchip'+(on?'':' miss')+(f[0]===PSEL?' sel':''),(f[4]==='1'?String.fromCharCode(0x2605)+' ':'')+f[0]);
c.setAttribute('data-perk',f[0]);c.setAttribute('data-wish',f[4]);
if(on){c.style.color=col;c.style.borderColor=rgba(col,f[0]===PSEL?1:.6);c.style.backgroundColor=rgba(col,.12);c.appendChild(el('span','pc',String.fromCharCode(0x00D7)+f[2]));c.title='First got '+f[3];}
else c.title='Not got yet';
chips.appendChild(c);
}
card.appendChild(chips);box.appendChild(card);
if(sel&&sel[1]===PRAR[g][0]){box.appendChild(perkInfo(sel));placed=true;}
}
if(sel&&!placed)box.insertBefore(perkInfo(sel),box.firstChild);
if(!shown){
msg=!L.length?'The perk list could not be loaded.':(PT?'No perks of this type here.':(PF==='wish'?'Your wishlist is empty. Click a perk under All, then Add to wishlist.':'You have every perk.'));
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
var s='',days={},res={},maps={},dfs={},i,d,ds=[],rs=[],ms=[],fs=[];
if(ahk){try{s=String(ahk.HistoryRows()||'');}catch(er){}}
HIST=lines(s);HISTT=new Date().getTime();
for(i=0;i<HIST.length;i++){
while(HIST[i].length<9)HIST[i].push('');
d=HIST[i][0].slice(0,10);if(!days[d]){days[d]=1;ds.push(d);}
if(!res[HIST[i][1]]){res[HIST[i][1]]=1;rs.push(HIST[i][1]);}
if(HIST[i][6]&&!maps[HIST[i][6]]){maps[HIST[i][6]]=1;ms.push(HIST[i][6]);}
if(HIST[i][7])dfs[HIST[i][7]]=1;
}
for(i=0;i<GD.diffs.length;i++){if(dfs[GD.diffs[i]])fs.push(GD.diffs[i]);}
ds.sort();ds.reverse();rs.sort();ms.sort();
fillSel('hDay','All days',ds);fillSel('hRes','All results',rs);fillSel('hMap','All maps',ms);fillSel('hDiff','All difficulties',fs);
renderHistory();renderSessions();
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
var day=$('hDay').value,rs=$('hRes').value,mp=$('hMap').value,df=$('hDiff').value,q=String($('hItem').value||'').toLowerCase(),i,f,M=[],MC=[],D={},dk=[],k,e,box,row,n,shown,col,typ,cur;
for(i=0;i<HIST.length;i++){
f=HIST[i];
if(rs&&f[1]!==rs)continue;if(mp&&f[6]!==mp)continue;if(df&&f[7]!==df)continue;if(q&&f[2].toLowerCase().indexOf(q)<0)continue;
MC.push(f);
if(day&&f[0].slice(0,10)!==day)continue;
M.push(f);
}
HM=M;renderChart(MC);renderRarBars(M);
for(i=0;i<M.length;i++){
f=M[i];k=f[0].slice(0,10);
if(!D[k]){D[k]={r:{},n:0,gold:0,silver:0,exp:0,gems:0,bpxp:0,rare:0};dk.push(k);}
e=D[k];if(!e.r[f[0]+'|'+f[1]]){e.r[f[0]+'|'+f[1]]=1;e.n++;}
n=parseInt(f[5],10)||0;typ=f[3];cur=(typ==='gold'||typ==='silver'||typ==='exp'||typ==='gems'||typ==='bpxp');
if(cur)e[typ]+=n;else if(typ!=='chest'&&(f[4]==='legendary'||f[4]==='mythic'))e.rare+=n;
}
dk.sort();dk.reverse();
box=$('hDays');while(box.firstChild)box.removeChild(box.firstChild);
if(!dk.length){box.appendChild(el('div','desc empty',HIST.length?'Nothing matches these filters.':'No history yet. Rounds are saved to history.csv while Save history is on (Missions).'));}
else{
row=el('div','hrow hhead');hcell(row,'Day','hd');hcell(row,'Rounds');hcell(row,'Gold');hcell(row,'Silver');hcell(row,'EXP');hcell(row,'Gems');hcell(row,'BP XP');hcell(row,'Leg / Myth');box.appendChild(row);
for(i=0;i<dk.length;i++){
e=D[dk[i]];row=el('div','hrow');
hcell(row,dk[i],'hd');hcell(row,e.n);hcell(row,cnum(e.gold),'',TCOL.gold);hcell(row,cnum(e.silver),'',TCOL.silver);hcell(row,cnum(e.exp),'',TCOL.exp);hcell(row,cnum(e.gems),'',TCOL.gems);hcell(row,cnum(e.bpxp),'',TCOL.bpxp);hcell(row,e.rare,'',e.rare?rarCol('legendary'):'');
box.appendChild(row);
}
}
box=$('hRows');while(box.firstChild)box.removeChild(box.firstChild);
shown=Math.min(M.length,150);
$('hRowsTitle').textContent=M.length?('Rows · newest '+shown+' of '+M.length):'Rows';
if(M.length){row=el('div','hrow hhead');hcell(row,'Time','hd');hcell(row,'Result','hr');hcell(row,'Item','hg');hcell(row,'Amount');box.appendChild(row);}
for(i=M.length-1;i>=M.length-shown;i--){
f=M[i];typ=f[3];col=TCOL[typ]||(typ==='chest'?'':rarCol(f[4]));
row=el('div','hrow');hcell(row,f[0].slice(5,16),'hd');hcell(row,f[1]+(f[6]?' · '+f[6]:''),'hr').title=f[1]+(f[6]?' · '+f[6]+(f[7]?' · '+f[7]:''):'');
hcell(row,f[2]+(f[4]&&!TCOL[typ]&&typ!=='chest'?' · '+f[4]:''),'hg',col);
if(typ==='perk'&&!GD.perks[f[2]]&&f[8])row.appendChild(nameSel(i,f[4]));
hcell(row,TCOL[typ]?cnum(f[5]):String.fromCharCode(0x00D7)+f[5]);
box.appendChild(row);
}
$('hNote').textContent=HIST.length?(HIST.length+' rows loaded from history.csv'+(HIST.length>=10000?' (the newest 10,000)':'')):'';
}
function nameSel(i,rar){
var sel=el('select','rsel hname'),o,k,list=[],j,known=!!prCol(rar);
sel.setAttribute('data-h',String(i));sel.title='Name this perk';
o=el('option','','Name it...');o.value='';sel.appendChild(o);
for(k in GD.perks){if(GD.perks.hasOwnProperty(k)&&(!known||GD.perks[k].r===rar))list.push(k);}
list.sort();
for(j=0;j<list.length;j++){o=el('option','',list[j]);o.value=list[j];sel.appendChild(o);}
return sel;
}
function namePerk(sel){
var f=HM[parseInt(sel.getAttribute('data-h'),10)],v=sel.value,ok=0;
if(!f||!v)return;
if(ahk){try{ok=ahk.NamePerkRow(f[0],f[1],f[8],f[4],v);}catch(x){}}
if(ok==1){loadHistory();renderEarned();toast('Named · '+v+' (counted on Perks)');}
else{sel.value='';toast('Could not name that row. Close history.csv if Excel has it open.');}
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
if(which==='mapk')return $('mapKeyLbl');if(which==='diffk')return $('diffKeyLbl');
if(which==='rfrom')return bindRow<0?$('addRemapTxt'):$('rk'+bindRow);
if(which==='cfrom')return bindRow<0?$('addChordTxt'):$('ck'+bindRow);return null;
}
function startBind(which,row){
if(binding||!ahk)return;
if(which!=='hook'&&which!=='switch'&&which!=='rfrom'&&which!=='rto'&&which!=='cfrom'&&which!=='cto'&&which!=='hl'&&which!=='hr'&&which!=='mapk'&&which!=='diffk')which='toggle';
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
if(which==='mapk'||which==='diffk'){
renderWhere();nm=which==='mapk'?'Map key':'Difficulty key';
toast(ok===1?(k?nm+' · '+keyName(k):nm+' removed'):(ok===2?used:'Key not changed'));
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
document.oncontextmenu=function(e){e=e||window.event;var t=e.target||e.srcElement;return !!(t&&t.tagName==='INPUT'&&t.type==='text');};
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
if((n=up(t,'idel'))){delItem(n);return;}
if(up(t,'irestore')){restoreItems();return;}
if((n=up(t,'nchip'))){delName(n);return;}
if((n=up(t,'achip'))){toggleChip(n);return;}
if(up(t,'dcnadd')){addName();return;}
if((n=up(t,'gobtn'))){showPage(n.getAttribute('data-go'));return;}
if((n=up(t,'pchip'))){k=n.getAttribute('data-perk');PSEL=(PSEL===k)?'':k;renderPerks();return;}
if((n=up(t,'wishbtn'))){toggleWish(n);return;}
if(up(t,'pclose')){PSEL='';renderPerks();return;}
if((n=up(t,'qopt'))){showQ(n.getAttribute('data-q'));return;}
if((n=up(t,'copt'))){setCM(n.getAttribute('data-m'));return;}
if((n=up(t,'qrow'))){toggleQuest(n);return;}
if(up(t,'gadd')){addGoal();return;}
if((n=up(t,'gdel'))){delGoal(n);return;}
if(up(t,'dcsave')){dcSave();return;}
if(up(t,'dctest')){dcTest();return;}
if(up(t,'dcdel')){dcDel(up(t,'dcdel'));return;}
if((n=up(t,'sndplay'))){if(ahk){try{ahk.SoundTest(n.getAttribute('data-c'));}catch(x){}}return;}
if((n=up(t,'sndpick'))){if(ahk){try{ahk.SoundPick(n.getAttribute('data-c'));}catch(x){}}return;}
if((n=up(t,'sndreset'))){v=0;if(ahk){try{v=ahk.SoundReset(n.getAttribute('data-c'));}catch(x){}}renderSounds();toast(v==1?'Back to the built-in sound':'Could not change that sound');return;}
if((n=up(t,'openfolder'))){if(ahk){try{ahk.OpenFolder(n.getAttribute('data-f'));}catch(x){}}return;}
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
if(k){if(k!==S.theme){applyTheme(k);reColor();save('theme',k);toast('Theme · '+THEMES[k].name);}return;}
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
if(t.id==='hDay'||t.id==='hRes'||t.id==='hMap'||t.id==='hDiff'){renderHistory();return;}
if(t.id==='wMap'||t.id==='wDiff'){setWhere(t.id==='wMap'?'map':'diff',t.value);return;}
if(t.id==='gType'){goalTypeUI();return;}
if(t.id==='gPerk')return;
if(t.id==='pType'){PT=t.value;renderPerks();return;}
if(t.id==='pLvl'){PLVL=parseInt(t.value,10)||0;renderPerks();return;}
if(t.id==='qDiff'||t.id==='skDiff'){QD=t.value;$('qDiff').value=QD;$('skDiff').value=QD;renderPlanner();return;}
if(t.id==='dRaid'){fillRaidDiffs();renderDrops();return;}
if(t.id==='dMap'||t.id==='dDiff'||t.id==='dRDiff'){renderDrops();return;}
if(t.getAttribute('data-same')){saveSame(t);return;}
if(t.getAttribute('data-h')){namePerk(t);return;}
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
else if(t.id==='gTarget')addGoal();
else if(t.id==='dcIn')dcSave();
else if(t.id==='dcName')addName();
else if(t.getAttribute&&t.getAttribute('data-item'))t.blur();
},false);
document.addEventListener('keyup',function(e){
var t=e.target;if(!t)return;
if(t.id==='hItem'){clearTimeout(histT);histT=setTimeout(renderHistory,250);}
else if(t.id==='skHave'||t.id==='skWant'||t.id==='skGold'){clearTimeout(histT);histT=setTimeout(renderSkills,250);}
else if(t.id==='dLuck'){clearTimeout(histT);histT=setTimeout(renderDrops,250);}
else if(t.id==='qPrest'){clearTimeout(histT);histT=setTimeout(savePrestige,400);}
},false);
window.onresize=function(){ddClose();fit();};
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
fit();buildTiles();bindRanges();initNew();sbInit();syncAll();showPage('home');showSub('theme');startClock();
try{$('verTxt').textContent='Nexus v'+ahk.Version();}catch(x){}
try{$('ghRepo').textContent=ahk.Repo();$('ghState').textContent=ahk.GhState();}catch(x){}
return 1;
}
    )"
}
; ===================== INTERFACE: JS (planner, goals, charts, alerts) =====================
NexusJS3() {
    return "
    (
var PSEL='',PT='',PLVL=0,QS='bp',QD='',CM='gold',HV=-1,CH={days:[],vals:[],mx:0},WH=['','','',''],CW=580,CHH=170;
var GTYPES=[['gold','Gold'],['silver','Silver'],['exp','EXP'],['gems','Gems'],['bpxp','BP XP'],['rounds','Rounds'],['tier','Battle pass tier'],['perk','A perk']];
var WDAY=['Sun','Mon','Tue','Wed','Thu','Fri','Sat'],MON=['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
var RAIDS=[['Trost','Trost · Attack Titan'],['Shiganshina','Shiganshina · Armored Titan'],['Shiganshina 2','Shiganshina · Colossal Titan'],['Stohess','Stohess · Female Titan']];
function fillOpts(sel,list,val){var i,o,has=false;while(sel.firstChild)sel.removeChild(sel.firstChild);for(i=0;i<list.length;i++){o=el('option','',list[i][1]);o.value=list[i][0];sel.appendChild(o);if(list[i][0]===val)has=true;}sel.value=has?val:(list.length?list[0][0]:'');}
function pairs(a){var o=[],i;for(i=0;i<a.length;i++)o.push([a[i],a[i]]);return o;}
function mapNames(){var o=[],k;for(k in GD.maps.Missions)o.push(k);return o;}
function fmtInt(n){return String(Math.round(+n||0)).replace(/\B(?=(\d{3})+(?!\d))/g,',');}
function parseAmt(s){var m=String(s||'').toLowerCase().replace(/[,\s_]/g,'').match(/^(\d+(?:\.\d+)?)([kmb]?)$/);if(!m)return 0;return Math.round(parseFloat(m[1])*(m[2]==='k'?1e3:(m[2]==='m'?1e6:(m[2]==='b'?1e9:1))));}
function pct(v){if(!(v>0))return '0%';if(v<0.01)return '<0.01%';return (v>=10?v.toFixed(1):String(parseFloat(v.toFixed(2))))+'%';}
function oneIn(v){if(!(v>0))return '';if(v>=100)return 'every time';return '1 in '+fmtInt(100/v);}
function fmtWhen(sec){var d=new Date(sec*1000);return WDAY[d.getDay()]+' '+d.getDate()+' '+MON[d.getMonth()]+' '+d.getFullYear()+', '+pad(d.getHours())+':'+pad(d.getMinutes());}
function durTxt(m){return m>=60?Math.floor(m/60)+'h '+pad(m%60)+'m':m+' min';}
function prName(r){for(var i=0;i<PRAR.length;i++){if(PRAR[i][0]===r)return PRAR[i][1];}return r;}
function prCol(r){for(var i=0;i<PRAR.length;i++){if(PRAR[i][0]===r)return PRAR[i][2];}return '';}
function sessTotals(){var f=[];if(ahk){try{f=String(ahk.SessionTotals()).split('\t');}catch(x){}}return {rounds:+f[0]||0,gold:+f[1]||0,exp:+f[2]||0,gems:+f[3]||0,bpxp:+f[4]||0,minutes:+f[5]||0};}
function initNew(){
var i,p=[],g,k,lv=[],rs=[],cv=$('hChart');
fillOpts($('gType'),GTYPES,'gold');
for(g=0;g<PRAR.length;g++){for(k in GD.perks){if(GD.perks[k].r===PRAR[g][0])p.push([k,k+' · '+PRAR[g][1]]);}}
fillOpts($('gPerk'),p,'');
fillOpts($('pType'),[['','All types'],['Body','Body'],['Offense','Offense'],['Defense','Defense'],['Support','Support']],'');
for(i=0;i<GD.ltags.length;i++)lv.push([String(i),'Level '+GD.ltags[i]]);
fillOpts($('pLvl'),lv,'0');
getWhere();QD=WH[1]||'Hard';
fillOpts($('qDiff'),pairs(GD.diffs),QD);fillOpts($('skDiff'),pairs(GD.diffs),QD);
fillOpts($('dMap'),pairs(mapNames()),WH[0]);fillOpts($('dDiff'),pairs(GD.diffs),QD);
for(i=0;i<RAIDS.length;i++){if(GD.raids[RAIDS[i][0]])rs.push(RAIDS[i]);}
fillOpts($('dRaid'),rs,'');fillRaidDiffs();
$('qPrest').value=S.prestige?String(S.prestige):'';
goalTypeUI();fillNames();
cv.onmousemove=chartMove;
cv.onmouseleave=function(){setC($('hTip'),'show',false);if(HV!==-1){HV=-1;drawChart();}};
}
function getWhere(){var f=[];if(ahk){try{f=String(ahk.Where()).split('\t');}catch(x){}}WH=[f[0]||'',f[1]||'',f[2]||'',f[3]||''];return WH;}
function renderWhere(){
var w=getWhere();
fillOpts($('wMap'),[['','Map not set']].concat(pairs(mapNames())),w[0]);
fillOpts($('wDiff'),[['','Difficulty not set']].concat(pairs(GD.diffs)),w[1]);
if(binding!=='mapk')$('mapKeyLbl').textContent=w[2]?keyName(w[2]):'None';
if(binding!=='diffk')$('diffKeyLbl').textContent=w[3]?keyName(w[3]):'None';
}
function setWhere(kind,v){
var got=v,nm=kind==='map'?'Map':'Difficulty';
if(ahk){try{got=String(ahk.SetWhere(kind,v));}catch(x){}}
renderWhere();renderTitles();
toast(got===v?(v?nm+' · '+v:nm+' not set'):'Could not change that');
}
function onWhere(){renderWhere();renderTitles();return 1;}
function goalTypeUI(){
var ty=$('gType').value,p=ty==='perk';
$('gTarget').style.display=p?'none':'';$('gPerk').style.display=p?'inline-block':'none';
$('gTarget').placeholder=ty==='tier'?'Tier':(ty==='rounds'?'25':'150k, 2m...');
}
function goalNum(f){
var p=+f[1]||0,t=+f[2]||1,ty=f[4];
if(ty==='perk')return f[3]==='1'?'Got it':'Not yet';
if(ty==='tier')return 'Tier '+p+' / '+t;
if(ty==='rounds')return p+' / '+t+' rounds';
return cnum(p)+' / '+cnum(t);
}
function renderGoals(){
var L=[],box=$('goalList'),i,f,row,head,tt,rm,bar,fill,p,t;
if(ahk){try{L=lines(ahk.GoalList());}catch(x){}}
while(box.firstChild)box.removeChild(box.firstChild);
$('goalCount').textContent=L.length+' of 3';
if(!L.length)box.appendChild(el('div','desc empty','No goals yet. Pick what to count, type an amount and click Add.'));
for(i=0;i<L.length;i++){
f=L[i];p=+f[1]||0;t=+f[2]||1;
row=el('div','goal');head=el('div','ghead');
tt=el('div','title grow',f[0]);if(f[3]==='1')tt.appendChild(el('span','ptag','REACHED'));head.appendChild(tt);
head.appendChild(el('span','gnum',goalNum(f)));
rm=el('div','btn ghost sm gdel','Remove');rm.setAttribute('data-i',String(i+1));head.appendChild(rm);
row.appendChild(head);
if(f[4]!=='perk'){bar=el('div','bpbar');fill=el('div');fill.style.width=Math.min(100,Math.floor(p*100/t))+'%';bar.appendChild(fill);row.appendChild(bar);}
box.appendChild(row);
}
}
function addGoal(){
var ty=$('gType').value,tg=ty==='perk'?'1':$('gTarget').value,pk=ty==='perk'?$('gPerk').value:'',ok=0,n=0;
if(ahk){try{n=lines(ahk.GoalList()).length;if(n<3)ok=ahk.GoalAdd(ty,tg,pk);}catch(x){}}
if(ok==1){$('gTarget').value='';renderGoals();toast('Goal added');return;}
if(n>=3)toast('You can have up to 3 goals');
else if(ty==='tier')toast('Set your battle pass on Home first, then pick a tier above yours');
else if(ty==='perk')toast('Pick a perk first');
else toast('Type an amount like 150k, 2m or 5000');
}
function delGoal(btn){
if(btn.getAttribute('data-sure')!=='1'){btn.setAttribute('data-sure','1');btn.textContent='Sure?';setTimeout(function(){btn.setAttribute('data-sure','0');btn.textContent='Remove';},2500);return;}
var ok=0;if(ahk){try{ok=ahk.GoalDel(btn.getAttribute('data-i'));}catch(x){}}
renderGoals();toast(ok==1?'Goal removed':'Could not remove that goal');
}
function onGoals(){renderGoals();return 1;}
function lnum(v){return parseFloat(Number(v).toPrecision(12));}
function perkLines(name,lvl){
var p=GD.perks[name],o=[],s,e,k,d,v,a,t,nm,j,ref,k2;
if(!p)return o;
s=p.s||{};e=p.e;
if(!e||p.i){
for(k in s){
d=s[k];ref=false;
if(e){for(j=0;j<e.length;j++){if(e[j].indexOf('{'+k+'}')>-1){ref=true;break;}}}
if(ref||k==='Speed')continue;
nm=k.replace(/_/g,' ').replace(/Cooldown/g,'CD');
if(d.Max){o.push(nm.toUpperCase()+' is capped to '+(d.Base+lvl*d.Increment).toFixed(1)+'%');}
else if(d.Multiplier){v=d.Base+lvl*d.Increment;o.push(nm.toUpperCase()+' is '+(v>1?'increased':'decreased')+' by '+(v<1?1/v:v).toFixed(2)+'x');}
else if(d.Base===undefined&&d.Increment===undefined){
for(k2 in d){v=lnum(d[k2].Base+lvl*d[k2].Increment);o.push((v%1===0?v.toFixed(1):String(v))+'% of your '+k2.replace(/_/g,' ').toUpperCase()+' changes to '+nm.toUpperCase());}
}else{
v=lnum(d.Base+lvl*d.Increment);a=Math.abs(v);
if(nm==='Spear Count')t=String(Math.floor(a));
else if(nm==='Health'||nm==='Health Regen')t=String(lnum(a));
else t=a%1===0?a.toFixed(1):String(Math.floor(a*100)/100);
t=nm.toUpperCase()+' '+((v<0||nm==='Injury Chance'||nm==='Cannon CD')?'decreases':'increases')+' by '+t;
if(nm!=='Health'&&nm!=='Health Regen'&&nm!=='Spear Count')t+='%';
o.push(t);
}
}
}
if(e){
for(j=0;j<e.length;j++){
o.push(e[j].replace(/\{([A-Za-z0-9_]+)\}/g,function(m,key){
var dd=s[key],vv;if(!dd||dd.Base===undefined)return m;
vv=lnum(dd.Base+lvl*dd.Increment);
if(key==='Increased_Damage'||key==='Support_Increase'||key==='Skill_Increase')return vv.toFixed(2);
if(key.indexOf('Seconds')>-1)return String(vv)+'s';
if(/^(Strike|Shift|Extra|Ignore|Input|Boost_Dashes|Regen|Flare_Cap|Aggro_Range)$/.test(key))return String(Math.floor(vv));
return (vv%1===0?vv.toFixed(1):String(vv))+'%';
}));
}
}
return o;
}
function perkInfo(f){
var name=f[0],p=GD.perks[name],card=el('div','card pinfo'),head=el('div','ghead'),tt,wb,on=f[4]==='1',ls,i,meta;
tt=el('div','title grow',name);tt.style.color=prCol(f[1]);head.appendChild(tt);
wb=el('div','btn ghost sm wishbtn',on?String.fromCharCode(0x2605)+' On wishlist':'Add to wishlist');
wb.setAttribute('data-perk',name);wb.setAttribute('data-wish',on?'1':'0');head.appendChild(wb);
head.appendChild(el('div','btn ghost sm pclose','Close'));
card.appendChild(head);
meta=prName(f[1])+' · '+(p?p.t:'type unknown')+' · level '+GD.ltags[PLVL]+' ('+PLVL+' of 10)';
meta+=+f[2]?' · you have '+String.fromCharCode(0x00D7)+f[2]+', first on '+f[3]:' · not got yet';
card.appendChild(el('div','desc',meta));
ls=perkLines(name,PLVL);
if(!ls.length)card.appendChild(el('div','pline','Nexus has no details for this perk in its copy of the game data.'));
for(i=0;i<ls.length;i++)card.appendChild(el('div','pline',ls[i]));
return card;
}
function setCM(m){
CM=m;var os=document.querySelectorAll('#chartSeg .copt'),i,idx=0,on;
for(i=0;i<os.length;i++){on=os[i].getAttribute('data-m')===m;setC(os[i],'active',on);if(on)idx=i;}
$('cglider').style.left=(3+idx*64)+'px';renderHistory();
}
function dayKey(d){return d.getFullYear()+'-'+pad(d.getMonth()+1)+'-'+pad(d.getDate());}
function renderChart(rows){
var now=new Date(),i,k,d,idx={},days=[],vals=[],seen={},f,mx=0;
for(i=13;i>=0;i--){d=new Date(now.getFullYear(),now.getMonth(),now.getDate()-i);idx[dayKey(d)]=days.length;days.push(d);vals.push(0);}
for(i=0;i<rows.length;i++){
f=rows[i];k=f[0].slice(0,10);if(!idx.hasOwnProperty(k))continue;
if(CM==='rounds'){if(!seen[f[0]+'|'+f[1]]){seen[f[0]+'|'+f[1]]=1;vals[idx[k]]++;}}
else if(f[3]===CM)vals[idx[k]]+=parseInt(f[5],10)||0;
}
for(i=0;i<vals.length;i++){if(vals[i]>mx)mx=vals[i];}
CH={days:days,vals:vals,mx:mx};HV=-1;setC($('hTip'),'show',false);drawChart();
}
function chartMetric(v){return CM==='rounds'?v+(v===1?' round':' rounds'):cnum(v)+(CM==='gold'?' gold':(CM==='silver'?' silver':(CM==='exp'?' EXP':' BP XP')));}
function roundTop(g,x,y,w,h,r){g.beginPath();g.moveTo(x,y+h);g.lineTo(x,y+r);g.arcTo(x,y,x+r,y,r);g.lineTo(x+w-r,y);g.arcTo(x+w,y,x+w,y+r,r);g.lineTo(x+w,y+h);g.closePath();g.fill();}
function drawChart(){
var cv=$('hChart'),g,b=(Z||1)*(DPR||1),top=20,bot=CHH-22,n=CH.vals.length,slot=CW/(n||1),bw=Math.min(24,slot*0.62),i,x,y,h,v,mx=CH.mx,th=T||THEMES.midnight,bi=-1,by=0;
if(!cv||!cv.getContext)return;
g=cv.getContext('2d');
cv.width=Math.round(CW*b);cv.height=Math.round(CHH*b);g.setTransform(b,0,0,b,0,0);g.clearRect(0,0,CW,CHH);
g.fillStyle=th.dark?'rgba(255,255,255,.08)':'rgba(30,40,80,.10)';g.fillRect(0,bot,CW,1);
g.textAlign='center';g.textBaseline='alphabetic';
if(!mx){g.fillStyle=th.muted;g.font='12px Segoe UI';g.fillText('No rounds in the last 14 days with these filters',CW/2,CHH/2);return;}
g.fillRect(0,top,CW,1);g.fillRect(0,Math.round((top+bot)/2),CW,1);
g.font='11px Segoe UI';
for(i=0;i<n;i++){
v=CH.vals[i];x=i*slot+(slot-bw)/2;h=v?Math.max(2,(bot-top)*v/mx):0;y=bot-h;
if(v){g.globalAlpha=(HV<0||HV===i)?1:0.5;g.fillStyle=th.accent;roundTop(g,x,y,bw,h,Math.min(4,h,bw/2));g.globalAlpha=1;}
if(v===mx&&bi<0){bi=i;by=y;}
if((n-1-i)%2===0){g.fillStyle=th.muted;g.fillText(String(CH.days[i].getDate()),x+bw/2,CHH-6);}
}
g.fillStyle=th.text;g.font='600 11px Segoe UI';g.fillText(chartMetric(mx),Math.max(40,Math.min(CW-40,bi*slot+slot/2)),by-6);
}
function chartMove(e){
e=e||window.event;
var cv=$('hChart'),r=cv.getBoundingClientRect(),n=CH.vals.length,i,tip=$('hTip'),d,x,h,slot;
if(!n||!CH.mx||!(r.right-r.left>0))return;
slot=CW/n;i=Math.floor((e.clientX-r.left)/(r.right-r.left)*CW/slot);if(i<0||i>=n)i=-1;
if(i===HV)return;
HV=i;drawChart();
if(i<0){setC(tip,'show',false);return;}
d=CH.days[i];tip.textContent=WDAY[d.getDay()]+' '+d.getDate()+' '+MON[d.getMonth()]+' · '+chartMetric(CH.vals[i]);
h=CH.vals[i]?Math.max(2,(CHH-42)*CH.vals[i]/CH.mx):0;
x=Math.max(85,Math.min(CW-85,i*slot+slot/2));
tip.style.width='170px';tip.style.textAlign='center';tip.style.left=(x-85)+'px';tip.style.top=Math.max(0,CHH-22-h-40)+'px';
setC(tip,'show',true);
}
function renderRarBars(rows){
var box=$('hRar'),c={},i,f,typ,mx=0,row,tr,fl,list=[],k,known={};
for(i=0;i<rows.length;i++){f=rows[i];typ=f[3];if(TCOL[typ]||typ==='chest'||!f[4])continue;c[f[4]]=(c[f[4]]||0)+(parseInt(f[5],10)||0);}
for(i=0;i<RAR.length;i++){known[RAR[i][0]]=1;if(c[RAR[i][0]])list.push([RAR[i][1],c[RAR[i][0]],RAR[i][2]]);}
for(k in c){if(c.hasOwnProperty(k)&&!known[k]&&c[k])list.push([k.charAt(0).toUpperCase()+k.slice(1),c[k],prCol(k)||'#9CA3AF']);}
while(box.firstChild)box.removeChild(box.firstChild);
if(!list.length){box.appendChild(el('div','desc empty','No item or perk drops in these rows.'));return;}
for(i=0;i<list.length;i++){if(list[i][1]>mx)mx=list[i][1];}
for(i=0;i<list.length;i++){
row=el('div','rbar');row.appendChild(el('span','rl',list[i][0]));
tr=el('div','rt');fl=el('div','rf');fl.style.width=Math.max(1,Math.round(list[i][1]*100/mx))+'%';fl.style.backgroundColor=list[i][2];tr.appendChild(fl);row.appendChild(tr);
row.appendChild(el('span','rn',fmtInt(list[i][1])));row.title=list[i][0]+' · '+fmtInt(list[i][1]);
box.appendChild(row);
}
}
function renderSessions(){
var box=$('hSess'),L=[],i,f,row,m,sv=false;
if(ahk){try{L=lines(ahk.SessionRows());}catch(x){}}
while(box.firstChild)box.removeChild(box.firstChild);
if(!L.length){box.appendChild(el('div','desc empty','No sessions saved yet.'));return;}
for(i=0;i<L.length;i++){if(+L[i][11])sv=true;}
row=el('div','hrow hhead');hcell(row,'Started','hd');hcell(row,'Length');hcell(row,'Rounds');hcell(row,'Gold');if(sv)hcell(row,'Silver');hcell(row,'EXP');hcell(row,'BP XP');hcell(row,'Best drop','hg');box.appendChild(row);
for(i=L.length-1;i>=0&&i>=L.length-30;i--){
f=L[i];m=parseInt(f[2],10)||0;
row=el('div','hrow');hcell(row,String(f[0]).slice(5,16),'hd');hcell(row,durTxt(m));hcell(row,f[3]);
hcell(row,cnum(f[4]),'',TCOL.gold);if(sv)hcell(row,cnum(f[11]),'',TCOL.silver);hcell(row,cnum(f[5]),'',TCOL.exp);hcell(row,cnum(f[7]),'',TCOL.bpxp);
hcell(row,f[9]||'-','hg').title=(f[9]||'')+(f[10]?' · '+f[10]:'');
box.appendChild(row);
}
}
function showQ(id){
var os=document.querySelectorAll('#qseg .qopt'),i,idx=0,on,ids=['bp','sk','dr'];
QS=id;
for(i=0;i<os.length;i++){on=os[i].getAttribute('data-q')===id;setC(os[i],'active',on);if(on)idx=i;}
$('qglider').style.left=(3+idx*92)+'px';
for(i=0;i<ids.length;i++)setC($('q-'+ids[i]),'show',ids[i]===id);
renderPlanner();
}
function renderPlanner(){if(QS==='sk')renderSkills();else if(QS==='dr')renderDrops();else renderPass();}
function doneSet(){var o={},a=String(S.bpDone||'').split('|'),i;for(i=0;i<a.length;i++){if(a[i])o[a[i]]=1;}return o;}
function savePrestige(){var v=parseInt($('qPrest').value,10);if(isNaN(v)||v<0)v=0;if(v>999)v=999;if(v!==S.prestige)save('prestige',v);renderPass();}
function toggleQuest(n){
var tag=n.getAttribute('data-q'),d=doneSet(),a=[],k,on;
if(n.getAttribute('data-open')!=='1'){toast('That week has not opened yet');return;}
on=!d[tag];if(on)d[tag]=1;else delete d[tag];
for(k in d){if(d.hasOwnProperty(k))a.push(k);}
save('bpDone',a.join('|'));renderPass();toast((on?'Done · ':'Not done · ')+tag);
}
function questText(q){
var a=GD.pass.amounts[q[1]],tx=GD.qtext[q[1]]||q[1].replace(/_/g,' '),r=a?a[0]+'-'+a[1]:'?';
tx=tx.replace('{x}',a&&a[2]?'X':r);if(q[2])tx+=' in '+q[2];if(a&&a[2])tx+=' (X is '+r+', scaled by the game)';
return tx;
}
function bpBase(){var o=[],i;for(i=0;i<GD.diffs.length;i++)o.push(GD.diffs[i]+' '+GD.bp[GD.diffs[i]]);return o.join(', ');}
function tierReward(type,val,mult,dif,pr){
if(mult){var c=GD.gold[dif]?GD.gold[dif][1]:0;return fmtInt(Math.floor(c*(mult+pr/25)))+' Gold';}
if(type==='Gems'||type==='Spins')return fmtInt(val)+' '+type;
return (val>1?val+String.fromCharCode(0x00D7)+' ':'')+type;
}
function renderPass(){
var P=GD.pass,now=new Date().getTime()/1000,left=P.end-now,days=Math.max(0,Math.ceil(left/86400)),f=[],t,x,m,got,r,i,j,q,wk,hd,open,box,row,d=doneSet(),qopen=0,qlater=0,dif=$('qDiff').value||'Hard',pr=parseInt(S.prestige,10)||0,per,src,need,last=P.tiers.length,plan,rounds,qxp,nextWeek=-1,dn,tr,nx;
if(ahk){try{f=String(ahk.BpInfo()).split('\t');}catch(er){}}
t=parseInt(f[0],10)||0;x=parseInt(f[1],10)||0;m=parseInt(f[2],10)||0;got=parseInt(f[3],10)||0;r=parseInt(f[4],10)||0;
for(i=0;i<P.weeks.length;i++){
open=now>=P.weeks[i][0];if(!open&&nextWeek<0)nextWeek=i;
for(j=0;j<P.weeks[i][1].length;j++){if(!d[P.weeks[i][1][j][0]]){if(open)qopen++;else qlater++;}}
}
$('bpSeason').textContent=left>0?'Season ends '+fmtWhen(P.end)+' · '+days+(days===1?' day':' days')+' left':'This battle pass season has ended';
if(!m)plan='Set your tier and XP on Home (Battle pass card) to get an estimate.';
else{
need=t>=last?0:Math.max(0,(last-t)*m-x);
per=(r&&got)?got/r:GD.bp[dif];src=(r&&got)?'your average this session':'the game base for '+dif;
qxp=(qopen+qlater)*1000;
if(need<=0)plan='Tier '+t+' · you have reached the last tier ('+last+').';
else{
rounds=Math.max(0,Math.ceil((need-qxp)/per));
plan='Tier '+t+' of '+last+' · '+fmtInt(need)+' BP XP to go. About '+fmtInt(rounds)+' rounds at '+fmtInt(per)+' BP XP per round ('+src+'), plus the '+(qopen+qlater)+' quests not ticked ('+fmtInt(qxp)+' XP).';
if(rounds&&days>0)plan+=' That is about '+fmtInt(Math.ceil(rounds/days))+' rounds a day until the end.';
}
}
$('bpPlan').textContent=plan;
$('bpPlanNote').textContent='Assumes every tier needs '+(m?fmtInt(m)+' XP like your current one':'the same XP')+': the game sends that number per tier and Nexus only knows the one you typed. Base BP XP per mission or raid in the game: '+bpBase()+'. Waves give none.';
box=$('bpWeeks');while(box.firstChild)box.removeChild(box.firstChild);
for(i=P.weeks.length-1;i>=0;i--){
open=now>=P.weeks[i][0];if(!open&&i!==nextWeek)continue;
dn=0;for(j=0;j<P.weeks[i][1].length;j++){if(d[P.weeks[i][1][j][0]])dn++;}
wk=el('div','wk');hd=el('div','wkh');
hd.appendChild(el('span','grow','Week '+(i+1)+(open?'':' · opens '+fmtWhen(P.weeks[i][0]))));
hd.appendChild(el('span','',dn+' / '+P.weeks[i][1].length+' done'));wk.appendChild(hd);
for(j=0;j<P.weeks[i][1].length;j++){
q=P.weeks[i][1][j];
row=el('div','qrow'+(d[q[0]]?' done':'')+(open?'':' shut'));row.setAttribute('data-q',q[0]);row.setAttribute('data-open',open?'1':'0');
row.appendChild(el('span','qc sym',String.fromCharCode(d[q[0]]?0x2611:0x2610)));
row.appendChild(el('span','qt',questText(q)));row.appendChild(el('span','qx','+'+fmtInt(q[3])+' XP'));
wk.appendChild(row);
}
box.appendChild(wk);
}
if(!box.firstChild)box.appendChild(el('div','desc empty','No weeks open yet.'));
box=$('bpTiers');while(box.firstChild)box.removeChild(box.firstChild);
row=el('div','trow hhead');row.appendChild(el('span','tn','Tier'));row.appendChild(el('span','','Free'));row.appendChild(el('span','','Premium'));box.appendChild(row);
for(i=0;i<last;i++){
tr=P.tiers[i];
row=el('div','trow'+(m&&i+1<=t?' got':'')+(m&&i+1===t+1?' next':''));
row.appendChild(el('span','tn','Tier '+(i+1)));row.appendChild(el('span','',tierReward(tr[0],tr[1],tr[2],dif,pr)));row.appendChild(el('span','',tierReward(tr[3],tr[4],tr[5],dif,pr)));
box.appendChild(row);
}
$('bpTierDesc').textContent='Free and premium reward for each tier. Gold uses the game formula for '+dif+' at prestige '+pr+' (both set above).'+(m?' Faded tiers are the ones you have reached.':'');
nx=m?box.children[Math.min(t+1,last)]:null;
box.scrollTop=nx?Math.max(0,(nx.offsetTop||0)-(box.offsetTop||0)-70):0;
}
function renderSkills(){
var have=parseInt($('skHave').value,10),want=parseInt($('skWant').value,10),gold=parseAmt($('skGold').value),dif=$('skDiff').value||'Hard',i,c,tot=0,box=$('skList'),row,st=sessTotals(),per,src,need,rn;
if(isNaN(have)||have<0)have=0;if(have>500)have=500;if(isNaN(want)||want<1)want=1;if(want>30)want=30;
while(box.firstChild)box.removeChild(box.firstChild);
row=el('div','hrow hhead');hcell(row,'Skill','hd');hcell(row,'Gold');hcell(row,'Running total','hg');box.appendChild(row);
for(i=0;i<want;i++){
c=Math.floor(GD.skill[0]*Math.pow(GD.skill[1],have+i));tot+=c;
row=el('div','hrow');hcell(row,'Skill '+(have+i+1),'hd');hcell(row,fmtInt(c),'',TCOL.gold);hcell(row,fmtInt(tot),'hg');box.appendChild(row);
}
$('skTotal').textContent=fmtInt(tot)+' gold for '+want+(want===1?' skill':' skills')+' (skills with their own price are not counted)';
per=(st.rounds&&st.gold)?st.gold/st.rounds:(GD.gold[dif]?GD.gold[dif][1]:0);
src=(st.rounds&&st.gold)?'your average this session':'the game base for '+dif+', before boosts and map bonuses';
need=tot-gold;
if(need<=0)$('skRounds').textContent='You have enough: '+fmtInt(-need)+' gold left over.';
else{
rn=per>0?Math.ceil(need/per):0;
$('skRounds').textContent=(gold?fmtInt(need)+' more gold. ':'')+'About '+fmtInt(rn)+' rounds at '+fmtInt(per)+' gold per round ('+src+').'+(st.minutes>=5&&st.rounds?' At this session pace that is about '+durTxt(Math.round(rn*st.minutes/st.rounds))+'.':'');
}
}
function fillRaidDiffs(){
var r=GD.raids[$('dRaid').value],o=[],i,cur=$('dRDiff').value||QD;
if(r){for(i=0;i<GD.diffs.length;i++){if((r.Free&&r.Free[GD.diffs[i]])||(r.Premium&&r.Premium[GD.diffs[i]]))o.push([GD.diffs[i],GD.diffs[i]]);}}
fillOpts($('dRDiff'),o,cur);
}
function dSection(box,title,rows){
var row=el('div','hrow hhead'),i,c;
hcell(row,title,'hg');hcell(row,'Chance');hcell(row,'About','hr');box.appendChild(row);
if(!rows.length){box.appendChild(el('div','desc empty','Nothing on this difficulty.'));return;}
for(i=0;i<rows.length;i++){
row=el('div','hrow');c=hcell(row,rows[i][0],'hg');if(rows[i][2])c.appendChild(el('span','dtag','LUCK'));
hcell(row,pct(rows[i][1]));hcell(row,oneIn(rows[i][1]),'hr');box.appendChild(row);
}
}
function byChance(a,b){return b[1]-a[1];}
function binTail(n,k,p){
var lp=[],i,mx=-Infinity,lo=0,hi=0,tot=0,v,q=1-p,r;
if(!(p>0))return [1,k>0?0:1];
if(!(q>0))return [k>=n?1:0,1];
r=Math.log(p/q);lp[0]=n*Math.log(q);
for(i=0;i<n;i++)lp[i+1]=lp[i]+Math.log((n-i)/(i+1))+r;
for(i=0;i<=n;i++){if(lp[i]>mx)mx=lp[i];}
for(i=0;i<=n;i++){v=Math.exp(lp[i]-mx);tot+=v;if(i<=k)lo+=v;if(i>=k)hi+=v;}
return [lo/tot,hi/tot];
}
function luckWord(n,k,pc){
var t,e;
if(n<1)return ['-',''];
k=Math.min(k,n);t=binTail(n,k,Math.min(1,pc/100));e=n*pc/100;
if(k>e&&t[1]<0.05)return ['Luckier','#22C55E'];
if(k<e&&t[0]<0.05)return ['Less lucky','#E5484D'];
return ['As expected',''];
}
function histRows(){var now=new Date().getTime(),s='',i;if(HISTT&&now-HISTT<30000)return HIST;if(ahk){try{s=String(ahk.HistoryRows()||'');}catch(x){}}HIST=lines(s);for(i=0;i<HIST.length;i++){while(HIST[i].length<9)HIST[i].push('');}HISTT=now;return HIST;}
function renderLuck(mp,df,lk,prs,its){
var box=$('lkList'),H=histRows(),i,f,k,n,r,lab,rk={},rounds=0,per={},pt=0,skip=0,got={},row,w,c,want={},list=[];
for(i=0;i<prs.length;i++)want[prs[i][0]]=1;
for(i=0;i<H.length;i++){
f=H[i];if(f[6]!==mp||f[7]!==df)continue;
k=f[0]+'|'+f[1];if(!rk[k]){rk[k]=1;rounds++;}
n=parseInt(f[5],10)||0;
if(f[3]==='perk'||/divine fragment/i.test(f[2])){
r=f[3]==='perk'?(GD.perks[f[2]]?GD.perks[f[2]].r:f[4]):'divine';
lab=r==='divine'?'Divine Fragment':(r?r.charAt(0).toUpperCase()+r.slice(1)+' Perk':'');
if(want[lab]){per[lab]=(per[lab]||0)+n;pt+=n;}else skip+=n;
}else{lab=String(f[2]).toLowerCase();if(!got[lab])got[lab]={};got[lab][k]=1;}
}
$('lkTitle').textContent='Your drops vs. the odds · '+mp+' · '+df;
while(box.firstChild)box.removeChild(box.firstChild);
if(!rounds){$('lkNote').textContent='No rounds in history.csv with '+mp+' and '+df+' yet. Pick your map and difficulty on Home before you play, so rounds are saved with them.';return;}
$('lkNote').textContent=fmtInt(rounds)+(rounds===1?' round':' rounds')+' and '+fmtInt(pt)+(pt===1?' perk':' perks')+' saved with this map and difficulty. The game odds use luck '+lk+' from above. Luckier or Less lucky means a result this far from the odds happens less than 5% of the time by chance.'+(skip?' '+fmtInt(skip)+(skip===1?' perk':' perks')+' with a rarity not in this table left out.':'')+(rounds<20?' Under 20 rounds the numbers still move a lot.':'');
row=el('div','hrow hhead');hcell(row,'Drop','hg');hcell(row,'Game');hcell(row,'You');hcell(row,'','hr');box.appendChild(row);
for(i=0;i<prs.length;i++)list.push([prs[i][0],prs[i][1],per[prs[i][0]]||0,pt,' of '+fmtInt(pt)+' perks']);
for(i=0;i<its.length;i++){c=0;lab=its[i][0].toLowerCase();if(got[lab]){for(k in got[lab]){if(got[lab].hasOwnProperty(k))c++;}}list.push([its[i][0],Math.min(100,its[i][1]),c,rounds,' of '+fmtInt(rounds)+' rounds']);}
for(i=0;i<list.length;i++){
f=list[i];w=luckWord(f[3],f[2],f[1]);
row=el('div','hrow');hcell(row,f[0],'hg');hcell(row,pct(f[1]));
c=hcell(row,f[3]?pct(f[2]*100/f[3]):'-');c.title=fmtInt(f[2])+f[4];
hcell(row,w[0],'hr',w[1]?ink(w[1]):'');
box.appendChild(row);
}
}
function renderDrops(){
var mp=$('dMap').value,df=$('dDiff').value,lk=parseFloat($('dLuck').value),box=$('dList'),od=GD.odds[df]||{},first='',sum=0,o={},k,v,i,rows=[],items=[],tb,raid,rdf,c,list,tot,w,chs=[['Free','Raider\'s Chest (free)'],['Premium','Emperor\'s Trove (premium)']];
if(!(lk>0&&lk<=100))lk=1;
for(i=0;i<GD.rars.length;i++){if((od[GD.rars[i]]||0)>0){first=GD.rars[i];break;}}
for(i=0;i<GD.rars.length;i++){k=GD.rars[i];v=od[k]||0;if(!v)continue;if(k!==first&&(k==='Epic'||k==='Legendary'||k==='Mythic'||k==='Divine'))v*=lk;o[k]=v;sum+=v;}
for(i=0;i<GD.rars.length;i++){k=GD.rars[i];if(o[k])rows.push([k==='Divine'?'Divine Fragment':k+' Perk',o[k]*100/sum,k!==first&&(k==='Epic'||k==='Legendary'||k==='Mythic'||k==='Divine')]);}
tb=GD.drops[mp]&&GD.drops[mp][df]?GD.drops[mp][df]:{};
for(k in tb){if(tb.hasOwnProperty(k))items.push([k,tb[k]*lk,true]);}
tb=GD.ddrops[df]||{};
for(k in tb){if(tb.hasOwnProperty(k))items.push([k,tb[k]*lk,true]);}
items.sort(byChance);
$('dTitle').textContent='Missions · '+mp+' · '+df+(lk!==1?' · luck '+lk:'');
while(box.firstChild)box.removeChild(box.firstChild);
dSection(box,'Perk rarity',rows);dSection(box,'Item drops',items);renderLuck(mp,df,lk,rows,items);
box=$('dRaidList');while(box.firstChild)box.removeChild(box.firstChild);
raid=GD.raids[$('dRaid').value];rdf=$('dRDiff').value;
for(c=0;c<chs.length;c++){
tb=raid&&raid[chs[c][0]]?raid[chs[c][0]][rdf]:null;list=[];tot=0;
if(tb){for(k in tb){if(!tb.hasOwnProperty(k))continue;w=tb[k][0]*(tb[k][1]?lk:1);tot+=w;list.push([k,w,!!tb[k][1]]);}}
for(i=0;i<list.length;i++)list[i][1]=tot>0?list[i][1]*100/tot:0;
list.sort(byChance);dSection(box,chs[c][1],list);
}
}
function renderAlerts(){var s='';if(ahk){try{s=String(ahk.WebhookInfo()||'');}catch(x){}}$('dcInfo').textContent=s?'Connected · '+s:'No webhook set';$('dcState').textContent=s?'Webhook set':'No webhook';setC($('dcDot'),'on',!!s);renderSounds();}
function renderDiscord(){renderAlerts();renderChips('dcRarChips','dcRars');renderNames();}
var DRAR=[['common','Common'],['uncommon','Uncommon'],['rare','Rare'],['epic','Epic'],['legendary','Legendary'],['mythic','Mythic'],['divine','Divine']];
function listOn(k,r){return (','+S[k]+',').indexOf(','+r+',')>-1;}
function renderChips(id,k){
var box=$(id),i,c,on,col,r;if(!box)return;
while(box.firstChild)box.removeChild(box.firstChild);
for(i=0;i<DRAR.length;i++){
r=DRAR[i][0];on=listOn(k,r);col=rarCol(r)||prCol(r)||'#9CA3AF';
c=el('span','rchip achip'+(on?'':' off'),DRAR[i][1]);c.setAttribute('data-r',r);c.setAttribute('data-k',k);
c.style.color=col;c.style.borderColor=on?rgba(col,.7):'transparent';c.style.backgroundColor=rgba(col,on?.14:.06);
box.appendChild(c);
}
}
function toggleChip(n){
var k=n.getAttribute('data-k'),r=n.getAttribute('data-r'),a=[],i,on,nm='';
for(i=0;i<DRAR.length;i++){on=listOn(k,DRAR[i][0]);if(DRAR[i][0]===r){on=!on;nm=DRAR[i][1]+(on?' on':' off');}if(on)a.push(DRAR[i][0]);}
save(k,a.join(','));renderChips(k==='dcRars'?'dcRarChips':'sndRarChips',k);
toast((k==='dcRars'?'Discord · ':'Rare drop sound · ')+nm);
}
function dcNameList(){var a=String(S.dcNames||'').split('|'),o=[],i;for(i=0;i<a.length;i++){if(a[i])o.push(a[i]);}return o;}
function renderNames(){
var box=$('dcNameChips'),a=dcNameList(),i,c;
while(box.firstChild)box.removeChild(box.firstChild);
if(!a.length){box.appendChild(el('div','desc empty','No names yet.'));return;}
for(i=0;i<a.length;i++){c=el('span','pchip nchip',a[i]);c.setAttribute('data-n',a[i]);c.title='Click to remove';c.appendChild(el('span','pc',String.fromCharCode(0x00D7)));box.appendChild(c);}
}
function addName(){
var v=String($('dcName').value||'').replace(/[|\t\r\n]/g,' ').replace(/^\s+|\s+$/g,'').slice(0,30),a=dcNameList(),i;
if(v.length<3){toast('Type at least 3 letters of a perk or item name');return;}
for(i=0;i<a.length;i++){if(a[i].toLowerCase()===v.toLowerCase()){toast('Already on the list');return;}}
if(a.length>=20){toast('You can have up to 20 names');return;}
a.push(v);save('dcNames',a.join('|'));$('dcName').value='';renderNames();toast('Discord · posting drops named '+v);
}
function delName(n){var v=n.getAttribute('data-n'),a=dcNameList(),o=[],i;for(i=0;i<a.length;i++){if(a[i]!==v)o.push(a[i]);}save('dcNames',o.join('|'));renderNames();toast('Removed · '+v);}
function fillNames(){
var seen={},a=[],k,m,d;
for(k in GD.perks){if(GD.perks.hasOwnProperty(k)){a.push(k);seen[k]=1;}}
for(m in GD.drops){for(d in GD.drops[m]){for(k in GD.drops[m][d]){if(!seen[k]){seen[k]=1;a.push(k);}}}}
for(d in GD.ddrops){for(k in GD.ddrops[d]){if(!seen[k]){seen[k]=1;a.push(k);}}}
if(ahk){try{m=String(ahk.ItemNames()||'').split('|');for(d=0;d<m.length;d++){if(m[d]&&!seen[m[d]]){seen[m[d]]=1;a.push(m[d]);}}}catch(x){}}
a.sort();NAMES=a;
}
var DD=null,DDSB=null,DDV='',DDT='',DDTT=0,ddOn=0,NAMES=[];
function isRsel(n){return !!(n&&n.tagName==='SELECT'&&(' '+n.className+' ').indexOf(' rsel ')>-1);}
function ddVis(n){var p=n,c;while(p&&p.nodeType===1){c=' '+p.className+' ';if((c.indexOf(' page ')>-1||c.indexOf(' sub ')>-1)&&c.indexOf(' show ')<0)return false;p=p.parentNode;}return !!(n.offsetWidth||n.offsetHeight);}
function ddIn(n){var b=$('ddPop');return !!(DD&&n&&((b&&b.contains(n))||(DDSB&&DDSB.tr.contains(n))));}
function ddClose(){
if(!DD)return;var b=$('ddPop'),s=DD.src;DD=null;ddOn=0;
if(s)setC(s,'ddon',false);
if(b){setC(b,'on',false);setC(b,'scroll',false);while(b.firstChild)b.removeChild(b.firstChild);}
if(DDSB)sbSync(DDSB);
}
function ddOpen(src,kind,items,cur){
ddClose();var b=$('ddPop');if(!b||!items.length)return;
var r=src.getBoundingClientRect(),vw=document.documentElement.clientWidth||860,vh=document.documentElement.clientHeight||540,i,d,need,below,above,mh,top,w;
for(i=0;i<items.length;i++){d=el('div','ddo'+(i===cur?' sel':'')+(items[i].dis?' dis':''),items[i].t);if(String(items[i].t).length>30)d.title=items[i].t;d.setAttribute('data-dd',String(i));b.appendChild(d);}
b.style.left='0px';b.style.top='0px';b.style.maxHeight='none';b.style.minWidth=Math.round(r.right-r.left)+'px';
setC(b,'on',true);DD={src:src,kind:kind,items:items,hi:-1};ddOn=1;
need=b.offsetHeight;below=vh-r.bottom-10;above=r.top-54;
if(below>=Math.min(need,160)||below>=above){mh=Math.min(need,below,264);top=r.bottom+4;}
else{mh=Math.min(need,above,264);top=r.top-4-mh;}
b.style.maxHeight=Math.max(mh,Math.min(need,90))+'px';b.style.top=Math.round(top)+'px';
setC(b,'scroll',b.scrollHeight>b.clientHeight+1);
w=b.offsetWidth;b.style.left=Math.round(Math.max(8,Math.min(r.left,vw-w-8)))+'px';
if(!DDSB&&typeof sbMake==='function'&&$('app')){DDSB=sbMake(b,$('app'),function(){return !!DD&&(' '+b.className+' ').indexOf(' scroll ')>-1;});DDSB.tr.style.zIndex='31';}
if(kind==='sel')setC(src,'ddon',true);
ddHi(cur,1);if(DDSB)sbSync(DDSB);
}
function ddHi(i,how){
if(!DD)return;var b=$('ddPop'),n;
if(DD.hi>-1&&b.childNodes[DD.hi])setC(b.childNodes[DD.hi],'hi',false);
DD.hi=(i>-1&&i<DD.items.length)?i:-1;if(DD.hi<0)return;
n=b.childNodes[DD.hi];setC(n,'hi',true);
if(how===1)b.scrollTop=Math.max(0,n.offsetTop-Math.round((b.clientHeight-n.offsetHeight)/2));
else if(how===2)return;
else if(n.offsetTop<b.scrollTop+4)b.scrollTop=n.offsetTop-4;
else if(n.offsetTop+n.offsetHeight>b.scrollTop+b.clientHeight-4)b.scrollTop=n.offsetTop+n.offsetHeight-b.clientHeight+4;
}
function ddMove(d,n){
if(!DD)return;var k=DD.items.length,i=DD.hi<0?(d>0?-1:k):DD.hi,j=i,c;n=n||1;
for(c=0;c<n;c++){j+=d;while(j>=0&&j<k&&DD.items[j].dis)j+=d;if(j<0||j>=k)break;i=j;}
if(i>=0&&i<k&&i!==DD.hi)ddHi(i);
}
function ddType(ch){
var now=new Date().getTime(),k=DD.items.length,i,j,s;
DDT=(now-DDTT<800)?DDT+ch:ch;DDTT=now;s=DD.hi<0?0:(DDT.length>1?DD.hi:DD.hi+1);
for(i=0;i<k;i++){j=(s+i)%k;if(!DD.items[j].dis&&String(DD.items[j].t).toLowerCase().indexOf(DDT)===0){ddHi(j);return;}}
}
function ddFire(n){try{var e=document.createEvent('HTMLEvents');e.initEvent('change',true,false);n.dispatchEvent(e);}catch(x){}}
function ddPick(i){
if(!DD||i<0||i>=DD.items.length||DD.items[i].dis)return;
var src=DD.src,kind=DD.kind,v=DD.items[i].v;ddClose();
if(!document.body.contains(src))return;
if(kind==='sel'){if(src.selectedIndex!==i){src.selectedIndex=i;ddFire(src);}return;}
src.value=v;DDV=v;try{src.focus();src.setSelectionRange(v.length,v.length);}catch(x){}
}
function ddSel(sel){var o=sel.options,a=[],i;for(i=0;i<o.length;i++)a.push({t:o[i].text,v:o[i].value,dis:!!o[i].disabled});ddOpen(sel,'sel',a,sel.selectedIndex);}
function ddNames(all){
var inp=$('dcName'),v=String(inp.value||'').replace(/^\s+|\s+$/g,'').toLowerCase(),a=[],b=[],i,n,it=[];
if(!v&&!all){ddClose();return;}
for(i=0;i<NAMES.length;i++){n=NAMES[i].toLowerCase();if(!v||n.indexOf(v)===0)a.push(NAMES[i]);else if(n.indexOf(v)>0)b.push(NAMES[i]);}
a=a.concat(b);if(a.length===1&&a[0].toLowerCase()===v)a=[];
for(i=0;i<a.length&&i<80;i++)it.push({t:a[i],v:a[i]});
if(!it.length){ddClose();return;}
ddOpen(inp,'list',it,-1);
}
document.addEventListener('mousedown',function(e){
var t=e.target;
if(ddIn(t)){if(!(DDSB&&DDSB.tr.contains(t)))e.preventDefault();return;}
if(isRsel(t)){
e.preventDefault();
if(DD&&DD.src===t){ddClose();return;}
ddClose();if(e.button===0&&!t.disabled&&ddVis(t))ddSel(t);
return;
}
if(DD&&t!==DD.src)ddClose();
},true);
document.addEventListener('click',function(e){
var n=up(e.target,'ddo');
if(n&&ddIn(n)){ddPick(parseInt(n.getAttribute('data-dd'),10));e.stopPropagation();}
},true);
document.addEventListener('mouseover',function(e){
var n=up(e.target,'ddo');if(n&&ddIn(n))ddHi(parseInt(n.getAttribute('data-dd'),10),2);
},true);
document.addEventListener('mousewheel',function(e){if(DD&&!ddIn(e.target))ddClose();},true);
document.addEventListener('input',function(e){
var t=e.target,v;if(!t||t.id!=='dcName')return;v=String(t.value||'');
if(v===DDV)return;DDV=v;if(document.activeElement===t)ddNames(false);
},false);
document.addEventListener('keydown',function(e){
var k=e.keyCode,t=e.target,s;
if(!DD){
if(isRsel(t)&&(k===115||k===32||(e.altKey&&(k===38||k===40)))){e.preventDefault();e.stopPropagation();if(!t.disabled&&ddVis(t))ddSel(t);}
else if(t&&t.id==='dcName'&&k===40){e.preventDefault();ddNames(true);}
return;
}
if(k===9){ddClose();return;}
if(k===27){ddClose();e.preventDefault();e.stopPropagation();return;}
if(k===13||(k===32&&DD.kind==='sel')){
if(DD.hi>-1){ddPick(DD.hi);e.preventDefault();e.stopPropagation();}
else{s=DD.kind;ddClose();if(s==='sel'){e.preventDefault();e.stopPropagation();}}
return;
}
if(k===38||k===40)ddMove(k===40?1:-1);
else if(DD.kind==='sel'&&(k===33||k===34))ddMove(k===34?1:-1,8);
else if(DD.kind==='sel'&&(k===35||k===36))ddMove(k===35?1:-1,DD.items.length);
else if(DD.kind==='sel'&&!e.ctrlKey&&!e.altKey&&((k>=48&&k<=57)||(k>=65&&k<=90)))ddType(String.fromCharCode(k).toLowerCase());
else return;
e.preventDefault();e.stopPropagation();
},true);
function dcSave(){
var v=String($('dcIn').value||'').replace(/^\s+|\s+$/g,''),ok=0,clip=false;
if(!v){try{v=String(ahk.ClipText()||'');}catch(x){}clip=true;}
if(!v){toast('Copy your webhook link first, or paste it in the box');return;}
if(ahk){try{ok=ahk.SetWebhook(v);}catch(x){}}
if(ok==1){$('dcIn').value='';renderAlerts();toast('Webhook saved · click Test to try it');}
else toast(clip?'No Discord webhook link on the clipboard':'That is not a Discord webhook link');
}
function dcTest(){var ok=0;if(ahk){try{ok=ahk.DcTest();}catch(x){}}toast(ok==1?'Test sent · check your Discord channel':'Save a webhook first');}
function dcDel(btn){
var s='';if(ahk){try{s=String(ahk.WebhookInfo()||'');}catch(x){}}
if(!s){toast('No webhook set');return;}
if(btn.getAttribute('data-sure')!=='1'){btn.setAttribute('data-sure','1');btn.textContent='Sure?';setTimeout(function(){btn.setAttribute('data-sure','0');btn.textContent='Remove';},2500);return;}
btn.setAttribute('data-sure','0');btn.textContent='Remove';
try{ahk.SetWebhook('');}catch(x){}
renderAlerts();toast('Webhook removed');
}
function renderSounds(){
var box=$('sndList'),L=[],i,f,row,info,b;
if(ahk){try{L=lines(ahk.SoundList());}catch(x){}}
while(box.firstChild)box.removeChild(box.firstChild);
for(i=0;i<L.length;i++){
f=L[i];row=el('div','row');info=el('div','grow');
info.appendChild(el('div','title',f[1]));info.appendChild(el('div','desc',f[2]?'Your file · '+f[2]:'Built-in sound'));row.appendChild(info);
b=el('div','btn ghost sm sndplay','Play');b.setAttribute('data-c',f[0]);row.appendChild(b);
b=el('div','btn ghost sm sndpick','Choose');b.setAttribute('data-c',f[0]);row.appendChild(b);
if(f[2]){b=el('div','btn ghost sm sndreset','Reset');b.setAttribute('data-c',f[0]);row.appendChild(b);}
box.appendChild(row);
}
}
function onSounds(msg){renderSounds();if(msg)toast(String(msg));return 1;}
var SBS=[];
function sbMake(sc,host,on){
var tr=el('div','sbar'),th=el('div','sthumb'),o={sc:sc,tr:tr,th:th,on:on,k:'',drag:null};
tr.appendChild(th);host.appendChild(tr);
sc.addEventListener('scroll',function(){sbSync(o);},false);
th.addEventListener('mousedown',function(e){
var r=tr.getBoundingClientRect(),q=th.getBoundingClientRect(),room=(r.bottom-r.top)-(q.bottom-q.top);
o.drag={y:e.clientY,top:sc.scrollTop,k:room>0?(sc.scrollHeight-sc.clientHeight)/room:0};
setC(tr,'drag',true);e.preventDefault();e.stopPropagation();
},false);
tr.addEventListener('mousedown',function(e){
if(e.target===th)return;
var q=th.getBoundingClientRect();sc.scrollTop+=(e.clientY<q.top?-1:1)*Math.round(sc.clientHeight*0.85);e.preventDefault();
},false);
tr.addEventListener('mousewheel',function(e){sc.scrollTop-=e.wheelDelta||0;e.preventDefault();},false);
SBS.push(o);return o;
}
function sbSync(o){
var sc=o.sc,ch=sc.clientHeight,sh=sc.scrollHeight,st=sc.scrollTop,trh,thh,top,k;
if(!(o.on()&&sh>ch+2)){if(o.k!=='off'){setC(o.tr,'on',false);o.k='off';}return;}
trh=Math.max(20,ch-12);thh=Math.max(28,Math.round(trh*ch/sh));top=Math.round((trh-thh)*Math.min(1,st/Math.max(1,sh-ch)));
k=sc.offsetTop+','+sc.offsetLeft+','+sc.offsetWidth+','+trh+','+thh+','+top;
if(k===o.k)return;o.k=k;
o.tr.style.top=(sc.offsetTop+6)+'px';o.tr.style.left=(sc.offsetLeft+sc.offsetWidth-10)+'px';o.tr.style.height=trh+'px';
o.th.style.height=thh+'px';o.th.style.top=top+'px';setC(o.tr,'on',true);
}
function sbTick(){for(var i=0;i<SBS.length;i++)sbSync(SBS[i]);}
function sbInit(){
var m=document.querySelectorAll('.main')[0],i,w;
if(!m||SBS.length)return;
for(i=0;i<PAGES.length;i++){(function(p){if(p)sbMake(p,m,function(){return (' '+p.className+' ').indexOf(' show ')>-1;});})($('page-'+PAGES[i]));}
w=document.querySelectorAll('.twrap');
for(i=0;i<w.length;i++){(function(sc){var h=sc.parentNode,cs=h.currentStyle||{};if(!cs.position||cs.position==='static')h.style.position='relative';sbMake(sc,h,function(){return sc.offsetWidth>0;});})(w[i]);}
document.addEventListener('mousemove',function(e){var i,o;for(i=0;i<SBS.length;i++){o=SBS[i];if(o.drag)o.sc.scrollTop=o.drag.top+(e.clientY-o.drag.y)*o.drag.k;}},false);
document.addEventListener('mouseup',function(){var i;for(i=0;i<SBS.length;i++){if(SBS[i].drag){SBS[i].drag=null;setC(SBS[i].tr,'drag',false);}}},false);
setInterval(sbTick,250);sbTick();
}
    )"
}

; ===================== INTERFACE: game data (Planner, perk details, drop tables) =====================
; Copied from the game's own modules in a decompile of AOTR made in Dec 2026, only
; to show them: ReplicatedStorage\Modules\Storage\Perks, Pass, Quest, Values, Drops
; and Objectives (built by gen_gamedata.js). They go out of date when the game updates.
NexusData() {
    return "
    (
var GD={
src:'AOTR decompile, Storage modules, Dec 2026',
diffs:['Easy','Normal','Hard','Severe','Aberrant','Freedom'],
rars:['Common','Rare','Epic','Legendary','Mythic','Divine'],
perks:{
'Enhanced Metabolism':{'r':'common','t':'Body','s':{'Health_Regen':{'Base':2,'Increment':0.1}},'e':null,'i':0},
'Mighty':{'r':'common','t':'Offense','s':{'ODM_Damage':{'Base':5,'Increment':0.5}},'e':null,'i':0},
'Cripple':{'r':'common','t':'Offense','s':{'Crit_Damage':{'Base':5,'Increment':0.5}},'e':null,'i':0},
'Lucky':{'r':'common','t':'Offense','s':{'Crit_Chance':{'Base':2.5,'Increment':0.25}},'e':null,'i':0},
'Hollow':{'r':'common','t':'Offense','s':{'Swing_Speed':{'Base':2.5,'Increment':0.25}},'e':null,'i':0},
'Enduring':{'r':'common','t':'Defense','s':{'Ignore':{'Base':1,'Increment':0.1}},'e':['Ignore up to {Ignore} injury(s)'],'i':0},
'Fortitude':{'r':'common','t':'Defense','s':{'Health':{'Base':10,'Increment':1.5}},'e':null,'i':0},
'Gear Beginner':{'r':'common','t':'Support','s':{'ODM_Control':{'Base':2.5,'Increment':0.25}},'e':null,'i':0},
'First Aid':{'r':'common','t':'Support','s':{'Extra':{'Base':1,'Increment':0.1}},'e':['Gain {Extra} more bandage(s)'],'i':0},
'Critical Hunter':{'r':'rare','t':'Body','s':{'Crit_Chance':{'Base':5,'Increment':0.5},'Blade_Durability':{'Base':7.5,'Increment':0.75}},'e':null,'i':0},
'Forceful':{'r':'rare','t':'Offense','s':{'ODM_Damage':{'Base':7.5,'Increment':0.75}},'e':null,'i':0},
'Mangle':{'r':'rare','t':'Offense','s':{'Crit_Damage':{'Base':10,'Increment':1}},'e':null,'i':0},
'Blessed':{'r':'rare','t':'Offense','s':{'Crit_Chance':{'Base':5,'Increment':0.5}},'e':null,'i':0},
'Lightweight':{'r':'rare','t':'Offense','s':{'Swing_Speed':{'Base':5,'Increment':0.5}},'e':null,'i':0},
'Tough':{'r':'rare','t':'Defense','s':{'Damage_Reduction':{'Base':3.5,'Increment':0.4}},'e':null,'i':0},
'Unyielding':{'r':'rare','t':'Defense','s':{'Ignore':{'Base':2,'Increment':0.1}},'e':['Ignore up to {Ignore} injury(s)'],'i':0},
'Protection':{'r':'rare','t':'Defense','s':{'Injury_Chance':{'Base':5,'Increment':0.5}},'e':null,'i':0},
'Heightened Vitality':{'r':'rare','t':'Defense','s':{'Health':{'Base':25,'Increment':2.5}},'e':null,'i':0},
'Gear Intermediate':{'r':'rare','t':'Support','s':{'ODM_Control':{'Base':7.5,'Increment':0.25},'ODM_Speed':{'Base':5,'Increment':0.25}},'e':null,'i':0},
'Fully Stocked':{'r':'rare','t':'Support','s':{'Extra':{'Base':2,'Increment':0.1}},'e':['Gain {Extra} more bandage(s)'],'i':0},
'Experimental Shells':{'r':'rare','t':'Support','s':{'AoE':{'Base':25,'Increment':2.5}},'e':['AOE increased by {AoE} for flares/acoustic shells'],'i':0},
'Solo':{'r':'epic','t':'Body','s':{'All':{'Base':5,'Increment':0.25}},'e':['ALL ODM stats increase by {All}'],'i':0},
'Resilient':{'r':'epic','t':'Body','s':{'Shift':{'Base':1,'Increment':0.1},'Awakening_Bar':{'Base':5,'Increment':0.5}},'e':['Maximum shifts increase by {Shift}','Awakening Bar fills {Awakening_Bar} faster'],'i':0},
'Reckless Abandon':{'r':'epic','t':'Offense','s':{'Crit_Damage':{'Base':20,'Increment':1},'Crit_Chance':{'Base':-10,'Increment':0.25}},'e':null,'i':0},
'Flawed Release':{'r':'epic','t':'Offense','s':{'Crit_Chance':{'Base':10,'Increment':1},'Crit_Damage':{'Base':-30,'Increment':0.5}},'e':null,'i':0},
'Focus':{'r':'epic','t':'Offense','s':{'Crit_Damage':{'Base':10,'Increment':0.5},'Crit_Chance':{'Base':3,'Increment':0.2}},'e':null,'i':0},
'Peerless Strength':{'r':'epic','t':'Offense','s':{'ODM_Damage':{'Base':10,'Increment':1}},'e':null,'i':0},
'Mutilate':{'r':'epic','t':'Offense','s':{'Crit_Damage':{'Base':20,'Increment':1.5}},'e':null,'i':0},
'Luminous':{'r':'epic','t':'Offense','s':{'Crit_Chance':{'Base':10,'Increment':0.5}},'e':null,'i':0},
'Speedy':{'r':'epic','t':'Offense','s':{'Swing_Speed':{'Base':10,'Increment':0.5}},'e':null,'i':0},
'Butcher':{'r':'epic','t':'Offense','s':{'Strike':{'Base':2,'Increment':0.1}},'e':['Can now hit {Strike} more limbs at once'],'i':0},
'Warrior':{'r':'epic','t':'Offense','s':{'Shifter_Damage':{'Base':7.5,'Increment':0.75}},'e':null,'i':0},
'Hardy':{'r':'epic','t':'Defense','s':{'Damage_Reduction':{'Base':10,'Increment':0.5}},'e':null,'i':0},
'Unbreakable':{'r':'epic','t':'Defense','s':{'Ignore':{'Base':3,'Increment':0.1}},'e':['Ignore up to {Ignore} injury(s)'],'i':0},
'Safeguard':{'r':'epic','t':'Defense','s':{'Injury_Chance':{'Base':12,'Increment':0.4}},'e':null,'i':0},
'Stalwart Durability':{'r':'epic','t':'Defense','s':{'Health':{'Base':50,'Increment':2.5}},'e':null,'i':0},
'Gear Expert':{'r':'epic','t':'Support','s':{'ODM_Control':{'Base':10,'Increment':0.25},'ODM_Speed':{'Base':7.5,'Increment':0.25}},'e':null,'i':0},
'Adrenaline':{'r':'epic','t':'Support','s':{'Chance':{'Base':8,'Increment':1},'Regenerate_2':{'Base':5,'Increment':0.25}},'e':['{Chance} chance to restore {Regenerate_2} HEALTH per kill'],'i':0},
'Siphoning':{'r':'epic','t':'Support','s':{'Regenerate':{'Base':1,'Increment':0.1}},'e':['Gas Bar increases by {Regenerate} per kill'],'i':0},
'Trauma Battery':{'r':'epic','t':'Support','s':{'Bonus':{'Base':2.5,'Increment':0.25}},'e':['Allies\' recover {Bonus} HEALTH whenever you use a heal'],'i':0},
'Munitions Expert':{'r':'epic','t':'Support','s':{'Spear_Count':{'Base':1,'Increment':0.1}},'e':null,'i':0},
'Tyrant\'s Stare':{'r':'legendary','t':'Body','s':{'ODM_Damage':{'Crit_Chance':{'Base':25,'Increment':1.5},'Crit_Damage':{'Base':15,'Increment':1}},'Crit_Chance':{'Max':true,'Base':0,'Increment':1}},'e':null,'i':0},
'Flame Rhapsody':{'r':'legendary','t':'Body','s':{'Crit_Damage':{'Multiplier':true,'Base':2,'Increment':0.03},'Crit_Chance':{'Max':true,'Base':5,'Increment':0.75}},'e':null,'i':0},
'Wind Rhapsody':{'r':'legendary','t':'Body','s':{'Crit_Chance':{'Multiplier':true,'Base':2,'Increment':0.04},'Crit_Damage':{'Multiplier':true,'Base':0.5,'Increment':0.01}},'e':null,'i':0},
'Perfect Form':{'r':'legendary','t':'Body','s':{'ODM_Damage':{'Base':7.5,'Increment':0.25},'Speed':{'Base':70,'Increment':-2}},'e':['Deal maximum DAMAGE with {Speed} of your maximum SPEED'],'i':1},
'Perfect Soul':{'r':'legendary','t':'Body','s':{'All':{'Base':7.5,'Increment':0.25}},'e':['ALL ODM stats increase by {All}'],'i':0},
'Indefatigable':{'r':'legendary','t':'Body','s':{'Shift':{'Base':2,'Increment':0.1},'Awakening_Bar':{'Base':15,'Increment':1}},'e':['Maximum shifts increase by {Shift}','Awakening Bar fills {Awakening_Bar} faster'],'i':0},
'Unparalleled Strength':{'r':'legendary','t':'Offense','s':{'ODM_Damage':{'Base':15,'Increment':1}},'e':null,'i':0},
'Eviscerate':{'r':'legendary','t':'Offense','s':{'Crit_Damage':{'Base':30,'Increment':2}},'e':null,'i':0},
'Sanctified':{'r':'legendary','t':'Offense','s':{'Crit_Chance':{'Base':15,'Increment':0.5}},'e':null,'i':0},
'Peerless Focus':{'r':'legendary','t':'Offense','s':{'Crit_Chance':{'Base':7.5,'Increment':0.25},'Crit_Damage':{'Base':20,'Increment':1}},'e':null,'i':0},
'Carnifex':{'r':'legendary','t':'Offense','s':{'Strike':{'Base':3,'Increment':0.2}},'e':['Can now hit {Strike} more limbs at once'],'i':0},
'Warchief':{'r':'legendary','t':'Offense','s':{'Shifter_Damage':{'Base':12,'Increment':0.8}},'e':null,'i':0},
'Bombardier':{'r':'legendary','t':'Offense','s':{'Cannon_Damage':{'Base':15,'Increment':1},'Cannon_AoE':{'Base':7.5,'Increment':0.5},'Cannon_Cooldown':{'Base':5,'Increment':0.25}},'e':null,'i':0},
'Peerless Constitution':{'r':'legendary','t':'Defense','s':{'Damage_Reduction':{'Base':15,'Increment':0.5},'Injury_Chance':{'Base':15,'Increment':1}},'e':null,'i':0},
'Robust':{'r':'legendary','t':'Defense','s':{'Damage_Reduction':{'Base':20,'Increment':0.75}},'e':null,'i':0},
'Invincible':{'r':'legendary','t':'Defense','s':{'Ignore':{'Base':3,'Increment':0.2}},'e':['Ignore up to {Ignore} injury(s)'],'i':0},
'Aegis':{'r':'legendary','t':'Defense','s':{'Injury_Chance':{'Base':25,'Increment':1.5}},'e':null,'i':0},
'Font of Vitality':{'r':'legendary','t':'Defense','s':{'Health':{'Base':100,'Increment':2.5}},'e':null,'i':0},
'Peerless Commander':{'r':'legendary','t':'Support','s':{'Support_Increase':{'Base':1.1,'Increment':0.015},'Regen':{'Base':2.5,'Increment':0.25},'Seconds':{'Base':15,'Increment':1}},'e':['Flares and orders have their effects multiplied by {Support_Increase}x','ALL party members\' HEALTH REGEN increased by {Regen} for {Seconds} after using an order','Acoustic flares force Abnormals to drop players'],'i':0},
'Courage Catalyst':{'r':'legendary','t':'Support','s':{'Skill_Cooldown_Seconds':{'Base':0.75,'Increment':0.025},'Seconds':{'Base':5,'Increment':0.5},'ODM_Control':{'Base':4,'Increment':0.2}},'e':['Allies\' SKILL CD reduced by {Skill_Cooldown_Seconds} per kill','Allies\' ODM CONTROL increased by {ODM_Control} for {Seconds} per kill'],'i':0},
'Gear Master':{'r':'legendary','t':'Support','s':{'ODM_Control':{'Base':12.5,'Increment':0.25},'ODM_Speed':{'Base':10,'Increment':0.25}},'e':null,'i':0},
'Exhumation':{'r':'legendary','t':'Support','s':{'Regenerate':{'Base':2,'Increment':0.2}},'e':['Gas Bar increases by {Regenerate} per kill'],'i':0},
'Sixth Sense':{'r':'legendary','t':'Support','s':{'ODM_Range':{'Base':7.5,'Increment':0.25}},'e':['You can see the outlines of ALL titans'],'i':1},
'Munitions Master':{'r':'legendary','t':'Support','s':{'Spear_Count':{'Base':2,'Increment':0.2}},'e':null,'i':0},
'Founder\'s Blessing':{'r':'mythic','t':'Body','s':{'Shift':{'Base':3,'Increment':0.2},'Awakening_Bar':{'Base':25,'Increment':1},'Shifter_All':{'Base':10,'Increment':0.5},'Aggro_Range':{'Base':100,'Increment':5}},'e':['Maximum shifts increase by {Shift}','Awakening Bar fills {Awakening_Bar} faster','Aggro range increases by {Aggro_Range}m','ALL TITAN stats increase by {Shifter_All}'],'i':1},
'Heavenly Restriction':{'r':'mythic','t':'Body','s':{'All':{'Base':15,'Increment':1.5},'Kill_Chance':{'Base':10,'Increment':1},'Damage_Resistance':{'Base':10,'Increment':0.5}},'e':['ALL equipped skills are disabled','ALL ODM stats increase by {All}','{Kill_Chance} chance to instantly execute titans upon injuring them','DAMAGE RESISTANCE increases by {Damage_Resistance}'],'i':1},
'Maximum Firepower':{'r':'mythic','t':'Body','s':{'Spear_Count':{'Base':2,'Increment':0.2},'Spear_Speed':{'Base':20,'Increment':2},'TS_All':{'Base':10,'Increment':0.5}},'e':['ALL TS stats increase by {TS_All}','Spears no longer have recoil when fired'],'i':1},
'Kengo':{'r':'mythic','t':'Offense','s':{'Strike':{'Base':2,'Increment':0.2},'ODM_Damage':{'Base':25,'Increment':1.5},'Blade_Durability':{'Base':10,'Increment':1}},'e':['Can now hit {Strike} more limbs at once'],'i':1},
'Black Flash':{'r':'mythic','t':'Offense','s':{'Crit_Increase':{'Base':0.3,'Increment':0.03}},'e':['Every 1.0% of SPEED gives an extra {Crit_Increase} CRIT DAMAGE','Dashes have 10.0% more speed and phase through titans','Deal maximum DAMAGE every critical hit'],'i':1},
'Art of War':{'r':'mythic','t':'Offense','s':{'Shifter_Damage':{'Base':30,'Increment':1},'Punching_Speed':{'Base':7.5,'Increment':0.25}},'e':null,'i':0},
'Everlasting Flame':{'r':'mythic','t':'Offense','s':{'Blast_Radius':{'Base':15,'Increment':1.5},'Burn_Damage':{'Base':7.5,'Increment':1.25}},'e':['Every hit with ODM does {Burn_Damage} BURN DAMAGE'],'i':1},
'Blitzkrieg':{'r':'mythic','t':'Offense','s':{'Cannon_Damage':{'Base':25,'Increment':1.5},'Cannon_AoE':{'Base':12.5,'Increment':0.75},'Cannon_Cooldown':{'Base':10,'Increment':0.5}},'e':['CANNON SHOTS inflict BURN on hit'],'i':1},
'Immortal':{'r':'mythic','t':'Defense','s':{'Health':{'Base':100,'Increment':2.5},'Damage_Reduction':{'Base':22.5,'Increment':0.75},'Injury_Chance':{'Base':15,'Increment':0.75}},'e':null,'i':0},
'Adaptation':{'r':'mythic','t':'Defense','s':{'Increased_Damage':{'Base':2,'Increment':-0.05},'Health_Regen':{'Base':3,'Increment':0.2}},'e':['Take {Increased_Damage}x more DAMAGE','Getting hit by an attack 2 times makes you immune to that attack, stacking up to 3 times [DAMAGE immunity is half as effective whilst shifted]'],'i':1},
'Tatsujin':{'r':'mythic','t':'Support','s':{'ODM_Range':{'Base':15,'Increment':1},'ODM_Speed':{'Base':10,'Increment':1},'ODM_Control':{'Base':15,'Increment':1},'ODM_Gas':{'Base':10,'Increment':0.5}},'e':null,'i':0},
'Font of Inspiration':{'r':'mythic','t':'Support','s':{'Support_Resistance':{'Base':10,'Increment':0.5},'Support_Increase':{'Base':1.25,'Increment':0.025}},'e':['Flares and orders have their cooldowns halved, and their effects multiplied by {Support_Increase}x','Orders can now be used mid-air','DAMAGE RESISTANCE increases by {Support_Resistance} for those affected by your orders'],'i':0},
'Soulfeed':{'r':'mythic','t':'Support','s':{'Regenerate':{'Base':1.5,'Increment':0.1},'Regenerate_3':{'Base':0.75,'Increment':0.075}},'e':['Gas Bar increases by {Regenerate} per kill','HEALTH increases by {Regenerate_3} per kill','You can see the outlines of ALL titans'],'i':0},
'Explosive Fortune':{'r':'mythic','t':'Support','s':{'Conserve_Chance':{'Base':5,'Increment':0.25},'TS_Chance':{'Base':5,'Increment':0.25}},'e':['{TS_Chance} chance to regain 1 spear per kill'],'i':1},
'Unwavering Belief':{'r':'mythic','t':'Support','s':{'Skill_Cooldown_Seconds':{'Base':1.5,'Increment':0.05},'Seconds':{'Base':5,'Increment':0.5},'Skill_Increase':{'Base':2,'Increment':-0.05}},'e':['ALL party members\' SKILL CD reduced by {Skill_Cooldown_Seconds} per kill','SKILL CD is multiplied by {Skill_Increase}x'],'i':0},
'Mankind\'s Strongest':{'r':'divine','t':'Body','s':{'ODM_All':{'Base':20,'Increment':1.5},'Speed':{'Base':45,'Increment':-2.5},'Durability_Chance':{'Base':10,'Increment':0.5},'Buff':{'Base':10,'Increment':0.5},'Bleed_Damage':{'Base':15,'Increment':1.5},'Hook_Speed':{'Base':30,'Increment':1}},'e':['ALL ODM stats increase by {ODM_All}','Deal maximum DAMAGE with {Speed} of your maximum SPEED','Every 3 critical hits recovers {Durability_Chance} BLADE DURABILITY','Every 10s, alternate between +{Buff} DAMAGE/CRIT DAMAGE','Every hit with ODM does {Bleed_Damage} BLEED DAMAGE'],'i':1},
'Sanguine Destroyer':{'r':'divine','t':'Body','s':{'Spear_Count':{'Base':4,'Increment':0.4},'Conserve_Chance':{'Base':10,'Increment':0.5},'TS_All':{'Base':20,'Increment':1.5},'Self_Damage':{'Base':30,'Increment':1}},'e':['ALL TS stats increase by {TS_All}','Explosions deal {Self_Damage} less self DAMAGE','Spears no longer have recoil when fired','Every hit with TS inflicts CORROSION'],'i':1},
'Avatar of Ymir':{'r':'divine','t':'Body','s':{'Shift':{'Base':4,'Increment':0.3},'Awakening_Bar':{'Base':35,'Increment':2},'Aggro_Range':{'Base':175,'Increment':7.5},'Shifter_All':{'Base':20,'Increment':1.5},'Shift_Damage':{'Base':30,'Increment':2.5}},'e':['You can shift at 60.0% Awakening Bar','Maximum shifts increase by {Shift}','Awakening Bar fills {Awakening_Bar} faster','Aggro range increases by {Aggro_Range}m','ALL TITAN stats increase by {Shifter_All}','Shifting deals {Shift_Damage} DAMAGE to titans within the area','Every 3 hits in titan form inflicts FEAR'],'i':1},
'Godforged':{'r':'divine','t':'Offense','s':{'Strike':{'Base':3,'Increment':0.3},'ODM_Damage':{'Base':45,'Increment':2},'Blade_Durability':{'Base':25,'Increment':1.5},'Crit_Damage':{'Base':30,'Increment':2},'Crit_Chance':{'Base':15,'Increment':0.5},'Buff':{'Base':5,'Increment':0.1}},'e':['Can now hit {Strike} more limbs at once','Each hit increases DAMAGE/CRIT DAMAGE by {Buff}, up to 5 stacks, resetting after 5s without a hit'],'i':1},
'Stormwrath':{'r':'divine','t':'Offense','s':{'Shifter_Damage':{'Base':50,'Increment':1.5},'Punching_Speed':{'Base':15,'Increment':1},'Skill_Cooldown_Reduction':{'Base':20,'Increment':1},'Shifter_All_2':{'Base':15,'Increment':1},'Buff':{'Base':10,'Increment':1}},'e':['ALL TITAN stats increase by {Shifter_All_2} for 20s after shifting','Using a skill grants {Buff} DAMAGE for 5s'],'i':1},
'Eternal':{'r':'divine','t':'Defense','s':{'Health':{'Base':150,'Increment':5},'Damage_Reduction':{'Base':35,'Increment':1},'Injury_Chance':{'Base':25,'Increment':1.5},'Input':{'Base':1,'Increment':0.1},'Awakening_Bar_Cost':{'Base':35,'Increment':-1},'Stack_Damage':{'Base':5,'Increment':2},'Stack_Damage_Cap':{'Base':50,'Increment':5}},'e':['Escape grabs with {Input} less input(s)','Ignore 1 killing blow at the cost of {Awakening_Bar_Cost} Awakening Bar','Getting hit grants +{Stack_Damage} DAMAGE to your next hit, stacking up to {Stack_Damage_Cap}'],'i':1},
'Foresight':{'r':'divine','t':'Defense','s':{'Ignore':{'Base':4,'Increment':0.2},'Dodge_Chance':{'Base':10,'Increment':1},'Buff':{'Base':20,'Increment':1.5},'Buff_Resistance':{'Base':15,'Increment':1.5}},'e':['Ignore up to {Ignore} injury(s)','Automatically escape grabs','{Dodge_Chance} chance to dodge an incoming attack','Skills lose their I-Frames, but deal {Buff} more DAMAGE, grant knockback immunity and {Buff_Resistance} DAMAGE RESISTANCE whilst being used','Receiving a killing blow whilst using a skill does not kill you'],'i':0},
'Branching Paths':{'r':'divine','t':'Support','s':{'Ammo_Chance':{'Base':4,'Increment':0.4},'Ally_Damage':{'Base':0.3,'Increment':0.02},'Ally_Regenerate':{'Base':2.5,'Increment':0.15},'Ally_Regenerate_3':{'Base':2,'Increment':0.1}},'e':['ALL party members\' have a {Ammo_Chance} chance to regain 1 blade segment/spear per kill','ALL party members\' DAMAGE increases by {Ally_Damage} per kill, up to 30.0%','ALL party members\' Gas Bar increases by {Ally_Regenerate} per kill','ALL party members\' HEALTH increases by {Ally_Regenerate_3} per kill','You can see the outlines of ALL titans'],'i':0},
'Wings of Freedom':{'r':'divine','t':'Support','s':{'ODM_Range':{'Base':30,'Increment':1},'ODM_Speed':{'Base':25,'Increment':1},'ODM_Control':{'Base':30,'Increment':1},'ODM_Gas':{'Base':20,'Increment':1},'All':{'Base':10,'Increment':0.5},'Boost_Dashes':{'Base':1,'Increment':0}},'e':['ALL ODM stats increase by {All}','Dashes have 15.0% more speed, phase through titans and have I-Frames','Boost Dash increases by {Boost_Dashes} and dashing consumes 25.0% less gas'],'i':1},
'15th Commander':{'r':'divine','t':'Support','s':{'Support_Increase':{'Base':1.6,'Increment':0.04},'Flare_Cap':{'Base':5,'Increment':0.5}},'e':['Flares and orders have their cooldowns halved, and their effects multiplied by {Support_Increase}x','Flares force titans to drop any grabbed players, mark up to {Flare_Cap} more titans and inflict FEAR','Orders can now be used mid-air','Flares and orders now cover the entire map'],'i':0}
},
ltags:['K','J','I','H','G','F','E','D','C','B','A'],
odds:{'Easy':{'Common':95.7,'Rare':4,'Epic':0.3},'Normal':{'Common':91.4,'Rare':8,'Epic':0.6},'Hard':{'Common':82.5,'Rare':16,'Epic':1.2,'Legendary':0.3},'Severe':{'Common':65,'Rare':32,'Epic':2.4,'Legendary':0.6},'Aberrant':{'Rare':93.8,'Epic':4.8,'Legendary':1.2,'Mythic':0.2},'Freedom':{'Epic':95.425,'Legendary':3.6,'Mythic':0.6,'Divine':0.375}},
gold:{'Easy':[44,875],'Normal':[128,2550],'Hard':[280,7000],'Severe':[413,16500],'Aberrant':[800,40000],'Freedom':[2090,110000]},
xp:{'Easy':[15,350],'Normal':[50,1020],'Hard':[90,2300],'Severe':[105,4125],'Aberrant':[160,8000],'Freedom':[380,20000]},
bp:{'Easy':10,'Normal':20,'Hard':35,'Severe':60,'Aberrant':100,'Freedom':175},
maps:{'Missions':{'Shiganshina':['Skirmish','Breach','Random'],'Trost':['Skirmish','Protect','Random'],'Outskirts':['Skirmish','Escort','Random'],'Forest':['Skirmish','Guard','Random'],'Utgard':['Skirmish','Defend','Random'],'Docks':['Skirmish','Stall','Random'],'Stohess':['Skirmish','Random'],'Chapel':['Skirmish','Random']},'Raids':{'Shiganshina':['Armored Titan','Colossal Titan'],'Trost':['Attack Titan'],'Stohess':['Female Titan']},'Waves':{'Trost':['Waves']}},
drops:{'Shiganshina':{'Easy':{'Blood Vial':0.14},'Normal':{'Blood Vial':0.28},'Hard':{'Kitsune Mask':0.24,'Blood Vial':0.42},'Severe':{'Kitsune Mask':0.32,'Blood Vial':0.56},'Aberrant':{'Slime Pal':0.1,'Kitsune Mask':0.4,'Blood Vial':0.7},'Freedom':{'Slime Pal':0.3,'Kitsune Mask':0.48,'Blood Vial':0.84}},'Trost':{'Easy':{'Recon Visor':0.3},'Normal':{'Recon Visor':0.6},'Hard':{'Shogun\'s Helm':0.24,'Recon Visor':0.9},'Severe':{'Shogun\'s Helm':0.32,'Recon Visor':1.2},'Aberrant':{'Slime Pal':0.1,'Shogun\'s Helm':0.4,'Recon Visor':1.5},'Freedom':{'Slime Pal':0.3,'Shogun\'s Helm':0.48,'Recon Visor':1.8}},'Outskirts':{'Easy':{'Midnight Mask':0.3},'Normal':{'Midnight Mask':0.6},'Hard':{'Grimmjow\'s Mask':0.24,'Midnight Mask':0.9},'Severe':{'Grimmjow\'s Mask':0.32,'Midnight Mask':1.2},'Aberrant':{'Slime Pal':0.1,'Grimmjow\'s Mask':0.4,'Midnight Mask':1.5},'Freedom':{'Slime Pal':0.3,'Grimmjow\'s Mask':0.48,'Midnight Mask':1.8}},'Forest':{'Easy':{'Mushroom Hat':0.14},'Normal':{'Mushroom Hat':0.28},'Hard':{'Warrior\'s Medallion':0.24,'Mushroom Hat':0.42},'Severe':{'Warrior\'s Medallion':0.32,'Mushroom Hat':0.56},'Aberrant':{'Slime Pal':0.1,'Warrior\'s Medallion':0.4,'Mushroom Hat':0.7},'Freedom':{'Slime Pal':0.3,
'Warrior\'s Medallion':0.48,'Mushroom Hat':0.84}},'Utgard':{'Easy':{'Kitsune Ribbon':0.14,'Wizard Hat':0.3},'Normal':{'Kitsune Ribbon':0.28,'Wizard Hat':0.6},'Hard':{'Kitsune Ribbon':0.42,'Wizard Hat':0.9},'Severe':{'Kitsune Ribbon':0.56,'Wizard Hat':1.2},'Aberrant':{'Slime Pal':0.1,'Kitsune Ribbon':0.7,'Wizard Hat':1.5},'Freedom':{'Slime Pal':0.3,'Kitsune Ribbon':0.84,'Wizard Hat':1.8}},'Docks':{'Easy':{'Regiment Cloak (Green)':0.3},'Normal':{'Regiment Cloak (Green)':0.6},'Hard':{'Regiment Cloak (Black)':0.24,'Regiment Cloak (Green)':0.9},'Severe':{'Regiment Cloak (Black)':0.32,'Regiment Cloak (Green)':1.2},'Aberrant':{'Slime Pal':0.1,'Regiment Cloak (Black)':0.4,'Regiment Cloak (Green)':1.5},'Freedom':{'Slime Pal':0.3,'Regiment Cloak (Black)':0.48,'Regiment Cloak (Green)':1.8}},'Stohess':{'Easy':{'Bowler Hat (Black)':0.3},'Normal':{'Bowler Hat (Black)':0.6},'Hard':{'Bowler Hat (White)':0.24,'Bowler Hat (Black)':0.9},'Severe':{'Bowler Hat (White)':0.32,'Bowler Hat (Black)':1.2},'Aberrant':{'Slime Pal':0.1,'Bowler Hat (White)':0.4,'Bowler Hat (Black)':1.5},'Freedom':{'Slime Pal':0.3,'Bowler Hat (White)':0.48,'Bowler Hat (Black)':1.8}},'Chapel':{'Easy':{'Altar Chains':0.3},'Normal':{'Altar Chains':0.6},
'Hard':{'Hardened Shield':0.24,'Altar Chains':0.9},'Severe':{'Hardened Shield':0.32,'Altar Chains':1.2},'Aberrant':{'Slime Pal':0.1,'Hardened Shield':0.4,'Altar Chains':1.5},'Freedom':{'Slime Pal':0.3,'Hardened Shield':0.48,'Altar Chains':1.8}}},
ddrops:{'Easy':{},'Normal':{},'Hard':{},'Severe':{'Memory Scroll':2},'Aberrant':{'Memory Scroll':5,'Serum':0.05},'Freedom':{'Memory Scroll':15,'Serum':0.15}},
raids:{'Trost':{'Free':{'Hard':{'Common Perk':[64.8,0],'Rare Perk':[30,0],'Journal':[0.6,0],'Hardened Blade':[1,0],'Epic Perk':[1.2,1],'Emperor\'s Key':[0.3,1],'Key':[0.48,1],'Lantern':[0.48,1],'Celestial':[0.2,1],'Herbal Magic':[0.2,1],'Legendary Perk':[0.3,1],'Attack Shard':[0.05,1],'Cloak':[0.12,1],'Balance':[0.1,1],'Duality':[0.1,1],'Attack Serum':[0.03,1],'Scarf':[0.02,1],'Attack Scars':[0.02,1]},'Severe':{'Common Perk':[48.16,0],'Rare Perk':[40,0],'Journal':[1.5,0],'Hardened Blade':[2,0],'Epic Perk':[2.4,1],'Emperor\'s Key':[0.9,1],'Key':[1.2,1],'Lantern':[1.2,1],'Celestial':[0.4,1],'Herbal Magic':[0.4,1],'Legendary Perk':[0.6,1],'Attack Shard':[0.15,1],'Cloak':[0.3,1],'Balance':[0.2,1],'Duality':[0.2,1],'Mythic Perk':[0.2,1],'Attack Serum':[0.09,1],'Scarf':[0.05,1],'Attack Scars':[0.05,1]},'Aberrant':{'Rare Perk':[73,0],'Journal':[3,0],'Hardened Blade':[5,0],'Epic Perk':[4.8,1],'Emperor\'s Key':[3,1],'Key':[2.4,1],'Lantern':[2.4,1],'Celestial':[1,1],'Herbal Magic':[1,1],'Legendary Perk':[1.2,1],'Attack Shard':[0.5,1],'Cloak':[0.6,1],'Balance':[0.5,1],'Duality':[0.5,1],'Mythic Perk':[0.4,1],'Attack Serum':[0.2,1],'Scarf':[0.2,1],'Attack Scars':[0.2,1],'Mythic Vessel':[0.1,1]},
'Freedom':{'Journal':[3,0],'Hardened Blade':[5,0],'Epic Perk':[48.55,0],'Emperor\'s Key':[9,1],'Key':[7.2,1],'Lantern':[7.2,1],'Celestial':[3,1],'Herbal Magic':[3,1],'Legendary Perk':[3.6,1],'Attack Shard':[1.5,1],'Cloak':[1.8,1],'Balance':[1.5,1],'Duality':[1.5,1],'Mythic Perk':[1.2,1],'Attack Serum':[0.6,1],'Scarf':[0.6,1],'Attack Scars':[0.6,1],'Mythic Vessel':[0.3,1],'Divine Fragment':[0.75,1],'Primordial Devil':[0.1,1]}},'Premium':{'Hard':{'Common Perk':[37.17,0],'Rare Perk':[35,0],'Journal':[1.2,0],'Hardened Blade':[2,0],'Epic Perk':[20.43,1],'Key':[0.96,1],'Lantern':[0.96,1],'Celestial':[0.4,1],'Herbal Magic':[0.4,1],'Legendary Perk':[0.6,1],'Attack Shard':[0.1,1],'Cloak':[0.24,1],'Balance':[0.2,1],'Duality':[0.2,1],'Attack Serum':[0.06,1],'Scarf':[0.04,1],'Attack Scars':[0.04,1]},'Severe':{'Common Perk':[15.21,0],'Rare Perk':[35,0],'Journal':[3,0],'Hardened Blade':[4,0],'Epic Perk':[32.71,1],'Key':[2.4,1],'Lantern':[2.4,1],'Celestial':[0.8,1],'Herbal Magic':[0.8,1],'Legendary Perk':[1.2,1],'Attack Shard':[0.3,1],'Cloak':[0.6,1],'Balance':[0.4,1],'Duality':[0.4,1],'Mythic Perk':[0.4,1],'Attack Serum':[0.18,1],'Scarf':[0.1,1],'Attack Scars':[0.1,1]},'Aberrant':{'Rare Perk':[13,
0],'Journal':[6,0],'Hardened Blade':[10,0],'Epic Perk':[48.8,0],'Key':[4.8,1],'Lantern':[4.8,1],'Celestial':[2,1],'Herbal Magic':[2,1],'Legendary Perk':[2.4,1],'Attack Shard':[1,1],'Cloak':[1.2,1],'Balance':[1,1],'Duality':[1,1],'Mythic Perk':[0.8,1],'Attack Serum':[0.4,1],'Scarf':[0.3,1],'Attack Scars':[0.3,1],'Mythic Vessel':[0.2,1]},'Freedom':{'Journal':[6,0],'Hardened Blade':[10,0],'Epic Perk':[15.7,1],'Key':[14.4,1],'Lantern':[14.4,1],'Celestial':[6,1],'Herbal Magic':[6,1],'Legendary Perk':[7.2,1],'Attack Shard':[3,1],'Cloak':[3.6,1],'Balance':[3,1],'Duality':[3,1],'Mythic Perk':[2.4,1],'Attack Serum':[1.2,1],'Scarf':[0.9,1],'Attack Scars':[0.9,1],'Mythic Vessel':[0.6,1],'Divine Fragment':[1.5,1],'Primordial Devil':[0.2,1]}}},'Shiganshina':{'Free':{'Hard':{'Common Perk':[64.8,0],'Rare Perk':[30.6,0],'Marleyan Patch':[1,0],'Epic Perk':[1.2,1],'Emperor\'s Key':[0.3,1],'Backpack':[0.96,1],'Abyssion':[0.4,1],'Legendary Perk':[0.3,1],'Armored Shard':[0.05,1],'Rifle':[0.12,1],'Young Reiner\'s Attire':[0.1,1],'Digital Fracture':[0.1,1],'Armored Serum':[0.03,1],'Warrior\'s Armband':[0.02,1],'Armored Scars':[0.02,1]},'Severe':{'Common Perk':[48.16,0],'Rare Perk':[41.5,0],'Marleyan Patch':[2,
0],'Epic Perk':[2.4,1],'Emperor\'s Key':[0.9,1],'Backpack':[2.4,1],'Abyssion':[0.8,1],'Legendary Perk':[0.6,1],'Armored Shard':[0.15,1],'Rifle':[0.3,1],'Young Reiner\'s Attire':[0.2,1],'Digital Fracture':[0.2,1],'Mythic Perk':[0.2,1],'Armored Serum':[0.09,1],'Warrior\'s Armband':[0.05,1],'Armored Scars':[0.05,1]},'Aberrant':{'Rare Perk':[76,0],'Marleyan Patch':[5,0],'Epic Perk':[4.8,1],'Emperor\'s Key':[3,1],'Backpack':[4.8,1],'Abyssion':[2,1],'Legendary Perk':[1.2,1],'Armored Shard':[0.5,1],'Rifle':[0.6,1],'Young Reiner\'s Attire':[0.5,1],'Digital Fracture':[0.5,1],'Mythic Perk':[0.4,1],'Armored Serum':[0.2,1],'Warrior\'s Armband':[0.2,1],'Armored Scars':[0.2,1],'Mythic Vessel':[0.1,1]},'Freedom':{'Marleyan Patch':[5,0],'Epic Perk':[51.55,0],'Emperor\'s Key':[9,1],'Backpack':[14.4,1],'Abyssion':[6,1],'Legendary Perk':[3.6,1],'Armored Shard':[1.5,1],'Rifle':[1.8,1],'Young Reiner\'s Attire':[1.5,1],'Digital Fracture':[1.5,1],'Mythic Perk':[1.2,1],'Armored Serum':[0.6,1],'Warrior\'s Armband':[0.6,1],'Armored Scars':[0.6,1],'Mythic Vessel':[0.3,1],'Divine Fragment':[0.75,1],'Impenetrable Shield':[0.1,1]}},'Premium':{'Hard':{'Common Perk':[37.17,0],'Rare Perk':[36.2,0],'Marleyan Patch':[2,
0],'Epic Perk':[20.43,1],'Backpack':[1.92,1],'Abyssion':[0.8,1],'Legendary Perk':[0.6,1],'Armored Shard':[0.1,1],'Rifle':[0.24,1],'Young Reiner\'s Attire':[0.2,1],'Digital Fracture':[0.2,1],'Armored Serum':[0.06,1],'Warrior\'s Armband':[0.04,1],'Armored Scars':[0.04,1]},'Severe':{'Common Perk':[15.21,0],'Rare Perk':[38,0],'Marleyan Patch':[4,0],'Epic Perk':[32.71,1],'Backpack':[4.8,1],'Abyssion':[1.6,1],'Legendary Perk':[1.2,1],'Armored Shard':[0.3,1],'Rifle':[0.6,1],'Young Reiner\'s Attire':[0.4,1],'Digital Fracture':[0.4,1],'Mythic Perk':[0.4,1],'Armored Serum':[0.18,1],'Warrior\'s Armband':[0.1,1],'Armored Scars':[0.1,1]},'Aberrant':{'Rare Perk':[19,0],'Marleyan Patch':[10,0],'Epic Perk':[48.8,0],'Backpack':[9.6,1],'Abyssion':[4,1],'Legendary Perk':[2.4,1],'Armored Shard':[1,1],'Rifle':[1.2,1],'Young Reiner\'s Attire':[1,1],'Digital Fracture':[1,1],'Mythic Perk':[0.8,1],'Armored Serum':[0.4,1],'Warrior\'s Armband':[0.3,1],'Armored Scars':[0.3,1],'Mythic Vessel':[0.2,1]},'Freedom':{'Marleyan Patch':[10,0],'Epic Perk':[21.7,0],'Backpack':[28.8,1],'Abyssion':[12,1],'Legendary Perk':[7.2,1],'Armored Shard':[3,1],'Rifle':[3.6,1],'Young Reiner\'s Attire':[3,1],'Digital Fracture':[3,1],
'Mythic Perk':[2.4,1],'Armored Serum':[1.2,1],'Warrior\'s Armband':[0.9,1],'Armored Scars':[0.9,1],'Mythic Vessel':[0.6,1],'Divine Fragment':[1.5,1],'Impenetrable Shield':[0.2,1]}}},'Stohess':{'Free':{'Hard':{'Common Perk':[64.8,0],'Rare Perk':[30.6,0],'Blazing Veil':[1,0],'Epic Perk':[1.2,1],'Emperor\'s Key':[0.3,1],'Ring':[0.91,1],'Young Annie\'s Attire':[0.15,1],'Young Annie\'s Rain Poncho':[0.15,1],'Blue Lightning':[0.15,1],'Legendary Perk':[0.3,1],'Female Shard':[0.05,1],'Hoodie':[0.12,1],'Fractured Surge':[0.2,1],'Female Serum':[0.03,1],'Crystal Necklace':[0.02,1],'Female Scars':[0.02,1]},'Severe':{'Common Perk':[48.16,0],'Rare Perk':[41.5,0],'Blazing Veil':[2,0],'Epic Perk':[2.4,1],'Emperor\'s Key':[0.9,1],'Ring':[2.3,1],'Young Annie\'s Attire':[0.3,1],'Young Annie\'s Rain Poncho':[0.3,1],'Blue Lightning':[0.3,1],'Legendary Perk':[0.6,1],'Female Shard':[0.15,1],'Hoodie':[0.3,1],'Fractured Surge':[0.4,1],'Mythic Perk':[0.2,1],'Female Serum':[0.09,1],'Crystal Necklace':[0.05,1],'Female Scars':[0.05,1]},'Aberrant':{'Rare Perk':[76,0],'Blazing Veil':[5,0],'Epic Perk':[4.8,1],'Emperor\'s Key':[3,1],'Ring':[4.7,1],'Young Annie\'s Attire':[0.7,1],'Young Annie\'s Rain Poncho':[0.7,1],
'Blue Lightning':[0.7,1],'Legendary Perk':[1.2,1],'Female Shard':[0.5,1],'Hoodie':[0.6,1],'Fractured Surge':[1,1],'Mythic Perk':[0.4,1],'Female Serum':[0.2,1],'Crystal Necklace':[0.2,1],'Female Scars':[0.2,1],'Mythic Vessel':[0.1,1]},'Freedom':{'Blazing Veil':[5,0],'Epic Perk':[51.55,0],'Emperor\'s Key':[9,1],'Ring':[14.1,1],'Young Annie\'s Attire':[2.1,1],'Young Annie\'s Rain Poncho':[2.1,1],'Blue Lightning':[2.1,1],'Legendary Perk':[3.6,1],'Female Shard':[1.5,1],'Hoodie':[1.8,1],'Fractured Surge':[3,1],'Mythic Perk':[1.2,1],'Female Serum':[0.6,1],'Crystal Necklace':[0.6,1],'Female Scars':[0.6,1],'Mythic Vessel':[0.3,1],'Divine Fragment':[0.75,1],'Scarlet Blossom':[0.1,1]}},'Premium':{'Hard':{'Common Perk':[37.17,0],'Rare Perk':[36.2,0],'Blazing Veil':[2,0],'Epic Perk':[20.43,1],'Ring':[1.82,1],'Young Annie\'s Attire':[0.3,1],'Young Annie\'s Rain Poncho':[0.3,1],'Blue Lightning':[0.3,1],'Legendary Perk':[0.6,1],'Female Shard':[0.1,1],'Hoodie':[0.24,1],'Fractured Surge':[0.4,1],'Female Serum':[0.06,1],'Crystal Necklace':[0.04,1],'Female Scars':[0.04,1]},'Severe':{'Common Perk':[15.21,0],'Rare Perk':[38,0],'Blazing Veil':[4,0],'Epic Perk':[32.71,1],'Ring':[4.6,1],'Young Annie\'s Attire':[0.6,
1],'Young Annie\'s Rain Poncho':[0.6,1],'Blue Lightning':[0.6,1],'Legendary Perk':[1.2,1],'Female Shard':[0.3,1],'Hoodie':[0.6,1],'Fractured Surge':[0.8,1],'Mythic Perk':[0.4,1],'Female Serum':[0.18,1],'Crystal Necklace':[0.1,1],'Female Scars':[0.1,1]},'Aberrant':{'Rare Perk':[19,0],'Blazing Veil':[10,0],'Epic Perk':[48.8,0],'Ring':[9.4,1],'Young Annie\'s Attire':[1.4,1],'Young Annie\'s Rain Poncho':[1.4,1],'Blue Lightning':[1.4,1],'Legendary Perk':[2.4,1],'Female Shard':[1,1],'Hoodie':[1.2,1],'Fractured Surge':[2,1],'Mythic Perk':[0.8,1],'Female Serum':[0.4,1],'Crystal Necklace':[0.3,1],'Female Scars':[0.3,1],'Mythic Vessel':[0.2,1]},'Freedom':{'Blazing Veil':[10,0],'Epic Perk':[21.7,0],'Ring':[28.2,1],'Young Annie\'s Attire':[4.2,1],'Young Annie\'s Rain Poncho':[4.2,1],'Blue Lightning':[4.2,1],'Legendary Perk':[7.2,1],'Female Shard':[3,1],'Hoodie':[3.6,1],'Fractured Surge':[6,1],'Mythic Perk':[2.4,1],'Female Serum':[1.2,1],'Crystal Necklace':[0.9,1],'Female Scars':[0.9,1],'Mythic Vessel':[0.6,1],'Divine Fragment':[1.5,1],'Scarlet Blossom':[0.2,1]}}},'Shiganshina 2':{'Free':{'Aberrant':{'Rare Perk':[19.15,0],'Mushroom Cloud':[5,0],'Superheated':[5,0],'Epic Perk':[45.8,0],'Emperor\'s Key':[3,
1],'Sleeping Mask':[9.6,1],'Aspiring Warrior\'s Attire':[4,1],'Legendary Perk':[2.4,1],'Colossal Shard':[1,1],'Sweater':[1.2,1],'Atomic Bomb':[2,1],'Mythic Perk':[0.8,1],'Colossal Serum':[0.1,1],'Scorched Cloak':[0.4,1],'Colossal Scars':[0.4,1],'Mythic Vessel':[0.15,1]},'Freedom':{'Mushroom Cloud':[5,0],'Superheated':[5,0],'Epic Perk':[14.025,0],'Emperor\'s Key':[9,1],'Sleeping Mask':[28.35,1],'Aspiring Warrior\'s Attire':[12,1],'Legendary Perk':[7.2,1],'Colossal Shard':[3,1],'Sweater':[3.6,1],'Atomic Bomb':[6,1],'Mythic Perk':[2.4,1],'Colossal Serum':[0.3,1],'Scorched Cloak':[1.2,1],'Colossal Scars':[1.2,1],'Mythic Vessel':[0.45,1],'Divine Fragment':[1.125,1],'Atomic Armageddon':[0.15,1]}},'Premium':{'Aberrant':{'Mushroom Cloud':[7.5,0],'Superheated':[7.5,0],'Epic Perk':[51.8,0],'Sleeping Mask':[14.4,1],'Aspiring Warrior\'s Attire':[6,1],'Legendary Perk':[3.6,1],'Colossal Shard':[1.5,1],'Sweater':[1.8,1],'Atomic Bomb':[3,1],'Mythic Perk':[1.2,1],'Colossal Serum':[0.2,1],'Scorched Cloak':[0.6,1],'Colossal Scars':[0.6,1],'Mythic Vessel':[0.3,1]},'Freedom':{'Mushroom Cloud':[7.5,0],'Superheated':[7.5,0],'Sleeping Mask':[30.05,1],'Aspiring Warrior\'s Attire':[14,1],'Legendary Perk':[10.8,
1],'Colossal Shard':[4.5,1],'Sweater':[5.4,1],'Atomic Bomb':[9,1],'Mythic Perk':[3.6,1],'Colossal Serum':[0.6,1],'Scorched Cloak':[1.8,1],'Colossal Scars':[1.8,1],'Mythic Vessel':[0.9,1],'Divine Fragment':[2.25,1],'Atomic Armageddon':[0.3,1]}}}},
pass:{'end':1803772800,'weeks':[[1792972800,[['Week 1.1','Teamwork_Missions','Forest',1000],['Week 1.2','Currency','Outskirts',1000],['Week 1.3','Enhance_Perks','',1000],['Week 1.4','Total_Damage','Shiganshina',1000],['Week 1.5','Obtain_Perks','',1000]]],[1793577600,[['Week 2.1','Obtain_Perks','',1000],['Week 2.2','Injure_Titans','Trost',1000],['Week 2.3','Enhance_Perks','',1000],['Week 2.4','Teamwork_Missions','Shiganshina',1000],['Week 2.5','Missions_Completed','Outskirts',1000]]],[1794182400,[['Week 3.1','Teamwork_Missions','',1000],['Week 3.2','Total_Damage','Shiganshina',1000],['Week 3.3','Missions_Completed','Utgard',1000],['Week 3.4','Help_Players','Docks',1000],['Week 3.5','Obtain_Perks','',1000]]],[1794787200,[['Week 4.1','Currency','Docks',1000],['Week 4.2','Injure_Titans','',1000],['Week 4.3','Reroll_Stats','',1000],['Week 4.4','Teamwork_Missions','Stohess',1000],['Week 4.5','Missions_Completed','Forest',1000]]],[1795392000,[['Week 5.1','Injure_Titans','Docks',1000],['Week 5.2','Help_Players','',1000],['Week 5.3','Obtain_Perks','',1000],['Week 5.4','Skill_Usage','Stohess',1000],['Week 5.5','Missions_Completed','Outskirts',1000]]],[1795996800,[['Week 6.1','Critical_Hits',
'Chapel',1000],['Week 6.2','Reroll_Stats','',1000],['Week 6.3','Kill_Titans','Forest',1000],['Week 6.4','Help_Players','',1000],['Week 6.5','Missions_Completed','Utgard',1000]]],[1796601600,[['Week 7.1','Critical_Hits','Chapel',1000],['Week 7.2','Teamwork_Missions','',1000],['Week 7.3','Skill_Usage','Forest',1000],['Week 7.4','Injure_Titans','Stohess',1000],['Week 7.5','Total_Damage','Utgard',1000]]],[1797206400,[['Week 8.1','Enhance_Perks','',1000],['Week 8.2','Critical_Hits','Docks',1000],['Week 8.3','Teamwork_Missions','Utgard',1000],['Week 8.4','Currency','Trost',1000],['Week 8.5','Injure_Titans','Outskirts',1000]]],[1797811200,[['Week 9.1','Kill_Titans','',1000],['Week 9.2','Total_Damage','Stohess',1000],['Week 9.3','Teamwork_Missions','',1000],['Week 9.4','Critical_Hits','Trost',1000],['Week 9.5','Currency','Chapel',1000]]],[1798416000,[['Week 10.1','Reroll_Stats','',1000],['Week 10.2','Skill_Usage','',1000],['Week 10.3','Total_Damage','Chapel',1000],['Week 10.4','Missions_Completed','Trost',1000],['Week 10.5','Raids_Completed','Shiganshina',1000]]]],'amounts':{'Help_Players':[25,50,0],'Skill_Usage':[150,250,0],'Injure_Titans':[80,140,0],'Kill_Titans':[450,600,0],'Missions_Completed':[30,
50,0],'Teamwork_Missions':[15,25,0],'Critical_Hits':[30,45,0],'Total_Damage':[450,650,1],'Currency':[15,25,1],'Obtain_Perks':[30,50,0],'Enhance_Perks':[10,20,0],'Raids_Completed':[3,6,0],'Reroll_Stats':[10,20,0]},'tiers':[['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['2x Gold Boost [30m]',1,0,'2x Luck Boost [30m]',1,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Spins',20,0,'Emperor\'s Key',10,0],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['2x XP Boost [30m]',1,0,'2x Gold Boost [30m]',1,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Scout Fashion [2]',2,0,'Scout Fashion [2]',3,0],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Kitsune ODM Set',1,0,'Kitsune TS Set',1,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Memory Scroll',4,0,'Spins',30,0],['Gems',250,0,'Gems',
500,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['2x Luck Boost [30m]',1,0,'2x XP Boost [30m]',1,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Spins',20,0,'Memory Scroll',8,0],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['2x XP Boost [30m]',1,0,'2x Gold Boost [30m]',1,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Phoenix ODM Set',1,0,'Phoenix TS Set',1,0],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['2x XP Boost [30m]',1,0,'2x Luck Boost [30m]',1,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Emperor\'s Key',5,0,'Spins',30,0],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Anime All-Stars [5]',2,0,'Anime All-Stars [5]',3,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,
0,'Gems',500,0],['Spins',20,0,'Memory Scroll',8,0],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Lucky Spins',1,0,'Wendigo',1,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['2x Luck Boost [30m]',1,0,'2x Gold Boost [30m]',1,0],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Anime All-Stars [6]',2,0,'Anime All-Stars [6]',3,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Blade Burst [2]',2,0,'Blade Burst [2]',3,0],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Emperor\'s Key',5,0,'Spins',30,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Gold',0,0.35,'Gold',0,0.7],['Gems',250,0,'Gems',500,0],['Lucky Spins',1,0,'Cthulhu',1,0],['Gems',500,0,'Drowned Prophet',1,0],['Gems',500,0,'Divine Child',1,0],['Gems',500,0,'Primordial One',1,0],['Gems',500,0,'World Eater',1,0]]},
qtext:{'Missions_Completed':'Complete {x} missions','Raids_Completed':'Complete {x} raids','Critical_Hits':'Land {x} critical hits','Damage':'Deal {x} damage in a hit','Currency':'Earn {x} Gold in total','Help_Players':'Save {x} players from being eaten','Injure_Titans':'Wound {x} limbs of titans','Kill_Titans':'Slay {x} titans','Level_Up':'Reach level {x}','Prestige':'Ascend to Prestige {x}','Playtime':'Play for {x} hours','Shift':'Execute {x} titan shifts','Skill_Usage':'Utilize skills {x} times','Teamwork_Missions':'Play {x} matches with players','Obtain_Perks':'Obtain {x} perks','Enhance_Perks':'Enhance {x} perks','Total_Damage':'Accumulate {x} total damage','Reroll_Stats':'Reroll {x} artifact stats','ThunderSpear_Towers':'Create {x} watch towers in Outskirts','ThunderSpear_Escort':'Escort {x} horse carriages in Outskirts','ThunderSpear_IceBurst':'Kill {x} Ice Burst Titans (Variant) in Utgard','ThunderSpear_Supplies':'Retrieve {x} Supply Crates in Forest','ThunderSpear_DefendSupplies':'Defend the Supply Crates in Forest'},
skill:[1850,1.063]
};
    )"
}

