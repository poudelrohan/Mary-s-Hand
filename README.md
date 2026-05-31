# Mary's Hand

A community food-sharing iOS app for the BCU and Daytona Beach area. Built for the Apple HBCU C2 Design Challenge 2026, where it placed **1st among 23 HBCUs**.

## Demo

[![Watch the demo on YouTube](https://img.youtube.com/vi/cG_ueQ8u3bo/maxresdefault.jpg)](https://youtu.be/cG_ueQ8u3bo)

Direct link: <https://youtu.be/cG_ueQ8u3bo>

## Recognition

Mary's Hand **tied for 1st place** among 23 HBCUs at the Apple Design Challenge 2026, hosted at Tennessee State University.

- [Live presentation of Mary's Hand](https://youtu.be/zocNbwMiMbU?t=5858) — our team walks through the app and design decisions on stream.
- [Winners announcement](https://youtu.be/UGu7XQpAOKw?t=1926) — the tied-for-1st result announced live.

## Status: MVP

This was built as a competition MVP under a tight deadline and is not production-ready. Known limitations:

- Food posts use a fixed set of preset images from the asset catalog instead of real photo uploads.
- All data is stored locally with SwiftData. There is no backend or cross-device sharing yet.
- The AI chat uses prototype prompts and minimal error handling.

## About

Mary's Hand connects people who have extra food with people who need it, focused on the BCU and Daytona Beach community. The app combines a food-sharing board, an interactive map, an AI recipe chat, and a volunteer event hub, all wrapped in a gamification system that rewards community engagement.

## Features

- Food-sharing board with claim and post flows, plus expiration tracking
- Interactive MapKit view with food and volunteer event pins
- Mary's Kitchen AI chat for recipe suggestions, powered by the OpenAI API
- Volunteer events hub with signup and impact tracking
- Five-level XP gamification system (Seedling through Beacon)
- User profile with impact stats and earned badges
- Glass morphism design with an aurora animated background
- OpenDyslexic font support for accessibility
- SwiftData persistence and Keychain-backed API key storage

## Tech stack

- **Language:** Swift
- **UI:** SwiftUI
- **Persistence:** SwiftData
- **Maps:** MapKit, CoreLocation
- **AI:** OpenAI API
- **Security:** Keychain Services
- **iOS target:** iOS 17+

## Setup

1. Clone the repo:

   ```bash
   git clone https://github.com/poudelrohan/Mary-s-Hand.git
   ```

2. Open `Mary's Hand.xcodeproj` in Xcode 15 or later.

3. Create your own `Secrets.swift` from the template:

   ```bash
   cp "Mary's Hand/Secrets.example.swift" "Mary's Hand/Secrets.swift"
   ```

   Then open `Secrets.swift` and replace `YOUR_OPENAI_API_KEY_HERE` with your own OpenAI API key from <https://platform.openai.com/api-keys>. The file is gitignored and will not be committed.

4. Build and run on an iOS 17+ simulator or device.

## Credits

Built by a five-person Agile team during the Apple HBCU C2 Initiative at Bethune-Cookman University, with mentorship from NASA and Disney engineers.
