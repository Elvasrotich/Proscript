# VS Code Code Reveal Automation

An AutoHotkey v2 automation tool that progressively types source code into Visual Studio Code for coding demonstrations and presentations.

The program reads code from predefined source files, types it character by character into corresponding display files, saves the files, clears them and repeats the demonstration.

It also includes automatic focus detection, allowing the demonstration to pause when you switch away from Visual Studio Code and resume when you return.

## Features

- **Character-by-character typing:** Types source code using keyboard input rather than pasting entire files.
- **Random typing delays:** Configurable delays between individual characters.
- **Automatic focus detection:** Automatically pauses when Visual Studio Code loses focus.
- **Automatic resume:** Continues typing when Visual Studio Code becomes active again.
- **Manual controls:** Start, pause, resume and stop the demonstration using keyboard shortcuts.
- **Formatting preservation:** Retains source characters, spaces, blank lines and indentation.
- **Automatic saving:** Saves each display file after completing it.
- **Automatic reset:** Clears the display files after completing a cycle.
- **Continuous demonstration:** Repeats the process until stopped.
- **Script uptime:** Displays how long the automation script has been running.
- **Display-tab protection:** Types only in `demo1.py` through `demo5.py`; README and other open files are never modified.

## Requirements

Before installing, ensure you have:

- Windows 10 or Windows 11.
- [AutoHotkey v2](https://www.autohotkey.com/).
- [Visual Studio Code](https://code.visualstudio.com/).
- Git (optional, for cloning the repository).

**Important:** This project requires AutoHotkey v2. It is not compatible with AutoHotkey v1 without modifications.

## Project Structure

The repository uses the following directory structure:

```text
vscode-code-reveal-automation/
│
├── README.md
├── coding_demo_v2.ahk
│
├── source_files/
│   ├── demo1.py
│   ├── demo2.py
│   ├── demo3.py
│   ├── demo4.py
│   └── demo5.py
│
├── demo1.py
├── demo2.py
├── demo3.py
├── demo4.py
└── demo5.py
```

### Understanding the directories

**`source_files/`**

Contains the original source code that the automation reads.

These files are treated as the source of truth. The script does not intentionally modify them.

**Root display files**

The five Python files in the repository's root directory are the files opened in Visual Studio Code.

These are the files that the automation types into, saves and clears.

**`coding_demo_v2.ahk`**

The main AutoHotkey script responsible for controlling the demonstration.

## Installation

### 1. Clone the repository

Open a terminal and execute:

```bash
git clone https://github.com/YOUR_USERNAME/vscode-code-reveal-automation.git
```

Replace `YOUR_USERNAME` with the GitHub username that owns the repository.

### 2. Enter the project directory

```bash
cd vscode-code-reveal-automation
```

### 3. Install AutoHotkey v2

Download and install AutoHotkey v2:

https://www.autohotkey.com/

### 4. Prepare the source files

Place your original Python source files inside the `source_files` directory.

The filenames must match:

```text
demo1.py
demo2.py
demo3.py
demo4.py
demo5.py
```

Make sure the corresponding five display files exist in the project root.

### 5. Configure Visual Studio Code

Open Visual Studio Code.

Open the Settings JSON file:

1. Press `Ctrl + Shift + P`.
2. Search for `Preferences: Open User Settings (JSON)`.
3. Add the following setting inside the existing JSON object:

```json
"editor.autoIndent": "none"
```

This prevents the editor from automatically adding indentation when the script sends Enter key presses.

**Note:** This changes your VS Code user setting globally. You can restore your previous setting after the demonstration.

### 6. Open the display files

Open all five display files in Visual Studio Code.

Make sure:

- All five files are open.
- They are in the same editor group.
- They appear in the correct order, from `demo1.py` to `demo5.py`.
- `demo1.py` is the active tab.
- The files are not read-only.

### 7. Run the automation

Double-click:

```text
coding_demo_v2.ahk
```

The control window will appear.

Press F6 to start the demonstration.

To schedule a one-time run, enter start and stop times in 24-hour `HH:MM`
format in the control window and click **Schedule**. The next occurrence of
the start time is used; if the stop time is the same or earlier, it is
scheduled for the following day. **Cancel Schedule** cancels the pending
schedule, and stops the demo too if the scheduled run has already started.

## Keyboard Controls

| Shortcut | Action |
|---|---|
| F6 | Start a new demonstration |
| F7 | Manually pause |
| F8 | Resume |
| F9 | Stop |

The control window also shows the automation's uptime and the scheduled start
and stop times, if set.

### Automatic focus detection

The automation monitors the active application.

| Action | Behaviour |
|---|---|
| Click inside VS Code | Typing can continue |
| Switch to another application | Automatically pauses |
| Return to VS Code | Automatically resumes |
| Press F7 | Manually pauses |
| Press F8 | Resumes if VS Code is active |
| Press F9 | Stops the current run |

A manual pause remains active even after returning to VS Code. Press F8 to resume it.

## How It Works

The automation follows a repeating sequence.

### 1. Source loading

The script reads all five original source files from `source_files/`.
The source files are read-only inputs. The script never writes to or clears
`source_files/demo1.py` through `source_files/demo5.py`.

Before typing or clearing, the script verifies that the active VS Code tab matches
the configured `demo1.py` through `demo5.py` display file. It activates that
display file explicitly. If the README or another file is selected, no text is
sent and the demonstration pauses instead of modifying the wrong file.

### 2. Initial preparation

It clears the five display files, saving each one before beginning the demonstration.

### 3. Character-by-character typing

The script reads the source content and sends individual characters to the active Visual Studio Code editor.

It handles:

- Ordinary characters using `SendText()`.
- Newlines using the Enter key.
- Tab characters using the Tab key.

The script introduces a random delay after each character.

### 4. Automatic saving

Once a source file has been completely typed, the script saves it using:

```autohotkey
Send("^s")
```

### 5. Moving between files

The script navigates between the five open tabs using:

```autohotkey
Send("^{PgDn}")
```

It navigates backwards using:

```autohotkey
Send("^{PgUp}")
```

### 6. Automatic reset

After all five files have been completed, the script returns to the first tab and clears the display files.

### 7. Repetition

The process starts again until the user presses F9.

## Configuration

You can customize the demonstration by editing the configuration variables near the beginning of the AHK script.

### Typing speed

```autohotkey
minCharDelay := 500
maxCharDelay := 2000
```

These values represent milliseconds.

The script randomly selects a delay between 500 milliseconds and 2 seconds after each character.

### Tab switching delay

```autohotkey
tabSwitchDelay := 1500
```

Controls how long the script waits before switching to the next file.

### Reset delay

```autohotkey
resetDelayMs := 3000
```

Controls how long the completed code remains displayed before the files are cleared.

### Focus detection interval

```autohotkey
focusCheckInterval := 50
```

Controls how frequently the script checks whether Visual Studio Code is active.

The value is in milliseconds.

## Important Implementation Details

### File paths

The project uses:

```autohotkey
sourceDir := A_ScriptDir "\source_files"
displayDir := A_ScriptDir
```

`A_ScriptDir` refers to the directory containing the running AHK script.

This makes the project portable. It does not depend on a specific Windows username or Desktop location.

### Character position tracking

The script maintains:

```autohotkey
fileIndex := 1
currentTab := 1
charIndex := 1
```

These variables track:

- The source file currently being processed.
- The active Visual Studio Code tab.
- The next character to type.

The timer-driven engine preserves these values during automatic and manual pauses.

### Timer-driven execution

The automation uses:

```autohotkey
SetTimer(EngineTick, 20)
```

Instead of running one long blocking loop, the script processes small units of work through scheduled timer callbacks.

This allows pause, resume, stop and focus monitoring to remain responsive.

## Troubleshooting

### The script cannot find source files

Check that your directory structure matches the documented project structure.

The `source_files` folder must be inside the same directory as the AHK script.

### The script cannot find Visual Studio Code

Make sure Visual Studio Code is running.

The script detects the application using:

```autohotkey
ahk_exe Code.exe
```

### The script types into the wrong file

Make sure all five display files are open in the same editor group and in the correct order.

Select `demo1.py` before pressing F6.

### Indentation is incorrect

Check the VS Code setting:

```json
"editor.autoIndent": "none"
```

Also check that your original source files contain the correct indentation.

### Typing pauses unexpectedly

Make sure Visual Studio Code remains the active application.

The automation intentionally pauses when another application becomes active.

### The script does not resume

If you manually pressed F7, return to VS Code and press F8.

Automatic focus pauses resume when VS Code becomes active again, provided there is no manual pause.

## Limitations

- Designed for Windows and AutoHotkey v2.
- Requires Visual Studio Code to remain open.
- Requires the five display files to remain open in the same editor group.
- Focus detection runs at a configurable interval, so it is not instantaneous.
- F9 stops the current run; F6 starts a fresh demonstration rather than restoring a stopped session.
- Editor extensions and other editor behaviours may affect the displayed result.
- The script is designed around the standard VS Code keyboard shortcuts for tab navigation and saving.

## License

If you distribute this project under the MIT License, include an actual `LICENSE` file containing the MIT license text in the repository.

---

**VS Code Code Reveal Automation**

Built with AutoHotkey v2 for automated code demonstrations and presentations./