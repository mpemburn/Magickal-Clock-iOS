# Magickal Clock

An iOS planetary hour calculator and clock built with SwiftUI, MapKit, and CoreLocation. Magickal Clock computes daytime and nighttime planetary hours based on local sunrise and sunset times for any location in the world, presenting the traditional seven-planet Chaldean sequence alongside day rulership and planetary correspondences.

## Features

* **Accurate Solar & Planetary Hour Engine:** Calculates sunrise, sunset, and unequal planetary hour lengths (12 daytime hours from sunrise to sunset, 12 nighttime hours from sunset to the following sunrise) for any date and geographic coordinate.
* **Automatic Time Zone Handling:** Adjusts solar calculations and displayed schedules to match the selected location's local time zone.
* **Interactive Location Picker:**
  * Automatic GPS detection via CoreLocation with reverse geocoding.
  * Interactive MapKit overlay with place search (`MKLocalSearch`), tap-to-drop pin selection, and `+` / `-` zoom controls.
* **Dynamic Planetary Day Styling:** Header theme and day ruler automatically update according to the planetary day of the week (accounting for pre-sunrise hours belonging to the previous planetary day).
* **Planetary Details:** Tap any planetary hour row to view an overview, planetary qualities, and correspondences.

## Tech Stack

* **Language:** Swift
* **UI Framework:** SwiftUI
* **Mapping & Search:** MapKit (`Map`, `MapReader`, `MKLocalSearch`)
* **Location Services:** CoreLocation (`CLLocationManager`, `CLGeocoder`)

## Project Structure

* `PlanetaryHourEngine.swift` — Core domain models (`Planet`, `PlanetaryDay`, `PlanetaryHour`, `PlanetarySchedule`, `ClockLocation`, `ClockSettings`) and the solar/planetary hour calculation engine (`PlanetaryHourCalculator`).
* `HoursScreenView.swift` — Main schedule view displaying the date header, sunrise/ruler summary banner, scrollable list of 24 planetary hours, location footer, and `PlanetDetailSheet`.
* `MapOverlayView.swift` — Modal map view for searching cities/addresses, zooming, and dropping pins to select custom locations.
* `LocationManager.swift` — `ObservableObject` wrapper around `CLLocationManager` handling authorization, initial GPS fixes, and reverse geocoding.

## Setup & Requirements

* **Xcode:** Xcode 16 or later (iOS 26 SDK recommended)
* **Platform:** iOS
* **Permissions:** Add `Privacy - Location When In Use Usage Description` (`NSLocationWhenInUseUsageDescription`) to the app target's **Info** settings so the app can determine your current location.

## Roadmap

* [ ] Date picker sheet for viewing past and future planetary schedules
* [ ] Saved / bookmarked locations and schedules
* [ ] Expanded astrological notes, glyphs, and correspondences for each planet
* [ ] Settings screen (12/24-hour format toggle, custom time range separators)

## License

All rights reserved.