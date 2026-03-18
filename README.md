# Detoura iOS

SwiftUI iOS app — same functionality as the web app, same aurora dark theme.

## Setup in Xcode

1. Open Xcode → **File → New → Project → App**
   - Product Name: `Detoura`
   - Bundle ID: `com.detoura.app`
   - Interface: SwiftUI  |  Language: Swift  |  Min deployment: iOS 17

2. **Delete** the auto-generated `ContentView.swift` — it's replaced by the files here.

3. Drag all Swift files from this folder into the Xcode project:
   ```
   DetouraApp.swift
   Theme.swift
   Models/Models.swift
   Network/APIClient.swift
   Auth/AuthManager.swift
   Views/AuroraBackground.swift
   Views/LandingView.swift
   Views/SearchFormView.swift
   Views/ModeSelectView.swift
   Views/ItineraryView.swift
   Views/PlaceDetailView.swift
   Views/AuthView.swift
   ```
   ✅ Check **"Copy items if needed"** and **"Add to target: Detoura"**

4. Replace `Info.plist` content with the one provided (or merge keys manually).

## Fonts

Download from Google Fonts and add `.ttf` files to the Xcode project (add to target):
- [Cormorant Garamond — Light Italic](https://fonts.google.com/specimen/Cormorant+Garamond)  → `CormorantGaramond-LightItalic.ttf`
- [DM Sans — Regular, Medium, SemiBold](https://fonts.google.com/specimen/DM+Sans)
- [DM Mono — Regular](https://fonts.google.com/specimen/DM+Mono)

## OAuth deep link

In Xcode → Project → Info → **URL Types**:
- URL Schemes: `detoura`
- Identifier: `com.detoura.app.oauth`

This handles Cognito redirecting back to `detoura://auth/callback` after Google sign-in.

In AWS Cognito, add `detoura://auth/callback` as an allowed callback URL:
```
aws cognito-idp update-user-pool-client \
  --user-pool-id us-east-1_c51FankVP \
  --client-id vudrse7k5s1fo4cm9u925k03c \
  --callback-urls \
    "http://localhost:3000" \
    "http://localhost:3001" \
    "https://d1thswi7pkjrog.cloudfront.net" \
    "detoura://auth/callback"
  ... (keep other params)
```

## Architecture

```
DetouraApp.swift          — App entry, scene setup
Theme.swift               — Colors, fonts, shared ViewModifiers
Models/Models.swift       — All data types
Network/APIClient.swift   — Lambda API calls + NDJSON streaming
Auth/AuthManager.swift    — Cognito sign-in/up/Google OAuth (PKCE)
Views/
  AuroraBackground.swift  — Animated aurora canvas + shimmer
  LandingView.swift       — Home: hero, popular trips grid
  SearchFormView.swift    — City autocomplete + date picker
  ModeSelectView.swift    — Tour vs Detour split selector
  ItineraryView.swift     — Streaming day-by-day itinerary
  PlaceDetailView.swift   — Stay + connectivity per day
  AuthView.swift          — Sign in / Sign up / Verify modal
```

## Backend

Reuses the same Lambda API — no backend changes needed.
Base URL: `https://bwkdfr36dh4ok7dz77v675x7jy0yrpdo.lambda-url.us-east-1.on.aws`
