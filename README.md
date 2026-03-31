# fall_detection

lib/
├── main.dart                 # Điểm khởi đầu của ứng dụng, cấu hình Provider
├── app.dart                  # Cấu hình MaterialApp, Theme và Routes
│
├── core/                     # Chứa các thành phần dùng chung cho toàn app
│   ├── constants/            # Các hằng số (Màu sắc, API Endpoint, Styles)
│   │   ├── app_colors.dart   # Định nghĩa bảng màu (Xanh, Đỏ, Cam như trong hình)
│   │   └── app_styles.dart   # Định nghĩa TextStyles, Border
│   ├── utils/                # Các hàm tiện ích (Format thời gian, tính toán...)
│   └── widgets/              # Các UI Component dùng chung (Custom Button, Card)
│
├── providers/                # Quản lý trạng thái (Logic chính của App)
│   ├── app_provider.dart     # Quản lý Role (Owner/Relative) và Điều hướng
│   └── alert_provider.dart   # Quản lý trạng thái ngã (Normal, Countdown, Alerting)
│
├── models/                   # Định nghĩa các đối tượng dữ liệu
│   ├── user_model.dart       # Thông tin người dùng
│   ├── contact_model.dart    # Thông tin danh bạ khẩn cấp
│   └── health_stat_model.dart# Cấu trúc dữ liệu cho History (Nhịp tim, Bước chân)
│
├── screens/                  # Các màn hình chính của ứng dụng
│   ├── main_wrapper.dart     # Chứa BottomNavigationBar để chuyển tab
│   │
│   ├── home/                 # Màn hình Home Dashboard
│   │   ├── home_screen.dart
│   │   └── widgets/          # Các widget nhỏ chỉ dùng ở Home (Vòng tròn nhịp tim...)
│   │
│   ├── alert/                # Màn hình Cảnh báo ngã (Trọng tâm dự án)
│   │   ├── alert_screen.dart # Switcher để hiển thị các trạng thái khác nhau
│   │   ├── states/           # Chia nhỏ các trạng thái giao diện
│   │   │   ├── normal_state.dart      # "Everything is OK"
│   │   │   ├── countdown_state.dart   # "Alerting in 60s..."
│   │   │   ├── alerting_state.dart    # "Help is on the way"
│   │   │   └── cancelled_state.dart   # "Alert Cancelled"
│   │   └── widgets/
│   │
│   ├── history/              # Màn hình Lịch sử & Thông số sức khỏe
│   │   ├── history_screen.dart
│   │   └── widgets/          # Biểu đồ (Charts)
│   │
│   └── settings/             # Màn hình Cài đặt
│       ├── settings_screen.dart
│       ├── contact_settings.dart # Cài đặt SĐT khẩn cấp
│       └── location_settings.dart# Cài đặt vị trí
│
└── services/                 # Xử lý logic bên ngoài (Sẽ làm ở giai đoạn sau)
    ├── api_service.dart      # Gọi API gửi cảnh báo
    ├── bluetooth_service.dart# Kết nối với ESP32
    ├── location_service.dart # Lấy tọa độ GPS
    └── notification_service.dart # Xử lý Push Notification