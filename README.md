# ADB Tools

[English](readme.en.md) | Tiếng Việt

ADB Tools giải quyết một số lỗi của SCRCPY:

- Hỗ trợ nhiều thiết bị cùng kết nối.
- Có thể gán tên dựa vào số serial của thiết bị.
- Kết nối nhanh ADB Wi-Fi nhờ khả năng quét mDNS.
- Ghép đôi nhanh thiết bị bằng mã ghép đôi sau khi quét mDNS.
- Các flag khác có thể cấu hình trực tiếp trong file JSON.

## Hướng dẫn cài đặt và biên dịch ADB Tools

ADB Tools là chương trình console Windows dùng ADB để tìm thiết bị Android và mở scrcpy.
Nếu có một thiết bị, chương trình tự mở scrcpy. Nếu có nhiều thiết bị, dùng bàn phím để chọn rồi Enter để mở. Khi scrcpy đang chạy, terminal ADB Tools vẫn nhận Tab để mở menu cho thiết bị đang điều khiển. Khi chưa có thiết bị, chương trình mở ngay menu Thoát / Kết nối ADB Wi-Fi / Đăng kí ADB Wi-Fi. Mục Thoát được chọn sẵn, bấm Enter để thoát. Menu được giữ cho đến khi có thiết bị hoặc người dùng chọn Thoát (Q/Esc).

## Tải scrcpy và sắp xếp thư mục

> [!WARNING]
> Vui lòng tải scrcpy từ trang mã nguồn chính thức để tránh rủi ro bảo mật.

1. Mở [trang phát hành chính thức scrcpy](https://github.com/Genymobile/scrcpy/releases/latest).
2. Trong phần Assets, tải gói ZIP Windows phù hợp với máy, ví dụ `scrcpy-win64-v<phiên bản>.zip` cho Windows x64. Không chọn các gói Source code.
3. Giải nén toàn bộ gói, đổi tên thư mục chứa các tệp thành `scrcpy`, rồi đặt cạnh `main.dart` và `main.exe`.

Giữ nguyên các DLL, `adb.exe`, `scrcpy-server` và những tệp khác trong gói; không chỉ sao chép mỗi `scrcpy.exe`. Cách tải ZIP Windows được mô tả trong [hướng dẫn scrcpy chính thức](https://github.com/Genymobile/scrcpy/blob/master/doc/windows.md).

Cấu trúc thư mục sau khi biên dịch:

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
├── config.json             (tự tạo nếu chưa có)
├── main.exe                (kết quả biên dịch)
└── scrcpy/
    ├── scrcpy.exe
    ├── adb.exe
    ├── scrcpy-server
    ├── AdbWinApi.dll
    ├── AdbWinUsbApi.dll
    └── ...                 (toàn bộ tệp còn lại trong ZIP)
```

Đường dẫn đúng là `scrcpy/scrcpy.exe`, tránh lồng thêm một thư mục như `scrcpy/scrcpy-win64-.../scrcpy.exe`.

## Thiết lập ADB

Mã hiện tại gọi lệnh `adb devices` qua PATH. Vì vậy, thêm đường dẫn tuyệt đối tới thư mục `scrcpy` vào biến môi trường **Path** của tài khoản Windows, ví dụ:

```text
C:\path\to\ADB Tools\scrcpy
```

Mở **Edit environment variables for your account**, chọn **Path → Edit → New**, nhập đường dẫn thư mục trên rồi lưu. Mở lại terminal sau khi sửa PATH. Nếu đã có Android Platform Tools trong PATH thì có thể dùng ADB sẵn có.

Kiểm tra trong PowerShell:

```powershell
adb version
adb devices
```

Nếu chỉ muốn thiết lập cho phiên PowerShell hiện tại, mở PowerShell trong thư mục dự án và chạy:

```powershell
$env:Path = "$((Resolve-Path .\scrcpy).Path);$env:Path"
adb devices
```

## Biên dịch EXE có icon

Máy biên dịch cần Dart SDK. Cài theo [hướng dẫn Dart chính thức](https://dart.dev/get-dart); nếu đã có Flutter SDK thì đã có Dart đi kèm.

1. Đặt `icon.ico` cạnh `compile.bat`, `main.dart` và `set_icon.dart`.
2. Đóng `main.exe` nếu chương trình đang chạy.
3. Nhấp đúp `compile.bat`, hoặc mở PowerShell tại thư mục dự án và chạy:

```powershell
.\compile.bat
```

`compile.bat` chỉ biên dịch EXE và gắn icon.

Script tìm `dart` trong PATH. Thêm thư mục `bin` của Dart SDK hoặc Flutter SDK vào PATH trước khi chạy.

Script thực hiện hai bước và tạo `main.exe` ngay trong thư mục dự án:

```powershell
dart compile exe main.dart -o main.exe
dart run set_icon.dart main.exe icon.ico
```

`set_icon.dart` dùng API Windows để nhúng icon, không cần cài thêm gói Dart. Sau mỗi lần sửa mã Dart, chạy lại `compile.bat`. Thay đổi `config.json` không cần biên dịch lại.

## Chạy trực tiếp bằng Dart

Nhấp đúp `run.bat`, hoặc chạy từ PowerShell tại thư mục dự án:

```powershell
.\run.bat
```

Script tự tìm Dart giống `compile.bat` và không cần EXE hay icon.

Bạn cũng có thể không cần biên dịch ra EXE mà chạy thẳng file Dart. Máy cần có Dart SDK trong PATH; mở PowerShell tại thư mục dự án và chạy:

```powershell
dart run main.dart
```

Cách này không cần `main.exe` hay `icon.ico`. Vẫn cần thư mục `scrcpy`, cấu hình và thiết lập ADB như hướng dẫn trên. Sau khi sửa mã, chỉ cần chạy lại lệnh.

## Kết nối và chạy

1. Trên điện thoại, bật Developer options và USB debugging.
2. Kết nối điện thoại bằng cáp USB truyền dữ liệu, mở khóa và chấp nhận yêu cầu cấp quyền USB debugging.
3. Chạy `adb devices`: thiết bị cần có trạng thái `device`. Các thiết bị `unauthorized` hoặc `offline` không được đưa vào danh sách chọn.
4. Mở `main.exe`, hoặc chạy từ PowerShell:

```powershell
.\main.exe
```

Ở màn hình chọn thiết bị, dùng:

| Phím | Chức năng |
| --- | --- |
| ↑ / ↓ | Chọn thiết bị |
| Enter | Mở scrcpy cho thiết bị đang chọn |
| Tab | Mở menu thao tác |
| Enter khi nhập tên | Lưu tên và trở về màn hình chọn |
| Esc khi nhập tên | Hủy đổi tên |
| Q / Esc ở màn hình chọn | Thoát |

Thiết bị có tên hiển thị dạng `Tên | Mã thiết bị`. Để trống tên rồi Enter để xóa tên đã lưu.

Khi scrcpy đang chạy, chuyển về terminal ADB Tools và bấm **Tab** để mở cùng menu thao tác. Thoát menu sẽ trở về trạng thái theo dõi scrcpy; cửa sổ scrcpy tiếp tục chạy. Output và lỗi của scrcpy vẫn được hiển thị trong terminal. Phím Tab trong cửa sổ scrcpy vẫn do scrcpy xử lý.

### Menu Tab và ADB Wi-Fi

Dùng ↑/↓ và Enter để chọn mục, Q/Esc để quay lại:

- **Start awake / Stop awake:** đọc trạng thái trực tiếp từ thiết bị khi mở menu. Đang bật hiện Stop awake, đang tắt hiện Start awake. Enter để đổi trạng thái; đóng menu vẫn giữ thiết bị đã chọn.
- **Đổi tên:** đổi tên thiết bị đang chọn (chỉ hiện khi có thiết bị).
- **Kết nối ADB Wi-Fi:** chạy `adb mdns services`, liệt kê các dịch vụ kết nối Wi-Fi, rồi chạy `adb connect` cho địa chỉ được chọn.
- **Đăng kí ADB Wi-Fi:** mở Wireless debugging → Pair device with pairing code trên điện thoại trước khi chọn mục này. Chọn dịch vụ ghép đôi được tìm thấy qua mDNS rồi nhập mã 6 chữ số để chạy `adb pair`. Sau đó có thể dùng mục kết nối nếu ADB chưa tự kết nối.

Điện thoại và máy tính cần ở cùng mạng, bật Wireless debugging và dùng ADB hỗ trợ mDNS. Khi thoát màn hình dò bằng Q/Esc, chương trình đọc lại danh sách thiết bị rồi quay về màn hình chọn, không tự mở scrcpy. Nếu scrcpy đang chạy, chương trình quay về theo dõi phiên hiện tại. Trên Windows, màn hình dò mDNS tự quét lại khoảng mỗi 2 giây và cập nhật danh sách cho đến khi bấm Q/Esc. Dùng ↑/↓ và Enter để kết nối hoặc ghép đôi. Khi kết nối thành công, chương trình dừng quét và mở thêm cửa sổ scrcpy cho thiết bị Wi-Fi đã chọn; các cửa sổ scrcpy hiện tại vẫn chạy. Nếu kết nối thất bại, tiếp tục quét để thử lại. Sau ghép đôi, dùng mục Kết nối ADB Wi-Fi để mở scrcpy. Khi terminal dùng chế độ nhập số, nhập `M` để mở menu và `Q` để quay lại.

## Cấu hình

`config.json` nằm cạnh `main.exe` (hoặc cạnh `main.dart` khi chạy trực tiếp bằng Dart). Nếu thiếu tệp này, chương trình sao chép `config - sample.json` thành `config.json` rồi đọc trước khi gọi ADB. Nếu thiếu cả hai, chương trình báo lỗi.

`lang` chọn ngôn ngữ giao diện: `"en"` (tiếng Anh, mặc định) hoặc `"vi"` (tiếng Việt). Giá trị bị thiếu hoặc không được hỗ trợ sẽ dùng tiếng Anh. Dữ liệu ngôn ngữ nằm trong `lang.dart`; giữ file này cạnh `main.dart` khi chạy trực tiếp hoặc biên dịch.

Ví dụ cấu hình:

```json
{
  "lang": "en",
  "show_screen": false,
  "no-audio": false,
  "devices": [
    {"id": "MA_THIET_BI", "name": "Điện thoại cá nhân"}
  ]
}
```

| Cấu hình | Tham số thêm vào scrcpy |
| --- | --- |
| `show_screen: false` | `--turn-screen-off`, tắt màn hình điện thoại khi mở scrcpy |
| `no-audio: true` | `--no-audio` |

Giá trị đảo lại sẽ không thêm tham số tương ứng. `show_screen` điều khiển tham số tắt màn hình điện thoại, cửa sổ scrcpy trên máy tính vẫn mở.

Keep awake đọc bằng `adb -s <id> shell settings get global stay_on_while_plugged_in`: `0` hoặc `null` là tắt, số dương là bật. Bật bằng `settings put global stay_on_while_plugged_in 7`, tắt bằng `0`. Không đọc/lưu trạng thái Keep awake trong JSON và không đổi trạng thái khi mở scrcpy. Nếu đọc lỗi, hiển thị `[?] Keep awake` kèm thông báo lỗi.

## Chép sang máy khác

Chép `main.exe`, `config - sample.json` và toàn bộ thư mục `scrcpy` vào cùng một thư mục. Chép thêm `config.json` nếu muốn giữ cấu hình và tên thiết bị đã lưu.

Máy chạy không cần Dart SDK, các file mã nguồn hay `icon.ico` vì icon đã được nhúng vào EXE. Máy đó vẫn cần thiết lập ADB trong PATH theo bước trên và cấp quyền USB debugging cho điện thoại.

## Xử lý lỗi thường gặp

- **Màn hình điều khiển bị lag trên thiết bị không có hoặc không kết nối màn hình:** thử đặt `"show_screen": false` trong `config.json`.
- **Không chạy được adb:** kiểm tra `adb version`, PATH và mở lại terminal.
- **Không thấy thiết bị:** kiểm tra cáp, USB debugging và hộp thoại cấp quyền trên điện thoại. Một số máy cần driver USB của nhà sản xuất.
- **Không mở được scrcpy hoặc thiếu DLL:** giải nén lại toàn bộ gói ZIP vào đúng thư mục `scrcpy`.
- **Biên dịch không ghi được main.exe:** đóng EXE đang chạy rồi chạy lại `compile.bat`.
- **Thiếu icon.ico:** đặt file icon đúng tên cạnh `compile.bat`.
- **Cấu hình không hợp lệ:** dùng JSON hợp lệ, giá trị boolean viết `true` hoặc `false`, không thêm dấu phẩy sau phần tử cuối.
