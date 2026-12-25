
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
scriptStartedAt := A_TickCount
scheduleActive := false
scheduleStarted := false
scheduleStartAt := ""
scheduleStopAt := ""

; ============================================================
; DISPLAY TAB SAFETY
; ============================================================

ActiveDisplayFileName() {
    global files
    title := WinGetTitle("A")

    for fileName in files {
        escapedName := StrReplace(fileName, ".", "\.")
        if RegExMatch(title, "i)\b" escapedName "\b")
            return fileName
    }

    return ""
}

ActivateDisplayFile(fileName) {
    global displayDir

    if (ActiveDisplayFileName() = fileName)
        return true

    Send("^p")
    Sleep(150)
    SendText(displayDir "\" fileName)
    Sleep(150)
    Send("{Enter}")
    Sleep(300)

    return (ActiveDisplayFileName() = fileName)
}

CanEditDisplayFile() {
    global running, manualPaused, focusPaused, fileIndex, files

    if !(
        running
        && !manualPaused
        && !focusPaused
        && WinActive("ahk_exe Code.exe")
    )
        return false

    if (fileIndex < 1 || fileIndex > files.Length)
        return false

    return (ActiveDisplayFileName() = files[fileIndex])
}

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

mainGui.AddText("xm y+10", "Start (HH:MM):")
startTimeInput := mainGui.AddEdit("x+5 w75", FormatTime(DateAdd(A_Now, 5, "Minutes"), "HH:mm"))
mainGui.AddText("x+15", "Stop:")
stopTimeInput := mainGui.AddEdit("x+5 w75", FormatTime(DateAdd(A_Now, 65, "Minutes"), "HH:mm"))

scheduleButton := mainGui.AddButton("xm w145", "Schedule")
cancelScheduleButton := mainGui.AddButton("x+5 w145", "Cancel Schedule")

statusText := mainGui.AddText(
    "xm w295 Center",
    "Status: Stopped"
)

scheduleStatusText := mainGui.AddText(
    "xm w295 Center",
    "Schedule: Not set"
)

elapsedText := mainGui.AddText(
    "xm w295 Center",
    "Script running: 00:00:00"
)

startButton.OnEvent("Click", (*) => StartDemo())
pauseButton.OnEvent("Click", (*) => PauseDemo())
resumeButton.OnEvent("Click", (*) => ResumeDemo())
stopButton.OnEvent("Click", (*) => StopDemo())
scheduleButton.OnEvent("Click", (*) => ScheduleDemo())
cancelScheduleButton.OnEvent("Click", (*) => CancelSchedule())

mainGui.OnEvent("Close", (*) => ExitApp())

mainGui.Show()
SetTimer(UpdateScriptRuntime, 250)
SetTimer(CheckSchedule, 500)

; ============================================================
; HOTKEYS
; ============================================================

F6::StartDemo()
F7::PauseDemo()
F8::ResumeDemo()
F9::StopDemo()

UpdateScriptRuntime() {
    global scriptStartedAt, elapsedText

    elapsedSeconds := Floor((A_TickCount - scriptStartedAt) / 1000)
    hours := Floor(elapsedSeconds / 3600)
    minutes := Floor(Mod(elapsedSeconds, 3600) / 60)
    seconds := Mod(elapsedSeconds, 60)

    elapsedText.Text := "Script running: "
        . Format("{1:02}:{2:02}:{3:02}", hours, minutes, seconds)
}

ScheduleDemo() {
    global running, scheduleActive, scheduleStarted
    global scheduleStartAt, scheduleStopAt
    global startTimeInput, stopTimeInput, scheduleStatusText, statusText

    if running {
        statusText.Text := "Status: Stop the demo before scheduling"
        return
    }

    startTime := Trim(startTimeInput.Value)
    stopTime := Trim(stopTimeInput.Value)

    if (!RegExMatch(startTime, "^(?:[01]\d|2[0-3]):[0-5]\d$")
        || !RegExMatch(stopTime, "^(?:[01]\d|2[0-3]):[0-5]\d$")) {
        MsgBox("Enter start and stop times using 24-hour HH:MM format.")
        return
    }

    startDate := SubStr(A_Now, 1, 8)
    if (startTime <= FormatTime(A_Now, "HH:mm"))
        startDate := FormatTime(DateAdd(A_Now, 1, "Days"), "yyyyMMdd")
    scheduleStartAt := startDate StrReplace(startTime, ":") "00"
    startSeconds := DateDiff(scheduleStartAt, A_Now, "Seconds")

    if (startSeconds <= 0) {
        startDate := FormatTime(DateAdd(A_Now, 1, "Days"), "yyyyMMdd")
        scheduleStartAt := startDate StrReplace(startTime, ":") "00"
    }

    stopDate := SubStr(scheduleStartAt, 1, 8)
    if (stopTime <= startTime)
        stopDate := FormatTime(DateAdd(scheduleStartAt, 1, "Days"), "yyyyMMdd")
    scheduleStopAt := stopDate StrReplace(stopTime, ":") "00"

    scheduleActive := true
    scheduleStarted := false
    scheduleStatusText.Text := "Schedule: "
        . FormatTime(scheduleStartAt, "MM/dd HH:mm")
        . " to "
        . FormatTime(scheduleStopAt, "MM/dd HH:mm")
    statusText.Text := "Status: Waiting for scheduled start"
}

CancelSchedule() {
    global scheduleStarted, statusText

    if scheduleStarted
        StopDemo(false)

    ClearSchedule()
    statusText.Text := "Status: Schedule cancelled"
}

ClearSchedule() {
    global scheduleActive, scheduleStarted
    global scheduleStartAt, scheduleStopAt, scheduleStatusText

    scheduleActive := false
    scheduleStarted := false
    scheduleStartAt := ""
    scheduleStopAt := ""
    scheduleStatusText.Text := "Schedule: Not set"
}

CheckSchedule() {
    global running, scheduleActive, scheduleStarted
    global scheduleStartAt, scheduleStopAt, statusText

    if !scheduleActive
        return

    if !scheduleStarted && (DateDiff(scheduleStartAt, A_Now, "Seconds") <= 0) {
        scheduleStarted := true
        statusText.Text := "Status: Starting scheduled demonstration"
        StartDemo(true)

        if !running {
            ClearSchedule()
            statusText.Text := "Status: Scheduled start failed"
            return
        }
    }

    if scheduleStarted && (DateDiff(scheduleStopAt, A_Now, "Seconds") <= 0) {
        StopDemo(false)
        ClearSchedule()
        statusText.Text := "Status: Scheduled stop completed"
    }
}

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

StartDemo(isScheduled := false) {

    global running, manualPaused, focusPaused, scheduleActive
    global fileIndex, currentTab, charIndex
    global currentContent, phase, nextActionAt
    global statusText, focusCheckInterval

    if (scheduleActive && !isScheduled) {
        statusText.Text := "Status: Cancel schedule before starting manually"
        return
    }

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

    if !ActivateDisplayFile(files[1]) {
        MsgBox("Could not open demo1.py in Visual Studio Code.`nKeep demo1.py to demo5.py open and try again.")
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
    global statusText, fileIndex, files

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

    if (running && !manualPaused && !focusPaused) {
        activeName := ActiveDisplayFileName()

        if (fileIndex >= 1
            && fileIndex <= files.Length
            && activeName != ""
            && activeName != files[fileIndex]) {
            statusText.Text := "Status: Paused - Wrong display tab"
        } else if (activeName = "" && WinActive("ahk_exe Code.exe")) {
            statusText.Text := "Status: Paused - README or other file"
        }
    }
}

; ============================================================
; PAUSE STATE CHECK
; ============================================================

CanContinue() {
    return CanEditDisplayFile()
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

        fileIndex++

        if !ActivateDisplayFile(files[fileIndex]) {
            statusText.Text := "Status: Paused - Target tab not found"
            running := false
            SetTimer(EngineTick, 0)
            SetTimer(CheckVSCodeFocus, 0)
            return
        }

        currentTab++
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

            currentTab--
            fileIndex := currentTab

            if !ActivateDisplayFile(files[fileIndex])
                return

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

        fileIndex++
        currentTab++

        if !ActivateDisplayFile(files[fileIndex])
            return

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

            currentTab--
            fileIndex := currentTab

            if !ActivateDisplayFile(files[fileIndex])
                return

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

        fileIndex++
        currentTab++

        if !ActivateDisplayFile(files[fileIndex])
            return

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

            currentTab--
            fileIndex := currentTab

            if !ActivateDisplayFile(files[fileIndex])
                return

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

StopDemo(cancelScheduledRun := true) {

    global running, manualPaused, focusPaused, scheduleActive
    global phase, statusText

    if (cancelScheduledRun && scheduleActive)
        ClearSchedule()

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
