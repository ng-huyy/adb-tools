# ADB Tools

English | [Tiếng Việt](README.md)

ADB Tools addresses some issues with SCRCPY:

- Supports multiple connected devices.
- Lets you assign device names based on their serial numbers.
- Quickly connects to ADB Wi-Fi devices discovered through mDNS scanning.
- Quickly pairs devices using a pairing code after mDNS discovery.
- Other flags can be configured directly in a JSON file.

## ADB Tools installation and build guide

ADB Tools is a Windows console program that uses ADB to find Android devices and launch scrcpy.
With one connected device, the program launches scrcpy automatically. With multiple devices, select one and press Enter. While scrcpy runs, the ADB Tools terminal still accepts Tab to open the menu for the active device. With no devices, the program opens the Exit / Connect ADB Wi-Fi / Pair ADB Wi-Fi menu directly. Exit is selected by default; press Enter to exit. It stays open until a device is connected or the user selects Exit (Q/Esc).

## Download scrcpy and arrange the files

> [!WARNING]
> Please download scrcpy from its official source repository to avoid security risks.

1. Open the [official scrcpy releases page](https://github.com/Genymobile/scrcpy/releases/latest).
2. Under Assets, download the Windows ZIP package for your machine, such as `scrcpy-win64-v<version>.zip` for Windows x64. Do not select the Source code packages.
3. Extract the entire package, rename the folder containing its files to `scrcpy`, and place it next to `main.dart` and `main.exe`.

Keep all DLLs, `adb.exe`, `scrcpy-server`, and the other files in the package; do not copy only `scrcpy.exe`. Windows ZIP downloads are described in the [official scrcpy guide](https://github.com/Genymobile/scrcpy/blob/master/doc/windows.md).

Folder structure after building:

```text
ADB Tools/
├── main.dart
├── lang.dart
├── wifi.dart
├── set_icon.dart
├── compile.bat
├── run.bat
├── icon.ico
├── config - sample.json
├── config.json             (created automatically if missing)
├── main.exe                (build output)
└── scrcpy/
    ├── scrcpy.exe
    ├── adb.exe
    ├── scrcpy-server
    ├── AdbWinApi.dll
    ├── AdbWinUsbApi.dll
    └── ...                 (all remaining files from the ZIP)
```

The correct path is `scrcpy/scrcpy.exe`. Avoid an extra nested folder such as `scrcpy/scrcpy-win64-.../scrcpy.exe`.

## Set up ADB

The current code runs `adb devices` through PATH. Add the absolute path to the `scrcpy` folder to your Windows account's **Path** environment variable, for example:

```text
C:\path\to\ADB Tools\scrcpy
```

Open **Edit environment variables for your account**, select **Path → Edit → New**, enter the folder path above, and save. Reopen your terminal after changing PATH. If Android Platform Tools is already in PATH, you can use its ADB installation.

Check in PowerShell:

```powershell
adb version
adb devices
```

To set PATH only for the current PowerShell session, open PowerShell in the project folder and run:

```powershell
$env:Path = "$((Resolve-Path .\scrcpy).Path);$env:Path"
adb devices
```

## Build an EXE with an icon

The build machine needs the Dart SDK. Follow the [official Dart installation guide](https://dart.dev/get-dart). The Flutter SDK already includes Dart.

1. Place `icon.ico` next to `compile.bat`, `main.dart`, and `set_icon.dart`.
2. Close `main.exe` if it is running.
3. Double-click `compile.bat`, or open PowerShell in the project folder and run:

```powershell
.\compile.bat
```

`compile.bat` builds the EXE and embeds its icon.

The script looks for `dart` in PATH. Add the Dart SDK or Flutter SDK `bin` folder to PATH before running it.

The script performs two steps and creates `main.exe` in the project folder:

```powershell
dart compile exe main.dart -o main.exe
dart run set_icon.dart main.exe icon.ico
```

`set_icon.dart` uses the Windows API to embed the icon and requires no additional Dart packages. Run `compile.bat` again after changing Dart code. Changes to `config.json` do not require rebuilding.

## Run directly with Dart

Double-click `run.bat`, or run it from PowerShell in the project folder:

```powershell
.\run.bat
```

The script finds Dart in the same way as `compile.bat` and requires no EXE or icon.

You can also run the Dart file directly without building an EXE. The Dart SDK must be in PATH. Open PowerShell in the project folder and run:

```powershell
dart run main.dart
```

This method does not require `main.exe` or `icon.ico`. You still need the `scrcpy` folder, configuration files, and ADB setup described above. After editing the code, simply run the command again.

## Connect and run

1. Enable Developer options and USB debugging on your phone.
2. Connect the phone with a USB data cable, unlock it, and accept the USB debugging authorization prompt.
3. Run `adb devices`: the device must have the status `device`. Devices marked `unauthorized` or `offline` are excluded from the selection list.
4. Open `main.exe`, or run it from PowerShell:

```powershell
.\main.exe
```

On the device selection screen, use:

| Key | Action |
| --- | --- |
| ↑ / ↓ | Select a device |
| Enter | Launch scrcpy for the selected device |
| Tab | Open the action menu |
| Enter while entering a name | Save the name and return to device selection |
| Esc while entering a name | Cancel renaming |
| Q / Esc on the selection screen | Exit |

Named devices appear as `Name | Device ID`. Leave the name blank and press Enter to remove a saved name.

While scrcpy is running, focus the ADB Tools terminal and press **Tab** to open the same action menu. Leaving the menu resumes monitoring while the scrcpy window keeps running. scrcpy output and errors remain visible in the terminal. Tab inside the scrcpy window is handled by scrcpy.

### Tab menu and ADB Wi-Fi

Use ↑/↓ and Enter to select an action, or Q/Esc to go back:

- **Start awake / Stop awake:** reads the device state when opening the menu. Shows Stop awake when enabled and Start awake when disabled. Press Enter to toggle; closing the menu preserves device selection.
- **Rename:** rename the selected device (available only when a device is connected).
- **Connect ADB Wi-Fi:** run `adb mdns services`, list discovered Wi-Fi connection services, then run `adb connect` for the selected address.
- **Pair ADB Wi-Fi:** first open Wireless debugging → Pair device with pairing code on the phone. Select the discovered mDNS pairing service and enter its six-digit code to run `adb pair`. Use Connect afterward if ADB has not connected automatically.

Use the same network, enable Wireless debugging, and use an ADB version with mDNS support. After leaving discovery with Q/Esc, the program refreshes the device list and returns to selection without launching scrcpy. During an active scrcpy session, it returns to monitoring that session. On Windows, the mDNS screen rescans about every 2 seconds and updates the list until Q/Esc is pressed. Use ↑/↓ and Enter to connect or pair. A successful connection stops discovery and opens an additional scrcpy window for the selected Wi-Fi device; existing scrcpy windows keep running. Failed connections keep discovery open for retrying. After pairing, use Connect ADB Wi-Fi to open scrcpy. In numbered-input mode, enter `M` to open the menu and `Q` to go back.

## Configuration

`config.json` is located next to `main.exe` (or next to `main.dart` when running directly with Dart). If it is missing, the program copies `config - sample.json` to `config.json` and reads it before calling ADB. If both files are missing, the program reports an error.

`lang` selects the interface language: `"en"` (English, the default) or `"vi"` (Vietnamese). Missing or unsupported values use English. Messages are stored in `lang.dart`; keep it next to `main.dart` when running from source or building.

Example configuration:

```json
{
  "lang": "en",
  "show_screen": false,
  "no-audio": false,
  "devices": [
    {"id": "DEVICE_SERIAL", "name": "Personal phone"}
  ]
}
```

| Setting | Argument added to scrcpy |
| --- | --- |
| `show_screen: false` | `--turn-screen-off`, turns off the phone's screen when scrcpy launches |
| `no-audio: true` | `--no-audio` |

Using the opposite value omits the corresponding argument. `show_screen` controls the argument that turns off the phone's screen; the scrcpy window on the computer remains open.

Keep awake reads `adb -s <id> shell settings get global stay_on_while_plugged_in`: `0` or `null` means disabled, a positive number means enabled. Enable with `settings put global stay_on_while_plugged_in 7`, disable with `0`. Keep awake state is neither read from nor saved to JSON, and launching scrcpy leaves it unchanged. Read failures show `[?] Keep awake` with an error message.

## Copy to another machine

Copy `main.exe`, `config - sample.json`, and the entire `scrcpy` folder into the same folder. Also copy `config.json` to keep your settings and saved device names.

The target machine does not need the Dart SDK, source files, or `icon.ico`, since the icon is embedded in the EXE. It still needs ADB configured in PATH as described above and USB debugging authorization for the phone.

## Troubleshooting

- **The control window lags on a device with no display or no display connected:** try setting `"show_screen": false` in `config.json`.
- **Cannot run adb:** check `adb version` and PATH, then reopen the terminal.
- **No devices found:** check the cable, USB debugging, and the authorization prompt on the phone. Some machines need the phone manufacturer's USB driver.
- **scrcpy will not launch or DLLs are missing:** extract the entire ZIP package into the correct `scrcpy` folder again.
- **Build cannot write main.exe:** close the running EXE and run `compile.bat` again.
- **Missing icon.ico:** place the icon file with the correct name next to `compile.bat`.
- **Invalid configuration:** use valid JSON, write boolean values as `true` or `false`, and do not add a trailing comma after the last item.
