String _language = 'en';

void setLanguage(Object? language) {
  _language = language == 'vi' ? 'vi' : 'en';
}

String tr(String key, [List<Object?> values = const []]) {
  var message = _messages[_language]?[key] ?? _messages['en']![key] ?? key;
  for (var i = 0; i < values.length; i++) {
    message = message.replaceAll('{$i}', '${values[i]}');
  }
  return message;
}

const _messages = <String, Map<String, String>>{
  'en': {
    'keepAwake': 'Keep awake',
    'invalidAwakeState': 'Invalid Keep awake value returned by ADB: {0}',
    'exit': 'Exit',
    'noDevicesMenu':
        'No ADB devices connected. Connect or pair over Wi-Fi; Q/Esc to exit.',
    'scanKeys':
        'Scanning continuously. ↑/↓ select, Enter connect/pair, Q/Esc cancel.',
    'scanRetry': 'ADB discovery timed out. Retrying; Q/Esc to cancel.',
    'runningMenu':
        'scrcpy is running. Press Tab in this terminal to open the menu.',
    "renameAction": "Rename",
    "wifiConnect": "Connect ADB Wi-Fi",
    "wifiPair": "Pair ADB Wi-Fi",
    "menuKeys": "↑/↓ select, Enter confirm, Q/Esc back.",
    "devicePrompt": "Device number to launch, M for menu, Q to exit: ",
    "adbError": "ADB error: {0}",
    "adbTimeout": "ADB timed out. Returning to device selection.",
    "scanning": "Discovering ADB Wi-Fi services via mDNS...",
    "noMdns": "No matching services found. Enable Wireless debugging, use the same network, and check mDNS/firewall. For pairing, keep the pairing-code dialog open.",
    "pairInstructions": "On the phone, open Developer options > Wireless debugging > Pair device with pairing code before scanning.",
    "pairCode": "Pairing code (6 digits, Esc/Q to cancel): ",
    "invalidPairCode": "Invalid pairing code: expected 6 digits.",
    "adbFailed": "ADB command failed (exit code {0}).",
    'devicesArray': 'devices must be an array.',
    'rename': 'Rename {0} (leave blank to remove name, Esc to cancel):',
    'name': 'Name: ',
    'saved': 'Saved: {0}',
    'saveError': 'Could not save name: {0}',
    'missingConfig': 'Could not find config.json or config - sample.json beside the application.',
    'createdConfig': 'Created config.json from config - sample.json.',
    'configObject': 'config.json must contain a JSON object.',
    'boolValue': '"{0}" must be true or false.',
    'numberPrompt': 'Enter a device number and press Enter (Q to cancel): ',
    'invalidNumber': 'Invalid device number.',
    'terminalRequired': 'Run in a terminal to select a device with ↑/↓.',
    'select': 'Use ↑/↓ to select, Tab for menu, Enter to launch, Q to cancel:',
    'unsupportedTerminal': 'This terminal does not support selection with ↑/↓.',
    'lineError': 'Could not restore line mode: {0}',
    'echoError': 'Could not restore echo mode: {0}',
    'selectWindows':
        'Use ↑/↓ to select, Tab for menu, Enter to launch, Q or Esc to cancel.',
    'listError': 'Could not list devices: {0}',
    'deviceCount': 'Connected devices: {0}',
    'launch': 'Launching scrcpy for {0}...',
    'invalidConfig': 'Invalid configuration: {0}',
    'readError': 'Could not read config.json: {0}',
    'processError':
        'Could not run {0}. Check adb in PATH and scrcpy/scrcpy.exe.',
  },
  'vi': {
    'keepAwake': 'Giữ thiết bị thức (Keep awake)',
    'invalidAwakeState': 'Giá trị Keep awake từ ADB không hợp lệ: {0}',
    'exit': 'Thoát',
    'noDevicesMenu':
        'Chưa có thiết bị ADB. Kết nối hoặc đăng kí qua Wi-Fi; Q/Esc để thoát.',
    'scanKeys':
        'Đang quét liên tục. ↑/↓ chọn, Enter kết nối/ghép đôi, Q/Esc hủy.',
    'scanRetry': 'Dò ADB hết thời gian chờ. Đang thử lại; Q/Esc để hủy.',
    'runningMenu': 'scrcpy đang chạy. Bấm Tab trong terminal này để mở menu.',
    "renameAction": "Đổi tên",
    "wifiConnect": "Kết nối ADB Wi-Fi",
    "wifiPair": "Đăng kí ADB Wi-Fi",
    "menuKeys": "↑/↓ chọn, Enter xác nhận, Q/Esc quay lại.",
    "devicePrompt": "Nhập số thiết bị để mở, M mở menu, Q thoát: ",
    "adbError": "Lỗi ADB: {0}",
    "adbTimeout": "ADB hết thời gian chờ. Quay lại màn hình chọn thiết bị.",
    "scanning": "Đang dò ADB Wi-Fi qua mDNS...",
    "noMdns": "Không tìm thấy dịch vụ phù hợp. Bật Wireless debugging, dùng cùng mạng và kiểm tra mDNS/tường lửa. Khi đăng kí, giữ hộp thoại mã ghép đôi mở.",
    "pairInstructions": "Trên điện thoại, mở Tùy chọn nhà phát triển > Gỡ lỗi không dây > Ghép đôi bằng mã ghép đôi.",
    "pairCode": "Mã ghép đôi (6 chữ số, Esc/Q để hủy): ",
    "invalidPairCode": "Mã ghép đôi không hợp lệ: cần 6 chữ số.",
    "adbFailed": "Lệnh ADB thất bại (mã thoát {0}).",
    'devicesArray': 'devices phải là một mảng.',
    'rename': 'Đổi tên {0} (để trống để bỏ tên, Esc để hủy):',
    'name': 'Tên: ',
    'saved': 'Đã lưu: {0}',
    'saveError': 'Không lưu được tên: {0}',
    'missingConfig': 'Không tìm thấy config.json hoặc config - sample.json cạnh chương trình.',
    'createdConfig': 'Đã tạo config.json từ config - sample.json.',
    'configObject': 'config.json phải chứa một đối tượng JSON.',
    'boolValue': 'Giá trị "{0}" phải là true hoặc false.',
    'numberPrompt': 'Nhập số thiết bị rồi Enter (Q để hủy): ',
    'invalidNumber': 'Số thiết bị không hợp lệ.',
    'terminalRequired':
        'Hãy chạy trong terminal để chọn thiết bị bằng phím ↑/↓.',
    'select': 'Dùng ↑/↓ để chọn, Tab mở menu, Enter để chạy, Q để hủy:',
    'unsupportedTerminal': 'Terminal không hỗ trợ chọn bằng phím ↑/↓.',
    'lineError': 'Không khôi phục được chế độ dòng: {0}',
    'echoError': 'Không khôi phục được chế độ echo: {0}',
    'selectWindows':
        'Dùng ↑/↓ để chọn, Tab mở menu, Enter để chạy, Q hoặc Esc để hủy.',
    'listError': 'Không thể lấy danh sách thiết bị: {0}',
    'deviceCount': 'Số thiết bị đang kết nối: {0}',
    'launch': 'Đang mở scrcpy cho thiết bị {0}...',
    'invalidConfig': 'Cấu hình không hợp lệ: {0}',
    'readError': 'Không đọc được config.json: {0}',
    'processError': 'Không chạy được {0}. Kiểm tra adb trong PATH và tệp scrcpy/scrcpy.exe.',
  },
};
