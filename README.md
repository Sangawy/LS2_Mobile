# LS2 Logistics Mobile App

A Flutter-based shipping and tracking application for customers.

## Getting Started

1.  **Flutter SDK**: Ensure you have Flutter installed. If not, follow the guide at [flutter.dev](https://docs.flutter.dev/get-started/install).
2.  **Dependencies**: Run `flutter pub get` to install required packages:
    *   `provider` (State Management)
    *   `dio` (Networking)
    *   `shared_preferences` (Session Storage)
    *   `google_fonts` (Typography)
    *   `shimmer` (Loading UI)
3.  **API Configuration**: Update `lib/utils/constants.dart` with your server's IP address or domain.
    ```dart
    static const String baseUrl = 'http://192.168.1.100/LS2_P/api/customer_app_api.php';
    ```
4.  **Run**: Execute `flutter run` on your emulator or physical device.

## Features
-   **Authentication**: Login with Logo/Handle or Mobile Number.
-   **Dashboard**: categorized shipments:
    -   **New** (تازە تۆمارکراو): Unassigned shipments.
    -   **Dispatched** (بەڕێکراو): In-transit shipments.
    -   **Arrived** (گەیشتوو): Delivered or arrived at warehouse.
-   **Details**: View boxes, weight, CBM, and origin details.
-   **Profile**: Manage user session and logout.

## Tech Stack
-   **Frontend**: Flutter (Dart)
-   **State Management**: Provider
-   **Networking**: Dio
-   **Persistence**: Shared Preferences
-   **Design**: Modern Material 3 with Custom Logistics Theme
