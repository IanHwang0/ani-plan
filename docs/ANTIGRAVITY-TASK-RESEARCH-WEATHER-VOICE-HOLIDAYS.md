# Antigravity task: research free weather, voice input and holiday options for ani-plan

## Context
ani-plan is a macOS desktop planner widget (Swift Package, SwiftUI + AppKit, a floating panel at the screen edge with a 48x48 pixel-art pet). It is not sandboxed and ships as a zip from public GitHub releases (MIT, public repo). It is not notarized yet; the Apple Developer Program ($99/yr) is planned for early January 2027. Launch audience: US first. The developer lives in South Korea. The dev Mac runs macOS 26.6.

The next version wants:
1. Rain or snow on the planner/pet that matches the real local weather, at $0.
2. Adding plans by voice (speak, get text) as well as typing.
3. On holidays, the header says "Christmas", "Christmas Eve" and so on instead of "Today".

Hard limits for every option you recommend: $0 for the developer and the user; no API key or secret written into the code or the public repo; the user's location and voice stay private (say exactly what leaves the Mac and to whom).

## What to research (read-only public web; prefer official docs; date every source)

A. Weather data at $0. For each source give: cost, key needed, commercial use allowed (the app may become paid later), rate limits, coverage (US and Korea), attribution or User-Agent rules, whether it reports precipitation type (rain / snow / sleet) and current conditions, and how a Swift app calls it.
   - Apple WeatherKit (Swift framework and REST): membership needed, free call quota, attribution rules, and whether it works in a Developer ID app outside the Mac App Store (entitlement, provisioning profile).
   - Open-Meteo (free tier terms, non-commercial vs commercial).
   - MET Norway api.met.no (Locationforecast / Nowcast), US NWS api.weather.gov, Korea KMA (data.go.kr / apihub.kma.go.kr).
   - Key-based free tiers (OpenWeatherMap, WeatherAPI.com, Tomorrow.io, Visual Crossing, Pirate Weather): limits, and why a key inside a public client app is a problem. Options: the user enters their own key, or a free proxy that holds the secret (for example Cloudflare Workers free tier) with its limits.
   - macOS Shortcuts: can the app run a user-installed shortcut ("Get Current Weather") through the `shortcuts run` command and read the result? Permissions, output format, pitfalls.
   - Any supported way to read the macOS Weather app's data. If there is none, say so.
B. Location at $0: CoreLocation in a non-sandboxed Developer ID app (Info.plist keys, permission prompt, city-level accuracy), typed city plus free geocoding (Open-Meteo geocoding, Nominatim usage policy), IP geolocation services (privacy, limits), and no-network guesses (time zone).
C. Fallbacks when there is no data or no permission: manual weather switch, seasonal effects by hemisphere, holiday effects.
D. Drawing rain and snow cheaply in a floating SwiftUI/AppKit panel: SpriteKit SKEmitterNode, CAEmitterLayer, SwiftUI Canvas + TimelineView, pre-drawn pixel sprite strips. CPU and battery guidance, pausing when the panel is hidden or occluded (NSWindow occlusionState), Low Power Mode, Reduce Motion. How to keep a 48 px pixel-art look. Examples of desktop pets or widgets with weather effects (open-source projects included) and pet reactions (umbrella, shaking off rain, playing in snow).
E. Fetch strategy: how often (15-60 min), caching, offline. Calls per user per day against each free quota at 1,000 and 10,000 users.
F. Voice input at $0: macOS system Dictation in any text field and whether a button can start it (`startDictation:`), Speech framework SFSpeechRecognizer on-device (English and Korean, limits, permission strings, macOS versions), the newer SpeechAnalyzer / SpeechTranscriber API (macOS 26) if documented, and local Whisper (whisper.cpp: size, license, speed). Recommend one.
G. Holidays at $0: a built-in list of fixed dates vs computed ones (Easter, US Thanksgiving, Lunar New Year with Calendar(identifier: .chinese), Chuseok), EventKit holiday calendars (permission needed), free holiday APIs (Nager.Date and others: terms, key). Which holidays US-first productivity apps usually mark, plus common global ones and Korean ones.

## Output
Write one file: `docs/research/weather-voice-holiday-options.md` (create the folder). Sections, in this order:
1. Key takeaways (at most 10 bullets).
2. A to G, each with a comparison table (option, cost, key, commercial OK, limits, privacy, effort) and short notes.
3. Recommendation: for weather data, location, drawing, voice and holidays, one primary option and one fallback each, with the reason.
4. What this means for ani-plan: concrete build steps and what the developer must set up himself.
5. Sources: site domain + page title + link + date, tagged [primary] or [secondary]. Search redirect links hide the site, so always name the domain and title.
6. Open questions.

Rules: every number gets a source; label estimates "estimate"; write "unknown" when unknown; never invent. Read-only public web: no logins, sign-ups, downloads or installs. Do not change any other file in this project.

## Done when
The file exists with all six sections, every option row has cost, key, commercial use and limits filled in (or "unknown"), and every number has a source.
