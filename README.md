# Arete

A workout tracker whose core differentiator is **progressive overload** — every
feature exists to surface whether you are lifting *more* over time.

Native iOS rebuild. Source of truth for features: `docs/functionality-spec.txt`.

## Stack
- **SwiftUI**, minimum **iOS 17** (Observation `@Observable`)
- **Supabase** (`supabase-swift`) — Postgres + RLS, Auth, Storage, Edge Functions
- **RevenueCat** (`purchases-ios`) — subscriptions, entitlement `pro`
- **Resend** SMTP on domain `arete-4-gym.com` — auth emails
- Project generated with **XcodeGen** (`project.yml` is the source of truth)

## Getting started
```sh
brew install xcodegen        # if not already installed
xcodegen generate            # regenerates Arete.xcodeproj from project.yml
open Arete.xcodeproj
```
`Arete.xcodeproj` is gitignored — always regenerate it from `project.yml`.
When you add/rename/move source files, re-run `xcodegen generate`.

## Layout
```
Arete/
  App/            entry point + root navigation
  Core/
    Models/       domain types (Workout, Session, Exercise…)
    Services/     Supabase client, Auth, Session, Subscription…
    Utilities/    WeightUnits (single conversion source), formatters
    DesignSystem/ colors, type (Sora), motion, shared primitives
  Features/       one folder per feature, each Views/ + ViewModels/
    Auth · Workouts · Session · Progress · Social · Settings · Paywall
  Resources/      Fonts (Sora.ttf), Assets.xcassets
Supabase/         migrations/ + functions/ (edge functions)
docs/             functionality spec + notes
```

## Non-negotiables (hard-won lessons)
- Store weight **canonically in kg**; units are display-only, one conversion util.
- **App-layer `user_id` scoping** on every personal-data read (RLS is a backstop).
- **Bundle fonts locally** (Sora); never fetch over the network.
- **Set the device local timezone** before scheduling reminders.
- Project lives **outside iCloud** (`~/dev`), not `~/Documents` / `~/Desktop`.
- Custom SMTP (Resend) before real users; account deletion + privacy + moderation
  are store-approval requirements.
