# RuleRoute 🚗 ⚖️

DriveLegal is a smart, Flutter-based navigation application designed to help drivers travel safely while staying compliant with local traffic laws. It provides real-time route calculation, dynamic speed zone detection, and an integrated AI assistant to keep drivers informed of legal driving requirements in their current area.

## ✨ Key Features

- **Smart Route Planning:** Enter a starting point and destination to calculate the most efficient driving route, complete with distance and estimated travel time.
- **Dynamic Zone Detection:** Automatically scans the route using the Overpass API to identify nearby schools, hospitals, police stations, protected areas, and highways.
- **Real-Time Legal Alerts:** Provides visual banners and text-to-speech (TTS) audio warnings when approaching or entering specific speed limit zones.
- **AI Traffic Assistant:** A built-in chatbot that answers questions about local traffic laws, road rules, and zone-specific violation fines.
- **Live Tracking & Simulation:** Supports real-time GPS location tracking as well as a simulated navigation mode for testing routes.
- **Multi-Vehicle Support:** Tailors navigation and rules based on the selected vehicle type (Bike, Car, or Truck).

## 🛠️ Tech Stack

- **Frontend:** Flutter / Dart
- **Maps & Routing:** `flutter_map`, OpenStreetMap (OSM), OSRM (Open Source Routing Machine)
- **Geocoding:** Nominatim API
- **Zone Data:** Overpass API
- **Location Services:** `geolocator`
- **Voice Alerts:** `flutter_tts`

## 👥 Team

- Soumya Gupta
- Tammana Agarwal
- Virendra Sharma
- Tushar Sharma
- Sujal gautam

## ⚠️ Disclaimer

Traffic rules, speed limits, and violation fines provided by this application may be inaccurate or outdated. Always verify with official government sources and local traffic authorities.

Drive safely, drive legally.
