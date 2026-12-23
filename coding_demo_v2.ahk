
#Requires AutoHotkey v2.0
#SingleInstance Force

; ============================================================
; VS CODE CODE REVEAL AUTOMATION
; AutoHotkey v2
; ============================================================

; ---------------- PROJECT CONFIGURATION ----------------

sourceDir := A_ScriptDir "\source_files"
displayDir := A_ScriptDir

files := [
    "demo1.py",
    "demo2.py",
    "demo3.py",
    "demo4.py",
    "demo5.py"
]

; Character delay in milliseconds
minCharDelay := 500
maxCharDelay := 1000

; Other delays
tabSwitchDelay := 1500
resetDelayMs := 3000
focusCheckInterval := 50

; ---------------- RUNTIME VARIABLES ----------------

sources := []
running := false
manualPaused := false
focusPaused := false

fileIndex := 1
currentTab := 1
charIndex := 1

currentContent := ""
phase := "idle"
nextActionAt := 0

; ============================================================
; GUI
; ============================================================

mainGui := Gui("+AlwaysOnTop", "VS Code Code Reveal")
mainGui.SetFont("s10", "Segoe UI")

mainGui.AddText(
    "w310 Center",
    "VS Code Code Reveal Automation"
)

startButton := mainGui.AddButton(
    "w95",
    "Start"
)

pauseButton := mainGui.AddButton(
    "x+5 w95",
    "Pause"
)

resumeButton := mainGui.AddButton(
    "x+5 w95",
    "Resume"
)

stopButton := mainGui.AddButton(
    "xm w295",
    "Stop"
)

statusText := mainGui.AddText(
    "xm w295 Center",
    "Status: Stopped"
)

startButton.OnEvent("Click", (*) => StartDemo())
pauseButton.OnEvent("Click", (*) => PauseDemo())
resumeButton.OnEvent("Click", (*) => ResumeDemo())
stopButton.OnEvent("Click", (*) => StopDemo())

mainGui.OnEvent("Close", (*) => ExitApp())

mainGui.Show()

; ============================================================
; HOTKEYS
; ============================================================

F6::StartDemo()
F7::PauseDemo()
F8::ResumeDemo()
F9::StopDemo()

; ============================================================
; LOAD AND VALIDATE SOURCE FILES
; ============================================================

LoadSourceFiles() {

    global files, sourceDir, displayDir, sources

    sources := []

    if !DirExist(sourceDir) {
        MsgBox("Source folder not found:`n" sourceDir)
        return false
    }

    for fileName in files {

        sourcePath := sourceDir "\" fileName
        displayPath := displayDir "\" fileName

        if !FileExist(sourcePath) {
            MsgBox("Missing source file:`n" sourcePath)
            return false
        }

        if !FileExist(displayPath) {
            MsgBox("Missing display file:`n" displayPath)
            return false
        }

        try {
            content := FileRead(sourcePath, "UTF-8")
        } catch as err {
            MsgBox(
                "Could not read source file:`n"
                sourcePath "`n`n" err.Message
            )
            return false
        }

        if (content = "") {
            MsgBox("Source file is empty:`n" sourcePath)
            return false
        }

        ; Normalize Windows line endings.
        ; Each newline will be typed as an Enter key.
        content := StrReplace(content, "`r")

        sources.Push(content)
    }

    return true
}

; ============================================================
; START DEMONSTRATION
; ============================================================

StartDemo() {

    global running, manualPaused, focusPaused
    global fileIndex, currentTab, charIndex
    global currentContent, phase, nextActionAt
    global statusText, focusCheckInterval

    if running {
        return
    }

    if !LoadSourceFiles()
        return

    if !WinExist("ahk_exe Code.exe") {
        MsgBox("Visual Studio Code is not running.")
        return
    }

    WinActivate("ahk_exe Code.exe")

    if !WinWaitActive("ahk_exe Code.exe", , 5) {
        MsgBox("Could not activate Visual Studio Code.")
        return
    }

    ; Start from the first display tab.
    ; Make sure demo1.py is active before pressing F6.
    running := true
    manualPaused := false
    focusPaused := false

    fileIndex := 1
    currentTab := 1
    charIndex := 1

    currentContent := ""
    phase := "initial_clear"

    nextActionAt := A_TickCount

    statusText.Text := "Status: Preparing demonstration"

    ; Monitor active application.
    SetTimer(CheckVSCodeFocus, focusCheckInterval)

    ; Start the engine.
    SetTimer(EngineTick, 20)
}

; ============================================================
; FOCUS MONITOR
; ============================================================

CheckVSCodeFocus() {

    global running, manualPaused, focusPaused
    global statusText

    if !running
        return

    wasFocusPaused := focusPaused

    focusPaused := !WinActive("ahk_exe Code.exe")

    if focusPaused && !wasFocusPaused {

        statusText.Text := "Status: Paused - Return to VS Code"

    } else if !focusPaused && wasFocusPaused {

        if manualPaused {
            statusText.Text := "Status: Manually Paused"
        } else {
            statusText.Text := "Status: Resuming"
        }
    }
}

; ============================================================
; PAUSE STATE CHECK
; ============================================================

CanContinue() {

    global running, manualPaused, focusPaused

    return (
        running
        && !manualPaused
        && !focusPaused
        && WinActive("ahk_exe Code.exe")
    )
}

; ============================================================
; MAIN TIMER-DRIVEN ENGINE
; ============================================================

EngineTick() {

    global running, manualPaused, focusPaused
    global files, sources
    global fileIndex, currentTab, charIndex
    global currentContent, phase, nextActionAt
    global minCharDelay, maxCharDelay
    global tabSwitchDelay, resetDelayMs
    global statusText

    if !running
        return

    ; Never type into another application.
    if !CanContinue()
        return

    ; Respect the scheduled delay.
    if (A_TickCount < nextActionAt)
        return

    ; --------------------------------------------------------
    ; TYPE SOURCE FILE
    ; --------------------------------------------------------

    if (phase = "type") {

        if (charIndex > StrLen(currentContent)) {

            phase := "save"
            nextActionAt := A_TickCount
            return
        }

        character := SubStr(currentContent, charIndex, 1)

        ; Check focus immediately before sending input.
        if !CanContinue()
            return

        if (character = "`n") {

            Send("{Enter}")

        } else if (character = "`t") {

            Send("{Tab}")

        } else {

            SendText(character)
        }

        ; Advance only after sending the character.
        charIndex++

        ; Schedule the next character.
        nextActionAt := A_TickCount
            + Random(minCharDelay, maxCharDelay)

        return
    }

    ; --------------------------------------------------------
    ; SAVE CURRENT FILE
    ; --------------------------------------------------------

    if (phase = "save") {

        if !CanContinue()
            return

        Send("^s")

        if (fileIndex < files.Length) {

            phase := "next_file"
            nextActionAt := A_TickCount + tabSwitchDelay

        } else {

            phase := "display_wait"
            nextActionAt := A_TickCount + resetDelayMs

            statusText.Text := "Status: Displaying completed code"
        }

        return
    }

    ; --------------------------------------------------------
    ; MOVE TO NEXT FILE
    ; --------------------------------------------------------

    if (phase = "next_file") {

        if !CanContinue()
            return

        Send("^{PgDn}")

        currentTab++
        fileIndex++

        charIndex := 1
        currentContent := sources[fileIndex]

        phase := "type"

        nextActionAt := A_TickCount + 300

        statusText.Text := "Status: Typing " files[fileIndex]

        return
    }

    ; --------------------------------------------------------
    ; WAIT AFTER COMPLETING ALL FILES
    ; --------------------------------------------------------

    if (phase = "display_wait") {

        phase := "return_first"
        nextActionAt := A_TickCount

        return
    }

    ; --------------------------------------------------------
    ; RETURN TO FIRST TAB
    ; --------------------------------------------------------

    if (phase = "return_first") {

        if (currentTab > 1) {

            if !CanContinue()
                return

            Send("^{PgUp}")

            currentTab--

            nextActionAt := A_TickCount + 300

            return
        }

        fileIndex := 1
        phase := "clear"

        statusText.Text := "Status: Clearing display files"

        return
    }

    ; --------------------------------------------------------
    ; CLEAR CURRENT DISPLAY FILE
    ; --------------------------------------------------------

    if (phase = "clear") {

        if !CanContinue()
            return

        Send("^a")
        Send("{Backspace}")
        Send("^s")

        if (fileIndex < files.Length) {

            phase := "clear_next"

        } else {

            phase := "cycle_return"
        }

        nextActionAt := A_TickCount + 300

        return
    }

    ; --------------------------------------------------------
    ; MOVE TO NEXT FILE FOR CLEARING
    ; --------------------------------------------------------

    if (phase = "clear_next") {

        if !CanContinue()
            return

        Send("^{PgDn}")

        currentTab++
        fileIndex++

        phase := "clear"

        nextActionAt := A_TickCount + 300

        return
    }

    ; --------------------------------------------------------
    ; RETURN TO FIRST TAB AFTER CLEARING
    ; --------------------------------------------------------

    if (phase = "cycle_return") {

        if (currentTab > 1) {

            if !CanContinue()
                return

            Send("^{PgUp}")

            currentTab--

            nextActionAt := A_TickCount + 300

            return
        }

        ; Begin another complete cycle.
        fileIndex := 1
        charIndex := 1

        currentContent := sources[1]

        phase := "type"

        nextActionAt := A_TickCount

        statusText.Text := "Status: Typing " files[1]

        return
    }

    ; --------------------------------------------------------
    ; INITIAL CLEAR BEFORE FIRST CYCLE
    ; --------------------------------------------------------

    if (phase = "initial_clear") {

        if !CanContinue()
            return

        Send("^a")
        Send("{Backspace}")
        Send("^s")

        if (fileIndex < files.Length) {

            phase := "initial_clear_next"

        } else {

            phase := "initial_return"
        }

        nextActionAt := A_TickCount + 300

        return
    }

    ; --------------------------------------------------------
    ; MOVE THROUGH FILES DURING INITIAL CLEAR
    ; --------------------------------------------------------

    if (phase = "initial_clear_next") {

        if !CanContinue()
            return

        Send("^{PgDn}")

        currentTab++
        fileIndex++

        phase := "initial_clear"

        nextActionAt := A_TickCount + 300

        return
    }

    ; --------------------------------------------------------
    ; RETURN TO FIRST TAB AFTER INITIAL CLEAR
    ; --------------------------------------------------------

    if (phase = "initial_return") {

        if (currentTab > 1) {

            if !CanContinue()
                return

            Send("^{PgUp}")

            currentTab--

            nextActionAt := A_TickCount + 300

            return
        }

        fileIndex := 1
        charIndex := 1

        currentContent := sources[1]

        phase := "type"

        nextActionAt := A_TickCount

        statusText.Text := "Status: Typing " files[1]

        return
    }
}

; ============================================================
; MANUAL PAUSE
; ============================================================

PauseDemo() {

    global running, manualPaused, statusText

    if !running
        return

    manualPaused := true

    statusText.Text := "Status: Manually Paused"
}

; ============================================================
; MANUAL RESUME
; ============================================================

ResumeDemo() {

    global running, manualPaused, focusPaused
    global statusText

    if !running
        return

    ; Require VS Code to be active.
    if !WinActive("ahk_exe Code.exe") {

        statusText.Text := "Status: Return to VS Code first"

        return
    }

    manualPaused := false

    focusPaused := false

    statusText.Text := "Status: Running"
}

; ============================================================
; STOP
; ============================================================

StopDemo() {

    global running, manualPaused, focusPaused
    global phase, statusText

    running := false
    manualPaused := false
    focusPaused := false

    phase := "idle"

    SetTimer(EngineTick, 0)
    SetTimer(CheckVSCodeFocus, 0)

    statusText.Text := "Status: Stopped"
}

; ============================================================
; EXIT CLEANUP
; ============================================================

OnExit(*) {

    global running, manualPaused, focusPaused

    running := false
    manualPaused := false
    focusPaused := false

    SetTimer(EngineTick, 0)
    SetTimer(CheckVSCodeFocus, 0)
}
